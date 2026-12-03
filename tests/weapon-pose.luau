--!strict

local Combat = require("../src/shared/Config/Combat")
local Pose = require("../src/shared/Combat/WeaponPose")

local function near(a: number, b: number, tolerance: number?): boolean
	return math.abs(a - b) <= (tolerance or 1e-6)
end

-- Reload starts and ends at the neutral aim hold, so the blaster never pops between states.
for _, t in { 0, 1 } do
	local frame = Pose.Reload(t)
	assert(near(frame.roll, 0) and near(frame.drop, 0) and near(frame.inward, 0), "reload neutral at " .. t)
	assert(near(frame.hand, 0) and near(frame.pull, 0) and near(frame.jolt, 0), "left hand home at " .. t)
end

-- Mid-reload the left hand is on the gift cell, the cell is drawn out and seated, and the slap lands once.
assert(near(Pose.Reload(0.5).hand, 1), "left hand on the cell mid-reload")
assert(Pose.Reload(0.45).pull > 0.45, "cell drawn clearly out")
assert(near(Pose.Reload(0.92).rack, 1), "ready rack after the seat")
assert(near(Pose.Reload(0).rack, 0) and near(Pose.Reload(1).rack, 0), "rack returns to the hold")
assert(near(Pose.Reload(0.62).pull, 0, 1e-3), "cell seated before the slap")
assert(near(Pose.Reload(0.62).jolt, 1), "slap at the seat")
local slaps = 0
for step = 0, 200 do
	if Pose.Reload(step / 200).jolt > 0.99 then
		slaps += 1
	end
end
assert(slaps >= 1 and slaps <= 3, "one slap")

-- Every curve is continuous (no frame-to-frame jump bigger than a smooth step allows).
local previous = Pose.Reload(0)
for step = 1, 400 do
	local frame = Pose.Reload(step / 400)
	assert(math.abs(frame.roll - previous.roll) < 1.5, "roll continuous")
	assert(math.abs(frame.hand - previous.hand) < 0.05, "hand continuous")
	previous = frame
end

-- Equip raises from lowered to the aim hold in EQUIP_SECONDS and stays there.
assert(near(Pose.Equip(0), 0), "equip starts lowered")
assert(near(Pose.Equip(Pose.EQUIP_SECONDS), 1), "equip ends at the hold")
assert(near(Pose.Equip(5), 1), "equip holds")
assert(Pose.Equip(Pose.EQUIP_SECONDS * 0.5) > 0.6, "equip is quick")

-- Low ready only after a pause in firing.
assert(near(Pose.Ready(0), 0) and near(Pose.Ready(Pose.READY_AFTER), 0), "aim hold while fighting")
assert(near(Pose.Ready(Pose.READY_AFTER + 1), 1), "relaxed after a pause")

-- Hold config is complete and sane for the animator.
local hold = Combat.Hold
for _, key in { "grip", "rightPole", "leftPole", "rightReach", "leftReach" } do
	assert(#(hold :: any)[key] == 3, key)
end
for _, hand in { hold.rightHand, hold.leftHand } do
	assert(#hand.pos == 3 and #hand.x == 3 and #hand.y == 3, "hand frame")
end
assert(hold.grip[3] < 0, "blaster held in front of the torso")
assert(hold.animateRange > 50 and hold.supportReach > 0.3, "animator ranges")

for _, time in { 0, Combat.Weapons.NorthStar.interval } do
	local reach, lift, draw = Pose.Bolt(time)
	assert(near(reach, 0) and near(lift, 0) and near(draw, 0), "bolt returns to aim hold")
end
local _, lifted, opening = Pose.Bolt(0.28)
local reach, _, open = Pose.Bolt(0.36)
assert(near(lifted, 1) and opening < open, "lift before drawing the bolt")
assert(near(reach, 1) and near(open, 1), "bolt reaches full travel")

print("weapon pose tests passed")
