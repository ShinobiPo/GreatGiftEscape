--!strict

local StancePolicy = require("../src/shared/Combat/StancePolicy")
local Combat = require("../src/shared/Config/Combat")
local Movement = require("../src/shared/Config/Movement")

local settings = Combat.Stance :: any
local cap = Movement.MAX_HORIZONTAL_SPEED

assert(StancePolicy.Valid("none") and StancePolicy.Valid("sprint") and StancePolicy.Valid("crouch"))
assert(not StancePolicy.Valid("fly") and not StancePolicy.Valid(nil) and not StancePolicy.Valid(1))
assert(StancePolicy.Read(nil) == "none" and StancePolicy.Read("hack") == "none")
assert(StancePolicy.Read("crouch") == "crouch")

-- Sprint stays under the movement guard cap, even from a fast base speed.
assert(StancePolicy.Speed(16, "sprint", settings, cap) > 16)
assert(StancePolicy.Speed(16, "sprint", settings, cap) <= cap - 1)
assert(StancePolicy.Speed(cap, "sprint", settings, cap) <= cap - 1)
assert(StancePolicy.Speed(16, "crouch", settings, cap) < 16)
assert(StancePolicy.Speed(13, "none", settings, cap) == 13)

-- Crouch tightens pellet spread; other stances leave it.
assert(StancePolicy.Spread(4, "crouch", settings) < 4)
assert(StancePolicy.Spread(4, "sprint", settings) == 4)

-- Client desire: aim, fire, release or stopping ends a sprint; crouch persists until toggled.
local base = { sprintHeld = true, aiming = false, firing = false, moving = true, alive = true }
local function with(overrides: { [string]: any })
	local copy = table.clone(base)
	for key, value in overrides do
		(copy :: any)[key] = value
	end
	return copy
end
assert(StancePolicy.Desired("none", base) == "sprint")
assert(StancePolicy.Desired("sprint", with({ aiming = true })) == "none")
assert(StancePolicy.Desired("sprint", with({ firing = true })) == "none")
assert(StancePolicy.Desired("sprint", with({ moving = false })) == "none")
assert(StancePolicy.Desired("sprint", with({ sprintHeld = false })) == "none")
assert(StancePolicy.Desired("crouch", with({ sprintHeld = false })) == "crouch")
assert(StancePolicy.Desired("crouch", with({ alive = false })) == "none")
assert(StancePolicy.Desired("none", with({ moving = false })) == "none")

print("stance-policy: ok")
