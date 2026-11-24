--!strict

local Extraction = {
	-- Open side streets outside the cabin footprints and away from the central patrol loop.
	POINTS = {
		{ id = "west", position = { x = -18, y = 3, z = -13 }, radius = 8 },
		{ id = "east", position = { x = 18, y = 3, z = 53 }, radius = 8 },
	},
	HEIGHT_TOLERANCE = 8,
	-- Contested extraction (founder direction v2): ~45 s in total, the sleigh approach plus the elf
	-- loading the sleigh. Visible and audible to rivals; taking damage interrupts the channel.
	BASE_SECONDS = 30,
	ARRIVAL_SECONDS = 15,
	INTERRUPT_ON_DAMAGE = true,
	ESCAPE_SECONDS = 4,
	ACTIVATION_NOTICE_INTERVAL = 6,
	SIGNAL_DURATION = 4,
	PER_GIFT_SECONDS = 0,
	ROTATE_SECONDS = 150, -- rotation waits for channels at the active pad to finish
	REQUEST_WINDOW_SECONDS = 1,
	REQUESTS_PER_WINDOW = 4,
	REJECTION_LOG_INTERVAL = 1,
	PROGRESS_INTERVAL = 0.1,
	BASE_WALK_SPEED = 16,
	SLOW_PER_GIFT = 0.6,
	MIN_CARRY_SPEED = 13,
	BEACON_WIDTH = 0.7,
	BEACON_HEIGHT = 6,
	BEACON_LABEL_OFFSET = 4,
	BEACON_VIEW_DISTANCE = 120,
}

return Extraction
