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
	RESULTS_TOP_N = 5,
	MIN_PLAYERS = 1,
	STUDIO_MIN_SCALE = 0.05,
}

GameConfig.Hud = { NOTICE_SECONDS = 3 }

GameConfig.Presents = {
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

GameConfig.Movement = {
	MAX_HORIZONTAL_SPEED = 20, -- studs/sec, above the default WalkSpeed of 16
	BURST_STUDS = 28, -- 1.75 seconds at the default WalkSpeed with full credit
	NOTICE_INTERVAL = 3,
	SAMPLE_SECONDS = 0.25,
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

GameConfig.CharacterCollision = {
	DISABLE_PLAYER_COLLISION = true,
}

GameConfig.Villain = {
	-- Original character; see docs/Game_Design.md.
	DISPLAY_NAME = "The Wrapscallion",
	WALK_SPEED_SOLO = 12,
	WALK_SPEED_MULTI = 14, -- players default to 16
	MULTI_MIN_PLAYERS = 2, -- counts all connected players
	CATCH_RANGE = 4,
	LOW_CATCH_HORIZONTAL_RANGE = 5.5,
	LOW_CATCH_MAX_RISE = 4,
	LOW_CATCH_MAX_ROOT_DELTA = 4.5,
	STEAL_FRACTION = 1.0, -- share of carried (unbanked) presents taken on catch
	CATCH_COOLDOWN = 3,
	CHASE_RADIUS = 55,
	LOSE_INTEREST_SECONDS = 7,
	LOSE_INTEREST_IGNORE_SECONDS = 4,
	DIRECT_RANGE = 18,
	UNREACHABLE_WAIT_SECONDS = 5,
	GOAL_SAMPLE_RADII = { 3, 4.5, 6, 9, 12, 16 },
	SEARCH_APPROACH_SECONDS = 8,
	SEARCH_ALTERNATE_SECONDS = 2,
	SEARCH_FINAL_RADIUS = 1,
	SEARCH_FLOOR_SAMPLE_STEP = 2,
	GOAL_VERTICAL_TOLERANCE = 2,
	GOAL_PROJECTION_DEPTH = 64,
	SEARCH_RECHECK_SECONDS = 0.5,
	PATH_RECOMPUTE_PER_SECOND = 4,
	RECOVER_SECONDS = 1,
	TICK_SECONDS = 0.1,
	STUCK_SECONDS = 2,
	STUCK_DISTANCE = 1,
	STUCK_RETRIES = 2,
	PATH_TARGET_MOVE = 6,
	WAYPOINT_RADIUS = 1.75,
	LOG_INTERVAL = 1,
	AGENT_RADIUS = 2,
	AGENT_HEIGHT = 6,
	BOUNDS = { minX = -86, maxX = 86, minZ = -70, maxZ = 72 },
	PATROL_BANK_CLEARANCE = 15,
	PATROL = {
		{ x = 0, z = 48 },
		{ x = -20, z = 48 },
		{ x = -20, z = -38 },
		{ x = 20, z = -38 },
		{ x = 20, z = 48 },
	},
}

GameConfig.Sleigh = {
	BANK_RANGE = 12,
	BANK_TOLERANCE = 2,
	BANK_REQUESTS_PER_SECOND = 4,
	REJECTION_LOG_INTERVAL = 1,
	ESCAPE_REQUIRED = false, -- M1: banking only; escape-before-timer bonus arrives in M1.5
}

return GameConfig
