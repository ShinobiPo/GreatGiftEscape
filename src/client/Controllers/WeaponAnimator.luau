--!strict
-- Two-handed R15 blaster animation for every armed character (client presentation only).
--
-- Each client poses all characters holding a GGE blaster: the blaster's pose is composed in UpperTorso
-- space (aim hold, equip raise, idle breathing, low ready, walk bob, recoil, reload sequence), then an
-- analytic two-bone solve places both arms on it by writing the arm joint Transforms (Motor6D, or the
-- AnimationConstraint joints of upgraded avatars) after the Animator runs. The right hand owns the grip; the left hand lands on the blaster's LeftHandIK, or its
-- ReloadIK cell while the server reloads it. Deterministic each frame (no IKControl convergence).
-- Animation joints are client-side only, so nothing here touches combat state.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Combat)
local Pose = require(Shared.Combat.WeaponPose)

local WeaponAnimator = {}

local hold = config.Hold
local rad = math.rad

export type Chain = { c0s: CFrame, c1s: CFrame, c0e: CFrame, c1e: CFrame, c0w: CFrame, c1w: CFrame }
export type Solved = {
	upper: CFrame,
	lower: CFrame,
	hand: CFrame,
	gap: number,
	shoulder: CFrame,
	elbow: CFrame,
	wrist: CFrame,
}

local function vec(values: { number }): Vector3
	return Vector3.new(values[1], values[2], values[3])
end

local function orth(v: Vector3, axis: Vector3, fallback: Vector3): Vector3
	local p = v - axis * v:Dot(axis)
	if p.Magnitude < 1e-3 then
		p = fallback - axis * fallback:Dot(axis)
	end
	return p.Unit
end

-- Rotation taking the local bone axis to `boneWorld`, with local +Z turned toward `twist`.
local function align(boneLocal: Vector3, boneWorld: Vector3, twist: Vector3): CFrame
	local yl = boneLocal.Unit
	local zl = orth(Vector3.zAxis, yl, Vector3.xAxis)
	local yw = boneWorld.Unit
	local zw = orth(twist, yw, Vector3.zAxis)
	local from = CFrame.fromMatrix(Vector3.zero, yl:Cross(zl), yl, zl)
	local to = CFrame.fromMatrix(Vector3.zero, yw:Cross(zw), yw, zw)
	return to * from:Inverse()
end

-- Hand frame from weapon-space numbers: position, the hand's +X and +Y axes.
local function handFrame(spec: any): CFrame
	local y = vec(spec.y).Unit
	local x = orth(vec(spec.x), y, Vector3.xAxis)
	return CFrame.fromMatrix(vec(spec.pos), x, y, x:Cross(y))
end
WeaponAnimator.RightHand = handFrame(hold.rightHand)
WeaponAnimator.LeftHand = handFrame(hold.leftHand)

-- Two-bone arm solve in UpperTorso space. `hand` is the wanted hand part CFrame, `pole` the side the
-- elbow bends toward, `shift` a small shoulder reach (protraction). Out-of-reach targets are clamped
-- along the reach line and reported as `gap` (studs).
function WeaponAnimator.Solve(chain: Chain, hand: CFrame, pole: Vector3, shift: Vector3): Solved
	local shoulderAt = shift + chain.c0s.Position
	local upperBone = chain.c0e.Position - chain.c1s.Position
	local lowerBone = chain.c0w.Position - chain.c1e.Position
	local l1, l2 = upperBone.Magnitude, lowerBone.Magnitude
	local wristAt = (hand * chain.c1w).Position
	local reach = wristAt - shoulderAt
	local distance = math.clamp(reach.Magnitude, math.abs(l1 - l2) + 1e-3, l1 + l2 - 1e-3)
	local dir = if reach.Magnitude > 1e-4 then reach.Unit else -Vector3.yAxis
	local wrist = shoulderAt + dir * distance
	local gap = (wrist - wristAt).Magnitude
	hand += wrist - wristAt
	local along = (l1 * l1 - l2 * l2 + distance * distance) / (2 * distance)
	local height = math.sqrt(math.max(l1 * l1 - along * along, 0))
	local bend = orth(pole, dir, -Vector3.zAxis)
	local elbowAt = shoulderAt + dir * along + bend * height
	local r1 = align(upperBone, elbowAt - shoulderAt, bend)
	local upper = CFrame.new(shoulderAt - r1 * chain.c1s.Position) * r1
	local r2 = align(lowerBone, wrist - elbowAt, hand.ZVector)
	local lower = CFrame.new(elbowAt - r2 * chain.c1e.Position) * r2
	return {
		upper = upper,
		lower = lower,
		hand = hand,
		gap = gap,
		shoulder = chain.c0s:Inverse() * upper * chain.c1s,
		elbow = (upper * chain.c0e):Inverse() * lower * chain.c1e,
		wrist = (lower * chain.c0w):Inverse() * hand * chain.c1w,
	}
end

