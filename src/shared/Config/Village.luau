--!strict
local Village = {
	BOUNDS = { minX = -130, maxX = 130, minZ = -148, maxZ = 72 },
	DISTRICTS = {
		Neighborhood = {
			bounds = { minX = -128, maxX = -12, minZ = -52, maxZ = 72 },
			guards = 1,
			patrolSpeed = 10,
			chaseSpeed = 14,
			sight = 44,
			noise = 24,
			pursuit = 18,
			spawns = { { x = -62, z = 14 } },
			patrol = { { x = -62, z = 14 }, { x = -103, z = 14 }, { x = -103, z = -37 }, { x = -62, z = -37 }, { x = -62, z = 55 } },
			gifts = { Standard = 9, Special = 1 },
		},
		Factory = {
			bounds = { minX = 12, maxX = 128, minZ = -52, maxZ = 72 },
			guards = 2,
			patrolSpeed = 12,
			chaseSpeed = 16,
			sight = 51,
			noise = 29,
			pursuit = 23,
			spawns = { { x = 59, z = 13 }, { x = 104, z = -36 } },
			patrol = { { x = 59, z = 13 }, { x = 59, z = -36 }, { x = 104, z = -36 }, { x = 104, z = 55 }, { x = 59, z = 55 } },
			gifts = { Standard = 2, Special = 7, Rare = 1 },
		},
		Vault = {
			bounds = { minX = -128, maxX = 128, minZ = -146, maxZ = -53 },
			guards = 1,
			patrolSpeed = 13,
			chaseSpeed = 17,
			sight = 59,
			noise = 35,
			pursuit = 27,
			spawns = { { x = 0, z = -94 } },
			patrol = { { x = 0, z = -94 }, { x = -52, z = -94 }, { x = -52, z = -126 }, { x = 53, z = -126 }, { x = 53, z = -70 }, { x = 0, z = -70 } },
			gifts = { Rare = 8, Golden = 2 },
		},
	},
	INTERACTIONS = {
		Range = 9,
		GateSeconds = 4,
		IceSeconds = 5,
		Cooldown = 14,
		DecoySeconds = 5,
		IceSpeedMultiplier = 0.8,
	},
}

return Village
