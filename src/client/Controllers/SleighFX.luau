--!strict
-- Santa's extraction sleigh (client presentation only). Each landing beacon in Workspace.ExtractionBeacons
-- carries server attributes: SleighChannels (players extracting there), SleighArriveAt (server time the
-- sleigh was called) and SleighDelivered (completed extractions). Every client animates the same story:
-- approach → hover → elf drops down for the gifts and climbs back → delivery sparkle → departure.
-- Gift banking is entirely server-side (ExtractionService); nothing here grants rewards.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local extraction = require(Shared.Config.Extraction)

local SleighFX = {}

local HOVER_HEIGHT = 13
local APPROACH_DISTANCE = 70
local DEPART_SECONDS = 2.2
local BELL = { id = "rbxasset://sounds/volume_slider.ogg", volume = 0.5 }

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: Enum.PartType?,
	neon: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p:SetAttribute("Offset", offset)
	p.Parent = parent
	return p
end

local RED, GOLD, PINE = Color3.fromHex("B51D2C"), Color3.fromHex("E9B648"), Color3.fromHex("18583F")
local SNOW, BROWN, TAN = Color3.fromHex("F6F1E8"), Color3.fromHex("6B4428"), Color3.fromHex("C9A27A")
local SKIN = Color3.fromHex("F1C9A5")

-- Original toy-style sleigh built from parts; offsets are relative to the rig's CFrame (-Z = forward).
local function buildSleigh(): (Model, Model)
	local model = Instance.new("Model")
	model.Name = "SantaSleigh"
	part(model, "Body", Vector3.new(4, 2, 5), CFrame.new(0, 0, 0), RED)
	part(
		model,
		"Front",
		Vector3.new(4, 2.6, 1),
		CFrame.new(0, 0.9, -2.8) * CFrame.Angles(math.rad(-25), 0, 0),
		RED
	)
	part(model, "Trim", Vector3.new(4.1, 0.3, 5.1), CFrame.new(0, 1.05, 0), GOLD)
	part(model, "Seat", Vector3.new(3.6, 1.2, 1.2), CFrame.new(0, 1.2, 1.6), PINE)
	part(model, "Sack", Vector3.new(2.2, 2.2, 2.2), CFrame.new(0, 1.9, 1.9), BROWN, Enum.PartType.Ball)
	for _, x in { -1.6, 1.6 } do
		part(model, "Runner", Vector3.new(0.3, 0.3, 6.4), CFrame.new(x, -1.5, -0.3), GOLD)
		part(model, "RunnerTip", Vector3.new(0.3, 1.2, 0.3), CFrame.new(x, -0.9, -3.4), GOLD)
	end
	-- Santa: red coat, white beard, red hat.
	part(model, "Santa", Vector3.new(1.6, 1.8, 1.2), CFrame.new(0, 2.2, 0.6), RED)
	part(model, "SantaHead", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 3.5, 0.6), SKIN, Enum.PartType.Ball)
	part(model, "Beard", Vector3.new(1, 0.7, 0.4), CFrame.new(0, 3.1, 0.05), SNOW)
	part(model, "Hat", Vector3.new(1.1, 0.6, 1.1), CFrame.new(0, 4.15, 0.6), RED)
	part(model, "Pom", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 4.5, 0.6), SNOW, Enum.PartType.Ball)
	-- Two reindeer on gold harness lines, the lead one with a glowing nose.
	for index, z in { -6, -9.5 } do
		local x = 0
		part(model, "Reindeer", Vector3.new(1.2, 1.3, 2.6), CFrame.new(x, 0.4, z), BROWN)
		part(model, "ReindeerHead", Vector3.new(0.9, 0.9, 1.1), CFrame.new(x, 1.4, z - 1.5), BROWN)
		for _, side in { -0.35, 0.35 } do
			part(model, "Antler", Vector3.new(0.15, 0.9, 0.15), CFrame.new(x + side, 2.2, z - 1.4), TAN)
			for _, front in { -0.9, 0.9 } do
				part(model, "Leg", Vector3.new(0.25, 1.1, 0.25), CFrame.new(x + side, -0.7, z + front), BROWN)
			end
		end
		part(
			model,
			"Nose",
			Vector3.new(0.35, 0.35, 0.35),
			CFrame.new(x, 1.35, z - 2.1),
			if index == 2 then Color3.fromHex("FF586B") else Color3.fromHex("3B2A1C"),
			Enum.PartType.Ball,
			index == 2
		)
	end
	part(model, "Harness", Vector3.new(0.1, 0.1, 7), CFrame.new(-0.4, 0.6, -6), GOLD)
	part(model, "Harness", Vector3.new(0.1, 0.1, 7), CFrame.new(0.4, 0.6, -6), GOLD)

	-- Elf with a gift: animated separately (rope down to the beacon and back).
	local elf = Instance.new("Model")
	elf.Name = "Elf"
	part(elf, "Body", Vector3.new(0.9, 1.1, 0.6), CFrame.new(0, 0, 0), PINE)
	part(elf, "Head", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 0.9, 0), SKIN, Enum.PartType.Ball)
	part(elf, "Hat", Vector3.new(0.5, 0.7, 0.5), CFrame.new(0, 1.45, 0), RED)
	part(elf, "Gift", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, -0.2, -0.6), GOLD)
	part(elf, "Rope", Vector3.new(0.08, 1, 0.08), CFrame.new(0, 1, 0), TAN)
	elf.Parent = model

	-- Festive sparkle trail with the default particle texture (no uploaded assets).
	local sparkleHost = part(model, "Sparkles", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, -1.5, 2.6), GOLD)
	sparkleHost.Transparency = 1
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Rate = 18
	sparkles.Lifetime = NumberRange.new(0.5, 0.9)
	sparkles.Speed = NumberRange.new(1, 3)
	sparkles.SpreadAngle = Vector2.new(30, 30)
	sparkles.Size = NumberSequence.new(0.35, 0)
	sparkles.Color = ColorSequence.new(GOLD, SNOW)
	sparkles.LightEmission = 1
	sparkles.Parent = sparkleHost
	local glow = Instance.new("PointLight")
	glow.Color = GOLD
	glow.Range = 14
	glow.Brightness = 1.5
	glow.Parent = sparkleHost
	return model, elf
