--!strict
-- Pure timeline curves for the two-handed blaster animation (no Instances, unit-testable).
-- Client/Controllers/WeaponAnimator turns these numbers into the blaster pose in UpperTorso space and
-- solves both arms onto it. Every curve returns to the neutral aim hold (all zeros) at its ends.

local WeaponPose = {}

WeaponPose.EQUIP_SECONDS = 0.32
WeaponPose.READY_AFTER = 3.5 -- seconds without firing before the blaster relaxes to a low ready

export type ReloadFrame = {
	roll: number, -- degrees, blaster rolled toward the body to show the gift cell
	pitch: number, -- degrees, muzzle up
	drop: number, -- studs lowered
	inward: number, -- studs toward the body centre, so the left hand reaches the cell
	hand: number, -- 0 = left hand on LeftHandIK, 1 = on ReloadIK (the cell)
	pull: number, -- studs the left hand draws the cell out (down) before seating it again
	jolt: number, -- 0..1 slap impulse when the cell seats
	rack: number, -- 0..1 "ready" snap after the cell is seated
}

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 0 before `a`, eased to 1 at `b`.
local function window(t: number, a: number, b: number): number
	return smooth((t - a) / (b - a))
end

-- Equip raise: 0 (lowered, muzzle down) → 1 (aim hold), with a small settle overshoot.
function WeaponPose.Equip(elapsed: number): number
	local t = math.clamp(elapsed / WeaponPose.EQUIP_SECONDS, 0, 1)
	local eased = 1 - (1 - t) ^ 3
	return eased + math.sin(t * math.pi) * 0.06 * t
end

-- Reload sequence over normalized time t (0..1) of the server reload duration:
-- 1 empty/start: tilt in, left hand to the cell → 2 mag out: draw it clearly clear of the blaster →
-- 3 mag in: seat it with a slap → 4 ready: hand back, tilt out and a short forward rack.
function WeaponPose.Reload(t: number): ReloadFrame
	local tilt = window(t, 0, 0.16) - window(t, 0.84, 1)
	local hand = window(t, 0.06, 0.26) - window(t, 0.76, 0.92)
	local pull = window(t, 0.26, 0.4) - window(t, 0.48, 0.6)
	local jolt = math.max(0, 1 - math.abs(t - 0.62) / 0.06)
	local rack = window(t, 0.86, 0.92) - window(t, 0.92, 1)
	return {
		roll = 34 * tilt,
		pitch = 10 * tilt + 3 * jolt,
		drop = 0.2 * tilt,
		inward = 0.35 * tilt,
		hand = hand,
		pull = 0.55 * pull,
		jolt = jolt,
		rack = rack,
	}
end

-- Lift, draw, close and lower the bolt over a short cycle after the recoil settles.
function WeaponPose.Bolt(elapsed: number): (number, number, number)
	local reach = window(elapsed, 0.09, 0.22) - window(elapsed, 0.50, 0.65)
	local lift = window(elapsed, 0.19, 0.27) - window(elapsed, 0.43, 0.53)
	local draw = window(elapsed, 0.26, 0.36) - window(elapsed, 0.37, 0.46)
	return reach, lift, draw
end

-- Idle relax toward a low ready after a while without firing (0 = aim hold, 1 = low ready).
function WeaponPose.Ready(sinceFire: number): number
	return window(sinceFire, WeaponPose.READY_AFTER, WeaponPose.READY_AFTER + 0.6)
end

return WeaponPose
