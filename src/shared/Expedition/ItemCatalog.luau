--!strict
-- Per-item rarity (inventory v2): pure stack-key rules shared by the server and the client.
--
-- An inventory key ("stack key") is a weapon key plus a rarity. The weapon's default rarity uses the
-- plain weapon key ("NorthStar"), so inventory v1 data keeps its meaning; any other rarity is
-- "<weapon>@<Rarity>" ("NorthStar@Legendary"). Keys are canonical: "NorthStar@Rare" (the default) is
-- not a valid key, so one item never has two spellings.

local ItemCatalog = {}

ItemCatalog.SEPARATOR = "@"

export type Entry = { weapon: string, rarity: string }

local function defaultRarity(weapons: { [string]: any }, weapon: string): string
	local spec = weapons[weapon]
	return if spec and type(spec.rarity) == "string" then spec.rarity else "Common"
end

-- The canonical stack key for a weapon at a rarity, or nil for an unknown weapon or rarity.
function ItemCatalog.Key(
	weapons: { [string]: any },
	order: { string },
	weapon: string,
	rarity: string?
): string?
	if weapons[weapon] == nil then
		return nil
	end
	local tier = rarity or defaultRarity(weapons, weapon)
	if not table.find(order, tier) then
		return nil
	end
	return if tier == defaultRarity(weapons, weapon) then weapon else weapon .. ItemCatalog.SEPARATOR .. tier
end

-- Weapon key and rarity of a canonical stack key; nil, nil for anything else.
function ItemCatalog.Parse(weapons: { [string]: any }, order: { string }, stack: unknown): (string?, string?)
	if type(stack) ~= "string" then
		return nil, nil
	end
	local at = string.find(stack, ItemCatalog.SEPARATOR, 1, true)
	if not at then
		if weapons[stack] == nil then
			return nil, nil
		end
		return stack, defaultRarity(weapons, stack)
	end
	local weapon, rarity = string.sub(stack, 1, at - 1), string.sub(stack, at + 1)
	if ItemCatalog.Key(weapons, order, weapon, rarity) ~= stack then
		return nil, nil
	end
	return weapon, rarity
end

-- Every valid stack key → { weapon, rarity }. Used as the inventory's catalogue of valid keys.
function ItemCatalog.Build(weapons: { [string]: any }, order: { string }): { [string]: Entry }
	local out: { [string]: Entry } = {}
	for weapon in weapons do
		for _, rarity in order do
			local key = ItemCatalog.Key(weapons, order, weapon, rarity)
			if key then
				out[key] = { weapon = weapon, rarity = rarity }
			end
		end
	end
	return out
end

-- Weighted rarity pick; roll is in [0, 1). Weights for unknown rarities are ignored.
function ItemCatalog.Roll(weights: { [string]: number }, order: { string }, roll: number): string?
	local total = 0
	for _, rarity in order do
		total += math.max(weights[rarity] or 0, 0)
	end
	if total <= 0 then
		return nil
	end
	local target = math.clamp(roll, 0, 0.999999) * total
	for _, rarity in order do
		local weight = math.max(weights[rarity] or 0, 0)
		if target < weight then
			return rarity
		end
		target -= weight
	end
	return nil
end

return ItemCatalog
