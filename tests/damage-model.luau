--!strict

local DamageModel = require("../src/shared/Combat/DamageModel")
local Combat = require("../src/shared/Config/Combat")
local Shields = require("../src/shared/Config/Shields")
local ShieldState = require("../src/server/Services/ShieldState")

local weapons = Combat.Weapons :: any
local tiers: { [string]: { damage: number } } = Combat.Rarity :: any

-- Rarity tiers rise strictly and start at 1; unknown rarities never raise damage.
local order = Combat.RarityOrder
assert(tiers.Common.damage == 1)
for index = 2, #order do
	assert(tiers[order[index]].damage > tiers[order[index - 1]].damage, order[index] .. " above previous")
end
assert(DamageModel.RarityMultiplier(tiers, "Mythic") == 1)
assert(DamageModel.RarityMultiplier(tiers, nil) == 1)

-- North Star hits far harder than any other single projectile, at default and equal rarity.
local north = DamageModel.Hit(weapons.NorthStar, tiers, nil, false)
for key, weapon in weapons do
	if key ~= "NorthStar" then
		assert(north >= 3 * DamageModel.Hit(weapon, tiers, nil, false), key .. " per-shot below North Star")
		assert(
			DamageModel.Hit(weapons.NorthStar, tiers, "Common", false)
				> DamageModel.Hit(weapon, tiers, "Legendary", false),
			key .. " never out-hits a North Star body shot"
		)
	end
end

local maxShield = Shields.TIERS[1]
for _, tier in Shields.TIERS do
	if tier.capacity > maxShield.capacity then
		maxShield = tier
	end
end

local fullHealth = 100
for _, rarity in Combat.RarityOrder do
	local damage = DamageModel.Hit(weapons.NorthStar, tiers, rarity, true)
	local shield = ShieldState.new(Shields.TIERS)
	local _, unshieldedDamage = shield.Absorb("target", damage)
	assert(unshieldedDamage >= fullHealth and damage < math.huge, rarity .. " eliminates unshielded in one hit")

	shield.Equip("target", maxShield)
	local firstAbsorbed, firstHealthDamage = shield.Absorb("target", damage)
	assert(firstAbsorbed == math.min(damage, maxShield.capacity), rarity .. " shield absorbs first hit")
	assert(firstHealthDamage < fullHealth, rarity .. " survives one hit with maximum shields")
	local secondAbsorbed, secondHealthDamage = shield.Absorb("target", damage)
	assert(firstAbsorbed + secondAbsorbed == maxShield.capacity, rarity .. " fully consumes the shield")
	assert(firstHealthDamage + secondHealthDamage >= fullHealth, rarity .. " eliminates on the second hit")
end

-- Other blasters: headshots multiply, rarity multiplies, and blasters differ by type.
local smgBody = DamageModel.Hit(weapons.StockingSMG, tiers, "Common", false)
assert(DamageModel.Hit(weapons.StockingSMG, tiers, "Common", true) > smgBody)
assert(DamageModel.Hit(weapons.StockingSMG, tiers, "Legendary", false) > smgBody)
assert(DamageModel.Hit(weapons.StockingSMG, tiers, "Common", true) < fullHealth, "SMG headshot not lethal")
assert(weapons.StockingSMG.rarity ~= nil and weapons.NorthStar.rarity ~= nil and weapons.GingerbreadBreaker.rarity ~= nil)

print("damage-model: ok")
