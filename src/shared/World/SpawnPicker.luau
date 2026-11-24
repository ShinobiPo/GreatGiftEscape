--!strict
-- Chooses a deployment position (pure; tests/spawn-picker.luau). A candidate is safe when it is far
-- enough from every other living player and every villain and no other player can see it. Among safe
-- candidates the choice is random; if none is safe, the candidate farthest from everyone is used.

export type Position = { x: number, y: number, z: number }

local SpawnPicker = {}

local function distance(a: Position, b: Position): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

function SpawnPicker.Pick(
	candidates: { Position },
	players: { Position },
	threats: { Position },
	minPlayer: number,
	minThreat: number,
	visible: (candidate: number, player: number) -> boolean,
	roll: number
): number?
	if #candidates == 0 then
		return nil
	end
	local safe = {}
	local best, bestScore = 1, -math.huge
	for index, candidate in candidates do
		local nearest = math.huge
		local ok = true
		for p, other in players do
			local d = distance(candidate, other)
			nearest = math.min(nearest, d)
			if d < minPlayer or visible(index, p) then
				ok = false
			end
		end
		for _, threat in threats do
			local d = distance(candidate, threat)
			nearest = math.min(nearest, d)
			if d < minThreat then
				ok = false
			end
		end
		if ok then
			table.insert(safe, index)
		end
		if nearest > bestScore then
			best, bestScore = index, nearest
		end
	end
	if #safe > 0 then
		return safe[math.clamp(math.floor(roll * #safe) + 1, 1, #safe)]
	end
	return best
end

return SpawnPicker
