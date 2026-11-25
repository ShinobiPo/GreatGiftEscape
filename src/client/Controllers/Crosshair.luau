--!strict
-- Weapon-specific dynamic crosshair (client presentation only). North Star: dot inside a settling ring;
-- Gingerbread Breaker: wide scatter ring with four pellet ticks; Jingle Blitz: tight four-line cross.
-- The gap blooms on each shot and while moving, then settles. AimPoint owns viewport coordinates.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Combat)
local AimPoint = require(script.Parent.AimPoint)

local Crosshair = {}

local SNOW = Color3.fromHex("F5F7F2")
local bloom = 0

local function bar(parent: Instance, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = SNOW
	frame.Size = size
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("111C2B")
	stroke.Thickness = 1
	stroke.Transparency = 0.35
	stroke.Parent = frame
	frame.Parent = parent
	return frame
end

-- Called by CombatController right after a fire intent (same frame as the predicted muzzle flash).
function Crosshair.Bloom(tool: Tool)
	local key = tool:GetAttribute("GGEWeapon")
	local weapon = if type(key) == "string" then (config.Weapons :: any)[key] else nil
	local visual = weapon and (config.Visuals :: any)[weapon.visualId]
	if visual and visual.crosshair then
		bloom = math.min(bloom + visual.crosshair.bloom, visual.crosshair.maxGap)
	end
end

function Crosshair.Start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "GGECrosshair"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Size = UDim2.fromOffset(0, 0)
	root.Visible = false
	root.Parent = gui

	-- Four arms (cross / ring ticks), a centre dot and a ring.
	local arms = {
		bar(root, UDim2.fromOffset(2, 8)),
		bar(root, UDim2.fromOffset(2, 8)),
		bar(root, UDim2.fromOffset(8, 2)),
		bar(root, UDim2.fromOffset(8, 2)),
	}
	local dot = bar(root, UDim2.fromOffset(3, 3))
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = dot
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundTransparency = 1
	local ringCorner = Instance.new("UICorner")
	ringCorner.CornerRadius = UDim.new(1, 0)
	ringCorner.Parent = ring
	local ringStroke = Instance.new("UIStroke")
	ringStroke.Color = SNOW
	ringStroke.Thickness = 1.5
	ringStroke.Transparency = 0.2
	ringStroke.Parent = ring
	ring.Parent = root
	gui.Parent = player:WaitForChild("PlayerGui")

	local shown = false
	RunService.RenderStepped:Connect(function(dt: number)
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		local key = tool and tool:GetAttribute("GGEWeapon")
		local weapon = if type(key) == "string" then (config.Weapons :: any)[key] else nil
		local visual = weapon and (config.Visuals :: any)[weapon.visualId]
		local spec = visual and visual.crosshair
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		-- CombatCamera publishes the aim mode: the scope has its own reticle; ADS tightens the gap.
		local aim = player:GetAttribute("GGEAim")
		local visible = spec ~= nil and humanoid ~= nil and humanoid.Health > 0 and aim ~= "scope"
		if visible ~= shown then
			shown = visible
			root.Visible = visible
			-- Replace the system cursor with the crosshair while a blaster is out (desktop).
			UserInputService.MouseIconEnabled = not visible
		end
		bloom *= math.exp(-dt * 7)
		if not visible or not spec then
			return
		end
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local where = AimPoint.ScreenPoint(camera)
		root.Position = UDim2.fromOffset(where.X, where.Y)
		local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.1
		local gap = math.min(spec.maxGap, spec.gap + bloom + (if moving then spec.gap * 0.35 else 0))
		if aim == "ads" then
			gap *= config.Camera.ADS_RETICLE_SCALE
		end
		local reloading = tool and tool:GetAttribute("Reloading")
		local alpha = if reloading then 0.65 else 0
		local style = spec.style
		-- Arms: up, down, left, right.
		local offsets =
			{ Vector2.new(0, -gap), Vector2.new(0, gap), Vector2.new(-gap, 0), Vector2.new(gap, 0) }
		for index, arm in arms do
			local offset = offsets[index]
			arm.Position = UDim2.fromOffset(offset.X, offset.Y)
			arm.Visible = style ~= "dot"
			arm.BackgroundTransparency = alpha
			local long = if style == "ring" then 5 else 9
			arm.Size = if index <= 2 then UDim2.fromOffset(2, long) else UDim2.fromOffset(long, 2)
		end
		dot.Visible = style ~= "cross"
		dot.BackgroundTransparency = alpha
		ring.Visible = style ~= "cross"
		local diameter = gap * 2 + (if style == "ring" then 0 else 6)
		ring.Size = UDim2.fromOffset(diameter, diameter)
		ringStroke.Transparency = math.max(alpha, if style == "dot" then 0.45 else 0.2)
	end)
end

return Crosshair
