--!strict
-- In-game proxy geometry for the Christmas Coal Blasters (pure data, no Instances).
--
-- Source of truth for the art is the GGE-Coal-Blasters kit (Blender sources, LOD0 GLBs, manifests;
-- see docs/AI_HANDOFF.md). Its Studio installers build EditableMesh previews, which do not survive
-- Play or replicate, so live tools would be invisible. Until the GLBs are uploaded as mesh assets
-- (owner approval), the server builds these primitive proxies instead. Every piece below is derived
-- from the kit's component bounds, centres and dominant palette colours (component ids in comments),
-- and the attachments are copied from each weapon's manifest.
--
-- Weapon space: grip root at the origin, -Z = muzzle, +Y = up, +X = weapon right, 1 unit = 1 stud,
-- before `scale`. Cylinders and pipes run along Z; `size` is { width, height, length }.

export type Piece = {
	shape: string, -- "Block" | "Cylinder" | "Ball"
	size: { number },
	pos: { number },
	color: string,
	neon: boolean?,
	tilt: number?, -- degrees around X
}
export type Shape = {
	scale: number,
	attachments: { [string]: { number } },
	pieces: { Piece },
}

-- Kit palette (tech pack §0).
local RUBY, PINE, SNOW, CREAM, GOLD = "B51D2C", "18583F", "F6F1E8", "FFF0DB", "E9B648"
local GINGER, CYAN, BULB_RED, BULB_GREEN, BULB_WARM = "A85D2B", "66E7FF", "FF586B", "67EF81", "FFD45C"

local function stripes(): { Piece }
	-- NS_02 candy emitter shroud: 0.47 diameter, z -2.545 .. -0.815, alternating ruby / cream.
	local list: { Piece } = {}
	for index = 0, 5 do
		list[#list + 1] = {
			shape = "Cylinder",
			size = { 0.47, 0.47, 0.29 },
			pos = { 0, 0.32, -2.4 + index * 0.288 },
			color = if index % 2 == 0 then RUBY else CREAM,
		}
	end
	return list
end

local northStar: { Piece } = {
	{ shape = "Block", size = { 0.63, 0.62, 1.52 }, pos = { 0, 0.31, -0.23 }, color = RUBY }, -- NS_01
	{ shape = "Block", size = { 0.66, 0.18, 1.4 }, pos = { 0, 0.12, -0.23 }, color = PINE }, -- NS_01 guard
	{ shape = "Block", size = { 0.68, 0.31, 0.34 }, pos = { 0, 0.3, -0.4 }, color = SNOW }, -- NS_11
	{ shape = "Cylinder", size = { 0.51, 0.51, 0.27 }, pos = { 0, 0.32, -2.57 }, color = GOLD }, -- NS_03
	{
		shape = "Cylinder",
		size = { 0.3, 0.3, 0.06 },
		pos = { 0, 0.32, -2.71 },
		color = BULB_WARM,
		neon = true,
	},
	{ shape = "Cylinder", size = { 0.61, 0.61, 1.67 }, pos = { 0, 0.95, -0.17 }, color = RUBY }, -- NS_04
	{ shape = "Cylinder", size = { 0.66, 0.66, 0.18 }, pos = { 0, 0.95, -0.92 }, color = GOLD },
	{ shape = "Cylinder", size = { 0.66, 0.66, 0.18 }, pos = { 0, 0.95, 0.58 }, color = GOLD },
	{ shape = "Cylinder", size = { 0.5, 0.5, 0.06 }, pos = { 0, 0.95, -1.03 }, color = CYAN, neon = true }, -- NS_05
	{ shape = "Cylinder", size = { 0.5, 0.5, 0.06 }, pos = { 0, 0.95, 0.69 }, color = CYAN, neon = true },
	{ shape = "Block", size = { 0.62, 0.12, 0.97 }, pos = { 0, 0.66, -0.3 }, color = SNOW }, -- NS_10
	{ shape = "Block", size = { 0.3, 0.18, 3.1 }, pos = { 0, 0.45, 2.2 }, color = PINE }, -- NS_06 upper rail
	{ shape = "Block", size = { 0.32, 0.08, 2.7 }, pos = { 0, 0.57, 2.15 }, color = SNOW }, -- NS_06 snow cap
	{ shape = "Block", size = { 0.3, 0.14, 2.1 }, pos = { 0, -0.08, 1.75 }, color = PINE, tilt = -4 }, -- NS_06 lower
	{ shape = "Block", size = { 0.48, 0.75, 0.16 }, pos = { 0, 0.17, 3.8 }, color = RUBY }, -- NS_06 butt
	{ shape = "Block", size = { 0.35, 0.62, 0.5 }, pos = { 0, -0.24, 0.07 }, color = RUBY, tilt = 12 }, -- NS_07
	{ shape = "Block", size = { 0.51, 0.6, 0.48 }, pos = { 0, -0.26, -0.48 }, color = RUBY }, -- NS_08
	{ shape = "Block", size = { 0.53, 0.62, 0.08 }, pos = { 0, -0.26, -0.48 }, color = GOLD }, -- NS_08 ribbon
	{ shape = "Block", size = { 0.08, 0.62, 0.5 }, pos = { 0, -0.26, -0.48 }, color = GOLD },
	{ shape = "Block", size = { 0.06, 0.28, 0.28 }, pos = { 0, 1.38, 0.26 }, color = GOLD, neon = true }, -- NS_09
}
for _, piece in stripes() do
	table.insert(northStar, piece)
