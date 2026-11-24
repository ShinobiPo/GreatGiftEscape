local CollisionBinding = require("../src/server/Services/CharacterCollisionBinding")
local Catch = require("../src/shared/Config/Catch")
local Perception = require("../src/server/Villain/Perception")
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
-- Founder feedback: an empty-handed player flagged hostile (within HOSTILE_RADIUS) can be attacked.
noGifts.hostile = true
assert(
	Policy.CanCatch(true, origin, noGifts, config.BOUNDS, 0, 10),
	"hostile empty-handed players are catchable"
)
noGifts.hostile = nil
assert(not Policy.CanCatch(true, origin, noGifts, config.BOUNDS, 0, 10))
assert(config.ATTACK_DAMAGE > 0 and config.HOSTILE_RADIUS > 0 and config.HOSTILE_RADIUS < config.CHASE_RADIUS)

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
		config.CHASE_SPEED_SOLO,
		config.CHASE_SPEED_MULTI
	)
end
assert(speedFor(1) == 15 and speedFor(2) == 16 and speedFor(3) == 16)
assert(config.PATROL_SPEED < speedFor(1))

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
local function newPursuit()
	return Perception.new(
		now,
		config.MAX_CHASE_SECONDS,
		config.IGNORE_SECONDS,
		config.INVESTIGATE_SECONDS,
		config.SEARCH_SECONDS,
		config.TELEGRAPH_SECONDS
	)
end

local lastSeen = { center = { x = 1, y = 3, z = 5 } }
local hidden = { center = { x = 5, y = 3, z = 7 } }
local pickup = { center = { x = 9, y = 3, z = 9 } }

local pursuit = newPursuit()
local secondVillain = newPursuit()
assert(not pursuit.Observe(1, hidden, false, false))
assert(pursuit.Snapshot() == "Patrol")
assert(pursuit.Observe(1, lastSeen, true, false))
assert(pursuit.Snapshot() == "Chase" and not pursuit.CanAccelerate())
assert(secondVillain.Snapshot() == "Patrol", "Pursuit state belongs to each villain")
time = config.TELEGRAPH_SECONDS - 0.01
assert(not pursuit.CanAccelerate())
time = config.TELEGRAPH_SECONDS
assert(pursuit.CanAccelerate())

time = 1
pursuit.Update(true, false)
local state, target, point = pursuit.Snapshot()
assert(state == "Investigate" and target == 1 and point == lastSeen)
assert(not pursuit.CanAccelerate())
assert(not pursuit.Observe(1, hidden, false, false))
time = 1 + config.INVESTIGATE_SECONDS - 0.01
pursuit.Update(true, false)
assert(pursuit.Snapshot() == "Investigate")
time = 1 + config.INVESTIGATE_SECONDS
pursuit.Update(true, false)
state, target, point = pursuit.Snapshot()
assert(state == "Search" and target == 1 and point == lastSeen)
assert(not pursuit.CanAccelerate() and not pursuit.Observe(1, hidden, false, false))
time = 1 + config.INVESTIGATE_SECONDS + config.SEARCH_SECONDS
pursuit.Update(true, false)
assert(pursuit.Snapshot() == "Patrol" and pursuit.IsIgnored(1))
time += config.IGNORE_SECONDS
assert(not pursuit.Observe(1, hidden, false, false))
assert(pursuit.Observe(1, pickup, false, true))
state, target, point = pursuit.Snapshot()
assert(state == "Chase" and target == 1 and point == pickup)
pursuit.Update(true, false)
time += 1
assert(pursuit.Observe(1, lastSeen, true, false))
assert(pursuit.Snapshot() == "Chase" and not pursuit.CanAccelerate())
pursuit.Update(false, false)
assert(pursuit.Snapshot() == "Patrol", "Safe zone or lost eligibility ends pursuit")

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

-- A center and both original rings can be inside a 12-stud cabin plus rig clearance.
local cabin = { x = -36, y = 10, z = 12 }
for _, raidOrigin in { { x = -13, y = 3, z = 12 }, { x = -36, y = 3, z = -11 } } do
	local goals = Policy.FallbackGoals(cabin, raidOrigin, config.GOAL_SAMPLE_RADII, function(sample)
		if math.abs(sample.x - cabin.x) <= 7 and math.abs(sample.z - cabin.z) <= 7 then
			return nil
		end
		return { x = sample.x, y = 0, z = sample.z }
	end)
	local closest = assert(goals[1])
	assert(math.abs((closest.x - cabin.x) ^ 2 + (closest.z - cabin.z) ^ 2 - 81) < 0.001)
	assert(math.abs((closest.x - raidOrigin.x) ^ 2 + (closest.z - raidOrigin.z) ^ 2 - 196) < 0.001)
	assert(closest.y == 0)
