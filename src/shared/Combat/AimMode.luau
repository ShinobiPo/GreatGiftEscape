--!strict
-- Pure input policy shared by every client aiming surface.
local AimMode = {}

function AimMode.UsesCenter(lastInput: string, mouseEnabled: boolean, lockedCenter: boolean): boolean
	return lockedCenter
		or not mouseEnabled
		or lastInput == "Touch"
		or string.sub(lastInput, 1, 7) == "Gamepad"
end

return AimMode
