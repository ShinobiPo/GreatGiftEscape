local Policy = require("../src/server/Villain/Policy")
local PlayerSessions = require("../src/server/Services/PlayerSessions")
local GameConfig = require("../src/shared/Config/GameConfig")

local config = GameConfig.Villain
local origin = { x = 0, y = 3, z = 70 }
local function candidate(id, z, carried, alive, cooldownUntil)
	return {
		userId = id,
		position = { x = 0, y = 3, z = z },
		carried = carried,
		alive = alive,
		cooldownUntil = cooldownUntil,
	}
end

local nearest = candidate(1, 67, 1, true, 0)
local other = candidate(2, 64, 1, true, 0)
local noGifts = candidate(3, 70, 0, true, 0)
local dead = candidate(4, 70, 1, false, 0)
local outsideGate = candidate(5, 73, 1, true, 0)
local cooldown = candidate(6, 70, 1, true, config.CATCH_COOLDOWN)
local candidates = { other, noGifts, nearest, dead, outsideGate, cooldown }

assert(Policy.Nearest(origin, candidates, config.BOUNDS, 0, config.CHASE_RADIUS) == nearest)
other.position.z = 69
assert(Policy.Nearest(origin, candidates, config.BOUNDS, 0, config.CHASE_RADIUS) == other)
assert(Policy.Nearest(origin, candidates, config.BOUNDS, 0, 0.5) == nil)
assert(
	Policy.Nearest(origin, candidates, config.BOUNDS, config.CATCH_COOLDOWN, config.CHASE_RADIUS) == cooldown
)
assert(Policy.CanCatch(true, origin, nearest, config.BOUNDS, 0, config.CATCH_RANGE))
assert(not Policy.CanCatch(false, origin, nearest, config.BOUNDS, 0, config.CATCH_RANGE))
assert(not Policy.CanCatch(true, origin, nearest, config.BOUNDS, 0, 2))
for _, ignored in { noGifts, dead, outsideGate, cooldown } do
	assert(not Policy.CanCatch(true, origin, ignored, config.BOUNDS, 2.99, config.CATCH_RANGE))
end
assert(Policy.CanCatch(true, origin, cooldown, config.BOUNDS, config.CATCH_COOLDOWN, config.CATCH_RANGE))

local time = 0
local function now()
	return time
end
local admit = Policy.NewPathBudget(now, config.PATH_RECOMPUTE_PER_SECOND)
for _ = 1, 3 do
	assert(admit())
end
time = 0.75
assert(admit())
assert(not admit())
time = 1
assert(admit() and admit() and admit())
assert(not admit())
time = 1.75
assert(admit())
assert(not admit())

local sessions = PlayerSessions.new(5, 2, now, function(id)
	return if id == "Standard" then 5 else nil
end)
local player, secondPlayer = {} :: any, {} :: any
sessions.Join(player)
sessions.Join(secondPlayer)
assert(sessions.AddPresent(player, "Standard"))
assert(sessions.BankCarried(player) == 1)
for _ = 1, 5 do
	assert(sessions.AddPresent(player, "Standard"))
end
assert(sessions.AddPresent(secondPlayer, "Standard"))
assert(sessions.StealCarried(player, 0) == 0)
local stolen, remaining, capacity = sessions.StealCarried(player, 0.5)
assert(stolen == 2 and remaining == 3 and capacity == 5)
assert(sessions.StealCarried(player, 0.01) == 1)
assert(sessions.StealCarried(player, config.STEAL_FRACTION) == 2)
assert(sessions.BankCarried(player) == 0, "A bank after a full catch must see an empty sack")
assert(assert(sessions.Get(player)).coins == 5 and sessions.GetCarriedCount(secondPlayer) == 1)
assert(sessions.BankCarried(secondPlayer) == 1)
assert(sessions.StealCarried(secondPlayer, 1) == 0, "A catch after banking must see an empty sack")

print("Villain target, catch, steal and path-budget tests passed")
