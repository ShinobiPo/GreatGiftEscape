--!strict

local SpawnPicker = require("../src/shared/World/SpawnPicker")
local Depot = require("../src/shared/Config/Depot")

local function p(x: number, z: number)
	return { x = x, y = 3, z = z }
end
local never = function()
	return false
end
local candidates = { p(0, 0), p(100, 0), p(200, 0), p(300, 0) }

-- No other players or threats: any candidate, chosen by the roll.
assert(SpawnPicker.Pick(candidates, {}, {}, 60, 45, never, 0) == 1)
assert(SpawnPicker.Pick(candidates, {}, {}, 60, 45, never, 0.99) == 4)
assert(SpawnPicker.Pick({}, {}, {}, 60, 45, never, 0) == nil)

-- Too close to a player or a villain is rejected.
for _ = 1, 20 do
	local roll = math.random()
	local pick = SpawnPicker.Pick(candidates, { p(10, 0) }, { p(290, 0) }, 60, 45, never, roll)
	assert(pick == 2 or pick == 3, "unsafe candidates rejected")
end

-- Line of sight to another player rejects an otherwise distant candidate.
local seen = function(candidate: number)
	return candidate == 3
end
for _ = 1, 20 do
	assert(
		SpawnPicker.Pick(candidates, { p(500, 0) }, {}, 60, 45, seen, math.random()) ~= 3,
		"visible rejected"
	)
end

-- Nothing safe: the candidate farthest from everyone.
assert(SpawnPicker.Pick(candidates, { p(0, 0), p(100, 0), p(200, 0) }, {}, 60, 45, never, 0.5) == 4)

-- Config sanity.
assert(Depot.DEPLOY_MIN_PLAYER_DISTANCE >= 40 and Depot.DEPLOY_MIN_THREAT_DISTANCE >= 30)
for tier, weights in Depot.TIER_GIFTS do
	local total = 0
	for _, weight in weights do
		total += weight
	end
	assert(total > 0, tier)
end
assert(Depot.PRESENT_PICKUP_KINDS.Weapon == nil, "weapon markers are reserved for weapon pickups")

print("spawn picker tests passed")