end

local gingerbread: { Piece } = {
	{ shape = "Block", size = { 0.91, 0.78, 4.02 }, pos = { 0, 0.31, 0.11 }, color = GINGER }, -- GB_01
	{ shape = "Block", size = { 0.93, 0.14, 3.1 }, pos = { 0, 0.72, -0.25 }, color = SNOW }, -- GB_02
	{ shape = "Block", size = { 0.99, 0.5, 0.28 }, pos = { 0, 0.32, 0.65 }, color = CREAM }, -- GB_07
	{ shape = "Block", size = { 0.26, 0.33, 0.72 }, pos = { 0.48, 0.32, -0.62 }, color = RUBY }, -- GB_05
	{ shape = "Ball", size = { 0.24, 0.24, 0.24 }, pos = { 0, 0.85, -1.03 }, color = BULB_RED, neon = true }, -- GB_06
	{
		shape = "Ball",
		size = { 0.24, 0.24, 0.24 },
		pos = { 0, 0.85, -0.43 },
		color = BULB_GREEN,
		neon = true,
	},
	{ shape = "Ball", size = { 0.24, 0.24, 0.24 }, pos = { 0, 0.85, 0.17 }, color = BULB_WARM, neon = true },
	{ shape = "Block", size = { 0.43, 0.8, 0.68 }, pos = { 0, -0.31, 0.08 }, color = RUBY, tilt = 10 }, -- GB_08
	{ shape = "Block", size = { 0.45, 0.12, 0.7 }, pos = { 0, -0.2, 0.08 }, color = CREAM, tilt = 10 },
	{ shape = "Block", size = { 0.65, 0.27, 0.97 }, pos = { 0, -0.17, -0.86 }, color = GOLD }, -- GB_09
	{ shape = "Ball", size = { 0.14, 0.14, 0.14 }, pos = { 0.47, 0.18, -1.2 }, color = BULB_GREEN }, -- GB_10
	{ shape = "Ball", size = { 0.14, 0.14, 0.14 }, pos = { -0.47, 0.18, -0.9 }, color = BULB_RED },
	{ shape = "Ball", size = { 0.14, 0.14, 0.14 }, pos = { -0.47, 0.22, 0.2 }, color = CYAN },
}
-- GB_03 / GB_04: four candy emitters in a 2×2 grid, cream rings and warm glowing inserts.
for _, offset in { { -0.218, 0.15 }, { -0.218, 0.56 }, { 0.218, 0.15 }, { 0.218, 0.56 } } do
	table.insert(gingerbread, {
		shape = "Cylinder",
		size = { 0.38, 0.38, 0.38 },
		pos = { offset[1], offset[2], -2.02 },
		color = RUBY,
	})
	table.insert(gingerbread, {
		shape = "Cylinder",
		size = { 0.41, 0.41, 0.06 },
		pos = { offset[1], offset[2], -2.17 },
		color = CREAM,
	})
	table.insert(gingerbread, {
		shape = "Cylinder",
		size = { 0.2, 0.2, 0.04 },
		pos = { offset[1], offset[2], -2.22 },
		color = BULB_WARM,
		neon = true,
	})
end

