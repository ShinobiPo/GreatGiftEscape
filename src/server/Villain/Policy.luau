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
