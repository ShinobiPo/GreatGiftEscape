--!strict

local State = require("../src/shared/Progression/ProgressionState")
local Store = require("../src/shared/Progression/ProgressionStore")

local first = State.New()
local other = State.New()
assert(first.version == 1 and first.coins == 0 and first.ornaments == 0)
assert(first.tree.stage == 0 and first.tree.ornamentsPlaced == 0)
assert(first ~= other and first.tree ~= other.tree)
assert(State.Validate(first))
assert(State.Migrate(first) == first)

local function assertRejected(record: unknown)
	assert(not State.Validate(record))
	assert(State.Migrate(record) == nil)
end

assertRejected(nil)
assertRejected(false)
assertRejected({})
assertRejected({ version = 1, coins = 0, ornaments = 0, tree = "tree" })
assertRejected({ version = 2, coins = 0, ornaments = 0, tree = first.tree })
assertRejected({ version = "1", coins = 0, ornaments = 0, tree = first.tree })
assertRejected({ version = 1, coins = 0, ornaments = 0, tree = first.tree, extra = {} })
for _, value in { "0", false, -1, 0.5, math.huge, 0 / 0 } do
	assertRejected({ version = 1, coins = value, ornaments = 0, tree = first.tree })
	assertRejected({ version = 1, coins = 0, ornaments = value, tree = first.tree })
	assertRejected({ version = 1, coins = 0, ornaments = 0, tree = { stage = value, ornamentsPlaced = 0 } })
	assertRejected({ version = 1, coins = 0, ornaments = 0, tree = { stage = 0, ornamentsPlaced = value } })
end

local store = Store.NewInMemory()
local newSession = Store.NewInMemory()
assert(store.Load(10).coins == 0)
first.coins = 8
first.ornaments = 3
first.tree.stage = 2
first.tree.ornamentsPlaced = 1
other.coins = 4
store.Save(10, first)
store.Save(20, other)
first.coins = 99
first.tree.stage = 99

local loaded = store.Load(10)
assert(loaded.coins == 8 and loaded.ornaments == 3)
assert(loaded.tree.stage == 2 and loaded.tree.ornamentsPlaced == 1)
assert(store.Load(20).coins == 4 and store.Load(20).tree.stage == 0)
assert(newSession.Load(10).coins == 0)
loaded.tree.stage = 77
assert(store.Load(10).tree.stage == 2)

loaded.version = 999
assert(not pcall(store.Save, 10, loaded))
assert(store.Load(10).version == 1 and store.Load(10).tree.stage == 2)

print("Progression tests passed")
