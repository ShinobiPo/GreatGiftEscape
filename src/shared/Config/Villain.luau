--!strict
-- Danger escalation defaults will be added in S2-5.
-- selene: allow(incorrect_standard_library_use)
local Village = if script then require(script.Parent.Village) else require("./Village")

local Villain = {
	-- Original character; see docs/Game_Design.md.
	DISPLAY_NAME = "The Wrapscallion",
	PATROL_SPEED = 12,
	CHASE_SPEED_SOLO = 15,
	CHASE_SPEED_MULTI = 16, -- players default to 16
	MULTI_MIN_PLAYERS = 2, -- counts all connected players
	CATCH_RANGE = 4,
	LOW_CATCH_HORIZONTAL_RANGE = 5.5,
	LOW_CATCH_MAX_RISE = 4,
	LOW_CATCH_MAX_ROOT_DELTA = 4.5,
	CATCH_COOLDOWN = 3,
	-- Founder feedback: a catch also hits. Damage goes through shields first and can eliminate.
	ATTACK_DAMAGE = 25,
	-- Empty-handed players are attacked only when this close and in sight; carriers draw the full chase radius.
	HOSTILE_RADIUS = 18,
	CHASE_RADIUS = 55,
	NOISE_RADIUS = 20,
	MAX_CHASE_SECONDS = 25,
	IGNORE_SECONDS = 4,
	INVESTIGATE_SECONDS = 10,
	SEARCH_SECONDS = 8,
	SEARCH_POINT_COUNT = 3,
	SEARCH_POINT_RADII = { 8, 12 },
	SEARCH_POINT_SPACING = 6,
	TELEGRAPH_SECONDS = 0.5,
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
	BOUNDS = Village.BOUNDS,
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
