--!strict
-- Shield Economy v1: session-only shields bought with extracted coins at Santa's Outpost.
-- The server owns purchases, shield state and damage; clients read this only for display.
export type Tier = {
	id: string,
	label: string,
	capacity: number,
	price: number,
	-- Multiplies the server-set WalkSpeed while equipped. Only ever slows, so MovementGuard's
	-- 20 studs/s budget is unaffected.
	speedMultiplier: number,
}

local Shields = {
	TIERS = {
		{ id = "Light", label = "Light Shield", capacity = 50, price = 40, speedMultiplier = 0.97 },
		{ id = "Medium", label = "Medium Shield", capacity = 100, price = 90, speedMultiplier = 0.94 },
		{ id = "Heavy", label = "Heavy Shield", capacity = 150, price = 160, speedMultiplier = 0.9 },
	} :: { Tier },
	-- Purchases are open while preparing and during a round, never during Results.
	PURCHASE_PHASES = { Intermission = true, Round = true },
	PURCHASE_INTERVAL = 0.5,
	REJECTION_LOG_INTERVAL = 1,
}

return Shields
