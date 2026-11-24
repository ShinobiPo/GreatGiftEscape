--!strict
-- Client-only presentation for the Christmas Coal Blasters: muzzle flash, coal tracers, impacts,
-- shield hit/break, hit markers, sounds, camera kick, weapon recoil, reload/equip motion and walk bob.
-- Nothing here affects damage, ammo, cadence or validation; the server stays authoritative.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Combat)
local Zones = require(Shared.World.Zones)

local WeaponFX = {}

local feedback = config.Feedback
local SHIELD_COLOR = Color3.fromRGB(128, 235, 244)
local HIT_COLOR = Color3.fromRGB(255, 210, 122)

local fxFolder: Folder? = nil
local function folder(): Folder
	local existing = fxFolder
	if existing and existing.Parent then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "GGEWeaponFX"
	created.Parent = Workspace
	fxFolder = created
	return created
end

local function fxPart(shape: Enum.PartType, size: Vector3, color: Color3, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = cframe
	part.Parent = folder()
	return part
end

local function rgb(values: { number }?): Color3
	return if values then Color3.fromRGB(values[1], values[2], values[3]) else Color3.new(1, 1, 1)
end

type SoundSpec = { id: string, volume: number, pitch: number, jitter: number?, length: number? }

local random = Random.new()
local function playSound(spec: SoundSpec?, position: Vector3?)
	if not spec then
		return
	end
	local camera = Workspace.CurrentCamera
	if position and camera and (camera.CFrame.Position - position).Magnitude > feedback.soundRange then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = spec.id
	sound.Volume = spec.volume
	sound.PlaybackSpeed = spec.pitch
		+ (if spec.jitter then random:NextNumber(-spec.jitter, spec.jitter) else 0)
	sound.RollOffMaxDistance = feedback.soundRange
	local carrier: Instance
	if position then
		local anchor = Instance.new("Attachment")
		anchor.WorldPosition = position
		anchor.Parent = Workspace.Terrain
		carrier = anchor
	else
		carrier = sound
	end
	sound.Parent = if position then carrier else game:GetService("SoundService")
	sound:Play()
	local life = (spec.length or 1.2) / math.max(sound.PlaybackSpeed, 0.1)
	if spec.length then
		task.delay(life, function()
			sound:Stop()
		end)
	end
	Debris:AddItem(carrier, life + 0.2)
end

-- Short-lived burst of neon chips flying outward from a point; the shape of the burst sells the weapon.
local function burst(
	position: Vector3,
	normal: Vector3,
	colors: { Color3 },
	count: number,
	size: number,
	speed: number
)
	for index = 1, count do
		local direction = (normal + random:NextUnitVector() * 0.9).Unit
		local chip = fxPart(
			Enum.PartType.Block,
			Vector3.one * size,
			colors[(index - 1) % #colors + 1],
			CFrame.new(position) * CFrame.Angles(random:NextNumber(0, 6.28), random:NextNumber(0, 6.28), 0)
		)
		local life = random:NextNumber(0.16, 0.26)
		TweenService:Create(chip, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = position + direction * speed * life,
			Size = Vector3.one * (size * 0.25),
			Transparency = 0.6,
		}):Play()
		Debris:AddItem(chip, life + 0.03)
	end
end

local function ring(position: Vector3, normal: Vector3, color: Color3, radius: number, life: number)
	local disc = fxPart(
		Enum.PartType.Cylinder,
		Vector3.new(0.05, radius * 0.4, radius * 0.4),
		color,
		CFrame.lookAt(position, position + normal) * CFrame.Angles(0, math.pi / 2, 0)
	)
	disc.Transparency = 0.25
	TweenService:Create(disc, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(disc, life + 0.03)
end

local function impact(kind: string, position: Vector3, normal: Vector3, visual: any)
	if kind == "snowflake" then
		ring(position, normal, rgb(visual.coal), 1.2, 0.22)
		burst(position, normal, { Color3.new(1, 1, 1), rgb(visual.coal) }, 6, 0.16, 14)
	elseif kind == "crumbs" then
		-- Two crumbs per pellet keeps a five-pellet blast under ~20 short-lived parts on mobile.
		burst(
			position,
			normal,
			{ Color3.fromRGB(168, 93, 43), rgb(visual.coal), Color3.fromRGB(255, 240, 219) },
			2,
			0.2,
			9
		)
	else
		burst(position, normal, { rgb(visual.coal), rgb(visual.glint) }, 3, 0.12, 7)
	end
end

-- Local weapon motion: base grip, walk bob, recoil and reload dip composed every frame on the
-- client's own RightGrip weld. Weld edits made by a client do not replicate, so others are unaffected.
type Motion = { recoil: number, reloadUntil: number, reloadStart: number, equipAt: number, kick: number }
local motion: Motion = { recoil = 0, reloadUntil = 0, reloadStart = 0, equipAt = 0, kick = 0 }

local function rightGrip(character: Model?): Weld?
	local hand = character and character:FindFirstChild("RightHand")
	local grip = hand and hand:FindFirstChild("RightGrip")
	return if grip and grip:IsA("Weld") then grip else nil
end

local hitGui: ScreenGui? = nil
local function hitMarker(kind: string?)
	local player = Players.LocalPlayer
	local gui = hitGui
	if not gui or not gui.Parent then
		local created = Instance.new("ScreenGui")
		created.Name = "GGEHitMarker"
		created.ResetOnSpawn = false
		created.IgnoreGuiInset = true
		created.DisplayOrder = 5
		created.Parent = player:WaitForChild("PlayerGui")
		hitGui = created
		gui = created
	end
	local root = gui :: ScreenGui
	local color = if kind == "shield" or kind == "break" then SHIELD_COLOR else HIT_COLOR
	local where = if UserInputService.MouseEnabled
		then UserInputService:GetMouseLocation()
		else (Workspace.CurrentCamera :: Camera).ViewportSize / 2
	local marker = Instance.new("Frame")
	marker.BackgroundTransparency = 1
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Position = UDim2.fromOffset(where.X, where.Y)
	marker.Size = UDim2.fromOffset(26, 26)
	marker.Rotation = 45
	for _, horizontal in { true, false } do
		local bar = Instance.new("Frame")
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = color
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = if horizontal then UDim2.new(1, 0, 0, 3) else UDim2.new(0, 3, 1, 0)
		bar.Parent = marker
	end
	marker.Parent = root
	local grow = if kind == "break" then 40 else 32
	TweenService:Create(marker, TweenInfo.new(0.22), { Size = UDim2.fromOffset(grow, grow) }):Play()
	for _, bar in marker:GetChildren() do
		TweenService:Create(bar, TweenInfo.new(0.22), { BackgroundTransparency = 1 }):Play()
	end
	Debris:AddItem(marker, 0.25)
end

-- Local shooter only: when the shot will clearly be accepted (ammo, not reloading, outside the
-- Outpost, no spawn protection), play the muzzle flash, sound, kick and recoil at once instead of
-- after the server round trip. The confirmed CombatShot then skips those parts for this shooter.
local predictedAt: { [string]: number } = {}

local function flashMuzzle(visual: any, handle: Instance?, emitter: Vector3)
	local flashPoints = { emitter }
	if visual.multiMuzzle and handle then
		for index = 1, 4 do
			local port = handle:FindFirstChild(string.format("MuzzleFX_%02d", index))
			if port and port:IsA("Attachment") and (port.WorldPosition - emitter).Magnitude < 2 then
				flashPoints[index] = port.WorldPosition
			end
		end
	end
	local alternate = visual.altGlint and random:NextNumber() < 0.5
	local glint = if alternate then rgb(visual.altGlint) else rgb(visual.glint)
	for _, point in flashPoints do
		local size = visual.flashSize / (if #flashPoints > 1 then 1.6 else 1)
		local flash = fxPart(Enum.PartType.Ball, Vector3.one * size, glint, CFrame.new(point))
		TweenService:Create(flash, TweenInfo.new(0.07), { Size = Vector3.one * size * 0.3, Transparency = 1 })
			:Play()
		Debris:AddItem(flash, 0.09)
	end
	local light = Instance.new("PointLight")
	light.Color = rgb(visual.coal)
	light.Brightness = visual.light
	light.Range = 8
	local lamp = fxPart(Enum.PartType.Ball, Vector3.one * 0.05, glint, CFrame.new(emitter))
	lamp.Transparency = 1
	light.Parent = lamp
	Debris:AddItem(lamp, 0.06)
end

function WeaponFX.Predict(tool: Tool, character: Model, rootPosition: Vector3)
	local key = tool:GetAttribute("GGEWeapon")
	local weapon = if type(key) == "string" then (config.Weapons :: any)[key] else nil
	local visual = weapon and (config.Visuals :: any)[weapon.visualId]
	local ammo = tool:GetAttribute("Ammo")
	if
		not visual
		or tool:GetAttribute("Reloading")
		or type(ammo) ~= "number"
		or ammo <= 0
		or character:FindFirstChild("GGESpawnProtection")
		or Zones.IsInSafeZone({ x = rootPosition.X, y = rootPosition.Y, z = rootPosition.Z })
	then
		return
	end
	local handle = tool:FindFirstChild("Handle")
	local muzzle = handle and handle:FindFirstChild("MuzzleFX")
	local emitter = if muzzle and muzzle:IsA("Attachment") then muzzle.WorldPosition else rootPosition
	predictedAt[weapon.visualId] = os.clock()
	flashMuzzle(visual, handle, emitter)
	playSound(visual.sound, emitter)
	motion.kick = math.min(motion.kick + visual.kick, feedback.maxKick)
	motion.recoil = math.max(motion.recoil, visual.recoil)
end

function WeaponFX.Shot(
	userId: number,
	visualId: string,
	origin: Vector3,
	endpoints: { Vector3 },
	hit: boolean,
	hitKind: string?
)
	local visual = (config.Visuals :: any)[visualId]
	if not visual then
		return
	end
	local player = Players.LocalPlayer
	local camera = Workspace.CurrentCamera
	local shooter = Players:GetPlayerByUserId(userId)
	local character = shooter and shooter.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle")

	-- Emit from the blaster's MuzzleFX when it is close to the server origin and not behind a wall.
	local emitter = origin
	local muzzle = handle and handle:FindFirstChild("MuzzleFX")
	if character and muzzle and muzzle:IsA("Attachment") then
		local offset = muzzle.WorldPosition - origin
		local ray = RaycastParams.new()
		ray.FilterType = Enum.RaycastFilterType.Exclude
		ray.FilterDescendantsInstances = { character }
		ray.RespectCanCollide = true
		if offset.Magnitude < 4 and not Workspace:Raycast(origin, offset, ray) then
			emitter = muzzle.WorldPosition
		end
	end

	-- Shots this client already presented locally skip the duplicate flash, sound, kick and recoil.
	local predicted = shooter == player and os.clock() - (predictedAt[visualId] or -math.huge) < 0.35
	local near = camera and (camera.CFrame.Position - origin).Magnitude < feedback.effectRange
	if near then
		-- Muzzle flash (one per emitter for the four-port Gingerbread Breaker) and a brief light.
		if not predicted then
			flashMuzzle(visual, handle, emitter)
		end

		-- Coal tracers travelling to each server endpoint, plus North Star's lingering bolt line.
		for _, finish in endpoints do
			local distance = (finish - emitter).Magnitude
			if distance > 0.1 then
				local flight = CFrame.lookAt(emitter, finish)
				local coal = fxPart(
					Enum.PartType.Block,
					Vector3.new(
						visual.tracerWidth,
						visual.tracerWidth,
						math.min(distance, visual.tracerLength)
					),
					if hit then Color3.fromRGB(255, 212, 112) else rgb(visual.coal),
					flight
				)
				local duration = math.clamp(distance / 850, 0.035, 0.11)
				TweenService:Create(
					coal,
					TweenInfo.new(duration, Enum.EasingStyle.Linear),
					{ CFrame = flight + (finish - emitter) }
				):Play()
				Debris:AddItem(coal, duration + 0.04)
				if visual.trail then
					local bolt = fxPart(
						Enum.PartType.Block,
						Vector3.new(0.07, 0.07, distance),
						rgb(visual.coal),
						CFrame.lookAt(emitter:Lerp(finish, 0.5), finish)
					)
					bolt.Transparency = 0.35
					TweenService:Create(
						bolt,
						TweenInfo.new(0.16),
						{ Transparency = 1, Size = Vector3.new(0.02, 0.02, distance) }
					):Play()
					Debris:AddItem(bolt, 0.18)
				end
				local normal = (emitter - finish).Unit
				task.delay(duration, function()
					if hitKind == "break" then
						ring(finish, normal, SHIELD_COLOR, 2, 0.3)
						burst(finish, normal, { SHIELD_COLOR, Color3.new(1, 1, 1) }, 8, 0.2, 16)
					elseif hitKind == "shield" and hit then
						ring(finish, normal, SHIELD_COLOR, 1.1, 0.18)
					else
						impact(visual.impact, finish, normal, visual)
					end
				end)
			end
		end
		if not predicted then
			playSound(visual.sound, emitter)
		end
		if hitKind == "break" then
			playSound(feedback.breakSound, endpoints[1])
		elseif hitKind == "shield" then
			playSound(feedback.shieldSound, endpoints[1])
		end
	end

	-- Local shooter: camera kick, weapon recoil and a hit marker coloured by what the hit landed on.
	if shooter == player then
		if not predicted then
			motion.kick = math.min(motion.kick + visual.kick, feedback.maxKick)
			motion.recoil = math.max(motion.recoil, visual.recoil)
		end
		if hit then
			hitMarker(hitKind)
			playSound(feedback.hitSound, nil)
		end
	end
end

function WeaponFX.Start()
	local player = Players.LocalPlayer
	local base: CFrame? = nil
	local baseGrip: Weld? = nil
	local bobTime = 0

	-- Equip / reload feedback for the local player's own blasters.
	local function bind(tool: Instance)
		if
			not tool:IsA("Tool")
			or tool:GetAttribute("GGEWeapon") == nil
			or tool:GetAttribute("GGEFxBound")
		then
			return
		end
		tool:SetAttribute("GGEFxBound", true)
		tool.Equipped:Connect(function()
			motion.equipAt = os.clock()
			playSound(feedback.equipSound, nil)
		end)
		tool:GetAttributeChangedSignal("Reloading"):Connect(function()
			if tool:GetAttribute("Reloading") and tool.Parent == player.Character then
				local key = tool:GetAttribute("GGEWeapon")
				local weapon = if type(key) == "string" then (config.Weapons :: any)[key] else nil
				motion.reloadStart = os.clock()
				motion.reloadUntil = os.clock() + (if weapon then weapon.reload else 1.5)
				playSound(feedback.reloadSound, nil)
			end
		end)
	end
	local function watch(container: Instance)
		container.ChildAdded:Connect(bind)
		for _, item in container:GetChildren() do
			bind(item)
		end
	end
	player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			watch(child)
		end
	end)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		watch(backpack)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end

	-- Camera kick: decays quickly (no shake). The default camera keeps whatever rotation it is given,
	-- so only the change since the last frame is applied; the net offset returns to zero (no aim drift).
	local applied = 0
	RunService:BindToRenderStep("GGEWeaponKick", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local camera = Workspace.CurrentCamera
		motion.kick = if motion.kick > 0.01 then motion.kick * math.exp(-dt * 18) else 0
		local delta = motion.kick - applied
		if camera and math.abs(delta) > 1e-4 then
			camera.CFrame *= CFrame.Angles(math.rad(delta), 0, 0)
		end
		applied = motion.kick
	end)

	-- Aim: with a blaster out, the local upper body pitches toward the camera so the muzzle follows
	-- the aim (Waist C0 edits are local; other players see the replicated two-handed hold).
	local waist: Motor6D? = nil
	local waistBase: CFrame? = nil
	local function aimPose(character: Model?, armed: boolean)
		local torso = character and character:FindFirstChild("UpperTorso")
		local joint = torso and torso:FindFirstChild("Waist")
		if not joint or not joint:IsA("Motor6D") then
			return
		end
		if joint ~= waist then
			waist, waistBase = joint, joint.C0
		end
		local base = waistBase :: CFrame
		local camera = Workspace.CurrentCamera
		if armed and camera then
			local pitch = math.clamp(math.asin(camera.CFrame.LookVector.Y), -0.8, 0.8)
			joint.C0 = base * CFrame.Angles(pitch * 0.55, 0, 0)
		elseif joint.C0 ~= base then
			joint.C0 = base
		end
	end

	-- Weapon motion composed on the local RightGrip weld.
	RunService.RenderStepped:Connect(function(dt: number)
		local character = player.Character
		local armedTool = character and character:FindFirstChildOfClass("Tool")
		aimPose(character, armedTool ~= nil and armedTool:GetAttribute("GGEWeapon") ~= nil)
		local grip = rightGrip(character)
		if grip ~= baseGrip then
			baseGrip = grip
			base = if grip then grip.C1 else nil
		end
		local original = base
		if not grip or not original then
			return
		end
		local now = os.clock()
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local moving = humanoid
			and humanoid.MoveDirection.Magnitude > 0.1
			and humanoid.FloorMaterial ~= Enum.Material.Air
		bobTime += if moving then dt * 9 else 0
		local bob = if moving then feedback.bobAmplitude else 0
		local offset = CFrame.new(math.sin(bobTime) * bob * 0.5, math.abs(math.cos(bobTime)) * bob, 0)
		if not moving then
			-- Idle: a slow, small breathing sway.
			offset *= CFrame.new(0, math.sin(now * 1.8) * 0.012, 0) * CFrame.Angles(
				math.rad(math.sin(now * 0.9) * 0.6),
				0,
				0
			)
		end
		-- Recoil pushes the blaster back toward the hand, then settles.
		if motion.recoil > 0.001 then
			offset *= CFrame.new(0, 0, -motion.recoil)
			motion.recoil *= math.exp(-dt * 16)
		end
		-- Reload: dip and roll the blaster, then return, over the server reload time.
		if now < motion.reloadUntil then
			local span = math.max(motion.reloadUntil - motion.reloadStart, 0.01)
			local t = (now - motion.reloadStart) / span
			local amount = math.sin(math.clamp(t, 0, 1) * math.pi)
			offset *= CFrame.Angles(math.rad(-28 * amount), 0, math.rad(18 * amount))
		end
		-- Equip: a short raise from below.
		local equipT = (now - motion.equipAt) / 0.22
		if equipT < 1 then
			offset *= CFrame.new(0, 0, (1 - equipT) * 0.35) * CFrame.Angles(
				math.rad(-20 * (1 - equipT)),
				0,
				0
			)
		end
		grip.C1 = original * offset
	end)
end

return WeaponFX
