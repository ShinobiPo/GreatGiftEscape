--!strict

type Bounds = { minX: number, maxX: number, minZ: number, maxZ: number }

-- Placeholder horizontal bounds follow the current lobby platform. S2-3 owns tuning.
local Outpost: { BOUNDS: Bounds } = {
	BOUNDS = { minX = -18, maxX = 18, minZ = 96, maxZ = 120 },
}

return Outpost
