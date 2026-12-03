--!strict
-- Client-only presentation for the Christmas Coal Blasters: muzzle flash, coal tracers, impacts,
-- shield hit/break, hit markers, sounds, camera kick, aim pitch and equip/reload sounds. Blaster motion: WeaponAnimator.
-- Nothing here affects damage, ammo, cadence or validation; the server stays authoritative.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Combat)
local Zones = require(Shared.World.Zones)
local WeaponAnimator = require(script.Parent.WeaponAnimator)
local AimPoint = require(script.Parent.AimPoint)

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

-- Camera kick for the local shooter (the blaster's own motion lives in WeaponAnimator).
local motion = { kick = 0 }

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
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local where = AimPoint.ScreenPoint(camera)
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

-- Server-confirmed hit presentation. Every nearby client sees the target flash (red on health, cyan
-- on shield); only the shooter sees the damage number, a short target health bar and the shield-break pop.
local numbers = config.DamageNumbers
local BREAK_COLOR = Color3.fromRGB(96, 214, 255)
local HEALTH_RED = Color3.fromRGB(232, 58, 70)
local function flashTarget(model: Model, kind: string)
	local villain = model:GetAttribute("GGE_Villain") == true
	local duration = if villain then 0.28 else 0.2
	local highlight = Instance.new("Highlight")
	highlight.Name = "GGEHitFlash"
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	local healthColor = if villain then Color3.fromRGB(255, 157, 83) else HEALTH_RED
	highlight.FillColor = if kind == "health" then healthColor else SHIELD_COLOR
	highlight.OutlineColor = highlight.FillColor
	highlight.FillTransparency = 0.35
	highlight.OutlineTransparency = 0.2
	highlight.Adornee = model
	highlight.Parent = folder()
	TweenService:Create(highlight, TweenInfo.new(duration), { FillTransparency = 1, OutlineTransparency = 1 })
		:Play()
	Debris:AddItem(highlight, duration + 0.02)
end

-- Cracked-glass shards flying outward from a broken shield.
local function shatter(position: Vector3)
	for _ = 1, 10 do
		local direction = random:NextUnitVector()
		local shard = fxPart(
			Enum.PartType.Block,
			Vector3.new(0.08, random:NextNumber(0.5, 1.1), random:NextNumber(0.3, 0.6)),
			BREAK_COLOR,
			CFrame.new(position + direction * 0.8)
				* CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)
		)
		shard.Transparency = 0.15
		TweenService:Create(shard, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = shard.CFrame + direction * 4,
			Transparency = 1,
		}):Play()
		Debris:AddItem(shard, 0.37)
	end
end

-- Damage numbers and the target health bar are screen-space labels in one overlay above the scope
-- (DisplayOrder 7), projected onto the target's head every frame. Unlike BillboardGuis they stay readable
-- through the scope lens and at any zoom.
local overlayGui: ScreenGui? = nil
local function overlay(): ScreenGui
	local existing = overlayGui
	if existing and existing.Parent then
		return existing
	end
	local created = Instance.new("ScreenGui")
	created.Name = "GGEDamage"
	created.IgnoreGuiInset = true
	created.ResetOnSpawn = false
	created.DisplayOrder = 7
	created.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	overlayGui = created
	return created
end

type Tracked = { frame: GuiObject, head: BasePart, height: number, rise: number, born: number, life: number }
local tracked: { Tracked } = {}
local function track(frame: GuiObject, head: BasePart, height: number, rise: number, life: number): Tracked
	local entry = { frame = frame, head = head, height = height, rise = rise, born = os.clock(), life = life }
	table.insert(tracked, entry)
	return entry
end

-- Called every frame from Start: follow the target, hide behind the camera, drop expired entries.
local function placeOverlay()
	local camera = Workspace.CurrentCamera
	local now = os.clock()
	for index = #tracked, 1, -1 do
		local entry = tracked[index]
		local age = now - entry.born
		if age >= entry.life or not entry.head.Parent or not entry.frame.Parent then
			entry.frame:Destroy()
			table.remove(tracked, index)
		elseif camera then
			local world = entry.head.Position
				+ Vector3.new(0, entry.height + entry.rise * math.min(age / entry.life, 1), 0)
			local point, visible = camera:WorldToViewportPoint(world)
			entry.frame.Visible = visible
			entry.frame.Position = UDim2.fromOffset(point.X, point.Y)
		end
	end
end

