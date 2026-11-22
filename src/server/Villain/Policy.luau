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
	radius: number
): Candidate?
	local nearest: Candidate? = nil
	local best = radius ^ 2
	for _, candidate in candidates do
		if eligible(candidate, bounds, now) then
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

function Policy.WalkSpeed(
	playerCount: number,
	multiplayerMinimum: number,
	soloSpeed: number,
	multiplayerSpeed: number
): number
	return if playerCount >= multiplayerMinimum then multiplayerSpeed else soloSpeed
end

function Policy.NewInterest(now: () -> number, chaseSeconds: number, ignoreSeconds: number)
	local target: number? = nil
	local deadline = 0
	local ignoreUntil: { [number]: number } = {}
	local interest = {}

	function interest.Track(userId: number?)
		if target ~= userId then
			target = userId
			deadline = if userId then now() + chaseSeconds else 0
		end
	end

	function interest.Expire(): number?
		local userId = target
		local timestamp = now()
		if not userId or timestamp < deadline then
			return nil
		end
		ignoreUntil[userId] = timestamp + ignoreSeconds
		interest.Track(nil)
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
