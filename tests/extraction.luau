local PlayerSessions = require("../src/server/Services/PlayerSessions")
local GameConfig = require("../src/shared/Config/GameConfig")

local values = { Standard = GameConfig.Presents.TYPES.Standard.coinValue, Test = 20 }
local sessions = PlayerSessions.new(
	GameConfig.Carry.BASE_CAPACITY,
	GameConfig.PlayerState.REQUESTS_PER_SECOND,
	function()
		return 0
	end,
	function(typeId)
		return values[typeId]
	end
)
local alice, bob, unknown = {} :: any, {} :: any, {} :: any
assert(sessions.Join(alice) and sessions.Join(bob))

local count, value, balance, capacity = sessions.BankCarried(unknown)
assert(count == 0 and value == 0 and balance == 0 and capacity == 0)
count, value, balance, capacity = sessions.BankCarried(alice)
assert(count == 0 and value == 0 and balance == 0 and capacity == 5)
assert(sessions.AddPresent(bob, "Test"))

for _, typeId in { "Standard", "Test", "Standard" } do
	assert(sessions.AddPresent(alice, typeId))
end
values.Test = 99
count, value, balance, capacity = sessions.BankCarried(alice)
assert(count == 3 and value == 30 and balance == 30 and capacity == 5)
local snapshot = assert(sessions.Request(alice))
assert(snapshot.coins == 30 and snapshot.carried == 0 and snapshot.capacity == 5)

count, value, balance, capacity = sessions.BankCarried(alice)
assert(count == 0 and value == 0 and balance == 30 and capacity == 5, "Repeated bank must not credit twice")
assert(sessions.GetCarriedCount(bob) == 1 and sessions.GetCarriedValue(bob) == 20)
assert(assert(sessions.Get(bob)).coins == 0)

assert(sessions.AddPresent(alice, "Test"))
count, value, balance = sessions.BankCarried(alice)
assert(
	count == 1 and value == 99 and balance == 129,
	"Later pickups use the updated catalogue and coins accumulate"
)
count, value, balance = sessions.BankCarried(bob)
assert(count == 1 and value == 20 and balance == 20)
assert(assert(sessions.Get(alice)).coins == 129)

local ExtractionService = require("../src/server/Services/ExtractionService")
local Zones = require("../src/shared/World/Zones")
local channels = ExtractionService.NewChannels({ base = 3, perGift = 0.5 })
local west, east = table.unpack(Zones.ListExtractionPoints())
assert(west and east)
local aliceCharacter, bobCharacter = {} :: any, {} :: any

assert(sessions.AddPresent(alice, "Standard"))
assert(sessions.AddPresent(bob, "Standard"))
assert(sessions.AddPresent(bob, "Standard"))
local admitted, started = 0, 0
for _ = 1, 10 do
	if channels.Admit(alice, 0) then
		admitted += 1
		if
			channels.Begin(
				alice,
				aliceCharacter,
				west.id,
				sessions.GetCarriedCount(alice),
				sessions.GetCarriedRevision(alice),
				0
			)
		then
			started += 1
		end
	end
end
assert(admitted == 4 and started == 1)
assert(not channels.Admit(alice, 0.99))
assert(channels.Admit(alice, 1))
assert(
	channels.Admit(bob, 0)
		and channels.Begin(bob, bobCharacter, west.id, 2, sessions.GetCarriedRevision(bob), 0)
)

local function advanceAndBank(player, character, timestamp)
	local status, progress =
		channels.Advance(player, character, west.id, sessions.GetCarriedRevision(player), true, timestamp)
	if status == "completed" then
		assert(sessions.BankCarried(player) > 0)
	end
	return status, progress
end

local status, progress = advanceAndBank(alice, aliceCharacter, 1.75)
assert(status == "channeling" and progress == 0.5)
assert(advanceAndBank(alice, aliceCharacter, 3.5) == "completed")
assert(advanceAndBank(bob, bobCharacter, 3.5) == "channeling")
assert(advanceAndBank(bob, bobCharacter, 4) == "completed")
assert(advanceAndBank(alice, aliceCharacter, 4) == nil)
assert(advanceAndBank(bob, bobCharacter, 4) == nil)
assert(assert(sessions.Get(alice)).coins == 134 and assert(sessions.Get(bob)).coins == 30)

-- Same-duration channels can complete on the same tick with separate payouts.
for _, player in { alice, bob } do
	local character = if player == alice then aliceCharacter else bobCharacter
	assert(sessions.AddPresent(player, "Standard"))
	assert(channels.Begin(player, character, east.id, 1, sessions.GetCarriedRevision(player), 5))
