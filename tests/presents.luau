local PlayerSessions = require("../src/server/Services/PlayerSessions")
local PresentTypes = require("../src/shared/Presents/PresentTypes")
local GameConfig = require("../src/shared/Config/GameConfig")

local catalogue = GameConfig.Presents.TYPES
assert(catalogue.Standard.coinValue == 5 and catalogue.Standard.spawnWeight == 1)
for typeId in catalogue do
	assert(typeId == "Standard", "M1 ships only Standard presents")
end
assert(PresentTypes.Pick(catalogue, 0) == "Standard")
assert(PresentTypes.Pick(catalogue, 0.999999) == "Standard")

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
