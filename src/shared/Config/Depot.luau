--!strict
-- Northpole Depot integration (expedition map). Active only in places that contain
-- Workspace.NorthpoleDepot (built by tools/build-northpole.mjs); otherwise the legacy village rules apply.
local Depot = {
	ENABLED = true,
	-- Leaving Santa's Outpost during a round drops the player at one of the DeploySpawns markers.
	RANDOM_DEPLOY = true,
	DEPLOY_MIN_PLAYER_DISTANCE = 60, -- studs from any other living player
	DEPLOY_MIN_THREAT_DISTANCE = 45, -- studs from any villain
	-- Presents spawn only at depot loot markers while the depot is active.
	PRESENTS_IN_DEPOT_ONLY = true,
	-- Loot marker kinds that host presents until consumables and crafting materials ship (E6/E9).
	PRESENT_PICKUP_KINDS = { Gift = true, Cookie = true, Milk = true, CraftingMaterial = true },
	-- Present type weights per marker LootTier.
	TIER_GIFTS = {
		common = { Standard = 8, Special = 2 },
		uncommon = { Standard = 3, Special = 6, Rare = 1 },
		rare = { Special = 2, Rare = 6, Golden = 2 },
	},
	-- Extraction pad ids shown to players (marker name → id).
	EXTRACTION_POINTS = {
		SouthCourtyard = "south courtyard",
		NortheastRail = "northeast rail",
		WestForest = "west forest",
	},
}

return Depot
