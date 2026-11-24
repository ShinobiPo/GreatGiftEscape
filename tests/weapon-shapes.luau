--!strict

local Combat = require("../src/shared/Config/Combat")
local Shapes = require("../src/shared/Combat/WeaponShapes")

-- Every loadout weapon has a blaster shape and presentation profile; balance is untouched.
local maxLength = { north_star = 4.4, gingerbread_breaker = 3.4, jingle_blitz = 3.0 }
for _, key in Combat.Loadout do
	local weapon = Combat.Weapons[key]
	local shape = assert(Shapes[weapon.visualId], "missing shape for " .. weapon.visualId)
	local visual = assert((Combat.Visuals :: any)[weapon.visualId], "missing visuals for " .. weapon.visualId)
	assert(visual.sound and visual.sound.id:sub(1, 9) == "rbxasset:", "built-in engine audio only")
	assert(visual.kick > 0 and visual.kick <= Combat.Feedback.maxKick, "camera kick stays gentle")

	local s = shape.scale
	assert(s > 0.5 and s <= 1)
	local minZ, maxZ, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
	local neon = 0
	for _, piece in shape.pieces do
		assert(piece.shape == "Block" or piece.shape == "Cylinder" or piece.shape == "Ball", piece.shape)
		assert(#piece.size == 3 and #piece.pos == 3)
		assert(piece.color:match("^%x%x%x%x%x%x$"), "hex colour")
		local half = piece.size[3] / 2
		minZ, maxZ = math.min(minZ, piece.pos[3] - half), math.max(maxZ, piece.pos[3] + half)
		minY, maxY =
			math.min(minY, piece.pos[2] - piece.size[2] / 2), math.max(maxY, piece.pos[2] + piece.size[2] / 2)
		if piece.neon then
			neon += 1
		end
	end
	-- Mobile-friendly part budget and restrained glow.
	assert(#shape.pieces <= 30, weapon.visualId .. " has too many parts")
	assert(neon <= 8, weapon.visualId .. " has too many neon parts")
	-- R15 fit: scaled length within the toy-blaster budget, grip (origin) inside the body.
	local length = (maxZ - minZ) * s
	assert(length <= maxLength[weapon.visualId] and length >= 2, weapon.visualId .. " length " .. length)
	assert(minZ < 0 and maxZ > 0 and minY < 0 and maxY > 0, "grip root sits inside the blaster")
	-- The muzzle is the front-most point, so effects leave from the emitter.
	local muzzle = assert(shape.attachments.MuzzleFX)
	assert(assert(shape.attachments.ProjectileOrigin)[3] == muzzle[3])
	assert(muzzle[3] <= minZ + 0.05, weapon.visualId .. " muzzle is not at the front")
	assert(shape.attachments.LeftHandIK[3] < 0, "support hand ahead of the grip")
	assert(shape.attachments.ReloadIK and shape.attachments.ReloadIK[2] < 0, "reload point under the body")
end
assert(Shapes.gingerbread_breaker.attachments.MuzzleFX_04, "four-port flashes")

print("weapon shape tests passed")
