--!strict
-- Pure sprint/crouch rules shared by the server (speed, spread) and the client (input). No Instances.

local StancePolicy = {}

export type Stance = "none" | "sprint" | "crouch"

function StancePolicy.Valid(value: unknown): boolean
	return value == "none" or value == "sprint" or value == "crouch"
end

-- The stance attribute stored on a character (nil means standing).
function StancePolicy.Read(value: unknown): Stance
	if value == "sprint" or value == "crouch" then
		return value
	end
	return "none"
end

-- Walk speed after the stance. Sprint never reaches the movement guard's cap (one stud/s margin), and
-- never turns a carry or shield slow-down into a speed-up beyond that cap.
function StancePolicy.Speed(base: number, stance: Stance, settings: { [string]: number }, cap: number): number
	if stance == "sprint" then
		return math.min(base * settings.SPRINT_MULTIPLIER, cap - 1)
	elseif stance == "crouch" then
		return base * settings.CROUCH_MULTIPLIER
	end
	return base
end

function StancePolicy.Spread(degrees: number, stance: Stance, settings: { [string]: number }): number
	return if stance == "crouch" then degrees * settings.CROUCH_SPREAD else degrees
end

-- Client input: what to request this frame. Aiming, firing or standing still ends a sprint.
function StancePolicy.Desired(
	current: Stance,
	inputs: {
		sprintHeld: boolean,
		aiming: boolean,
		firing: boolean,
		moving: boolean,
		alive: boolean,
	}
): Stance
	if not inputs.alive then
		return "none"
	end
	if
		current == "sprint" and (not inputs.sprintHeld or inputs.aiming or inputs.firing or not inputs.moving)
	then
		return "none"
	end
	if
		current ~= "sprint"
		and inputs.sprintHeld
		and inputs.moving
		and not inputs.aiming
		and not inputs.firing
	then
		return "sprint"
	end
	return current
end

return StancePolicy
