--!strict

local Shields = require("../src/shared/Config/Shields")
local ShieldState = require("../src/server/Services/ShieldState")
local PlayerSessions = require("../src/server/Services/PlayerSessions")
local GameConfig = require("../src/shared/Config/GameConfig")

-- Approved v1 tiers: capacity, price and a modest slow-down that never exceeds base speed.
local expected = { Light = { 50, 40 }, Medium = { 100, 90 }, Heavy = { 150, 160 } }
local previous = 1
for _, tier in Shields.TIERS do
	local want = assert(expected[tier.id], "unexpected tier " .. tier.id)
	assert(tier.capacity == want[1] and tier.price == want[2], tier.id)
	assert(
		tier.speedMultiplier > 0.85 and tier.speedMultiplier < previous,
		"heavier tiers are slightly slower"
	)
	previous = tier.speedMultiplier
end
assert(
	not Shields.PURCHASE_PHASES.Results
		and Shields.PURCHASE_PHASES.Intermission
		and Shields.PURCHASE_PHASES.Round
)

local state = ShieldState.new(Shields.TIERS)
local alice = {} :: any
local light, medium, heavy =
	assert(state.Tier("Light")), assert(state.Tier("Medium")), assert(state.Tier("Heavy"))
assert(state.Tier("Mythic") == nil and state.Tier(5) == nil)

-- Eligibility: unknown tiers refused; an equal or weaker tier than what is left is refused.
assert(not state.CanBuy(alice, "Mythic"))
assert(state.CanBuy(alice, "Light"))
state.Equip(alice, medium)
local ok, reason = state.CanBuy(alice, "Light")
assert(not ok and reason == "owned")
assert(not state.CanBuy(alice, "Medium"), "a full Medium cannot be re-bought")
assert(state.CanBuy(alice, "Heavy"))
assert(state.SpeedMultiplier(alice) == medium.speedMultiplier)

-- Shield absorbs before health, then breaks exactly once.
local absorbed, remaining, broken = state.Absorb(alice, 55)
assert(absorbed == 55 and remaining == 0 and not broken)
assert(assert(state.Get(alice)).capacity == 45)
assert(state.CanBuy(alice, "Light"), "a worn shield can be replaced by a stronger remainder")
absorbed, remaining, broken = state.Absorb(alice, 60)
assert(absorbed == 45 and remaining == 15 and broken)
assert(state.Get(alice) == nil and state.SpeedMultiplier(alice) == 1)
absorbed, remaining, broken = state.Absorb(alice, 20)
assert(absorbed == 0 and remaining == 20 and not broken)

-- Snapshots cannot mutate the record; Clear removes it.
state.Equip(alice, heavy)
local copy = assert(state.Get(alice))
copy.capacity = 999
assert(assert(state.Get(alice)).capacity == 150)
assert(state.Clear(alice) and not state.Clear(alice))
assert(light.capacity == 50, "tier definitions are never mutated")

-- Coins: spending is all-or-nothing and integer-only.
local time = 0
local sessions = PlayerSessions.new(GameConfig.Carry.BASE_CAPACITY, 10, function()
	return time
end, function(typeId)
	local definition = GameConfig.Presents.TYPES[typeId]
	return if definition then definition.coinValue else nil
end)
local bob = {} :: any
assert(not sessions.SpendCoins(bob, 10), "no session, no purchase")
sessions.Join(bob)
for _ = 1, 9 do
	assert(sessions.AddPresent(bob, "Standard") or true)
end
local _, value, coins = sessions.BankCarried(bob)
assert(value > 0 and coins == value)
local spent, balance = sessions.SpendCoins(bob, coins + 1)
assert(not spent and balance == coins, "cannot overspend")
assert(
	not sessions.SpendCoins(bob, 0) and not sessions.SpendCoins(bob, -5) and not sessions.SpendCoins(bob, 1.5)
)
spent, balance = sessions.SpendCoins(bob, coins)
assert(spent and balance == 0)
assert(assert(sessions.Get(bob)).coins == 0)

print("shield tests passed")
