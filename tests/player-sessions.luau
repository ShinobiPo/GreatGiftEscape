local PlayerSessions = require("../src/server/Services/PlayerSessions")
local GameConfig = require("../src/shared/Config/GameConfig")

local alice = {} :: any
local bob = {} :: any
local time = 0
local store = PlayerSessions.new(
	GameConfig.Carry.BASE_CAPACITY,
	GameConfig.PlayerState.REQUESTS_PER_SECOND,
	function()
		return time
	end,
	function(typeId)
		local definition = GameConfig.Presents.TYPES[typeId]
		return if definition then definition.coinValue else nil
	end
)

assert(store.Get(alice) == nil and store.Request(alice) == nil, "Unknown players have no session")
local initial = assert(store.Join(alice))
assert(initial.coins == 0 and initial.carried == 0 and initial.capacity == 5)
initial.carried = 5
local state = assert(store.Get(alice))
assert(state.coins == 0 and state.carried == 0 and state.capacity == 5 and state.upgradeLevel == 0)
state.coins = 100
assert(assert(store.Get(alice)).coins == 0, "Server snapshots cannot mutate storage")

store.Join(bob)
assert(store.Request(alice, bob) == nil, "Reject another player as a target")
assert(store.Request(alice, nil) == nil, "Reject explicit nil arguments")
assert(store.Request(alice) == nil, "Malformed requests consume budget")
local snapshot = assert(store.Request(bob), "Each player has a separate budget")
assert(
	snapshot.coins == 0 and snapshot.carried == 0 and snapshot.capacity == 5 and snapshot.upgradeLevel == nil
)
snapshot.carried = 5
assert(assert(store.Request(bob)).carried == 0, "Remote snapshots cannot mutate storage")

time = 1
assert(store.Request(alice), "A request exactly one second old expires")
time = 1.75
assert(store.Request(alice))
assert(store.Join(alice) == nil, "Duplicate join cannot trigger another initial sync")
for _ = 1, 20 do
	assert(store.Request(alice) == nil, "Duplicate join cannot reset budget")
end
time = 2
assert(store.Request(alice), "Oldest slot is reusable at the rolling boundary")
assert(store.Request(alice) == nil, "Newer slots remain in the rolling window")
time = 2.5
assert(store.Request(alice) == nil, "A fixed-window reset would allow a burst here")
time = 2.75
assert(store.Request(alice))

assert(store.Leave(alice), "First leave clears an active session")
assert(not store.Leave(alice), "Repeated leave does not clear a second session")
assert(store.Get(alice) == nil and store.Request(alice) == nil, "Leaving clears the session")
assert(store.Get(bob), "Leaving does not clear another player's session")
store.Join(alice)
assert(store.Request(alice), "Rejoining starts with a fresh budget")
assert(assert(store.Get(alice)).capacity == 5)

print("Player session tests passed")
