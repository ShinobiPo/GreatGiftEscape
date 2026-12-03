--!strict
-- Builds the Christmas Coal Blaster tools. A `ServerStorage.GGEWeaponTemplates/<visualId>` Tool is used
-- when its meshes are real uploaded assets; otherwise (missing, or the kit's EditableMesh previews,
-- which are empty in Play) the server builds the primitive proxy from Shared.Combat.WeaponShapes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Shapes = require(Shared.Combat.WeaponShapes)
local Combat = require(Shared.Config.Combat)

local WeaponModels = {}

-- Grip matching the two-handed hold (Client/Controllers/WeaponAnimator): the right hand frame from
-- Combat.Hold.rightHand times the standard R15 RightGripAttachment. Clients re-derive it per character;
-- this server value keeps the blaster forward wherever the animator is not running.
-- (The kit installer's Angles(-90°, 0, 0) pointed the muzzle at the sky in play.)
local function frame(spec: any): CFrame
	local y = Vector3.new(spec.y[1], spec.y[2], spec.y[3]).Unit
	local x = Vector3.new(spec.x[1], spec.x[2], spec.x[3])
	x = (x - y * x:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.new(spec.pos[1], spec.pos[2], spec.pos[3]), x, y, x:Cross(y))
end
local R15_RIGHT_GRIP = CFrame.new(0, -0.158, 0) * CFrame.Angles(math.rad(-90), 0, 0)
WeaponModels.GRIP = frame(Combat.Hold.rightHand) * R15_RIGHT_GRIP

local function quiet(part: BasePart)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
end

-- True when every MeshPart in the template has an uploaded mesh asset.
function WeaponModels.IsUsableTemplate(template: Instance?): boolean
	if not template or not template:IsA("Tool") then
		return false
	end
	local handle = template:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return false
	end
	local meshes = 0
	for _, item in template:GetDescendants() do
		if item:IsA("MeshPart") then
			if item.MeshId == "" then
				return false
			end
			meshes += 1
		end
	end
	return meshes > 0
end

function WeaponModels.BuildProxy(visualId: string): Tool?
	local shape = Shapes[visualId]
	if not shape then
		return nil
	end
	local scale = shape.scale
	local tool = Instance.new("Tool")
	tool.Grip = WeaponModels.GRIP
	tool:SetAttribute("GGEWeaponModel", "proxy")

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 0.2)
	handle.Transparency = 1
	quiet(handle)
	handle.Parent = tool

	for name, position in shape.attachments do
		local attachment = Instance.new("Attachment")
		attachment.Name = name
		attachment.Position = Vector3.new(position[1], position[2], position[3]) * scale
		attachment.Parent = handle
	end

	local visuals = Instance.new("Folder")
	visuals.Name = "WeaponVisuals"
	visuals.Parent = handle
	for index, piece in shape.pieces do
		local part = Instance.new("Part")
		part.Name = string.format("Piece_%02d", index)
		local width, height, length = piece.size[1] * scale, piece.size[2] * scale, piece.size[3] * scale
		local offset = CFrame.new(piece.pos[1] * scale, piece.pos[2] * scale, piece.pos[3] * scale)
			* CFrame.Angles(math.rad(piece.tilt or 0), 0, 0)
		if piece.shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
			-- Roblox cylinders run along X; turn them to run along Z.
			part.Size = Vector3.new(length, height, width)
			offset *= CFrame.Angles(0, math.pi / 2, 0)
		elseif piece.shape == "Ball" then
			part.Shape = Enum.PartType.Ball
			part.Size = Vector3.one * width
		else
			part.Size = Vector3.new(width, height, length)
		end
		part.Color = Color3.fromHex(piece.color)
		part.Material = if piece.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		quiet(part)
		part.CFrame = offset
		local weld = Instance.new("Weld")
		weld.Part0 = handle
		weld.Part1 = part
		weld.C0 = offset
		weld.Parent = part
		part.Parent = visuals
	end
	return tool
end

-- The tool for one weapon: a usable uploaded template, else the proxy, else a plain handle.
function WeaponModels.Create(visualId: string): Tool
	local templates = ServerStorage:FindFirstChild("GGEWeaponTemplates")
	local template = templates and templates:FindFirstChild(visualId)
	if WeaponModels.IsUsableTemplate(template) then
		local clone = (template :: Tool):Clone()
		clone.Grip = WeaponModels.GRIP
		for _, item in clone:GetDescendants() do
			if item:IsA("BasePart") then
				quiet(item)
			end
		end
		return clone
	end
	local proxy = WeaponModels.BuildProxy(visualId)
	if proxy then
		return proxy
	end
	local tool = Instance.new("Tool")
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.45, 0.48, 1.5)
	handle.Color = Color3.fromRGB(176, 38, 65)
	quiet(handle)
	handle.Parent = tool
	return tool
end

return WeaponModels
