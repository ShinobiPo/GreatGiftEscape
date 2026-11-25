--!strict
-- Expedition and equipment ownership (vertical slice 1). Server-authoritative; clients read for display.
-- Item keys are stack keys (Shared/Expedition/ItemCatalog): a plain weapon key is that blaster at its
-- default rarity, "<weapon>@<Rarity>" any other rarity. See docs/Data_Schema.md (inventory v2).
local Expedition = {
	INVENTORY_VERSION = 2, -- v2: per-item rarity stack keys (v1 plain keys keep their meaning)
	LOADOUT_SLOTS = 2, -- blasters a player carries out; no longer all three
	MAX_STACK = 99, -- per item key in the stash
	-- DEV starter stash so the current loop stays playable while world pickups and crafting arrive.
	STARTER_STASH = { StockingSMG = 1, NorthStar = 1, GingerbreadBreaker = 1 },
	STARTER_LOADOUT = { "StockingSMG", "NorthStar" },
	-- Recovery kit: a free common blaster when a player owns none, so nobody is locked out of deploying.
	RECOVERY_ITEM = "StockingSMG",
	-- Elimination forfeits everything deployed; leaving the server while deployed counts as elimination.
	FORFEIT_ON_LEAVE = true,
	-- Round end returns living players' deployed equipment to the stash; unsecured finds are lost.
	RECALL_ON_ROUND_END = true,
	-- Equipment found in the field: collecting a present of this type may also yield a blaster
	-- (unsecured until extraction). Chances are placeholders pending balance.
	-- The found blaster's rarity is rolled from its weights (placeholders pending balance).
	PRESENT_FINDS = {
		Rare = { item = "GingerbreadBreaker", chance = 0.2, rarity = { Uncommon = 6, Rare = 3, Epic = 1 } },
		Golden = { item = "NorthStar", chance = 0.25, rarity = { Rare = 5, Epic = 4, Legendary = 1 } },
	},
	SET_LOADOUT_PER_SECOND = 2,
}

return Expedition
