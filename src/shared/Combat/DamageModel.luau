--!strict
-- Pure per-hit damage rules (server-authoritative use in CombatService; unit-tested, no Instances).
-- A headshot can override base damage or multiply it. Rarity scales either result.

local DamageModel = {}

export type Weapon = {
	damage: number,
	headshotMultiplier: number?,
	headshotDamage: number?,
	rarity: string?,
}

-- Rarity tiers as configured (Config/Combat.Rarity); missing or unknown tiers use a neutral multiplier.
function DamageModel.RarityMultiplier(tiers: { [string]: { damage: number } }, rarity: string?): number
	local tier = rarity and tiers[rarity]
	return if tier then tier.damage else 1
end

-- One projectile's damage before shields.
function DamageModel.Hit(
	weapon: Weapon,
	tiers: { [string]: { damage: number } },
	rarity: string?,
	headshot: boolean
): number
	local base = weapon.damage
	if headshot then
		base = weapon.headshotDamage or base * (weapon.headshotMultiplier or 1)
	end
	return math.floor(base * DamageModel.RarityMultiplier(tiers, rarity or weapon.rarity) + 0.5)
end

return DamageModel