local jingle: { Piece } = {
	{ shape = "Block", size = { 0.65, 0.57, 1.63 }, pos = { 0, 0.34, -0.49 }, color = PINE }, -- JB_01
	{ shape = "Cylinder", size = { 0.47, 0.47, 0.48 }, pos = { 0, 0.35, -1.51 }, color = RUBY }, -- JB_02
	{ shape = "Cylinder", size = { 0.5, 0.5, 0.08 }, pos = { 0, 0.35, -1.72 }, color = GOLD },
	{
		shape = "Cylinder",
		size = { 0.25, 0.25, 0.04 },
		pos = { 0, 0.35, -1.76 },
		color = BULB_GREEN,
		neon = true,
	},
	{ shape = "Block", size = { 0.46, 0.71, 1.49 }, pos = { 0, 0.05, 0.94 }, color = RUBY }, -- JB_03
	{ shape = "Block", size = { 0.48, 0.3, 1.2 }, pos = { 0, -0.05, 0.94 }, color = PINE },
	{ shape = "Block", size = { 0.32, 0.2, 0.72 }, pos = { 0, 0.71, 0.1 }, color = RUBY }, -- JB_04
	{ shape = "Ball", size = { 0.3, 0.3, 0.3 }, pos = { 0, 0.78, -0.1 }, color = RUBY },
	{ shape = "Ball", size = { 0.3, 0.3, 0.3 }, pos = { 0, 0.78, 0.3 }, color = RUBY },
	{ shape = "Ball", size = { 0.24, 0.24, 0.24 }, pos = { 0.3, 0.12, -0.02 }, color = GOLD }, -- JB_05
	{ shape = "Ball", size = { 0.24, 0.24, 0.24 }, pos = { 0.3, 0.12, 0.24 }, color = GOLD },
	{ shape = "Block", size = { 0.68, 0.26, 0.29 }, pos = { 0, 0.28, -0.53 }, color = SNOW }, -- JB_07
	{ shape = "Block", size = { 0.51, 0.77, 0.48 }, pos = { 0, -0.3, -0.72 }, color = RUBY }, -- JB_08
	{ shape = "Block", size = { 0.53, 0.79, 0.08 }, pos = { 0, -0.3, -0.72 }, color = GOLD },
	{ shape = "Block", size = { 0.33, 0.74, 0.5 }, pos = { 0, -0.3, 0 }, color = RUBY, tilt = 10 }, -- JB_09
	{ shape = "Block", size = { 0.67, 0.12, 1.12 }, pos = { 0, 0.66, -0.68 }, color = SNOW }, -- JB_10
}
-- JB_06: four oversized tree lights along the right side.
for index, color in { CYAN, BULB_RED, BULB_GREEN, BULB_WARM } do
	table.insert(jingle, {
		shape = "Ball",
		size = { 0.15, 0.15, 0.15 },
		pos = { 0.36, 0.49, -1.12 + index * 0.2 },
		color = color,
		neon = true,
	})
end

local WeaponShapes: { [string]: Shape } = {
	-- Scales bring the kit's 6.6 / 4.35 / 3.45 stud bodies down to a toy-blaster size for R15
	-- (the 6.6-stud North Star was longer than the avatar is tall).
	north_star = {
		scale = 0.62,
		attachments = {
			LeftHandIK = { 0, -0.12, -1.03 },
			ReloadIK = { 0, -0.26, -0.48 }, -- NS_08 gift-shaped coal cell
			MuzzleFX = { 0, 0.32, -2.71 },
			ProjectileOrigin = { 0, 0.32, -2.71 },
			EjectFX = { 0.3, 0.42, -0.54 },
			AimSight = { 0, 0.98, 0.65 },
		},
		pieces = northStar,
	},
	gingerbread_breaker = {
		scale = 0.74,
		attachments = {
			LeftHandIK = { 0, -0.12, -1.28 },
			ReloadIK = { 0, -0.17, -0.86 }, -- GB_09 cookie cell door
			MuzzleFX = { 0, 0.355, -2.24 },
			ProjectileOrigin = { 0, 0.355, -2.24 },
			EjectFX = { 0.3, 0.42, -0.54 },
			AimSight = { 0, 0.72, 0.65 },
			MuzzleFX_01 = { -0.218, 0.15, -2.24 },
			MuzzleFX_02 = { -0.218, 0.56, -2.24 },
			MuzzleFX_03 = { 0.218, 0.15, -2.24 },
			MuzzleFX_04 = { 0.218, 0.56, -2.24 },
		},
		pieces = gingerbread,
	},
	jingle_blitz = {
		scale = 0.82,
		attachments = {
			LeftHandIK = { 0, -0.12, -1.1 },
			ReloadIK = { 0, -0.3, -0.72 }, -- JB_08 gift-wrapped cartridge
			MuzzleFX = { 0, 0.35, -1.76 },
			ProjectileOrigin = { 0, 0.35, -1.76 },
			EjectFX = { 0.3, 0.42, -0.54 },
			AimSight = { 0, 0.72, 0.65 },
		},
		pieces = jingle,
	},
}

return WeaponShapes