end

local search = Policy.NewSearch(
	config.UNREACHABLE_WAIT_SECONDS,
	config.SEARCH_APPROACH_SECONDS,
	config.SEARCH_ALTERNATE_SECONDS
)
for _, startsAt in { 0, 18, 36 } do
	search.Reset(startsAt)
	assert(search.Update(startsAt + 1, false, false) == "Probe")
	assert(search.Update(startsAt + 3, true, false) == "Wait")
	assert(search.Update(startsAt + 7.99, true, false) == "Wait")
	assert(search.Update(startsAt + 8, true, false) == "Alternate")
	assert(search.Update(startsAt + 10, false, false) == "Done")
end
search.Reset(60)
assert(search.Update(67.99, false, false) == "Probe")
assert(search.Update(68, false, false) == "Alternate", "A stalled approach never enters Wait")
assert(search.Update(70, false, false) == "Done")
search.Reset(75)
assert(search.Update(76, false, true) == "Alternate", "Exhausted probes never start an intentional wait")

local low = candidate(8, -65, 1, true, 0)
low.position.y = 6.6
local street = { x = 0, y = 3, z = -60 }
local function canCatchLow(active, carrier, rise, sight)
	return Policy.CanCatchLow(
		active,
		street,
		carrier,
		config.BOUNDS,
		1,
		rise,
		sight,
		config.LOW_CATCH_HORIZONTAL_RANGE,
		config.LOW_CATCH_MAX_RISE,
		config.LOW_CATCH_MAX_ROOT_DELTA
	)
end
assert(not Policy.CanCatch(true, street, low, config.BOUNDS, 1, config.CATCH_RANGE))
assert(canCatchLow(true, low, 3.5, true))
assert(not canCatchLow(true, low, 3.5, false), "A separate wall blocks the catch")
assert(not canCatchLow(true, low, 4.01, true))
assert(not canCatchLow(false, low, 3.5, true))
assert(not canCatchLow(true, low, 0, true))
low.position.y = 7.51
assert(not canCatchLow(true, low, 3.5, true))
low.position.y = 6.6
low.position.z = -65.51
assert(not canCatchLow(true, low, 3.5, true))
low.position.z = -65
low.cooldownUntil = 2
assert(not canCatchLow(true, low, 3.5, true))
local nearLobby = candidate(9, 73, 1, true, 0)
nearLobby.position.y = 6.6
assert(
	not Policy.CanCatchLow(
		true,
		{ x = 0, y = 3, z = 71 },
		nearLobby,
		config.BOUNDS,
		1,
		3.5,
		true,
		5.5,
		4,
		4.5
	)
)

time = 0
pursuit.Reset()
assert(pursuit.Observe(101, lastSeen, true, false))
time = config.MAX_CHASE_SECONDS - 1
pursuit.Update(true, false)
assert(pursuit.Observe(101, lastSeen, true, false))
time += 1
assert(pursuit.Expire(), "Reacquisition does not restart the fairness cap")
assert(pursuit.Snapshot() == "Patrol" and pursuit.IsIgnored(101))
assert(not pursuit.Observe(101, lastSeen, true, false))
assert(not pursuit.Observe(103, hidden, false, false))
assert(pursuit.Observe(102, lastSeen, true, false))
state, target = pursuit.Snapshot()
assert(state == "Chase" and target == 102 and not pursuit.CanAccelerate())
pursuit.Forget(102)
assert(pursuit.Snapshot() == "Patrol")

assert(pursuit.Observe(103, lastSeen, true, false))
pursuit.Update(true, false)
time += config.INVESTIGATE_SECONDS
pursuit.Update(true, false)
assert(pursuit.Snapshot() == "Search")
pursuit.Update(true, true)
assert(pursuit.Snapshot() == "Patrol" and pursuit.IsIgnored(103))
pursuit.Reset()
assert(not pursuit.IsIgnored(103), "Round reset clears the ignore window")
assert(GameConfig.CharacterCollision.DISABLE_PLAYER_COLLISION == true)

