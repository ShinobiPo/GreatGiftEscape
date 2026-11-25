--!strict

local DamageModel = require("../src/shared/Combat/DamageModel")
local Combat = require("../src/shared/Config/Combat")
local Shields = require("../src/shared/Config/Shields")

local weapons = Combat.Weapons :: any
local tiers = Combat.Rarity :: any
local lethal = Combat.LethalHeadshotDamage

-- Rarity tiers rise strictly and start at 1; unknown rarities never raise damage.
local order = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
assert(tiers.Common.damage == 1)
for index = 2, #order do
	assert(tiers[order[index]].damage > tiers[order[index - 1]].damage, order[index] .. " above previous")
end
assert(DamageModel.RarityMultiplier(tiers, "Mythic") == 1)
assert(DamageModel.RarityMultiplier(tiers, nil) == 1)

-- North Star hits far harder than any other single projectile, at default and equal rarity.
local north = DamageModel.Hit(weapons.NorthStar, tiers, nil, false, lethal)
for key, weapon in weapons do
	if key ~= "NorthStar" then
		assert(north >= 3 * DamageModel.Hit(weapon, tiers, nil, false, lethal), key .. " per-shot below North Star")
		assert(
			DamageModel.Hit(weapons.NorthStar, tiers, "Common", false, lethal)
				> DamageModel.Hit(weapon, tiers, "Legendary", false, lethal),
			key .. " never out-hits a North Star body shot"
		)
	end
end

-- A North Star headshot eliminates through the heaviest shield; the lethal amount covers it.
local heaviest = 0
for _, tier in Shields.TIERS do
	heaviest = math.max(heaviest, tier.capacity)
end
assert(lethal > heaviest + 100, "lethal amount above heavy shield + health")
assert(DamageModel.Hit(weapons.NorthStar, tiers, "Common", true, lethal) == lethal)

-- Other blasters: headshots multiply, rarity multiplies, and blasters differ by type.
local smgBody = DamageModel.Hit(weapons.StockingSMG, tiers, "Common", false, lethal)
assert(DamageModel.Hit(weapons.StockingSMG, tiers, "Common", true, lethal) > smgBody)
assert(DamageModel.Hit(weapons.StockingSMG, tiers, "Legendary", false, lethal) > smgBody)
assert(DamageModel.Hit(weapons.StockingSMG, tiers, "Common", true, lethal) < lethal, "SMG headshot not lethal")
assert(weapons.StockingSMG.rarity ~= nil and weapons.NorthStar.rarity ~= nil and weapons.GingerbreadBreaker.rarity ~= nil)

print("damage-model: ok")
