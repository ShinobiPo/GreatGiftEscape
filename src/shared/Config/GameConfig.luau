--!strict
-- The Great Gift Escape: shared, tunable game settings (no secrets, no player data).
-- Server code is authoritative; clients may read these values for display only.

local GameConfig = {}

GameConfig.GAME_NAME = "The Great Gift Escape"

-- DataStore: dev store only. This experience has its own universe, so it never shares
-- DataStores with ASCENSION. Bump DATA_VERSION only with a migration plan (see docs/Data_Schema.md).
GameConfig.DATASTORE_NAME = "GGE_Profiles_DEV_v1"
GameConfig.DATA_VERSION = 1

GameConfig.Round = {
	INTERMISSION_SECONDS = 15,
	ROUND_SECONDS = 180,
	RESULTS_SECONDS = 8,
	MIN_PLAYERS = 1,
	STUDIO_MIN_SCALE = 0.05,
}

GameConfig.Presents = {
	MAX_ACTIVE = 40, -- presents in the world at once
	RESPAWN_SECONDS = 6,
	PICKUP_RANGE = 10, -- studs, checked on the server
	PICKUP_TOLERANCE = 2,
	PICKUP_ATTEMPTS_PER_SECOND = 4,
	REJECTION_LOG_INTERVAL = 1,
	COINS_PER_PRESENT = 5,
}

type PresentDefinition = { coinValue: number, spawnWeight: number, color: { number }, size: { number } }
local presentTypes: { [string]: PresentDefinition } = {
	Standard = {
		coinValue = GameConfig.Presents.COINS_PER_PRESENT,
		spawnWeight = 1,
		color = { 184, 45, 62 },
		size = { 2, 2, 2 },
	},
}

GameConfig.Presents.TYPES = presentTypes

GameConfig.PlayerState = {
	REQUESTS_PER_SECOND = 2,
}

GameConfig.Carry = {
	BASE_CAPACITY = 5,
	-- Capacity upgrades bought with coins (M2). Index = upgrade level.
	UPGRADES = {
		{ capacity = 8, cost = 100 },
		{ capacity = 12, cost = 300 },
		{ capacity = 18, cost = 800 },
	},
}

GameConfig.Villain = {
	-- Working name, original character (owner to approve): see docs/Game_Design.md.
	DISPLAY_NAME = "The Wrapscallion",
	WALK_SPEED = 14, -- players default to 16
	CATCH_RANGE = 4,
	STEAL_FRACTION = 1.0, -- share of carried (unbanked) presents taken on catch
	CATCH_COOLDOWN = 3,
}

GameConfig.Sleigh = {
	BANK_RANGE = 12,
	BANK_TOLERANCE = 2,
	BANK_REQUESTS_PER_SECOND = 4,
	REJECTION_LOG_INTERVAL = 1,
	ESCAPE_REQUIRED = false, -- M1: banking only; escape-before-timer bonus arrives in M1.5
}

return GameConfig
