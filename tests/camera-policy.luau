--!strict

local CameraPolicy = require("../src/shared/Combat/CameraPolicy")
local Combat = require("../src/shared/Config/Combat")

local function inputs(overrides: { [string]: any }): CameraPolicy.Inputs
	local base = {
		armed = true,
		alive = true,
		inSafeZone = false,
		menuOpen = false,
		aimHeld = false,
		scoped = false,
		reloading = false,
	}
	for key, value in overrides do
		(base :: any)[key] = value
	end
	return base
end

-- The camera only takes over while armed, alive, outside the Outpost and with no menu open.
assert(CameraPolicy.Mode(inputs({})) == "hip")
assert(CameraPolicy.Mode(inputs({ armed = false })) == "off")
assert(CameraPolicy.Mode(inputs({ alive = false, aimHeld = true })) == "off")
assert(CameraPolicy.Mode(inputs({ inSafeZone = true })) == "off", "Outpost menus keep the cursor")
assert(CameraPolicy.Mode(inputs({ menuOpen = true, aimHeld = true, scoped = true })) == "off")

-- ADS and scope.
assert(CameraPolicy.Mode(inputs({ aimHeld = true })) == "ads")
assert(CameraPolicy.Mode(inputs({ aimHeld = true, scoped = true })) == "scope")
assert(CameraPolicy.Mode(inputs({ aimHeld = true, scoped = true, reloading = true })) == "ads")
assert(CameraPolicy.Mode(inputs({ scoped = true })) == "hip", "scope needs aim held")

-- Smoothing is bounded and monotonic.
assert(CameraPolicy.Blend(0, 12) == 0)
assert(CameraPolicy.Blend(-1, 12) == 0)
local a, b = CameraPolicy.Blend(1 / 60, 12), CameraPolicy.Blend(1 / 30, 12)
assert(a > 0 and b > a and b < 1)

-- Config sanity: fire modes, one scoped blaster, sensible camera values.
local scoped = 0
for key, weapon in Combat.Weapons do
	local mode = (weapon :: any).fireMode
	assert(mode == "auto" or mode == "semi", key .. " fire mode")
	if (weapon :: any).scope then
		scoped += 1
	end
end
assert(scoped == 1 and (Combat.Weapons.NorthStar :: any).scope, "North Star is the scoped blaster")
local camera = Combat.Camera
assert(camera.SCOPE_FOV < camera.ADS_FOV and camera.ADS_FOV < 70, "zoom narrows the view")
assert(camera.ADS_RETICLE_SCALE > 0 and camera.ADS_RETICLE_SCALE < 1)
assert(#camera.SHOULDER_OFFSET == 3 and camera.SHOULDER_OFFSET[1] > 0, "right shoulder")
assert(Combat.ReloadIntentInterval > 0)
assert(camera.ADS_ZOOM < camera.HIP_ZOOM and camera.ADS_ZOOM >= 4, "ADS frames closer")

print("camera policy tests passed")