end
for _, player in { alice, bob } do
	local character = if player == alice then aliceCharacter else bobCharacter
	assert(
		channels.Advance(player, character, east.id, sessions.GetCarriedRevision(player), true, 8.5)
			== "completed"
	)
	assert(sessions.BankCarried(player) == 1)
	assert(
		channels.Advance(player, character, east.id, sessions.GetCarriedRevision(player), true, 8.5) == nil
	)
end
assert(assert(sessions.Get(alice)).coins == 139 and assert(sessions.Get(bob)).coins == 35)

local function expectCancel(character, point, revision, eligible)
	assert(channels.Begin(alice, aliceCharacter, west.id, 2, 2, 10))
	assert(channels.Advance(alice, character, point, revision, eligible, 14) == "cancelled")
	assert(channels.Advance(alice, aliceCharacter, west.id, 2, true, 20) == nil)
end

expectCancel(aliceCharacter, west.id, 2, false) -- outside radius or movement rejected
expectCancel(aliceCharacter, west.id, 3, true) -- any inventory mutation
expectCancel(nil, west.id, 2, false) -- death
expectCancel(bobCharacter, west.id, 2, true) -- character replacement
expectCancel(aliceCharacter, east.id, 2, true) -- rotation
expectCancel(aliceCharacter, nil, 2, false) -- round end
assert(channels.Begin(alice, aliceCharacter, west.id, 1, 2, 21))
channels.Forget(alice)
assert(channels.Get(alice) == nil)

-- A catch and identical pickup between updates leave count and value unchanged.
assert(sessions.AddPresent(alice, "Standard") and sessions.AddPresent(alice, "Standard"))
local beforeCount = sessions.GetCarriedCount(alice)
local beforeValue = sessions.GetCarriedValue(alice)
local beforeRevision = sessions.GetCarriedRevision(alice)
local beforeCoins = assert(sessions.Get(alice)).coins
assert(channels.Begin(alice, aliceCharacter, west.id, beforeCount, beforeRevision, 30))
assert(advanceAndBank(alice, aliceCharacter, 33) == "channeling")
assert(sessions.StealCarried(alice, 0.5) == 1)
assert(sessions.AddPresent(alice, "Standard"))
assert(sessions.GetCarriedCount(alice) == beforeCount)
assert(sessions.GetCarriedValue(alice) == beforeValue)
assert(sessions.GetCarriedRevision(alice) == beforeRevision + 2)
assert(advanceAndBank(alice, aliceCharacter, 34) == "cancelled")
assert(advanceAndBank(alice, aliceCharacter, 35) == nil)
assert(assert(sessions.Get(alice)).coins == beforeCoins)
assert(sessions.GetCarriedCount(alice) == beforeCount)

local edge = { x = west.position.x + west.radius, y = west.position.y + 7.2, z = west.position.z }
assert(Zones.IsInExtractionRadius(west.id, edge), "A normal jump at the edge stays in range")
edge.y = west.position.y + 8.01
assert(not Zones.IsInExtractionRadius(west.id, edge), "A player above the height band cannot extract")
edge.y = west.position.y
edge.x += 0.01
assert(not Zones.IsInExtractionRadius(west.id, edge))
assert(not Zones.IsInExtractionRadius(west.id, east.position))
assert(not Zones.IsInExtractionRadius(west.id, { x = 0, y = 3, z = -57 })) -- sleigh
assert(not Zones.IsInExtractionRadius(east.id, { x = 0, y = 3, z = 108 })) -- Outpost

assert(ExtractionService.GetWalkSpeed(0) == 16)
assert(ExtractionService.GetWalkSpeed(2) == 14.8)
assert(ExtractionService.GetWalkSpeed(5) == 13 and ExtractionService.GetWalkSpeed(20) == 13)

local MovementBudget = require("../src/server/Services/MovementBudget")
local movement = GameConfig.Movement
local budget = MovementBudget.new(movement.MAX_HORIZONTAL_SPEED, movement.BURST_STUDS)
local lobby = { x = 0, y = 3, z = 108 }
budget.Reset(alice, lobby, 0)
assert(
	not budget.Observe(alice, west.position, 1),
	"Lobby-to-beacon jump exceeds the existing movement budget"
)
for carried = 0, GameConfig.Carry.BASE_CAPACITY do
	budget.Reset(alice, lobby, 0)
	local speed = ExtractionService.GetWalkSpeed(carried)
	for step = 1, 20 do
		local elapsed = step * movement.SAMPLE_SECONDS
		assert(budget.Observe(alice, { x = 0, y = 3, z = lobby.z - speed * elapsed }, elapsed))
	end
end

print("Extraction tests passed")
