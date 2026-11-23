--!strict
local Combat = {
	DefaultWeapon = "StockingSMG",
	Weapons = {
		StockingSMG = {
			label = "Stocking SMG",
			damage = 20,
			range = 105,
			interval = 0.18,
			magazine = 12,
			reload = 1.6,
			color = { 246, 84, 95 },
		},
	},
	IntentInterval = 0.07,
	SpawnProtection = 5,
	SpawnOffsets = { -11, 0, 11 },
	SpawnSeparation = 5,
	VillainHealth = 80,
	VillainRecovery = 12,
	DropRange = 9,
	DropLifetime = 35,
	DropCooldown = 0.4,
}

return Combat
