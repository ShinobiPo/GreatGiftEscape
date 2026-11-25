--!strict

local Combat = require("../src/shared/Config/Combat")
local Settings = require("../src/shared/Config/Expedition")
local ItemCatalog = require("../src/shared/Expedition/ItemCatalog")
local Inventory = require("../src/shared/Expedition/Inventory")

local items = ItemCatalog.Build(Combat.Weapons, Combat.RarityOrder)
local S = Settings :: any

local function total(record: Inventory.Record): number
	local sum = 0
	for key in items do
		sum += Inventory.Total(record, key)
	end
	return sum
end

-- New players (and data version 1 profiles, which had no inventory) get the starter record.
local fresh = assert(Inventory.Migrate(nil, S, items))
assert(Inventory.Validate(fresh, S, items), "starter record valid")
assert(#fresh.loadout <= Settings.LOADOUT_SLOTS, "loadout within slots")
assert(#Inventory.Equipment(fresh, S, items) == 2, "starter carries two blasters, not all three")
for key in Settings.STARTER_STASH do
	assert(items[key], "starter item is a real weapon: " .. key)
end
assert(Inventory.Migrate({ version = 99 }, S, items) == nil, "unknown data is rejected, never overwritten")
assert(Inventory.Migrate({ version = 1, stash = { Fake = 1 } }, S, items) == nil, "unknown item rejected")

-- Loadout selection validates slots, duplicates, ownership and item keys.
local r = Inventory.New(S)
assert(not Inventory.SetLoadout(r, { "NorthStar", "NorthStar" }, S, items), "duplicate rejected")
assert(not Inventory.SetLoadout(r, { "A", "B", "C" }, S, items), "too many slots rejected")
assert(not Inventory.SetLoadout(r, { "Nope" }, S, items), "unknown item rejected")
assert(not Inventory.SetLoadout(r, "NorthStar", S, items), "non-table rejected")
assert(Inventory.SetLoadout(r, { "GingerbreadBreaker" }, S, items), "owned item accepted")
assert(r.loadout[1] == "GingerbreadBreaker" and #r.loadout == 1)
assert(Inventory.SetLoadout(r, {}, S, items), "empty loadout allowed (recovery kit covers it)")

-- Deploy escrows items; conservation holds; double deploy is refused.
r = Inventory.New(S)
local before = total(r)
local id = assert(Inventory.Deploy(r, S, items))
assert(
	r.expedition.active and r.expedition.deployed.StockingSMG == 1 and r.expedition.deployed.NorthStar == 1
)
assert(r.stash.StockingSMG == nil and r.stash.NorthStar == nil and r.stash.GingerbreadBreaker == 1)
assert(total(r) == before, "deploy conserves items")
assert(Inventory.Deploy(r, S, items) == nil, "already deployed")
assert(not Inventory.SetLoadout(r, { "GingerbreadBreaker" }, S, items), "no loadout change while deployed")
assert(#Inventory.Equipment(r, S, items) == 2, "deployed equipment issued")

-- Finds are unsecured; extraction secures deployed + found exactly once.
assert(Inventory.Find(r, id, "GingerbreadBreaker", items))
assert(not Inventory.Find(r, id + 1, "GingerbreadBreaker", items), "stale expedition id rejected")
assert(not Inventory.Find(r, id, "Fake", items), "unknown find rejected")
local secured = assert(Inventory.Extract(r, id, S))
assert(secured.StockingSMG == 1 and secured.NorthStar == 1 and secured.GingerbreadBreaker == 1)
assert(r.stash.GingerbreadBreaker == 2 and not r.expedition.active)
assert(Inventory.Extract(r, id, S) == nil, "double extraction pays nothing")
assert(Inventory.Lose(r, id) == nil, "a late Died after extraction loses nothing")
assert(total(r) == before + 1, "only the find was added")

-- Elimination forfeits deployed and found; the stash is untouched.
id = assert(Inventory.Deploy(r, S, items))
assert(Inventory.Find(r, id, "NorthStar", items))
local stashBefore = table.clone(r.stash)
local lost = assert(Inventory.Lose(r, id))
assert(lost.StockingSMG == 1 and lost.NorthStar == 2)
assert(Inventory.Lose(r, id) == nil, "second Died loses nothing more")
assert(Inventory.Extract(r, id, S) == nil, "cannot extract after elimination")
for key, count in stashBefore do
	assert(r.stash[key] == count, "stash unchanged by elimination")
end

-- Round-end recall returns deployed equipment and drops unsecured finds.
r = Inventory.New(S)
id = assert(Inventory.Deploy(r, S, items))
assert(Inventory.Find(r, id, "GingerbreadBreaker", items))
local returned, dropped = Inventory.Recall(r, id, S)
assert(returned and returned.NorthStar == 1 and dropped and dropped.GingerbreadBreaker == 1)
assert(r.stash.NorthStar == 1 and r.stash.GingerbreadBreaker == 1 and not r.expedition.active)
assert(Inventory.Recall(r, id, S) == nil, "recall is single-shot")

-- Owned stash blasters fill an emptied loadout before any recovery kit.
r = Inventory.New(S)
r.stash = { GingerbreadBreaker = 1 }
r.loadout = { "StockingSMG", "NorthStar" }
assert(Inventory.Equipment(r, S, items)[1] == "GingerbreadBreaker", "owned blaster used")
id = assert(Inventory.Deploy(r, S, items))
assert(r.expedition.deployed.GingerbreadBreaker == 1 and r.recoveryKits == 0, "no recovery kit needed")

-- Recovery kit: a player who lost everything can always deploy a common blaster.
r = Inventory.New(S)
r.stash = {}
r.loadout = {}
assert(Inventory.Equipment(r, S, items)[1] == Settings.RECOVERY_ITEM)
id = assert(Inventory.Deploy(r, S, items))
assert(r.expedition.deployed[Settings.RECOVERY_ITEM] == 1 and r.recoveryKits == 1)
assert(Inventory.Extract(r, id, S))
assert(r.stash[Settings.RECOVERY_ITEM] == 1, "an extracted recovery kit becomes owned")

-- Stack cap and snapshot isolation.
r = Inventory.New(S)
r.stash.NorthStar = Settings.MAX_STACK
id = assert(Inventory.Deploy(r, S, items))
assert(Inventory.Find(r, id, "NorthStar", items))
assert(Inventory.Extract(r, id, S))
assert(r.stash.NorthStar == Settings.MAX_STACK, "stash capped")
local snap = Inventory.Snapshot(r)
snap.stash.NorthStar = 0
assert(r.stash.NorthStar == Settings.MAX_STACK, "snapshot is a copy")
assert(Inventory.Validate(r, S, items))

-- Present finds reference real items and probabilities.
for typeId, find in Settings.PRESENT_FINDS do
	assert(items[find.item] and find.chance > 0 and find.chance <= 1, typeId)
end

-- Legacy keys keep the default rarity and other rarities use distinct stack keys.
local weapon, rarity = ItemCatalog.Parse(Combat.Weapons, Combat.RarityOrder, "NorthStar")
assert(weapon == "NorthStar" and rarity == Combat.Weapons.NorthStar.rarity)
assert(ItemCatalog.Parse(Combat.Weapons, Combat.RarityOrder, "NorthStar@" .. assert(rarity)) == nil)
for _, tier in Combat.RarityOrder do
	local stack = assert(ItemCatalog.Key(Combat.Weapons, Combat.RarityOrder, "NorthStar", tier))
	assert(items[stack].weapon == "NorthStar" and items[stack].rarity == tier)
end

-- Weighted draws ignore unknown tiers and honor the configured adjacent intervals.
local weights = { Common = 1, Rare = 3, Unknown = 999 }
assert(ItemCatalog.Roll(weights, Combat.RarityOrder, 0) == "Common")
assert(ItemCatalog.Roll(weights, Combat.RarityOrder, 0.25) == "Rare")
assert(ItemCatalog.Roll({ Unknown = 1 }, Combat.RarityOrder, 0) == nil)

-- Each weapon gets one hotbar slot, while its rarity stacks remain separate in escrow.
local rarityRecord = Inventory.New(S)
rarityRecord.stash["NorthStar@Epic"] = 1
assert(not Inventory.SetLoadout(rarityRecord, { "NorthStar", "NorthStar@Epic" }, S, items))
assert(Inventory.SetLoadout(rarityRecord, { "NorthStar@Epic" }, S, items))
local rarityExpedition = assert(Inventory.Deploy(rarityRecord, S, items))
assert(Inventory.Find(rarityRecord, rarityExpedition, "NorthStar@Legendary", items))
assert(Inventory.Find(rarityRecord, rarityExpedition, "GingerbreadBreaker@Rare", items))
local equipment = Inventory.Equipment(rarityRecord, S, items)
assert(#equipment == 2 and equipment[1] == "NorthStar@Epic" and equipment[2] == "GingerbreadBreaker@Rare")
assert(Inventory.Extract(rarityRecord, rarityExpedition, S))
assert(rarityRecord.stash["NorthStar@Legendary"] == 1 and rarityRecord.stash["NorthStar@Epic"] == 1)
assert(Inventory.SetLoadout(rarityRecord, { "NorthStar@Legendary" }, S, items))
assert(Inventory.Equipment(rarityRecord, S, items)[1] == "NorthStar@Legendary")

-- Automatic fallback skips a second rarity of the same weapon instead of escrowing it.
rarityRecord.loadout = {}
rarityRecord.stash = { NorthStar = 1, ["NorthStar@Legendary"] = 1, StockingSMG = 1 }
local _, fallback = Inventory.Deploy(rarityRecord, S, items)
assert(fallback and fallback.NorthStar == 1 and fallback.StockingSMG == 1)
assert(rarityRecord.stash["NorthStar@Legendary"] == 1)

print("inventory tests passed")
