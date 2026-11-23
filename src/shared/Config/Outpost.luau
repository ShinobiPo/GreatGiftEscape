--!strict

local Outpost = {
	-- The one-stud village threshold keeps the safe zone disjoint from villain bounds.
	BOUNDS = { minX = -18, maxX = 18, minZ = 73, maxZ = 120 },
	PLATFORM_START_Z = 96,
	WALKWAY_WIDTH = 20,
	FLOOR_THICKNESS = 2,
	WALL_HEIGHT = 18,
	WALL_THICKNESS = 2,
	GATE_DEPTH = 1,
	GATE_OPEN_TRANSPARENCY = 1,

	SPAWN_Z = 108,
	SPAWN_WIDTH = 6,
	SPAWN_THICKNESS = 0.4,
	SPAWN_RETURN_CLEARANCE = 4,

	PLOT_COLUMNS = { -12, -6, 6, 12 },
	PLOT_ROWS = { 99, 104 },
	PLOT_WIDTH = 4,
	PLOT_THICKNESS = 0.2,
	PREP_WIDTH = 8,
	PREP_DEPTH = 4,
	PREP_Z = 114,
	BOARD_WIDTH = 8,
	BOARD_HEIGHT = 4,
	BOARD_DEPTH = 0.5,
}

return Outpost
