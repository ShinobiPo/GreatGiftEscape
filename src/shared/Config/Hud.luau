--!strict
-- Display-only HUD settings. Nothing here changes gameplay; the server stays authoritative.
local Hud = {
	NOTICE_SECONDS = 3,
	-- Player-facing names and risk labels for the Village districts (Config/Village.DISTRICTS keys).
	DISTRICTS = {
		Neighborhood = { label = "Neighborhood", risk = "Low" },
		Factory = { label = "Toy Factory", risk = "Medium" },
		Vault = { label = "Gift Vault", risk = "High" },
		Depot = { label = "Santa's Workshop", risk = "High" },
	},
	OUTPOST_LABEL = "Santa's Outpost",
	OPEN_GROUND_LABEL = "Village Edge",
	-- A guard chasing someone else within this distance shows "Hunting nearby".
	THREAT_NEARBY_STUDS = 45,
	-- Sections for systems that are not implemented yet (throwables) stay hidden unless true.
	SHOW_UNAVAILABLE = false,
	REFERENCE_SIZE = { x = 1280, y = 720 },
	MIN_SCALE = 0.72,
	MAX_SCALE = 1.25,
	-- Touch screens (phone landscape): larger minimum scale for readable text, and the bottom-left
	-- vitals sit above Roblox's thumbstick instead of under it.
	TOUCH_MIN_SCALE = 0.9,
	TOUCH_THUMBSTICK_CLEARANCE = 110,
}

return Hud