local sessions = PlayerSessions.new(5, 2, now, function(id)
	return if id == "Standard" then 5 else nil
end)
local player = { UserId = 1, Name = "First" } :: any
local secondPlayer = { UserId = 2, Name = "Second" } :: any
sessions.Join(player)
sessions.Join(secondPlayer)
assert(sessions.AddPresent(player, "Standard"))
assert(sessions.BankCarried(player) == 1)
assert(sessions.AddPresent(secondPlayer, "Standard"))
sessions.StartRound()
for carried, expected in { [0] = 0, 1, 1, 2, 2, 3 } do
	for _ = 1, carried do
		assert(sessions.AddPresent(player, "Standard"))
	end
	local revision = sessions.GetCarriedRevision(player)
	local otherRevision = sessions.GetCarriedRevision(secondPlayer)
	local stolen, remaining, capacity = sessions.StealCarried(player, Catch.FRACTION)
	assert(stolen == expected and remaining == carried - expected and capacity == 5)
	assert(sessions.GetCarriedRevision(player) == revision + (if expected > 0 then 1 else 0))
	assert(sessions.GetCarriedRevision(secondPlayer) == otherRevision)
	assert(assert(sessions.Get(player)).coins == 5)
	assert(sessions.GetCarriedCount(secondPlayer) == 1)
	sessions.ClearCarried(player)
end

for _ = 1, 5 do
	assert(sessions.AddPresent(player, "Standard"))
end
local revisionBeforeNoOp = sessions.GetCarriedRevision(player)
assert(sessions.StealCarried(player, 0) == 0)
assert(sessions.GetCarriedRevision(player) == revisionBeforeNoOp)
assert(sessions.StealCarried(player, Catch.FRACTION) == 3)
local banked, value, coins = sessions.BankCarried(player)
assert(banked == 2 and value == 10 and coins == 15, "Bank consumes only the remainder after a catch")
assert(sessions.StealCarried(player, Catch.FRACTION) == 0, "A catch after banking sees an empty sack")
assert(assert(sessions.Get(player)).coins == 15)
local results = sessions.FinishRound()
assert(results[player.UserId].giftsBanked == 2 and results[player.UserId].coinsBanked == 10)

-- Run the production collision binding against deterministic player/character signals.
local function signal()
	local listeners = {}
	return {
		Connect = function(_, callback)
			local entry = { callback = callback, connected = true }
			table.insert(listeners, entry)
			return {
				Disconnect = function()
					entry.connected = false
				end,
			}
		end,
		fire = function(_, ...)
			for _, entry in listeners do
				if entry.connected then
					entry.callback(...)
				end
			end
		end,
	}
end

local function character()
	local part = {
		IsA = function(_, class)
			return class == "BasePart"
		end,
	}
	return {
		part = part,
		DescendantAdded = signal(),
		GetDescendants = function()
			return { part }
		end,
	}
end

local function fakePlayer()
	return { Character = character(), CharacterAdded = signal(), CharacterRemoving = signal() }
end

for _, disable in { true, false } do
	local a, b, c = fakePlayer(), fakePlayer(), fakePlayer()
	local groups, collisions = {}, {}
	local physics = {
		IsCollisionGroupRegistered = function(_, name)
			return groups[name]
		end,
		RegisterCollisionGroup = function(_, name)
			groups[name] = true
		end,
		CollisionGroupSetCollidable = function(_, left, right, collidable)
			collisions[left .. right] = collidable
		end,
	}
	local players = {
		PlayerAdded = signal(),
		PlayerRemoving = signal(),
		GetPlayers = function()
			return { a, b }
		end,
	}
	local binding = CollisionBinding.new(physics, players, disable)
	binding.Init({})
	binding.Start()
	players.PlayerAdded:fire(c)
	assert(collisions.GGEPlayersGGEPlayers == not disable)
	assert(collisions.GGEPlayersGGEVillain == false)
	for _, client in { a, b, c } do
		assert(client.Character.part.CollisionGroup == "GGEPlayers")
	end
	local oldA = a.Character
	a.CharacterRemoving:fire(oldA)
	a.Character = character()
	a.CharacterAdded:fire(a.Character)
	assert(a.Character.part.CollisionGroup == "GGEPlayers")
	local late, oldLate, otherLate = character().part, character().part, character().part
	a.Character.DescendantAdded:fire(late)
	oldA.DescendantAdded:fire(oldLate)
	b.Character.DescendantAdded:fire(otherLate)
	assert(late.CollisionGroup == "GGEPlayers" and otherLate.CollisionGroup == "GGEPlayers")
	assert(oldLate.CollisionGroup == nil)
	players.PlayerRemoving:fire(a)
	local afterRemoval = character().part
	a.Character.DescendantAdded:fire(afterRemoval)
	assert(afterRemoval.CollisionGroup == nil)
	assert(c.Character.part.CollisionGroup == "GGEPlayers")
end

print("Villain target, search, catch, steal and path-budget tests passed")
