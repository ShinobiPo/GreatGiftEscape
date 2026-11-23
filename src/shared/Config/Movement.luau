--!strict
local Movement = {
	MAX_HORIZONTAL_SPEED = 20, -- studs/sec, above the default WalkSpeed of 16
	BURST_STUDS = 28, -- 1.75 seconds at the default WalkSpeed with full credit
	NOTICE_INTERVAL = 3,
	SAMPLE_SECONDS = 0.25,
}

return Movement
