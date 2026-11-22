--!strict
local Policy = {}

export type Position = { x: number, y: number, z: number }
export type Bounds = { minX: number, maxX: number, minZ: number, maxZ: number }
export type Candidate = {
	userId: number,
	position: Position,
	alive: boolean,
	carried: number,
	cooldownUntil: number,
}

function Policy.Inside(x: number, z: number, bounds: Bounds): boolean
	return x >= bounds.minX and x <= bounds.maxX and z >= bounds.minZ and z <= bounds.maxZ
end

local function eligible(candidate: Candidate, bounds: Bounds, now: number): boolean
	return candidate.alive
		and candidate.carried > 0
		and now >= candidate.cooldownUntil
		and Policy.Inside(candidate.position.x, candidate.position.z, bounds)
end

local function distanceSquared(a: Position, b: Position): number
	return (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2
end

-- Endpoints are in box-local coordinates. The box is centered at the origin.
function Policy.SegmentBoxDistance(start: Position, finish: Position, half: Position): number
	local cuts = { 0, 1 }
	local axes = {
		{ origin = start.x, delta = finish.x - start.x, extent = half.x },
		{ origin = start.y, delta = finish.y - start.y, extent = half.y },
		{ origin = start.z, delta = finish.z - start.z, extent = half.z },
	}
	for _, axis in axes do
		local delta = axis.delta
		if delta ~= 0 then
			for _, face in { -axis.extent, axis.extent } do
				local time = (face - axis.origin) / delta
				if time > 0 and time < 1 then
					table.insert(cuts, time)
				end
			end
		end
	end
	table.sort(cuts)

	-- Between face crossings, the squared distance is a quadratic.
	local closest = math.huge
	for index = 1, #cuts - 1 do
		local lo, hi = cuts[index], cuts[index + 1]
		local midpoint = (lo + hi) / 2
		local slopeSquared, offsetSlope, offsetSquared = 0, 0, 0
		for _, axis in axes do
			local delta = axis.delta
			local sample = axis.origin + midpoint * delta
			local face = math.clamp(sample, -axis.extent, axis.extent)
			if sample ~= face then
				local offset = axis.origin - face
				slopeSquared += delta * delta
				offsetSlope += offset * delta
				offsetSquared += offset * offset
			end
		end
		local time = if slopeSquared > 0 then math.clamp(-offsetSlope / slopeSquared, lo, hi) else lo
		local squared = (slopeSquared * time + 2 * offsetSlope) * time + offsetSquared
		closest = math.min(closest, squared)
	end
	return math.sqrt(math.max(0, closest))
end

function Policy.Nearest(
	origin: Position,
	candidates: { Candidate },
	bounds: Bounds,
	now: number,
	radius: number,
	onlyId: number?,
	excluded: { [number]: boolean }?
): Candidate?
	local nearest: Candidate? = nil
	local best = radius ^ 2
	for _, candidate in candidates do
		if
			(not onlyId or candidate.userId == onlyId)
			and (not excluded or not excluded[candidate.userId])
			and eligible(candidate, bounds, now)
		then
			local distance = distanceSquared(origin, candidate.position)
			if
				distance < best or (distance == best and (not nearest or candidate.userId < nearest.userId))
			then
				nearest = candidate
				best = distance
			end
		end
	end
	return nearest
end

function Policy.CanCatch(
	active: boolean,
	origin: Position,
	candidate: Candidate,
	bounds: Bounds,
	now: number,
	range: number
): boolean
	return active
		and eligible(candidate, bounds, now)
		and distanceSquared(origin, candidate.position) <= range ^ 2
end

function Policy.CanCatchLow(
	active: boolean,
	origin: Position,
	candidate: Candidate,
	bounds: Bounds,
	now: number,
	supportRise: number,
	clearRoute: boolean,
	horizontalRange: number,
	maxRise: number,
	maxRootDelta: number
): boolean
	local target = candidate.position
	local rootDelta = target.y - origin.y
	return active
		and eligible(candidate, bounds, now)
		and clearRoute
		and supportRise > 0
		and supportRise <= maxRise
		and rootDelta > 0
		and rootDelta <= maxRootDelta
		and (target.x - origin.x) ^ 2 + (target.z - origin.z) ^ 2 <= horizontalRange ^ 2
end

function Policy.WalkSpeed(
	playerCount: number,
	multiplayerMinimum: number,
	soloSpeed: number,
	multiplayerSpeed: number
): number
	return if playerCount >= multiplayerMinimum then multiplayerSpeed else soloSpeed
end

function Policy.AtFloorGoal(
	position: Position,
	goal: Position,
	rootHeight: number,
	horizontalTolerance: number,
	verticalTolerance: number
): boolean
	return math.abs(position.y - rootHeight - goal.y) <= verticalTolerance
		and (position.x - goal.x) ^ 2 + (position.z - goal.z) ^ 2 <= horizontalTolerance ^ 2
end

-- A floor hit below an airborne player is a fallback, not evidence that the player is reachable.
function Policy.GoalOrigin(grounded: boolean, current: Position, lastGrounded: Position?): Position
	return if not grounded and lastGrounded then lastGrounded else current
end

function Policy.GoalSamples(center: Position, origin: Position, radii: { number }): { Position }
	local samples = { center }
	local angleToOrigin = math.atan2(origin.z - center.z, origin.x - center.x)
	for _, radius in radii do
		for step = 0, 7 do
			local angle = angleToOrigin + step * math.pi / 4
			table.insert(samples, {
				x = center.x + radius * math.cos(angle),
				y = center.y,
				z = center.z + radius * math.sin(angle),
			})
		end
	end
	-- Keep approach points between the NPC and the target even outside the outer ring.
	local distance = math.sqrt((origin.x - center.x) ^ 2 + (origin.z - center.z) ^ 2)
	local outerRadius = radii[#radii] or 0
	for _, fraction in { 0.5, 0.75 } do
		if distance * fraction > outerRadius then
			table.insert(samples, {
				x = center.x + (origin.x - center.x) * fraction,
				y = center.y,
				z = center.z + (origin.z - center.z) * fraction,
			})
		end
	end
	return samples
end

local function horizontalSquared(a: Position, b: Position): number
	return (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2
end

function Policy.SortGoals(goals: { Position }, target: Position, origin: Position)
	table.sort(goals, function(a, b)
		local aDistance = math.round(horizontalSquared(a, target) * 10000)
		local bDistance = math.round(horizontalSquared(b, target) * 10000)
		if aDistance ~= bDistance then
			return aDistance < bDistance
		end
		local aApproach, bApproach = horizontalSquared(a, origin), horizontalSquared(b, origin)
		if aApproach ~= bApproach then
			return aApproach < bApproach
		elseif a.x ~= b.x then
			return a.x < b.x
		elseif a.z ~= b.z then
			return a.z < b.z
		end
		return a.y < b.y
	end)
end

function Policy.FallbackGoals(
	center: Position,
	origin: Position,
	radii: { number },
	projectStreet: (Position) -> Position?
): { Position }
	local goals: { Position } = {}
	for _, sample in Policy.GoalSamples(center, origin, radii) do
		local goal = projectStreet(sample)
		if goal then
			table.insert(goals, goal)
		end
	end
	Policy.SortGoals(goals, center, origin)
	return goals
end

function Policy.NewSearch(waitSeconds: number, approachSeconds: number, alternateSeconds: number)
	local deadline = 0
	local phase = ""
	local search = {}

	function search.Reset(now: number)
		phase, deadline = "Probe", now + approachSeconds
	end

	function search.Update(now: number, arrived: boolean, exhausted: boolean): string
		if phase == "Probe" then
			if arrived then
				phase, deadline = "Wait", now + waitSeconds
			elseif exhausted or now >= deadline then
				phase, deadline = "Alternate", now + alternateSeconds
			end
		elseif phase == "Wait" and now >= deadline then
			phase, deadline = "Alternate", now + alternateSeconds
		elseif phase == "Alternate" and now >= deadline then
			phase = "Done"
		end
		return phase
	end

	return search
end

function Policy.NewInterest(now: () -> number, chaseSeconds: number, ignoreSeconds: number)
	local target: number? = nil
	local deadline = 0
	local pausedAt: number? = nil
	local committed = false
	local ignoreUntil: { [number]: number } = {}
	local interest = {}

	function interest.Track(userId: number?)
		if target ~= userId then
			target = userId
			committed = false
			pausedAt = nil
			deadline = if userId then now() + chaseSeconds else 0
		end
	end

	-- A successful alternate probe earns the normal chase window while the target remains eligible.
	function interest.Commit(userId: number)
		interest.Track(userId)
		committed = true
	end

	function interest.Pause()
		committed = false
		pausedAt = pausedAt or now()
	end

	function interest.Resume()
		local since = pausedAt
		if since then
			deadline += now() - since
			pausedAt = nil
		end
	end

	function interest.Ignore(userId: number)
		ignoreUntil[userId] = now() + ignoreSeconds
		if target == userId then
			interest.Track(nil)
		end
	end

	function interest.Expire(): number?
		local userId = target
		local timestamp = now()
		if not userId or pausedAt or timestamp < deadline then
			return nil
		end
		interest.Ignore(userId)
		return userId
	end

	function interest.IsIgnored(userId: number): boolean
		local untilTime = ignoreUntil[userId]
		if untilTime and now() < untilTime then
			return true
		end
		ignoreUntil[userId] = nil
		return false
	end

	function interest.Select(
		origin: Position,
		candidates: { Candidate },
		bounds: Bounds,
		timestamp: number,
		radius: number,
		onlyId: number?,
		excluded: { [number]: boolean }?
	): Candidate?
		local blocked: { [number]: boolean } = if excluded then table.clone(excluded) else {}
		for _, candidate in candidates do
			if interest.IsIgnored(candidate.userId) then
				blocked[candidate.userId] = true
			end
		end
		if not onlyId and committed and target then
			local preferred = Policy.Nearest(origin, candidates, bounds, timestamp, radius, target, blocked)
			if preferred then
				return preferred
			end
		end
		return Policy.Nearest(origin, candidates, bounds, timestamp, radius, onlyId, blocked)
	end

	function interest.Forget(userId: number)
		ignoreUntil[userId] = nil
		if target == userId then
			interest.Track(nil)
		end
	end

	return interest
end

function Policy.NewPathBudget(now: () -> number, maximumPerSecond: number): () -> boolean
	local timestamps: { number } = {}
	return function()
		local timestamp = now()
		while timestamps[1] and timestamp - timestamps[1] >= 1 do
			table.remove(timestamps, 1)
		end
		if #timestamps >= maximumPerSecond then
			return false
		end
		table.insert(timestamps, timestamp)
		return true
	end
end

return Policy