local bars: { [Model]: { entry: Tracked, fill: Frame } } = {}
local function healthBar(model: Model, head: BasePart)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local bar = bars[model]
	if not bar or not bar.entry.frame.Parent then
		local backing = Instance.new("Frame")
		backing.Name = "GGETargetBar"
		backing.AnchorPoint = Vector2.new(0.5, 0.5)
		backing.Size = UDim2.fromOffset(78, 8)
		backing.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
		backing.BackgroundTransparency = 0.25
		backing.BorderSizePixel = 0
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = HEALTH_RED
		fill.BorderSizePixel = 0
		fill.Parent = backing
		backing.Parent = overlay()
		bar = { entry = track(backing, head, 2.4, 0, numbers.BAR_SECONDS), fill = fill }
		bars[model] = bar
	end
	local current = bar :: { entry: Tracked, fill: Frame }
	current.fill.Size =
		UDim2.fromScale(math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1), 1)
	-- Each hit keeps the bar up for another BAR_SECONDS.
	current.entry.born = os.clock()
end

local HEADSHOT_COLOR = Color3.fromRGB(255, 128, 64)
local function damageNumber(head: BasePart, amount: number, kind: string, headshot: boolean)
	local label = Instance.new("TextLabel")
	label.Name = "GGEDamageNumber"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Size = if headshot then UDim2.fromOffset(120, 52) else UDim2.fromOffset(90, 40)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = tostring(amount)
	label.TextColor3 = if headshot
		then HEADSHOT_COLOR
		elseif kind == "health" then Color3.fromRGB(255, 226, 92)
		else SHIELD_COLOR
	label.TextStrokeColor3 = Color3.fromRGB(17, 28, 43)
	label.TextStrokeTransparency = 0
	local scale = Instance.new("UIScale")
	scale.Scale = 1.35
	scale.Parent = label
	label.Parent = overlay()
	track(label, head, 3.4, numbers.RISE, numbers.LIFETIME)
	TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
	local fade = TweenInfo.new(
		numbers.LIFETIME * 0.4,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.In,
		0,
		false,
		numbers.LIFETIME * 0.6
	)
	TweenService:Create(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local function breakPop()
	local gui = hitGui
	local camera = Workspace.CurrentCamera
	if not gui or not camera then
		return
	end
	local where = AimPoint.ScreenPoint(camera)
	local label = Instance.new("TextLabel")
	label.Name = "ShieldBroken"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.fromOffset(where.X, where.Y + 34)
	label.Size = UDim2.fromOffset(180, 22)
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 20
	label.Text = "SHIELD BROKEN"
	label.TextColor3 = BREAK_COLOR
	label.TextStrokeColor3 = Color3.fromRGB(17, 28, 43)
	label.TextStrokeTransparency = 0
	label.Parent = gui
	local fade = TweenInfo.new(0.6, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.35)
	TweenService:Create(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(label, 1)
end

local function confirmedHits(hits: unknown, mine: boolean, near: boolean)
	if type(hits) ~= "table" then
		return -- an older server (v1 contract) sends no per-target results
	end
	for _, entry in hits :: { any } do
		if type(entry) ~= "table" then
			continue
		end
		local model, amount, kind = entry.target, entry.damage, entry.kind
		if
			typeof(model) == "Instance"
			and model:IsA("Model")
			and type(amount) == "number"
			and type(kind) == "string"
		then
			local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
			if near then
				flashTarget(model, kind)
			end
			if head and head:IsA("BasePart") then
				if kind == "break" and near then
					shatter(head.Position)
				end
				if mine then
					damageNumber(head, amount, kind, entry.headshot == true)
					healthBar(model, head)
					if kind == "break" then
						breakPop()
					end
				end
			end
		end
	end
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
	WeaponAnimator.Fire(character, visual.recoil)
end

function WeaponFX.Shot(
	userId: number,
	visualId: string,
	origin: Vector3,
	endpoints: { Vector3 },
	hit: boolean,
	hitKind: string?,
	hits: unknown?,
	impacts: { { normal: Vector3, kind: string } }?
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
	-- Other players' blasters recoil in their hands too (WeaponAnimator poses every armed character).
	if shooter ~= player then
		WeaponAnimator.Fire(character, visual.recoil)
	end
	local near = camera and (camera.CFrame.Position - origin).Magnitude < feedback.effectRange
	if visual.cycleSound and character and tool and tool:GetAttribute("GGEWeapon") == "NorthStar" then
		WeaponAnimator.Cycle(tool, character)
		if near then
			task.delay(0.25, function()
				if tool.Parent == character and not tool:GetAttribute("Reloading") then
					playSound(visual.cycleSound, emitter)
				end
			end)
		end
	end
	if near then
		-- Muzzle flash (one per emitter for the four-port Gingerbread Breaker) and a brief light.
		if not predicted then
			flashMuzzle(visual, handle, emitter)
		end

		-- Coal tracers travelling to each server endpoint, plus North Star's lingering bolt line.
		for index, finish in endpoints do
			local distance = (finish - emitter).Magnitude
			if distance > 0.1 then
				local length = math.min(distance, visual.tracerLength)
				local flight = CFrame.lookAt(emitter, finish)
				local coal = fxPart(
					Enum.PartType.Block,
					Vector3.new(
						visual.tracerWidth,
						visual.tracerWidth,
						length
					),
					rgb(visual.coal),
					flight * CFrame.new(0, 0, length / 2)
				)
				local duration = math.clamp(distance / 850, 0.035, 0.11)
				TweenService:Create(
					coal,
					TweenInfo.new(duration, Enum.EasingStyle.Linear),
					{ CFrame = (flight + (finish - emitter)) * CFrame.new(0, 0, length / 2) }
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
				local contact = impacts and impacts[index]
				if not contact or contact.normal == Vector3.zero then
					continue
				end
				local normal = contact.normal
				task.delay(duration, function()
					if contact.kind == "break" then
						ring(finish, normal, SHIELD_COLOR, 2, 0.3)
						burst(finish, normal, { SHIELD_COLOR, Color3.new(1, 1, 1) }, 8, 0.2, 16)
					elseif contact.kind == "shield" then
						ring(finish, normal, SHIELD_COLOR, 1.1, 0.18)
					elseif contact.kind == "health" then
						burst(finish, normal, { rgb(visual.coal), Color3.new(1, 1, 1) }, 4, 0.14, 12)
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

	-- Target flashes and (for the shooter) damage numbers, just after the tracer lands.
	task.delay(0.05, confirmedHits, hits, shooter == player, near == true)

	-- Local shooter: camera kick, weapon recoil and a hit marker coloured by what the hit landed on.
	if shooter == player then
		if not predicted then
			motion.kick = math.min(motion.kick + visual.kick, feedback.maxKick)
			WeaponAnimator.Fire(character, visual.recoil)
		end
		if hit then
			hitMarker(hitKind)
			playSound(feedback.hitSound, nil)
		end
	end
end

function WeaponFX.Start()
	local player = Players.LocalPlayer
	-- Equip / reload sounds for the local player's own blasters (the motion is WeaponAnimator's).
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
			playSound(feedback.equipSound, nil)
		end)
		-- Reload: start, mag out, mag in (seat) and ready clicks on the WeaponPose timeline.
		local reloads = 0
		tool:GetAttributeChangedSignal("Reloading"):Connect(function()
			reloads += 1
			if not tool:GetAttribute("Reloading") or tool.Parent ~= player.Character then
				return
			end
			playSound(feedback.reloadSound, nil)
			local key = tool:GetAttribute("GGEWeapon")
			local weapon = if type(key) == "string" then (config.Weapons :: any)[key] else nil
			local duration = if weapon then weapon.reload else 1.6
			local token = reloads
			for _, cue in { { 0.34, 1.5 }, { 0.62, 0.75 }, { 0.92, 1.15 } } do
				task.delay(duration * cue[1], function()
					if
						reloads == token
						and tool:GetAttribute("Reloading")
						and tool.Parent == player.Character
					then
						local spec = feedback.equipSound
						playSound({ id = spec.id, volume = spec.volume, pitch = cue[2] }, nil)
					end
				end)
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
		local rest = waistBase :: CFrame
		local camera = Workspace.CurrentCamera
		if armed and camera then
			local pitch = math.clamp(math.asin(camera.CFrame.LookVector.Y), -0.8, 0.8)
			joint.C0 = rest * CFrame.Angles(pitch * 0.55, 0, 0)
		elseif joint.C0 ~= rest then
			joint.C0 = rest
		end
	end

	RunService.RenderStepped:Connect(placeOverlay)

	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local armedTool = character and character:FindFirstChildOfClass("Tool")
		aimPose(character, armedTool ~= nil and armedTool:GetAttribute("GGEWeapon") ~= nil)
	end)
end

return WeaponFX
