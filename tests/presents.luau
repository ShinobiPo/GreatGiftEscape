local PlayerSessions = require("../src/server/Services/PlayerSessions")
local PresentTypes = require("../src/shared/Presents/PresentTypes")
local RespawnTickets = require("../src/server/Services/RespawnTickets")
local GameConfig = require("../src/shared/Config/GameConfig")

local catalogue = GameConfig.Presents.TYPES
assert(catalogue.Standard.coinValue == 5 and catalogue.Standard.spawnWeight == 1)
local Village = require("../src/shared/Config/Village")
local expectedValues = { Neighborhood = 5.3, Factory = 7.9, Vault = 14.4, Depot = 13.4 }
for name, district in Village.DISTRICTS do
	local weighted, total = 0, 0
	for typeId, weight in district.gifts do
		weighted += assert(catalogue[typeId]).coinValue * weight
		total += weight
	end
	assert(math.abs(weighted / total - expectedValues[name]) < 0.001)
	assert(district.guards == #district.spawns)
end

local mixed: PresentTypes.Catalogue = {
	Standard = catalogue.Standard,
	Test = { coinValue = 20, spawnWeight = 3, color = {}, size = {} },
	Disabled = { coinValue = 100, spawnWeight = 0, color = {}, size = {} },
}
local rolls = { Standard = 0, Test = 0 }
for index = 0, 3 do
	local picked = PresentTypes.Pick(mixed, (index + 0.5) / 4)
	assert(rolls[picked] ~= nil)
	rolls[picked] += 1
end
assert(rolls.Standard == 1 and rolls.Test == 3, "Selection respects weights")

local store = PlayerSessions.new(
	GameConfig.Carry.BASE_CAPACITY,
	GameConfig.PlayerState.REQUESTS_PER_SECOND,
	function()
		return 0
	end,
	function(typeId)
		local definition = mixed[typeId]
		return if definition then definition.coinValue else nil
	end
)
local alice, bob = {} :: any, {} :: any
assert(not store.AddPresent(alice, "Standard"))
assert(#store.ClearCarried(alice) == 0)
assert(store.Join(alice) and store.Join(bob))
assert(not store.AddPresent(alice, "Unknown"))
for _, typeId in { "Standard", "Test", "Standard", "Test", "Standard" } do
	assert(store.AddPresent(alice, typeId))
end
assert(not store.AddPresent(alice, "Test"))
assert(store.GetCarriedCount(alice) == 5 and store.GetCarriedValue(alice) == 55)
local snapshot = assert(store.Request(alice))
assert(snapshot.carried == 5 and snapshot.capacity == 5 and snapshot.coins == 0)
assert(store.GetCarriedCount(bob) == 0 and store.GetCarriedValue(bob) == 0)

-- A later catalogue change does not alter the values of gifts already carried.
mixed.Test.coinValue = 99
assert(store.GetCarriedValue(alice) == 55)
local removed = store.ClearCarried(alice)
assert(#removed == 5 and removed[2].typeId == "Test" and removed[2].coinValue == 20)
assert(store.GetCarriedCount(alice) == 0 and store.GetCarriedValue(alice) == 0)
assert(store.AddPresent(alice, "Standard"))
removed[1].coinValue = 500
assert(store.GetCarriedValue(alice) == 5)
assert(store.Leave(alice))
assert(store.GetCarriedCount(alice) == 0 and store.GetCarriedValue(alice) == 0)

print("Present inventory and rarity-readiness tests passed")

local config = GameConfig.Presents
assert(config.MAX_ACTIVE == 24)
assert(config.RESPAWN_SECONDS == 25 and config.RESPAWN_JITTER_SECONDS == 5)

local markers = {}
local occupied: { [number]: boolean } = {}
for marker = 1, 40 do
	markers[marker] = marker
end

local function available(marker: number): boolean
	return not occupied[marker]
end

local function first(_count: number): number
	return 1
end

local function last(count: number): number
	return count
end

assert(RespawnTickets.ChooseMarker(markers, available, 0, config.MAX_ACTIVE, first, nil) == 1)
local count = 0
while true do
	local marker = RespawnTickets.ChooseMarker(markers, available, count, config.MAX_ACTIVE, last, nil)
	if not marker then
		break
	end
	assert(not occupied[marker] and marker == 40 - count)
	occupied[marker] = true
	count += 1
end
assert(count == 24 and not occupied[16] and occupied[17])

occupied[40] = nil
count -= 1
assert(RespawnTickets.ChooseMarker(markers, available, count, config.MAX_ACTIVE, last, 40) == 16)
local smallMap = { 39, 40 }
assert(RespawnTickets.ChooseMarker(smallMap, available, 1, config.MAX_ACTIVE, last, 40) == 40)
assert(RespawnTickets.ChooseMarker({ 39 }, available, 1, config.MAX_ACTIVE, last, 40) == nil)

local now, roll = 100, 0
local pending = RespawnTickets.new(function()
	return now
end, function()
	return roll
end)
local earliest = pending.Schedule(config.RESPAWN_SECONDS, config.RESPAWN_JITTER_SECONDS)
assert(earliest.deadline == 120)
now, roll = 101, 0.5
local middle = pending.Schedule(config.RESPAWN_SECONDS, config.RESPAWN_JITTER_SECONDS)
assert(middle.deadline == 126)
now, roll = 102, 1
local latest = pending.Schedule(config.RESPAWN_SECONDS, config.RESPAWN_JITTER_SECONDS)
assert(latest.deadline == 132)
assert(pending.Take(earliest) and pending.Take(middle) and pending.Take(latest))
assert(not pending.Take(earliest))

print("Present scarcity and respawn scheduling tests passed")
