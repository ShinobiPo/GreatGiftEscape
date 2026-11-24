--!strict
-- Editable procedural modules for the studio village builder. Decorative parts never affect play.
local ServerStorage = game:GetService("ServerStorage")
local Art = {}
local snow = Color3.fromRGB(219, 235, 244)
local blueSnow = Color3.fromRGB(156, 189, 213)
local pine = Color3.fromRGB(33, 87, 76)
local darkPine = Color3.fromRGB(23, 58, 59)
local cranberry = Color3.fromRGB(133, 42, 56)
local teal = Color3.fromRGB(35, 94, 106)
local navy = Color3.fromRGB(46, 51, 82)
local gold = Color3.fromRGB(233, 164, 81)
local warm = Color3.fromRGB(255, 200, 115)
local frost = Color3.fromRGB(118, 222, 243)
local timber = Color3.fromRGB(92, 52, 45)
local stone = Color3.fromRGB(89, 110, 128)

type Tag = (Instance, string) -> ()

function Art.Build(village: Folder, outpost: Folder, tag: Tag)
	local function folder(parent: Instance, name: string): Folder
		local node = Instance.new("Folder")
		tag(node, name)
		node.Parent = parent
		return node
	end

	local district = folder(village, "EnvironmentArt")
	local hub = folder(outpost, "EnvironmentArt")

	local function decor(
		parent: Instance,
		name: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material
	): Part
		local block = Instance.new("Part")
		tag(block, name)
		block.Size = size
		block.CFrame = cf
		block.Color = color
		block.Material = material
		block.Anchored = true
		block.CanCollide = false
		block.CanTouch = false
		block.CanQuery = false
		block.CastShadow = false
		block.Parent = parent
		return block
	end

	local function box(
		parent: Instance,
		name: string,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		color: Color3,
		material: Enum.Material?
	): Part
		return decor(
			parent,
			name,
			Vector3.new(sx, sy, sz),
			CFrame.new(x, y, z),
			color,
			material or Enum.Material.SmoothPlastic
		)
	end

	local function lantern(parent: Instance, x: number, y: number, z: number, color: Color3)
		local glass = box(parent, "Lantern Glass", x, y, z, 0.8, 0.95, 0.8, color, Enum.Material.Neon)
		box(parent, "Lantern Cap", x, y + 0.55, z, 1, 0.2, 1, darkPine, Enum.Material.Metal)
		box(parent, "Lantern Foot", x, y - 0.55, z, 1, 0.2, 1, darkPine, Enum.Material.Metal)
		local light = Instance.new("PointLight")
		tag(light, "Lantern Glow")
		light.Color = color
		light.Brightness = 1.4
		light.Range = 11
		light.Parent = glass
	end

	local function sign(
		parent: Instance,
		title: string,
		subtitle: string,
		x: number,
		y: number,
		z: number,
		color: Color3
	)
		local board = box(parent, title, x, y, z, 12, 3, 0.38, color, Enum.Material.WoodPlanks)
		local surface = Instance.new("SurfaceGui")
		tag(surface, "Lettering")
		surface.Face = if parent == hub then Enum.NormalId.Front else Enum.NormalId.Back
		surface.CanvasSize = Vector2.new(480, 120)
		surface.LightInfluence = 0.25
		surface.Parent = board
		for index, label in { title, subtitle } do
			local text = Instance.new("TextLabel")
			tag(text, label)
			text.BackgroundTransparency = 1
			text.Position = UDim2.fromScale(0.05, if index == 1 then 0.08 else 0.62)
			text.Size = UDim2.fromScale(0.9, if index == 1 then 0.49 else 0.26)
			text.Font = Enum.Font.GothamBold
			text.TextColor3 = if index == 1 then snow else warm
			text.TextScaled = true
			text.Text = label
			text.Parent = surface
		end
	end

	local function roof(
		parent: Instance,
		x: number,
		y: number,
		z: number,
		width: number,
		depth: number,
		pitch: number,
		color: Color3
	)
		local half = width / 2 + 0.65
		local slope = half / math.cos(pitch)
		for _, side in { -1, 1 } do
			local frame = CFrame.new(x + side * half / 2, y + math.tan(pitch) * half / 2, z)
				* CFrame.Angles(0, 0, -side * pitch)
			decor(
				parent,
				"Pitched Eave",
				Vector3.new(slope, 0.55, depth + 1.3),
				frame,
				color,
				Enum.Material.WoodPlanks
			)
			decor(
				parent,
				"Roof Snow",
				Vector3.new(slope, 0.26, depth + 0.85),
				frame * CFrame.new(0, 0.41, 0),
				snow,
				Enum.Material.Snow
			)
		end
		box(parent, "Ridge", x, y + math.tan(pitch) * half, z, 0.8, 0.6, depth + 1.3, color)
	end

	local templates = ServerStorage:FindFirstChild("GGEEnvironmentTemplates")
	local function prefab(parent: Instance, kit: string, frame: CFrame): boolean
		local template = templates and templates:FindFirstChild(kit)
		if not template or not template:IsA("MeshPart") then
			return false
		end
		local mesh = template:Clone()
		tag(mesh, kit .. " Facade")
		mesh.CFrame = frame * mesh.PivotOffset:Inverse()
		mesh.Anchored = true
		mesh.CanCollide = false
		mesh.CanTouch = false
		mesh.CanQuery = false
		mesh.CastShadow = false
		mesh.Parent = parent
		return true
	end

	local function window(parent: Instance, x: number, y: number, z: number, color: Color3, kit: string?)
		if prefab(parent, kit or "Neighborhood", CFrame.new(x, y, z)) then
			return
		end
		box(parent, "Window Casing", x, y, z, 3.05, 3.25, 0.22, timber, Enum.Material.Wood)
		box(parent, "Lit Panes", x, y, z + 0.14, 2.58, 2.78, 0.16, color, Enum.Material.Neon)
		box(parent, "Window Mullion", x, y, z + 0.25, 0.16, 2.9, 0.12, timber)
		box(parent, "Snowy Sill", x, y - 1.7, z + 0.12, 3.4, 0.2, 0.65, snow, Enum.Material.Snow)
	end

	local function crate(parent: Instance, x: number, z: number, color: Color3)
		box(parent, "Ribbon Crate", x, 1, z, 2.3, 2, 2, color, Enum.Material.WoodPlanks)
		box(parent, "Gift Ribbon", x, 1.03, z, 0.38, 2.06, 2.07, gold)
		box(parent, "Snow Cap", x, 2.12, z, 2.42, 0.25, 2.1, snow, Enum.Material.Snow)
	end

	local function tree(parent: Instance, x: number, z: number, scale: number)
		box(
			parent,
			"Pine Trunk",
			x,
			1.7 * scale,
			z,
			0.7 * scale,
			3.4 * scale,
			0.7 * scale,
			timber,
			Enum.Material.Wood
		)
		for i = 1, 3 do
			local h = (3.1 + i * 1.7) * scale
			local size = (6.1 - i * 1.35) * scale
			local p =
				box(parent, "Pine Bough", x, h, z, size, 2.5 * scale, size, if i == 1 then darkPine else pine)
			p.Shape = Enum.PartType.Ball
			p.Rotation = Vector3.new(0, i * 27, 0)
			local cap = box(
				parent,
				"Bough Snow",
				x,
				h + 1.27 * scale,
				z,
				size * 0.87,
				0.33 * scale,
				size * 0.87,
				snow,
				Enum.Material.Snow
			)
			cap.Shape = Enum.PartType.Ball
			cap.Rotation = p.Rotation
		end
	end

	local ground = village:FindFirstChild("Snowfield")
	if ground and ground:IsA("BasePart") then
		ground.Material = Enum.Material.Snow
		ground.Color = snow
	end

	for _, strip in
		{
			{ 0, -35, 13, 209 },
			{ 0, 58, 246, 8 },
			{ -69, 12, 9, 88 },
			{ 61, 12, 10, 87 },
			{ 0, -61, 241, 8 },
			{ 0, -125, 239, 8 },
		}
	do
		box(
			district,
			"Packed Snow Lane",
			strip[1],
			0.055,
			strip[2],
			strip[3],
			0.1,
			strip[4],
			blueSnow,
			Enum.Material.Slate
		)
	end

	for _, child in village:GetChildren() do
		if child:IsA("BasePart") and child.Name:sub(1, 10) == "TreeMarket" then
			local p, size = child.Position, child.Size
			child.Material = Enum.Material.WoodPlanks
			child.Color = timber
			local edge = p.Z + size.Z / 2
			roof(district, p.X, 18.3, p.Z, size.X, size.Z, 0.42, pine)
			for i = -2, 2 do
				local stripe = if i % 2 == 0 then cranberry else snow
				box(district, "Market Awning Stripe", p.X + i * 1.3, 11.6, edge + 0.3, 1.3, 0.36, 0.9, stripe)
			end
			box(district, "Market Display", p.X, 9.1, edge + 0.12, 6.6, 3.1, 0.22, darkPine)
			for i = -1, 1 do
				box(district, "Market Ribbon Parcel", p.X + i * 1.85, 9.1, edge + 0.3, 0.9, 1.55, 0.35, gold)
			end
		elseif child:IsA("BasePart") and child.Name:sub(1, 6) == "Cabin_" then
			local p, size = child.Position, child.Size
			local alternate = math.floor(math.abs(p.X + p.Z)) % 3
			child.Material = Enum.Material.WoodPlanks
			child.Color = if alternate == 0 then timber elseif alternate == 1 then cranberry else pine
			roof(
				district,
				p.X,
				18.25,
				p.Z,
				size.X,
				size.Z,
				if alternate == 1 then 0.53 else 0.32,
				child.Color
			)
			box(district, "Brick Chimney", p.X + 4, 21.3, p.Z - 3, 2, 6.8, 2, cranberry, Enum.Material.Brick)
			window(district, p.X - 3, 7, p.Z + size.Z / 2, warm)
			window(district, p.X + 3, 7, p.Z + size.Z / 2, warm)
		elseif child:IsA("BasePart") and child.Name:sub(1, 7) == "Factory" then
			child.Color = teal
			child.Material = Enum.Material.Metal
			local p, size = child.Position, child.Size
			roof(district, p.X, 18.5, p.Z, size.X, size.Z, 0.2, darkPine)
			for i = -1, 1 do
				box(
					district,
					"Factory Clerestory",
					p.X + i * size.X * 0.23,
					13,
					p.Z + size.Z / 2 + 0.1,
					1.8,
					1.5,
					0.22,
					warm,
					Enum.Material.Neon
				)
			end
		elseif child:IsA("BasePart") and child.Name:sub(1, 5) == "Vault" then
			child.Color = navy
			child.Material = Enum.Material.Slate
			local p, size = child.Position, child.Size
			for i = -1, 1 do
				box(
					district,
					"Vault Pillar",
					p.X + i * size.X * 0.33,
					10,
					p.Z + size.Z / 2,
					1.65,
					20,
					1.2,
					stone,
					Enum.Material.Slate
				)
			end
		end
	end

	local buildings = village:FindFirstChild("EnterableBuildings")
	if buildings then
		for _, building in buildings:GetChildren() do
			local top = building:FindFirstChild("Roof")
			if not top or not top:IsA("BasePart") then
				continue
			end
			local p, size = top.Position, top.Size
			local cabin = building.Name == "Snowy Cabin"
			local factory = building.Name == "Toy Workshop"
			local color = if cabin then cranberry elseif factory then teal else navy
			for _, part in building:GetChildren() do
				if part:IsA("BasePart") and part.Name:find("Wall") then
					part.Color = color
					part.Material = if cabin
						then Enum.Material.WoodPlanks
						elseif factory then Enum.Material.Metal
						else Enum.Material.Slate
				end
			end
			roof(
				district,
				p.X,
				19.25,
				p.Z,
				size.X,
				size.Z,
				if cabin then 0.43 elseif factory then 0.22 else 0.37,
				color
			)
			sign(
				district,
				if cabin then "SNOWY CABIN" elseif factory then "TOY FACTORY" else "FORBIDDEN VAULT",
				if cabin then "NEIGHBORHOOD" elseif factory then "NORTH POLE WORKS" else "RESTRICTED GIFTS",
				p.X,
				12,
				p.Z + size.Z / 2,
				color
			)
			lantern(district, p.X - 5.3, 6, p.Z + size.Z / 2, if cabin or factory then warm else frost)
			-- High accents leave doors and the east-side vault windows visually unobstructed.
			local facade = p.Z + size.Z / 2
			local accent = if cabin then warm elseif factory then gold else frost
			for _, side in { -1, 1 } do
				local x = p.X + side * (size.X / 2 - 1)
				box(district, "Facade Upright", x, 9, facade, 0.5, 17.5, 0.45, accent)
				window(
					district,
					p.X + side * size.X * 0.3,
					if cabin then 12.5 else 14.5,
					facade,
					accent,
					if cabin then "Neighborhood" elseif factory then "Factory" else "Vault"
				)
			end
			box(district, "Facade Cornice", p.X, 17.6, facade, size.X, 0.4, 0.58, accent)
			local west = p.X - size.X / 2 - 0.12
			for _, side in { -1, 1 } do
				box(
					district,
					"West Framing",
					west,
					9,
					p.Z + side * (size.Z / 2 - 1),
					0.55,
					17.8,
					0.55,
					accent
				)
			end
			for step = -1, 1 do
				box(
					district,
					"West High Window",
					west,
					13.2,
					p.Z + step * size.Z * 0.25,
					0.48,
					2.35,
					2.3,
					accent,
					Enum.Material.Neon
				)
			end
			if factory then
				for step = 0, 2 do
					box(
						district,
						"Dispatch Floor Stripe",
						p.X - 5 + step * 5,
						0.07,
						facade + 5,
						0.48,
						0.06,
						3.8,
						gold
					)
				end
			end
			if not cabin then
				for _, side in { -1, 1 } do
					local tower = box(
						district,
						if factory then "Smokestack" else "Vault Turret",
						p.X + side * size.X * 0.32,
						24,
						p.Z - 3,
						13,
						3.2,
						3.2,
						color,
						if factory then Enum.Material.Brick else Enum.Material.Slate
					)
					tower.Shape = Enum.PartType.Cylinder
					tower.Orientation = Vector3.new(0, 0, 90)
					local crown = box(
						district,
						"Tower Crown",
						tower.Position.X,
						30.6,
						tower.Position.Z,
						0.9,
						4.45,
						4.45,
						if factory then cranberry else frost,
						if factory then Enum.Material.Metal else Enum.Material.Neon
					)
					crown.Shape = Enum.PartType.Cylinder
					crown.Orientation = Vector3.new(0, 0, 90)
				end
			end
		end
	end

	roof(hub, 0, 18.6, 108, 37, 24, 0.28, cranberry)
	sign(hub, "SANTA'S OUTPOST", "EQUIPMENT & SUPPLIES", 0, 13.5, 95, cranberry)
	sign(hub, "EQUIPMENT SHOP", "LOADOUTS", 0, 7.2, 117.68, pine)
	box(hub, "Workshop Fascia", 0, 6.15, 117.71, 28, 1.1, 0.42, timber, Enum.Material.Wood)
	for _, side in { -1, 1 } do
		box(hub, "Shop Frame", side * 14, 4.8, 117.67, 0.65, 9.6, 0.6, timber, Enum.Material.Wood)
		if prefab(hub, "Outpost", CFrame.new(side * 8.6, 3.9, 117.15) * CFrame.Angles(0, math.pi, 0)) then
			continue
		end
		local pane =
			box(hub, "Shop Amber Panel", side * 8.6, 3.9, 117.73, 4.2, 4.2, 0.2, warm, Enum.Material.Neon)
		pane.Transparency = 0.24
		box(hub, "Shop Sill", side * 8.6, 1.78, 117.42, 4.6, 0.26, 0.42, pine)
	end
	for _, side in { -1, 1 } do
		lantern(hub, side * 7, 5, 94, warm)
		crate(hub, side * 13.9, 114, if side < 0 then cranberry else pine)
		box(hub, "Snow-Covered Timber Rail", side * 14.7, 4, 107, 0.48, 0.4, 16, timber, Enum.Material.Wood)
	end

	lantern(hub, 12.5, 4.7, 117.15, warm)

	for i = 1, 9 do
		local z = -135 + (i - 1) * 23 + (i % 3) * 2
		for _, side in { -1, 1 } do
			tree(district, side * (123 + i % 3), z, 0.72 + i % 4 * 0.14)
			local mound = box(
				district,
				"Wind-Packed Snowbank",
				side * 125,
				0.27,
				z + 5,
				5 + i % 2,
				1.25,
				9,
				snow,
				Enum.Material.Snow
			)
			mound.Shape = Enum.PartType.Ball
		end
	end
	for _, p in
		{ Vector3.new(-46, 0, 69), Vector3.new(48, 0, 69), Vector3.new(-24, 0, -18), Vector3.new(26, 0, 57) }
	do
		box(district, "District Lamp Post", p.X, 2.8, p.Z, 0.28, 5.6, 0.28, darkPine, Enum.Material.Metal)
		lantern(district, p.X, 5.7, p.Z, warm)
	end
	for _, p in
		{
			Vector3.new(87, 0, 44),
			Vector3.new(113, 0, -28),
			Vector3.new(67, 0, -110),
			Vector3.new(-74, 0, 31),
		}
	do
		crate(district, p.X, p.Z, cranberry)
	end
	for _, p in
		{
			Vector3.new(-68, 22, 31),
			Vector3.new(82, 24, 34),
			Vector3.new(33, 24, -91),
			Vector3.new(0, 22, 89),
		}
	do
		local anchor = box(district, "Snowfall Volume", p.X, p.Y, p.Z, 28, 1, 22, blueSnow)
		anchor.Transparency = 1
		local drift = Instance.new("ParticleEmitter")
		tag(drift, "Soft Snowfall")
		drift.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		drift.Color = ColorSequence.new(snow)
		drift.Rate = 7
		drift.Lifetime = NumberRange.new(2.5, 3.5)
		drift.Speed = NumberRange.new(1.5, 2.5)
		drift.Drag = 0.5
		drift.Acceleration = Vector3.new(0.6, -3, 0.2)
		drift.EmissionDirection = Enum.NormalId.Bottom
		drift.Size = NumberSequence.new(0.11)
		drift.Transparency = NumberSequence.new(0.45)
		drift.LightInfluence = 0.5
		drift.Parent = anchor
	end
end

function Art.Light(lighting: Lighting, tag: Tag)
	lighting.ClockTime = 17.85
	lighting.Brightness = 2
	lighting.Ambient = Color3.fromRGB(95, 108, 134)
	lighting.OutdoorAmbient = Color3.fromRGB(116, 130, 155)
	lighting.EnvironmentDiffuseScale = 0.45
	lighting.EnvironmentSpecularScale = 0.3
	local effect = lighting:FindFirstChild("GGEWinterGrade")
	if effect then
		assert(
			effect:IsA("ColorCorrectionEffect")
				and effect:GetAttribute("GGE_GeneratedBy") == "GreatGiftEscape.VillageBuilder",
			"Conflicting winter lighting effect"
		)
	else
		effect = Instance.new("ColorCorrectionEffect")
		tag(effect, "GGEWinterGrade")
		effect.Parent = lighting
	end
	if effect:IsA("ColorCorrectionEffect") then
		effect.Brightness = 0.027
		effect.Contrast = 0.075
		effect.Saturation = 0.045
		effect.TintColor = Color3.fromRGB(223, 237, 255)
	end
end

return Art
