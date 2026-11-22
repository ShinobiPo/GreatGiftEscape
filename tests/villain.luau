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

-- Hold the searching target, then skip it and any failed probe when selecting a replacement.
assert(Policy.Nearest(origin, candidates, config.BOUNDS, 0, config.CHASE_RADIUS, nearest.userId) == nearest)
assert(
	Policy.Nearest(origin, candidates, config.BOUNDS, 0, config.CHASE_RADIUS, nil, { [other.userId] = true })
		== nearest
)
assert(Policy.Nearest(origin, candidates, config.BOUNDS, 0, config.CHASE_RADIUS, nil, {
	[other.userId] = true,
	[nearest.userId] = true,
}) == nil)

local detectionOrigin = { x = 0, y = 3, z = 0 }
local edge = candidate(7, config.CHASE_RADIUS, 1, true, 0)
assert(Policy.Nearest(detectionOrigin, { edge }, config.BOUNDS, 0, config.CHASE_RADIUS) == edge)
edge.position.z += 0.01
assert(Policy.Nearest(detectionOrigin, { edge }, config.BOUNDS, 0, config.CHASE_RADIUS) == nil)

local function speedFor(playerCount)
	return Policy.WalkSpeed(
		playerCount,
		config.MULTI_MIN_PLAYERS,
		config.WALK_SPEED_SOLO,
		config.WALK_SPEED_MULTI
	)
end
assert(speedFor(1) == 12 and speedFor(2) == 14 and speedFor(3) == 14)

-- BankZone is 14 × 0.2 × 6 at (0, 0.1, -57) in tools/build-village.luau.
local half = { x = 7, y = 0.1, z = 3 }
local function bankLocal(x, z)
	return { x = x, y = -0.1, z = z + 57 }
end
local minimum = math.huge
for index, point in config.PATROL do
	local following = config.PATROL[index % #config.PATROL + 1]
	local clearance =
		Policy.SegmentBoxDistance(bankLocal(point.x, point.z), bankLocal(following.x, following.z), half)
	assert(clearance >= config.PATROL_BANK_CLEARANCE, "Patrol segment is too close to BankZone")
	minimum = math.min(minimum, clearance)
end
assert(math.abs(minimum - 16) < 0.001)
assert(Policy.SegmentBoxDistance(bankLocal(-20, -52), bankLocal(20, -52), half) == 2)
assert(Policy.SegmentBoxDistance(bankLocal(-20, -57), bankLocal(20, -57), half) == 0)

-- An interior point of a diagonal segment can be closest to a corner.
local diagonal = Policy.SegmentBoxDistance(
	{ x = 0, y = 0, z = 5 },
	{ x = 5, y = 0, z = 0 },
	{ x = 1, y = 1, z = 1 }
)
assert(math.abs(diagonal - 3 / math.sqrt(2)) < 0.001)

local time = 0
local function now()
	return time
end
local interest = Policy.NewInterest(now, config.LOSE_INTEREST_SECONDS, config.LOSE_INTEREST_IGNORE_SECONDS)
interest.Track(1)
time = 6.99
interest.Track(1)
assert(interest.Expire() == nil, "Repeated selection of the same target preserves its deadline")
time = 7
assert(interest.Expire() == 1 and interest.IsIgnored(1) and not interest.IsIgnored(2))
time = 10.99
assert(interest.IsIgnored(1))
time = 11
assert(not interest.IsIgnored(1))

interest.Track(1)
time = 16
interest.Track(2)
time = 18
assert(interest.Expire() == nil, "A target switch restarts the chase timer")
interest.Track(nil) -- Catch, end of Round, or return to patrol.
time = 24
assert(interest.Expire() == nil and not interest.IsIgnored(2))
interest.Track(2)
time = 30.99
assert(interest.Expire() == nil, "Reacquisition after a catch or round end gets a fresh timer")
time = 31
assert(interest.Expire() == 2)
interest.Forget(2)
assert(not interest.IsIgnored(2), "Departed players do not retain an ignore entry")

time = 0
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

local ground = { x = 3, y = 3, z = 5 }
local airborne = { x = 8, y = 13, z = 5 }
assert(Policy.GoalOrigin(true, ground, airborne) == ground)
assert(Policy.GoalOrigin(false, airborne, ground) == ground)
assert(Policy.GoalOrigin(false, airborne, nil) == airborne)
local below = { x = 8, y = 0, z = 5 }
local perch = { x = 8, y = 10, z = 5 }
local villainRoot = { x = 8, y = 3, z = 5 }
assert(Policy.AtFloorGoal(villainRoot, below, 3, config.WAYPOINT_RADIUS, config.GOAL_VERTICAL_TOLERANCE))
assert(not Policy.AtFloorGoal(villainRoot, perch, 3, config.WAYPOINT_RADIUS, config.GOAL_VERTICAL_TOLERANCE))
assert(not Policy.AtFloorGoal(ground, below, 3, config.WAYPOINT_RADIUS, config.GOAL_VERTICAL_TOLERANCE))

local samples = Policy.GoalSamples(perch, config.GOAL_SAMPLE_RADII)
assert(#samples == 17 and samples[1] == perch)
for index = 2, #samples do
	local sample = samples[index]
	local radius = if index <= 9 then 3 else 6
	assert(math.abs((sample.x - perch.x) ^ 2 + (sample.z - perch.z) ^ 2 - radius ^ 2) < 0.001)
	assert(sample.y == perch.y)
end
local left = { x = 5, y = 0, z = 5 }
local right = { x = 11, y = 0, z = 5 }
local fallbackGoals = { right, left, below }
Policy.SortGoals(fallbackGoals, perch)
assert(fallbackGoals[1] == below and fallbackGoals[2] == left and fallbackGoals[3] == right)

local search = Policy.NewSearch(config.UNREACHABLE_WAIT_SECONDS)
assert(config.UNREACHABLE_WAIT_SECONDS == 5)
assert(not search.Expired(10), "Travel to a reachable point does not spend the wait")
assert(search.Wait(10))
assert(not search.Wait(13), "Rechecks do not restart the wait")
assert(not search.Expired(14.99))
assert(search.Expired(15))
search.Reset() -- An eligible target became reachable again.
assert(not search.Expired(15))
assert(search.Wait(20) and not search.Expired(24.99) and search.Expired(25))

time = 0
local pursuit = Policy.NewInterest(now, config.LOSE_INTEREST_SECONDS, config.LOSE_INTEREST_IGNORE_SECONDS)
pursuit.Track(1)
time = 6
pursuit.Pause()
time = 11
assert(pursuit.Expire() == nil, "Searching cannot be interrupted by the normal chase deadline")
pursuit.Resume()
time = 11.99
assert(pursuit.Expire() == nil)
time = 12
assert(pursuit.Expire() == 1 and pursuit.IsIgnored(1) and not pursuit.IsIgnored(2))
pursuit.Track(2)
pursuit.Ignore(2)
assert(pursuit.IsIgnored(2) and pursuit.Expire() == nil)
time = 16
assert(not pursuit.IsIgnored(1) and not pursuit.IsIgnored(2))
assert(GameConfig.CharacterCollision.DISABLE_PLAYER_COLLISION == true)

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

print("Villain target, search, catch, steal and path-budget tests passed")
