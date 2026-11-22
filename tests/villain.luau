local CollisionBinding = require("../src/server/Services/CharacterCollisionBinding")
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

-- Exercise the same selection policy used by each server tick after an alternate probe.
time = 0
local targeting = Policy.NewInterest(now, config.LOSE_INTEREST_SECONDS, config.LOSE_INTEREST_IGNORE_SECONDS)
local p1 = candidate(101, -25, 1, true, 0)
local p3 = candidate(103, -20, 1, true, 0)
local p2 = candidate(102, 3, 1, true, 0)
p1.position.y, p3.position.y = 13, 13
local carriers = { p3, p2, p1 }
local npc = { x = 0, y = 3, z = -30 }
local function selectTarget(onlyId, excluded)
	return targeting.Select(npc, carriers, config.BOUNDS, time, config.CHASE_RADIUS, onlyId, excluded)
end

assert(selectTarget() == p1)
targeting.Track(p1.userId)
targeting.Pause()
local excludeP1 = { [p1.userId] = true }
assert(selectTarget(nil, excludeP1) == p3)
targeting.Ignore(p3.userId) -- No route to the closer alternate.
assert(selectTarget(nil, excludeP1) == p2)
targeting.Ignore(p1.userId)
targeting.Commit(p2.userId) -- Route to P2 confirmed.

local caught = false
for tick = 1, 65 do
	time = tick / 10
	-- Keep both perches nearer than P2 as the NPC pursues. The ground carrier runs at 8 studs/s.
	p1.position.z, p3.position.z = npc.z + 2, npc.z + 4
	p2.position.z = 3 + time * 8
	npc.z = -30 + time * 14
	assert(
		selectTarget() == p2,
		"A confirmed alternate must survive every tick, even after exclusions expire"
	)
	assert(targeting.Expire() == nil)
	if Policy.CanCatch(true, npc, p2, config.BOUNDS, time, config.CATCH_RANGE) then
		caught = true
		break
	end
end
assert(caught and time > config.LOSE_INTEREST_IGNORE_SECONDS)
p2.carried = 0
targeting.Track(nil)
p1.position.y = 3 -- Returned to accessible ground after the temporary exclusion expired.
assert(selectTarget() == p1)
assert(Policy.CanCatch(true, npc, p1, config.BOUNDS, time, config.CATCH_RANGE))
assert(not Policy.CanCatch(true, npc, p3, config.BOUNDS, time, config.CATCH_RANGE))

-- Commitment only applies while the carrier is independently eligible.
p2.carried = 1
targeting.Commit(p2.userId)
p2.position.z = config.BOUNDS.maxZ + 1
assert(selectTarget() == p1, "A committed carrier entering the lobby can be replaced")
p2.position.z = npc.z + 8
p2.alive = false
assert(selectTarget() == p1)
p2.alive = true
p2.carried = 0
assert(selectTarget() == p1)
p2.carried = 1
assert(selectTarget() == p2)
targeting.Pause() -- The committed route became unreachable and the search took over.
assert(selectTarget(p2.userId) == p2)
assert(selectTarget(nil, { [p2.userId] = true }) == p1)
targeting.Ignore(p2.userId)
targeting.Ignore(p1.userId)
targeting.Ignore(p3.userId)
assert(selectTarget() == nil, "Known unreachable carriers cannot immediately restart the same cycle")
time += config.LOSE_INTEREST_IGNORE_SECONDS
p3.position.y = 3
assert(selectTarget(p3.userId) == p3, "A previous failed probe cannot permanently exclude a carrier")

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
