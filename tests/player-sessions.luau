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
assert(store.GetCarriedRevision(alice) == 0, "Missing sessions report revision zero")
assert(not store.AddPresent(alice, "Standard"), "Pickup requires a session")
local initial = assert(store.Join(alice))
assert(store.GetCarriedRevision(alice) == 0, "A new session starts at revision zero")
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
assert(snapshot.carriedRevision == nil, "Remote snapshots omit the server-owned revision")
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

assert(not store.AddPresent(alice, "Unknown"), "Reject an unknown present type")
assert(store.GetCarriedRevision(alice) == 0)
for revision = 1, initial.capacity do
	assert(store.AddPresent(alice, "Standard"))
	assert(store.GetCarriedRevision(alice) == revision, "Each pickup advances the revision once")
end
assert(not store.AddPresent(alice, "Standard"), "Reject a pickup at capacity")
assert(store.GetCarriedRevision(alice) == 5)
assert(store.StealCarried(alice, 0) == 0)
assert(store.GetCarriedRevision(alice) == 5, "Zero-item theft does not advance the revision")

assert(store.StealCarried(alice, 0.5) > 1)
assert(store.GetCarriedRevision(alice) == 6, "Removing multiple gifts advances the revision once")
assert(#store.ClearCarried(alice) > 0)
assert(store.GetCarriedRevision(alice) == 7, "Clearing a nonempty sack advances the revision once")
assert(#store.ClearCarried(alice) == 0)
assert(store.StealCarried(alice, 1) == 0)
assert(store.BankCarried(alice) == 0)
assert(store.GetCarriedRevision(alice) == 7, "Empty operations do not advance the revision")

assert(store.AddPresent(alice, "Standard"))
assert(store.AddPresent(alice, "Standard"))
local beforeCatchCount = store.GetCarriedCount(alice)
local beforeCatchValue = store.GetCarriedValue(alice)
local beforeCatchRevision = store.GetCarriedRevision(alice)
assert(store.StealCarried(alice, 0.5) == 1)
assert(store.GetCarriedRevision(alice) == beforeCatchRevision + 1)
assert(store.AddPresent(alice, "Standard"))
assert(store.GetCarriedCount(alice) == beforeCatchCount and store.GetCarriedValue(alice) == beforeCatchValue)
assert(store.GetCarriedRevision(alice) == beforeCatchRevision + 2, "Catch and replacement are both visible")

local beforeBankRevision = store.GetCarriedRevision(alice)
assert(store.BankCarried(alice) == beforeCatchCount)
assert(store.GetCarriedRevision(alice) == beforeBankRevision + 1, "Banking multiple gifts advances once")
assert(store.GetCarriedRevision(bob) == 0, "Alice's mutations never advance Bob's revision")
assert(store.AddPresent(bob, "Standard"))
assert(store.GetCarriedRevision(alice) == beforeBankRevision + 1 and store.GetCarriedRevision(bob) == 1)

assert(store.Leave(alice), "First leave clears an active session")
assert(not store.Leave(alice), "Repeated leave does not clear a second session")
assert(store.Get(alice) == nil and store.Request(alice) == nil, "Leaving clears the session")
assert(store.Get(bob), "Leaving does not clear another player's session")
store.Join(alice)
assert(store.GetCarriedRevision(alice) == 0, "Rejoining starts with a fresh revision")
assert(store.GetCarriedRevision(bob) == 1, "Rejoining does not reset another player's revision")
assert(store.Request(alice), "Rejoining starts with a fresh budget")
assert(assert(store.Get(alice)).capacity == 5)

print("Player session tests passed")
