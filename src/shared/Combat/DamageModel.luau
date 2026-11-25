--!strict
-- Pure per-hit damage rules (server-authoritative use in CombatService; unit-tested, no Instances).
-- damage = weapon base × rarity multiplier, then the hit location: a head hit multiplies by the
-- weapon's headshot multiplier, or is an instant elimination for headshot-lethal blasters (North Star).

local DamageModel = {}

export type Weapon = {
	damage: number,
	headshotMultiplier: number?,
	headshotLethal: boolean?,
	rarity: string?,
}

-- Rarity tiers as configured (Config/Combat.Rarity); unknown rarities fall back to the weapon default,
-- then to 1 so a bad value can never raise damage.
function DamageModel.RarityMultiplier(tiers: { [string]: { damage: number } }, rarity: string?): number
	local tier = rarity and tiers[rarity]
	return if tier then tier.damage else 1
end

-- One projectile's damage before shields. lethal is the configured instant-elimination amount.
function DamageModel.Hit(
	weapon: Weapon,
	tiers: { [string]: { damage: number } },
	rarity: string?,
	headshot: boolean,
	lethal: number
): number
	if headshot and weapon.headshotLethal then
		return lethal
	end
	local base = weapon.damage * DamageModel.RarityMultiplier(tiers, rarity or weapon.rarity)
	if headshot then
		base *= weapon.headshotMultiplier or 1
	end
	return math.floor(base + 0.5)
end

return DamageModel
