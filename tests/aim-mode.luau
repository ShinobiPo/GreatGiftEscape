--!strict
local AimMode = require("../src/shared/Combat/AimMode")

assert(not AimMode.UsesCenter("MouseMovement", true, false), "desktop pointer")
assert(not AimMode.UsesCenter("Keyboard", true, false), "desktop keyboard")
assert(AimMode.UsesCenter("MouseMovement", true, true), "locked camera")
assert(AimMode.UsesCenter("Touch", true, false), "hybrid touch")
assert(AimMode.UsesCenter("Gamepad1", true, false), "controller with mouse attached")
assert(AimMode.UsesCenter("Gamepad8", true, false), "alternate controller")
assert(AimMode.UsesCenter("Keyboard", false, false), "no pointer available")
assert(not AimMode.UsesCenter("MouseButton1", true, false), "back to desktop pointer")

print("aim mode tests passed")
