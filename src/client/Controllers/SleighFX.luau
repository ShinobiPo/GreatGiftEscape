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
-- Parts tagged "Swing" (phase) gallop or wave around their top pivot; "Bob" parts rise with the gallop.
local function swing(p: Part, phase: number, amount: number)
	p:SetAttribute("Swing", phase)
	p:SetAttribute("SwingAmount", amount)
end

local function particles(
	host: Instance,
	rate: number,
	colors: ColorSequence,
	size: number,
	speed: number
): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Rate = rate
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(35, 35)
	e.Size = NumberSequence.new(size, 0)
	e.Color = colors
	e.LightEmission = 1
	e.Parent = host
	return e
end

local function buildSleigh(): (Model, Model)
	local model = Instance.new("Model")
	model.Name = "SantaSleigh"
	-- Sleigh: deep body, rolled scroll front, gold side stripes, curled runners.
	part(model, "Body", Vector3.new(4, 2.2, 5), CFrame.new(0, 0, 0), RED)
	part(model, "Back", Vector3.new(4, 1.6, 0.6), CFrame.new(0, 1.7, 2.3), RED)
	part(
		model,
		"Front",
		Vector3.new(4, 2.4, 0.9),
		CFrame.new(0, 1, -2.7) * CFrame.Angles(math.rad(-28), 0, 0),
		RED
	)
	part(
		model,
		"Scroll",
		Vector3.new(4.2, 1.1, 1.1),
		CFrame.new(0, 2.1, -3.25) * CFrame.Angles(0, math.rad(90), 0),
		GOLD,
		Enum.PartType.Cylinder
	)
	for _, x in { -2.05, 2.05 } do
		part(model, "Stripe", Vector3.new(0.1, 0.35, 4.6), CFrame.new(x, 0.35, 0), GOLD)
		part(model, "Stripe", Vector3.new(0.1, 0.2, 4.6), CFrame.new(x, -0.35, 0), SNOW)
		part(model, "Strut", Vector3.new(0.25, 1, 0.25), CFrame.new(x * 0.8, -1.4, -1.4), GOLD)
		part(model, "Strut", Vector3.new(0.25, 1, 0.25), CFrame.new(x * 0.8, -1.4, 1.4), GOLD)
		part(model, "Runner", Vector3.new(0.3, 0.3, 6.4), CFrame.new(x * 0.8, -1.95, -0.3), GOLD)
		part(
			model,
			"RunnerCurl",
			Vector3.new(0.3, 1.3, 0.3),
			CFrame.new(x * 0.8, -1.45, -3.65) * CFrame.Angles(math.rad(-35), 0, 0),
			GOLD
		)
		part(
			model,
			"RunnerTip",
			Vector3.new(0.55, 0.55, 0.55),
			CFrame.new(x * 0.8, -0.85, -4.05),
			GOLD,
			Enum.PartType.Ball
		)
	end
	part(model, "Trim", Vector3.new(4.2, 0.3, 5.2), CFrame.new(0, 1.15, 0), SNOW)
	part(model, "Seat", Vector3.new(3.6, 1.2, 1.2), CFrame.new(0, 1.2, 1.4), PINE)
	-- Gift sack with presents peeking out.
	part(model, "Sack", Vector3.new(2.4, 2.4, 2.4), CFrame.new(0, 2.2, 1.9), BROWN, Enum.PartType.Ball)
	part(model, "SackTie", Vector3.new(0.8, 0.5, 0.8), CFrame.new(0, 3.45, 1.9), GOLD)
	local gifts = { { -0.9, 3.2, 1.3, RED }, { 0.95, 3.1, 1.5, PINE }, { 0.1, 3.6, 2.6, GOLD } }
	for _, g in gifts do
		part(
			model,
			"Present",
			Vector3.new(0.8, 0.8, 0.8),
			CFrame.new(g[1], g[2], g[3]) * CFrame.Angles(0, 0.5, 0.2),
			g[4]
		)
	end
	-- Lantern on a pole at the front corner.
	part(model, "LanternPole", Vector3.new(0.15, 2, 0.15), CFrame.new(1.9, 2.1, -2.1), GOLD)
	local lantern = part(
		model,
		"Lantern",
		Vector3.new(0.5, 0.6, 0.5),
		CFrame.new(1.9, 3.2, -2.1),
		Color3.fromHex("FFD45C"),
		nil,
		true
	)
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromHex("FFD45C")
	lamp.Range = 12
	lamp.Brightness = 2
	lamp.Parent = lantern
	-- Santa: coat with belt, beard, mittens up on the reins, floppy hat.
	part(model, "Santa", Vector3.new(1.8, 1.9, 1.3), CFrame.new(0, 2.3, 0.5), RED)
	part(model, "Belt", Vector3.new(1.85, 0.3, 1.35), CFrame.new(0, 1.9, 0.5), Color3.fromHex("1D1410"))
	part(model, "Buckle", Vector3.new(0.4, 0.35, 0.1), CFrame.new(0, 1.9, -0.18), GOLD)
	part(
		model,
		"SantaHead",
		Vector3.new(1.15, 1.15, 1.15),
		CFrame.new(0, 3.65, 0.5),
		SKIN,
		Enum.PartType.Ball
	)
	part(model, "Beard", Vector3.new(1.1, 0.9, 0.5), CFrame.new(0, 3.2, -0.05), SNOW, Enum.PartType.Ball)
	part(model, "HatBrim", Vector3.new(1.3, 0.3, 1.3), CFrame.new(0, 4.15, 0.5), SNOW)
	part(
		model,
		"Hat",
		Vector3.new(0.9, 0.9, 0.9),
		CFrame.new(0, 4.55, 0.65) * CFrame.Angles(math.rad(25), 0, 0),
		RED
	)
	part(model, "Pom", Vector3.new(0.45, 0.45, 0.45), CFrame.new(0, 4.85, 1.15), SNOW, Enum.PartType.Ball)
	for _, x in { -0.95, 0.95 } do
		local arm = part(
			model,
			"SantaArm",
			Vector3.new(0.45, 1.2, 0.45),
			CFrame.new(x, 2.6, -0.2) * CFrame.Angles(math.rad(-60), 0, 0),
			RED
		)
		swing(arm, if x < 0 then 0 else math.pi, 0.15)
	end
	-- Two reindeer: body, neck, head, branched antlers, ears, tail, galloping legs; lead nose glows.
	for index, z in { -6.2, -9.8 } do
		local phase = index * 1.3
		local body = part(model, "Reindeer", Vector3.new(1.3, 1.3, 2.7), CFrame.new(0, 0.4, z), BROWN)
		body:SetAttribute("Bob", phase)
		part(model, "Belly", Vector3.new(1.1, 0.4, 2), CFrame.new(0, -0.15, z), TAN):SetAttribute(
			"Bob",
			phase
		)
		part(
			model,
			"Neck",
			Vector3.new(0.6, 1.1, 0.6),
			CFrame.new(0, 1.15, z - 1.15) * CFrame.Angles(math.rad(-30), 0, 0),
			BROWN
		):SetAttribute("Bob", phase)
		part(model, "ReindeerHead", Vector3.new(0.8, 0.8, 1.2), CFrame.new(0, 1.75, z - 1.75), BROWN):SetAttribute(
			"Bob",
			phase
		)
		part(
			model,
			"Tail",
			Vector3.new(0.35, 0.35, 0.35),
			CFrame.new(0, 0.85, z + 1.4),
			SNOW,
			Enum.PartType.Ball
		):SetAttribute("Bob", phase)
		for _, side in { -1, 1 } do
			part(
				model,
				"Antler",
				Vector3.new(0.14, 1, 0.14),
				CFrame.new(side * 0.3, 2.55, z - 1.55) * CFrame.Angles(0, 0, side * -0.35),
				TAN
			):SetAttribute("Bob", phase)
			part(
				model,
				"AntlerTine",
				Vector3.new(0.12, 0.55, 0.12),
				CFrame.new(side * 0.55, 2.75, z - 1.7) * CFrame.Angles(math.rad(-40), 0, side * -0.9),
				TAN
			):SetAttribute("Bob", phase)
			part(
				model,
				"Ear",
				Vector3.new(0.12, 0.3, 0.45),
				CFrame.new(side * 0.5, 2.05, z - 1.45) * CFrame.Angles(0, 0, side * -0.7),
				BROWN
			):SetAttribute("Bob", phase)
			part(
				model,
				"Collar",
				Vector3.new(0.18, 0.18, 0.18),
				CFrame.new(side * 0.32, 1.05, z - 1.05),
				GOLD,
				Enum.PartType.Ball
			):SetAttribute("Bob", phase)
			for _, front in { -0.95, 0.95 } do
				local leg = part(
					model,
					"Leg",
					Vector3.new(0.25, 1.2, 0.25),
					CFrame.new(side * 0.4, -0.75, z + front),
					BROWN
				)
				swing(leg, phase + (if front < 0 then 0 else math.pi) + (if side < 0 then 0.6 else 0), 0.7)
			end
		end
		part(
			model,
			"Nose",
			Vector3.new(0.35, 0.35, 0.35),
			CFrame.new(0, 1.7, z - 2.4),
			if index == 2 then Color3.fromHex("FF586B") else Color3.fromHex("3B2A1C"),
			Enum.PartType.Ball,
			index == 2
		):SetAttribute("Bob", phase)
		-- Hoof sparkles: the "flying" magic trail.
		local hooves = part(model, "Hooves", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, -1.4, z), GOLD)
		hooves.Transparency = 1
		particles(hooves, 14, ColorSequence.new(Color3.fromHex("FFD45C"), Color3.fromHex("80EBF4")), 0.3, 1.5)
	end
	for _, x in { -0.45, 0.45 } do
		part(model, "Harness", Vector3.new(0.1, 0.1, 7.4), CFrame.new(x, 0.6, -6.2), GOLD)
	end
	part(
		model,
		"Rein",
		Vector3.new(0.06, 0.06, 5.6),
		CFrame.new(0, 2.1, -3.2) * CFrame.Angles(math.rad(18), 0, 0),
		TAN
	)

	-- Elf with a gift: animated separately (rope down to the beacon and back).
	local elf = Instance.new("Model")
	elf.Name = "Elf"
	part(elf, "Body", Vector3.new(0.9, 1.1, 0.6), CFrame.new(0, 0, 0), PINE)
	part(elf, "Collar", Vector3.new(1, 0.25, 0.7), CFrame.new(0, 0.5, 0), RED)
	part(elf, "Belt", Vector3.new(0.95, 0.15, 0.65), CFrame.new(0, -0.2, 0), GOLD)
	part(elf, "Head", Vector3.new(0.75, 0.75, 0.75), CFrame.new(0, 0.95, 0), SKIN, Enum.PartType.Ball)
	for _, side in { -1, 1 } do
		part(
			elf,
			"Ear",
			Vector3.new(0.1, 0.18, 0.4),
			CFrame.new(side * 0.42, 1.05, 0) * CFrame.Angles(0, side * 1.2, side * -0.5),
			SKIN
		)
		local arm = part(elf, "Arm", Vector3.new(0.25, 0.8, 0.25), CFrame.new(side * 0.6, 0.2, 0), PINE)
		swing(arm, if side < 0 then 0 else math.pi, 0.9)
		part(elf, "Shoe", Vector3.new(0.3, 0.2, 0.55), CFrame.new(side * 0.22, -0.65, -0.1), RED)
	end
	part(
		elf,
		"Hat",
		Vector3.new(0.55, 0.8, 0.55),
		CFrame.new(0, 1.55, 0.1) * CFrame.Angles(math.rad(25), 0, 0),
		RED
	)
	part(elf, "HatPom", Vector3.new(0.25, 0.25, 0.25), CFrame.new(0, 1.9, 0.35), SNOW, Enum.PartType.Ball)
	part(elf, "Gift", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, -0.2, -0.6), GOLD)
	part(elf, "GiftRibbon", Vector3.new(0.85, 0.85, 0.2), CFrame.new(0, -0.2, -0.6), RED)
	part(elf, "Rope", Vector3.new(0.08, 1, 0.08), CFrame.new(0, 1, 0), TAN)
	elf.Parent = model

	-- Festive sparkle trail with the default particle texture (no uploaded assets).
	local sparkleHost = part(model, "Sparkles", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, -1.8, 2.6), GOLD)
	sparkleHost.Transparency = 1
	particles(sparkleHost, 18, ColorSequence.new(GOLD, SNOW), 0.35, 3)
	local glow = Instance.new("PointLight")
	glow.Color = GOLD
	glow.Range = 14
	glow.Brightness = 1.5
	glow.Parent = sparkleHost
	return model, elf
