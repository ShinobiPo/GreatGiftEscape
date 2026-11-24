--!strict
local Combat = {
	Loadout = { "StockingSMG", "NorthStar", "GingerbreadBreaker" },
	Weapons = {
		StockingSMG = {
			label = "Jingle Blitz",
			visualId = "jingle_blitz",
			damage = 20,
			range = 105,
			interval = 0.18,
			magazine = 12,
			reload = 1.6,
			projectiles = 1,
			spreadDegrees = 0,
		},
		NorthStar = {
			label = "North Star",
			visualId = "north_star",
			damage = 55,
			range = 190,
			interval = 0.95,
			magazine = 4,
			reload = 2.3,
			projectiles = 1,
			spreadDegrees = 0,
		},
		GingerbreadBreaker = {
			label = "Gingerbread Breaker",
			visualId = "gingerbread_breaker",
			damage = 15,
			range = 42,
			interval = 0.72,
			magazine = 5,
			reload = 2,
			projectiles = 5,
			spreadDegrees = 4,
		},
	},
	Visuals = {
		-- Presentation only (client effects); damage, range, cadence and ammo stay in Weapons above.
		-- Sounds are Roblox built-in engine sounds (rbxasset://sounds), pitched per weapon.
		jingle_blitz = {
			coal = { 246, 84, 95 },
			glint = { 103, 239, 129 },
			altGlint = { 255, 212, 92 }, -- alternating red/green-gold glints for the rapid cadence
			tracerWidth = 0.16,
			tracerLength = 2.2,
			flashSize = 0.55,
			light = 4,
			kick = 0.35, -- camera degrees, local shooter only
			recoil = 0.08, -- weapon studs back, local shooter only
			impact = "puff",
			crosshair = { style = "cross", gap = 7, bloom = 4, maxGap = 22 }, -- tight, blooms with the rapid cadence
			sound = { id = "rbxasset://sounds/volume_slider.ogg", volume = 0.55, pitch = 1.9, jitter = 0.12 },
		},
		north_star = {
			coal = { 102, 231, 255 },
			glint = { 246, 241, 232 },
			tracerWidth = 0.3,
			tracerLength = 7,
			trail = true, -- lingering cyan bolt line from muzzle to impact
			flashSize = 1.1,
			light = 9,
			kick = 1.4,
			recoil = 0.28,
			impact = "snowflake",
			crosshair = { style = "dot", gap = 9, bloom = 10, maxGap = 26 }, -- precise dot inside a settling ring
			sound = {
				id = "rbxasset://sounds/impact_explosion_03.mp3",
				volume = 0.32,
				pitch = 1.65,
				jitter = 0.04,
				length = 0.45,
			},
		},
		gingerbread_breaker = {
			coal = { 255, 212, 92 },
			glint = { 255, 240, 219 },
			tracerWidth = 0.24,
			tracerLength = 2.6,
			flashSize = 0.9,
			light = 7,
			multiMuzzle = true, -- flashes at the four MuzzleFX_0n emitters
			kick = 1.0,
			recoil = 0.22,
			impact = "crumbs",
			crosshair = { style = "ring", gap = 20, bloom = 12, maxGap = 40 }, -- wide scatter ring, four pellet ticks
			sound = {
				id = "rbxasset://sounds/impact_explosion_03.mp3",
				volume = 0.42,
				pitch = 1.05,
				jitter = 0.06,
				length = 0.5,
			},
		},
	},
	-- Shared presentation: reload, equip, shield and hit feedback (client only).
	Feedback = {
		reloadSound = { id = "rbxasset://sounds/action_get_up.mp3", volume = 0.5, pitch = 1.35 },
		equipSound = { id = "rbxasset://sounds/volume_slider.ogg", volume = 0.45, pitch = 0.85 },
		shieldSound = { id = "rbxasset://sounds/impact_water.mp3", volume = 0.45, pitch = 2.2, length = 0.3 },
		breakSound = {
			id = "rbxasset://sounds/impact_explosion_03.mp3",
			volume = 0.4,
			pitch = 2.4,
			length = 0.4,
		},
		hitSound = { id = "rbxasset://sounds/volume_slider.ogg", volume = 0.7, pitch = 2.6 },
		soundRange = 120,
		effectRange = 150,
		bobAmplitude = 0.035,
		maxKick = 2,
	},
	IntentInterval = 0.07,
	SpawnProtection = 5,
	-- Two-handed rifle hold (UpperTorso space): a position IK pulls the right hand to this point in front
	-- of the chest so the left hand can reach each blaster's LeftHandIK support point. HoldGripDegrees is
	-- the tool grip measured in Studio for that pose so the muzzle points along the torso's forward axis.
	HoldPoint = { 0.3, 0.3, -1.75 },
	HoldGripDegrees = { -30, 52, 43 },
	-- Elimination: respawn penalty (Players.RespawnTime) before returning to Santa's Outpost.
	RespawnSeconds = 5,
	SpawnOffsets = { -11, 0, 11 },
	SpawnSeparation = 5,
	VillainHealth = 80,
	VillainRecovery = 12,
	DropRange = 9,
	DropLifetime = 35,
	DropCooldown = 0.4,
}

return Combat