export type Motion = {
	weapon: CFrame, -- blaster (Handle) in UpperTorso space
	support: Vector3, -- LeftHandIK in Handle space
	cell: Vector3?, -- ReloadIK in Handle space
	equip: number, -- seconds since equip
	sinceFire: number,
	recoil: number,
	reload: number?,
	bolt: number?, -- 0..1 while reloading
	bob: number, -- walk phase, nil-safe 0 when idle
	moving: boolean,
	now: number,
}

-- The blaster pose and both hand targets (UpperTorso space) for one frame.
function WeaponAnimator.Compose(m: Motion): (CFrame, CFrame, CFrame)
	-- Blasters with a far support point sit a little further back so the left arm still reaches it.
	local weapon = CFrame.new(0, 0, math.max(0, -m.support.Z - hold.supportReach)) * m.weapon
	local e = Pose.Equip(m.equip)
	local low = 1 - e
	weapon *= CFrame.new(0, -0.5 * low, 0.3 * low) * CFrame.Angles(rad(-55 * low), 0, 0)
	local ready = Pose.Ready(m.sinceFire) * (if m.moving then 0.4 else 1)
	weapon *= CFrame.new(0, -0.12 * ready, 0.06 * ready) * CFrame.Angles(rad(-9 * ready), rad(4 * ready), 0)
	weapon *= CFrame.new(0, math.sin(m.now * 1.7) * 0.014, 0) * CFrame.Angles(
		rad(math.sin(m.now * 0.85) * 0.6),
		rad(math.sin(m.now * 0.6) * 0.5),
		0
	)
	if m.moving then
		weapon *= CFrame.new(math.sin(m.bob) * 0.035, math.abs(math.cos(m.bob)) * 0.045, 0) * CFrame.Angles(
			0,
			0,
			rad(math.sin(m.bob) * 1.5)
		)
	end
	if m.recoil > 0 then
		weapon *= CFrame.new(0, m.recoil * 0.15, m.recoil) * CFrame.Angles(rad(m.recoil * 28), 0, 0)
	end
	local left = CFrame.new(m.support)
	if m.bolt then
		local reach, lift, draw = Pose.Bolt(m.bolt)
		local lever = Vector3.new(-0.24, 0.22 + 0.14 * lift, 0.28 + 0.34 * draw)
		left = CFrame.new(m.support:Lerp(lever, reach))
		weapon *= CFrame.Angles(rad(4 * lift), 0, rad(8 * reach))
	end
	if m.reload then
		local r = Pose.Reload(m.reload)
		weapon = CFrame.new(-r.inward, 0, 0.1 * r.inward) * weapon
		weapon *= CFrame.new(0, -r.drop - r.jolt * 0.03, -0.12 * r.rack) * CFrame.Angles(
			rad(r.pitch + 6 * r.rack),
			0,
			rad(r.roll)
		)
		if m.cell then
			left = CFrame.new(m.support:Lerp(m.cell, r.hand) - Vector3.new(0, r.pull, 0))
		end
	end
	return weapon, weapon * WeaponAnimator.RightHand, weapon * left * WeaponAnimator.LeftHand
end

-- Per-character joints, rebuilt when a character respawns. Both joint kinds expose Transform; their
-- rest frames are C0/C1 (Motor6D) or the two rig attachments (AnimationConstraint).
type Joint = Motor6D | AnimationConstraint
type Rig = {
	torso: BasePart,
	right: { Joint },
	left: { Joint },
	rightChain: Chain,
	leftChain: Chain,
}
type State = {
	tool: Tool?,
	equipAt: number,
	firedAt: number,
	recoil: number,
	reloadAt: number,
	boltAt: number?,
	bob: number,
}

local rigs: { [Model]: Rig | false } = setmetatable({}, { __mode = "k" }) :: any
local states: { [Model]: State } = setmetatable({}, { __mode = "k" }) :: any

local function motor(character: Model, part: string, name: string): Joint?
	local holder = character:FindFirstChild(part)
	local joint = holder and holder:FindFirstChild(name)
	if joint and joint:IsA("Motor6D") then
		return joint
	elseif joint and joint:IsA("AnimationConstraint") and joint.Attachment0 and joint.Attachment1 then
		return joint
	end
	return nil
end

local function rest(joint: Joint): (CFrame, CFrame)
	if joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	end
	local constraint = joint :: AnimationConstraint
	return (constraint.Attachment0 :: Attachment).CFrame, (constraint.Attachment1 :: Attachment).CFrame
end

local function chainOf(s: Joint, e: Joint, w: Joint): Chain
	local c0s, c1s = rest(s)
	local c0e, c1e = rest(e)
	local c0w, c1w = rest(w)
	return { c0s = c0s, c1s = c1s, c0e = c0e, c1e = c1e, c0w = c0w, c1w = c1w }
end