end

local function place(model: Instance, origin: CFrame)
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") then
			local offset = item:GetAttribute("Offset")
			if typeof(offset) == "CFrame" then
				item.CFrame = origin * offset
			end
		end
	end
end

local function chime(position: Vector3, pitch: number)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position
	anchor.Parent = Workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = BELL.id
	sound.Volume = BELL.volume
	sound.PlaybackSpeed = pitch
	sound.RollOffMaxDistance = 160
	sound.Parent = anchor
	sound:Play()
	Debris:AddItem(anchor, 1.5)
end

type Run = {
	model: Model,
	elf: Model,
	label: BillboardGui,
	text: TextLabel,
	arriveAt: number,
	leavingAt: number?,
	delivered: number,
	ground: Vector3,
	from: Vector3,
	burstUntil: number,
}

function SleighFX.Start()
	local runs: { [BasePart]: Run } = {}
	local folder = Instance.new("Folder")
	folder.Name = "GGESleighFX"
	folder.Parent = Workspace

	local function start(pillar: BasePart)
		local model, elf = buildSleigh()
		model.Parent = folder
		local ground = pillar.Position - Vector3.new(0, pillar.Size.Y / 2, 0)
		local from = ground + Vector3.new(-APPROACH_DISTANCE, HOVER_HEIGHT + 30, APPROACH_DISTANCE * 0.4)
		local label = Instance.new("BillboardGui")
		label.Size = UDim2.fromOffset(220, 40)
		label.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
		label.AlwaysOnTop = true
		label.MaxDistance = 200
		label.Adornee = pillar
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.TextScaled = true
		text.TextColor3 = GOLD
		text.TextStrokeTransparency = 0.2
		text.Font = Enum.Font.GothamBlack
		text.Parent = label
		label.Parent = folder
		local arrive = pillar:GetAttribute("SleighArriveAt")
		runs[pillar] = {
			model = model,
			elf = elf,
			label = label,
			text = text,
			arriveAt = if type(arrive) == "number" then arrive else Workspace:GetServerTimeNow(),
			delivered = (pillar:GetAttribute("SleighDelivered") or 0) :: number,
			ground = ground,
			from = from,
			burstUntil = 0,
		}
		chime(ground, 1.6)
	end

	RunService.RenderStepped:Connect(function()
		local beacons = Workspace:FindFirstChild("ExtractionBeacons")
		local now = Workspace:GetServerTimeNow()
		if beacons then
			for _, pillar in beacons:GetChildren() do
				if pillar:IsA("BasePart") then
					local channels = pillar:GetAttribute("SleighChannels")
					local active = type(channels) == "number" and channels > 0
					local run = runs[pillar]
					if active and (not run or run.leavingAt) then
						if run then
							run.model:Destroy()
							run.label:Destroy()
						end
						start(pillar)
					elseif not active and run and not run.leavingAt then
						run.leavingAt = now
						chime(run.ground, 1.2)
					end
				end
			end
		end
		for pillar, run in runs do
			local hover = run.ground + Vector3.new(0, HOVER_HEIGHT + math.sin(now * 2) * 0.4, 0)
			local arrival = math.clamp((now - run.arriveAt) / extraction.ARRIVAL_SECONDS, 0, 1)
			local eased = 1 - (1 - arrival) ^ 3
			local position = run.from:Lerp(hover, eased)
			local look = Vector3.new(hover.X - run.from.X, 0, hover.Z - run.from.Z).Unit
			local elfDrop = 0
			if run.leavingAt then
				local t = (now - run.leavingAt) / DEPART_SECONDS
				if t >= 1 then
					run.model:Destroy()
					run.label:Destroy()
					runs[pillar] = nil
					continue
				end
				position = hover + look * (t * t * 80) + Vector3.new(0, t * 35, 0)
				run.text.Text = ""
			elseif arrival < 1 then
				local left = math.max(0, math.ceil(extraction.ARRIVAL_SECONDS * (1 - arrival)))
				run.text.Text = string.format("SANTA ARRIVING %d", left)
			else
				-- Hovering: the elf lowers on a rope to the beacon and climbs back with the gifts.
				local cycle = ((now - run.arriveAt - extraction.ARRIVAL_SECONDS) % 2.6) / 2.6
				elfDrop = math.sin(cycle * math.pi) * (HOVER_HEIGHT - 2.5)
				run.text.Text = "LOADING THE SLEIGH"
			end
			local delivered = (pillar:GetAttribute("SleighDelivered") or 0) :: number
			if delivered > run.delivered then
				run.delivered = delivered
				run.burstUntil = now + 0.6
				chime(run.ground, 2.2)
			end
			local origin = CFrame.lookAt(position, position + look)
			place(run.model, origin)
			local rig = origin * CFrame.new(1.8, -1 - elfDrop, 1.6)
			place(run.elf, rig)
			local rope = run.elf:FindFirstChild("Rope")
			if rope and rope:IsA("BasePart") then
				local length = math.max(elfDrop, 0.2)
				rope.Size = Vector3.new(0.08, length, 0.08)
				rope.CFrame = rig * CFrame.new(0, 1.2 + length / 2, 0)
			end
			local sparkleHost = run.model:FindFirstChild("Sparkles")
			local emitter = sparkleHost and sparkleHost:FindFirstChildOfClass("ParticleEmitter")
			if emitter then
				emitter.Rate = if now < run.burstUntil then 120 else 18
			end
		end
	end)
end

return SleighFX
