--!strict
local Combat = {
	Loadout = { "StockingSMG", "NorthStar", "GingerbreadBreaker" },
	Weapons = {
		StockingSMG = {
			label = "Jingle Blitz",
			visualId = "jingle_blitz",
			damage = 20,
			rarity = "Common", -- default rarity until world pickups carry their own (E3)
			headshotMultiplier = 1.5,
			range = 105,
			interval = 0.18,
			magazine = 12,
			reload = 1.6,
			projectiles = 1,
			spreadDegrees = 0,
			fireMode = "auto", -- hold to fire (client input only; the server enforces interval)
		},
		NorthStar = {
			label = "North Star",
			visualId = "north_star",
			damage = 90, -- the heavy hitter: two body hits eliminate an unshielded player
			rarity = "Rare",
			headshotLethal = true, -- a North Star headshot is an instant elimination, shields included
			range = 190,
			interval = 0.95,
			magazine = 4,
			reload = 2.3,
			projectiles = 1,
			spreadDegrees = 0,
			fireMode = "semi", -- one shot per press
			scope = true, -- ADS opens the North Star scope
		},
		GingerbreadBreaker = {
			label = "Gingerbread Breaker",
			visualId = "gingerbread_breaker",
			damage = 15, -- per pellet (5 pellets)
			rarity = "Uncommon",
			headshotMultiplier = 1.25,
			range = 42,
			interval = 0.72,
			magazine = 5,
			reload = 2,
			projectiles = 5,
			spreadDegrees = 4,
			fireMode = "semi",
		},
	},
	-- Blaster rarity tiers: damage multiplier per tier (Shared/Combat/DamageModel).
	Rarity = {
		Common = { damage = 1, color = { 190, 198, 208 } },
		Uncommon = { damage = 1.1, color = { 94, 201, 104 } },
		Rare = { damage = 1.2, color = { 76, 151, 255 } },
		Epic = { damage = 1.3, color = { 176, 98, 240 } },
		Legendary = { damage = 1.45, color = { 255, 176, 46 } },
	},
	RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }, -- lowest to highest
	-- Instant-elimination amount: above the Heavy Shield (150) plus full health (100).
	LethalHeadshotDamage = 1000,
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
	ReloadIntentInterval = 0.25,
	-- Over-the-shoulder combat camera and ADS (client presentation; Client/Controllers/CombatCamera).
	Camera = {
		SHOULDER_OFFSET = { 2.5, 1.1, 0 },
		ADS_OFFSET = { 2.3, 0.9, 0 },
		-- Fixed combat framing (camera distance, studs); the player's own zoom returns outside combat.
		HIP_ZOOM = 8.5,
		ADS_ZOOM = 5,
		BLEND_SPEED = 12, -- offset smoothing per second
		ADS_FOV = 60, -- moderate zoom: keeps peripheral vision
		SPRINT_FOV_BONUS = 6,
		CROUCH_DROP = 1.1, -- studs the shoulder view lowers while crouched
		SCOPE_FOV = 22,
		FOV_SPEED = 14,
		ADS_RETICLE_SCALE = 0.55, -- crosshair gap while aiming
	},
	-- Sprint and crouch (server-owned stance; Shared/Combat/StancePolicy).
	Stance = {
		SPRINT_MULTIPLIER = 1.2, -- capped below Movement.MAX_HORIZONTAL_SPEED by StancePolicy
		CROUCH_MULTIPLIER = 0.55,
		CROUCH_SPREAD = 0.6, -- pellet spread multiplier while crouched
		INTENT_INTERVAL = 0.1,
	},
	-- Server-confirmed damage numbers and target flashes (client presentation).
	DamageNumbers = {
		LIFETIME = 0.75,
		RISE = 2.5, -- studs
		BAR_SECONDS = 1.6, -- target health bar after a hit
	},
	SpawnProtection = 5,
	-- Two-handed blaster hold (Client/Controllers/WeaponAnimator), all in UpperTorso space, studs/degrees.
	-- grip: the blaster Handle at the aim hold, right of the torso so the kit's long stocks tuck under the
	-- right arm instead of passing through the chest; yawDegrees turns the muzzle in toward the screen centre.
	-- rightHand / leftHand: hand part frames in Handle space (pos, the hand's +X and +Y axes); the left
	-- hand frame is applied at the blaster's LeftHandIK (or ReloadIK) attachment.
	-- Poles bend the elbows; reach moves the shoulders forward/inward a little, as a real shouldered hold does.
	Hold = {
		grip = { 0.85, 0.3, -0.8 },
		yawDegrees = 3,
		rightHand = { pos = { 0, -0.05, 0.08 }, x = { 1, 0, 0 }, y = { 0, -0.4, 0.92 } },
		leftHand = { pos = { 0, -0.1, 0 }, x = { 0, 1, 0 }, y = { -0.5, 0, 0.87 } },
		rightPole = { 1, -0.8, 0.2 },
		leftPole = { -0.4, -1, 0 },
		rightReach = { 0, 0, -0.1 },
		leftReach = { 0.4, 0, -0.45 },
		supportReach = 0.75, -- LeftHandIK further ahead of the grip than this moves the blaster back
		animateRange = 160,
	},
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