local function rigOf(character: Model): Rig?
	local cached = rigs[character]
	if cached ~= nil then
		return cached or nil
	end
	local torso = character:FindFirstChild("UpperTorso")
	local rs, re, rw =
		motor(character, "RightUpperArm", "RightShoulder"),
		motor(character, "RightLowerArm", "RightElbow"),
		motor(character, "RightHand", "RightWrist")
	local ls, le, lw =
		motor(character, "LeftUpperArm", "LeftShoulder"),
		motor(character, "LeftLowerArm", "LeftElbow"),
		motor(character, "LeftHand", "LeftWrist")
	if not (torso and torso:IsA("BasePart") and rs and re and rw and ls and le and lw) then
		return nil -- not loaded yet (retry next frame) or not R15
	end
	local rig: Rig = {
		torso = torso,
		right = { rs, re, rw },
		left = { ls, le, lw },
		rightChain = chainOf(rs, re, rw),
		leftChain = chainOf(ls, le, lw),
	}
	rigs[character] = rig
	return rig
end

local function stateOf(character: Model): State
	local state = states[character]
	if not state then
		state = { tool = nil, equipAt = 0, firedAt = -math.huge, recoil = 0, reloadAt = 0, bob = 0 }
		states[character] = state
	end
	return state
end

-- Recoil impulse for one shot (local prediction and other players' server shots).
function WeaponAnimator.Fire(character: Model?, recoil: number)
	if character then
		local state = stateOf(character)
		state.recoil = math.min(state.recoil + recoil, 0.45)
		state.firedAt = os.clock()
	end
end

function WeaponAnimator.Cycle(tool: Tool, character: Model)
	local state = stateOf(character)
	if state.tool == tool then
		state.boltAt = os.clock()
	end
end

local function attachment(handle: Instance, name: string): Vector3?
	local found = handle:FindFirstChild(name)
	return if found and found:IsA("Attachment") then found.Position else nil
end

local function animate(character: Model, dt: number, now: number)
	local tool = character:FindFirstChildOfClass("Tool")
	local key = tool and tool:GetAttribute("GGEWeapon")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local handle = tool and tool:FindFirstChild("Handle")
	if not tool or type(key) ~= "string" or not handle or not humanoid or humanoid.Health <= 0 then
		return
	end
	local rig = rigOf(character)
	local hand = character:FindFirstChild("RightHand")
	local grip = hand and hand:FindFirstChild("RightGrip")
	local support = attachment(handle, "LeftHandIK")
	if not rig or not grip or not grip:IsA("Weld") or not support then
		return
	end
	local state = stateOf(character)
	if state.tool ~= tool then
		state.tool, state.equipAt = tool, now
		state.firedAt = now
		state.boltAt = nil
	end
	local weapon = (config.Weapons :: any)[key]
	local reloading = tool:GetAttribute("Reloading") == true
	if reloading and state.reloadAt == 0 then
		state.reloadAt = now
		state.boltAt = nil
	elseif not reloading then
		state.reloadAt = 0
	end
	local moving = humanoid.MoveDirection.Magnitude > 0.1 and humanoid.FloorMaterial ~= Enum.Material.Air
	state.bob += if moving then dt * 9 else 0
	state.recoil = if state.recoil > 0.002 then state.recoil * math.exp(-dt * 15) else 0
	local duration = if weapon then weapon.reload else 1.6
	local base = CFrame.new(vec(hold.grip)) * CFrame.Angles(0, rad(hold.yawDegrees), 0)
	local _, rightTarget, leftTarget = WeaponAnimator.Compose({
		weapon = base,
		support = support,
		cell = attachment(handle, "ReloadIK"),
		equip = now - state.equipAt,
		sinceFire = now - state.firedAt,
		recoil = state.recoil,
		bolt = if not reloading and state.boltAt then now - state.boltAt else nil,
		reload = if reloading then math.clamp((now - state.reloadAt) / duration, 0, 1) else nil,
		bob = state.bob,
		moving = moving,
		now = now,
	})
	-- The grip weld holds the blaster where the right hand frame says (Handle = RightHand·C0·C1⁻¹).
	local c1 = WeaponAnimator.RightHand * grip.C0
	if grip.C1 ~= c1 then
		grip.C1 = c1
	end
	local right = WeaponAnimator.Solve(rig.rightChain, rightTarget, vec(hold.rightPole), vec(hold.rightReach))
	local left = WeaponAnimator.Solve(rig.leftChain, leftTarget, vec(hold.leftPole), vec(hold.leftReach))
	rig.right[1].Transform, rig.right[2].Transform, rig.right[3].Transform =
		right.shoulder, right.elbow, right.wrist
	rig.left[1].Transform, rig.left[2].Transform, rig.left[3].Transform =
		left.shoulder, left.elbow, left.wrist
end

function WeaponAnimator.Start()
	-- After the Animator writes this frame's Transforms, before the joints are solved and rendered.
	RunService.Stepped:Connect(function(_, dt: number)
		local camera = Workspace.CurrentCamera
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				character
				and root
				and root:IsA("BasePart")
				and (not camera or (camera.CFrame.Position - root.Position).Magnitude < hold.animateRange)
			then
				animate(character, dt, now)
			end
		end
	end)
	-- Respawned characters get a fresh rig cache entry.
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then
			rigs[player.Character] = nil
			states[player.Character] = nil
		end
	end)
end

return WeaponAnimator
