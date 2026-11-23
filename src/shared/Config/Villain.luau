--!strict
-- Danger escalation defaults will be added in S2-5.
local Villain = {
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

return Villain
