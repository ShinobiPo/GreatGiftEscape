--!strict
-- Pure combat camera mode policy (tests/camera-policy.luau). The client camera controller applies it.
--   "off"   — default Roblox camera and cursor (unarmed, dead, inside the Outpost, or a menu is open)
--   "hip"   — over-the-shoulder offset, centered reticle, character faces the camera
--   "ads"   — aim down sights: tighter offset and narrower field of view
--   "scope" — ADS with a scoped blaster (North Star)
export type Mode = "off" | "hip" | "ads" | "scope"
export type Inputs = {
	armed: boolean,
	alive: boolean,
	inSafeZone: boolean,
	menuOpen: boolean,
	aimHeld: boolean,
	scoped: boolean, -- the equipped blaster has a scope
	reloading: boolean,
}

local CameraPolicy = {}

function CameraPolicy.Mode(i: Inputs): Mode
	if not i.armed or not i.alive or i.inSafeZone or i.menuOpen then
		return "off"
	end
	if not i.aimHeld then
		return "hip"
	end
	-- Reloading drops the scope (the blaster is lowered) but keeps the tighter ADS framing.
	if i.scoped and not i.reloading then
		return "scope"
	end
	return "ads"
end

-- Exponential smoothing factor for a frame of `dt` seconds at `speed` per second (0..1).
function CameraPolicy.Blend(dt: number, speed: number): number
	return 1 - math.exp(-math.max(dt, 0) * speed)
end

return CameraPolicy
