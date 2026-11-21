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

print("Banking tests passed")