end

local function place(model: Instance, origin: CFrame, now: number)
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") then
			local offset = item:GetAttribute("Offset")
			if typeof(offset) == "CFrame" then
				local phase = item:GetAttribute("Swing")
				local bob = item:GetAttribute("Bob")
				if type(phase) == "number" then
					-- Swing around the top of the part (hip / shoulder pivot).
					local half = item.Size.Y / 2
					local amount = (item:GetAttribute("SwingAmount") or 0.5) :: number
					offset *= CFrame.new(0, half, 0) * CFrame.Angles(math.sin(now * 9 + phase) * amount, 0, 0) * CFrame.new(
						0,
						-half,
						0
					)
				elseif type(bob) == "number" then
					offset = CFrame.new(0, math.abs(math.sin(now * 4.5 + bob)) * 0.25, 0) * offset
				end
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

-- Snow puff (default particle texture) at the beacon when the elf touches down.
local function puff(position: Vector3)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position + Vector3.new(0, 0.5, 0)
	anchor.Parent = Workspace.Terrain
	local snow = Instance.new("ParticleEmitter")
	snow.Rate = 0
	snow.Lifetime = NumberRange.new(0.4, 0.8)
	snow.Speed = NumberRange.new(4, 8)
	snow.SpreadAngle = Vector2.new(80, 80)
	snow.Size = NumberSequence.new(0.6, 0)
	snow.Color = ColorSequence.new(SNOW)
	snow.Parent = anchor
	snow:Emit(24)
	Debris:AddItem(anchor, 1.2)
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
	puffed: boolean?,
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
			local carrying = false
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
				carrying = cycle > 0.5
				-- A snow puff where the elf lands on the beacon, once per trip.
				if cycle > 0.48 and not run.puffed then
					run.puffed = true
					puff(run.ground)
				elseif cycle < 0.4 then
					run.puffed = false
				end
				run.text.Text = "LOADING THE SLEIGH"
			end
			local delivered = (pillar:GetAttribute("SleighDelivered") or 0) :: number
			if delivered > run.delivered then
				run.delivered = delivered
				run.burstUntil = now + 0.6
				chime(run.ground, 2.2)
			end
			local origin = CFrame.lookAt(position, position + look)
			place(run.model, origin, now)
			local rig = origin * CFrame.new(1.8, -1 - elfDrop, 1.6)
			place(run.elf, rig, now)
			for _, name in { "Gift", "GiftRibbon" } do
				local gift = run.elf:FindFirstChild(name)
				if gift and gift:IsA("BasePart") then
					gift.Transparency = if carrying then 0 else 1
				end
			end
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
