--!strict
local Presents = {
	MAX_ACTIVE = 24, -- presents in the world at once
	RESPAWN_SECONDS = 25,
	RESPAWN_JITTER_SECONDS = 5,
	PICKUP_RANGE = 10, -- studs, checked on the server
	PICKUP_TOLERANCE = 2,
	PICKUP_ATTEMPTS_PER_SECOND = 4,
	REJECTION_LOG_INTERVAL = 1,
	COINS_PER_PRESENT = 5,
}

type PresentDefinition = { coinValue: number, spawnWeight: number, color: { number }, size: { number } }
local presentTypes: { [string]: PresentDefinition } = {
	Standard = {
		coinValue = Presents.COINS_PER_PRESENT,
		spawnWeight = 1,
		color = { 184, 45, 62 },
		size = { 2, 2, 2 },
	},
	Special = { coinValue = 8, spawnWeight = 1, color = { 64, 183, 219 }, size = { 2, 2, 2 } },
	Rare = { coinValue = 13, spawnWeight = 1, color = { 165, 94, 228 }, size = { 2, 2, 2 } },
	Golden = { coinValue = 20, spawnWeight = 1, color = { 250, 195, 55 }, size = { 2, 2, 2 } },
}

Presents.TYPES = presentTypes

return Presents
