--!strict
-- Over-the-shoulder combat camera, aim down sights and the North Star scope (client presentation only).
--
-- One owner for camera offset, cursor lock, character facing and field of view while a blaster is out
-- in the field (Shared/Combat/CameraPolicy decides the mode). It extends the default Roblox camera:
-- Humanoid.CameraOffset gives the shoulder view, MouseBehavior.LockCenter centres the reticle (the
-- AimPoint contract then aims through screen centre), and RotationType.CameraRelative keeps the
-- character facing the aim. Everything it changes is restored when the mode returns to "off"
-- (unarmed, dead, respawned, inside the Outpost or with a menu open). Inputs: hold right mouse /
-- L2 to aim; R / ButtonX to reload (a zero-argument intent the server validates). Touch buttons live in
-- CombatControls and call SetAimHeld / Reload. While active the zoom distance is pinned to a fixed
-- combat framing; the player's zoom range returns after. The scope hides the other HUD screens.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Combat)
local Remotes = require(Shared.Remotes)
local Zones = require(Shared.World.Zones)
local CameraPolicy = require(Shared.Combat.CameraPolicy)

local CombatCamera = {}

local settings = config.Camera
local function vec(values: { number }): Vector3
	return Vector3.new(values[1], values[2], values[3])
end
local SHOULDER = vec(settings.SHOULDER_OFFSET)
local ADS = vec(settings.ADS_OFFSET)
local INK = Color3.fromHex("111C2B")
local CRANBERRY = Color3.fromHex("F16675")
local SNOW = Color3.fromHex("F5F7F2")

-- Original clean scope: clear lens, thin dark crosshair with a fine centre gap, soft dark edge and a
-- near-black surround; a small ammo readout replaces the hidden HUD.
local function buildScope(parent: Instance): (ScreenGui, TextLabel)
	local gui = Instance.new("ScreenGui")
	gui.Name = "GGEScope"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Enabled = false
	local lens = Instance.new("Frame")
	lens.Name = "Lens"
	lens.AnchorPoint = Vector2.new(0.5, 0.5)
	lens.Position = UDim2.fromScale(0.5, 0.5)
	lens.SizeConstraint = Enum.SizeConstraint.RelativeYY
	lens.Size = UDim2.fromScale(0.9, 0.9)
	lens.BackgroundTransparency = 1
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = lens
	-- A very thick border paints everything just outside the lens dark.
	local surround = Instance.new("UIStroke")
	surround.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	surround.Color = Color3.fromHex("05080D")
	surround.Thickness = 2000
	surround.Parent = lens
	-- Soft inner edge: a few rings fading toward the centre.
	for index, transparency in { 0.15, 0.45, 0.7 } do
		local edge = Instance.new("Frame")
		edge.AnchorPoint = Vector2.new(0.5, 0.5)
		edge.Position = UDim2.fromScale(0.5, 0.5)
		edge.Size = UDim2.new(1, -(index - 1) * 16, 1, -(index - 1) * 16)
		edge.BackgroundTransparency = 1
		local edgeRound = Instance.new("UICorner")
		edgeRound.CornerRadius = UDim.new(1, 0)
		edgeRound.Parent = edge
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex("05080D")
		stroke.Thickness = 10
		stroke.Transparency = transparency
		stroke.Parent = edge
		edge.Parent = lens
	end
	-- Thin crosshair: full-width hairlines with a small centre gap, heavier toward the edge.
	for _, arm in
		{
			{ 0.5, 0.25, 2, 0.46 },
			{ 0.5, 0.75, 2, 0.46 },
			{ 0.25, 0.5, 0.46, 2 },
			{ 0.75, 0.5, 0.46, 2 },
		}
	do
		local vertical = arm[3] == 2
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(arm[1], arm[2])
		bar.Size = if vertical then UDim2.new(0, 2, arm[4], 0) else UDim2.new(arm[3], 0, 0, 2)
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = INK
		bar.Parent = lens
		local post = Instance.new("Frame")
		post.AnchorPoint = Vector2.new(0.5, 0.5)
		local outer = if arm[1] < 0.5 or arm[2] < 0.5 then 0.06 else 0.94
		post.Position = if vertical then UDim2.fromScale(0.5, outer) else UDim2.fromScale(outer, 0.5)
		post.Size = if vertical then UDim2.new(0, 6, 0.12, 0) else UDim2.new(0.12, 0, 0, 6)
		post.BorderSizePixel = 0
		post.BackgroundColor3 = INK
		post.Parent = lens
	end
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(4, 4)
	dot.BackgroundColor3 = CRANBERRY
	dot.BorderSizePixel = 0
	local dotRound = Instance.new("UICorner")
	dotRound.CornerRadius = UDim.new(1, 0)
	dotRound.Parent = dot
	dot.Parent = lens
	lens.Parent = gui
	local ammo = Instance.new("TextLabel")
	ammo.Name = "Ammo"
	ammo.AnchorPoint = Vector2.new(1, 1)
	ammo.Position = UDim2.new(1, -28, 1, -24)
	ammo.Size = UDim2.fromOffset(160, 36)
	ammo.BackgroundTransparency = 1
	ammo.Font = Enum.Font.FredokaOne
	ammo.TextSize = 30
	ammo.TextXAlignment = Enum.TextXAlignment.Right
	ammo.TextColor3 = SNOW
	ammo.TextStrokeColor3 = INK
	ammo.TextStrokeTransparency = 0.3
	ammo.Parent = gui
	gui.Parent = parent
	return gui, ammo
end

-- Assigned by Start: touch controls (CombatControls) drive aim and reload through these.
function CombatCamera.SetAimHeld(_: boolean) end
function CombatCamera.Reload() end

function CombatCamera.Start()
	local player = Players.LocalPlayer
	local gameSettings = UserSettings():GetService("UserGameSettings")
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local reloadIntent = folder:WaitForChild(Remotes.REQUEST_RELOAD) :: RemoteEvent
	local playerGui = player:WaitForChild("PlayerGui")
	local scope, scopeAmmo = buildScope(playerGui)
	-- Screens kept while scoped: the scope itself, hit feedback, touch controls and the crosshair (hidden).
	local keep = {
		GGEScope = true,
		GGEHitMarker = true,
		GGECombatControls = true,
		GGECrosshair = true,
		GGEShieldEdge = true,
		GGEDamage = true,
	}
	local hud: { [ScreenGui]: boolean } = {}
	local function hideHud(hide: boolean)
		if hide then
			for _, screen in playerGui:GetChildren() do
				if screen:IsA("ScreenGui") and screen.Enabled and not keep[screen.Name] then
					hud[screen] = true
					screen.Enabled = false
				end
			end
		elseif next(hud) then
			for screen in hud do
				if screen.Parent then
					screen.Enabled = true
				end
			end
			table.clear(hud)
		end
	end
	local scopedShown = false

	local aimHeld = false
	local bound = false
	local owned = false
	local savedRotation: Enum.RotationType? = nil
	local baseFov: number? = nil
	local savedZoom: { number }? = nil
	local zoom: number? = nil
	local offset = Vector3.zero
	local mode: CameraPolicy.Mode = "off"
	local hidden: { [BasePart]: boolean } = {}

	local function setHidden(character: Model?, hide: boolean)
		if hide and character then
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") and not hidden[part] then
					hidden[part] = true
					part.LocalTransparencyModifier = 1
				end
			end
		elseif not hide and next(hidden) then
			for part in hidden do
				if part.Parent then
					part.LocalTransparencyModifier = 0
				end
			end
			table.clear(hidden)
		end
	end

	local function onAim(_: string, state: Enum.UserInputState): Enum.ContextActionResult
		aimHeld = state == Enum.UserInputState.Begin
		return Enum.ContextActionResult.Pass
	end
	local function onReload(_: string, state: Enum.UserInputState): Enum.ContextActionResult
		if state == Enum.UserInputState.Begin then
			reloadIntent:FireServer()
		end
		return Enum.ContextActionResult.Sink
	end
	function CombatCamera.SetAimHeld(held: boolean)
		aimHeld = held and bound
	end
	function CombatCamera.Reload()
		if bound then
			reloadIntent:FireServer()
		end
	end
	local function bind(on: boolean)
		if on == bound then
			return
		end
		bound = on
		if on then
			ContextActionService:BindAction(
				"GGEAim",
				onAim,
				false,
				Enum.UserInputType.MouseButton2,
				Enum.KeyCode.ButtonL2
			)
			ContextActionService:BindAction(
				"GGEReload",
				onReload,
				false,
				Enum.KeyCode.R,
				Enum.KeyCode.ButtonX
			)
		else
			ContextActionService:UnbindAction("GGEAim")
			ContextActionService:UnbindAction("GGEReload")
			aimHeld = false
		end
	end

	UserInputService.WindowFocusReleased:Connect(function()
		aimHeld = false
	end)
	player.CharacterAdded:Connect(function()
		aimHeld = false
		offset = Vector3.zero
		table.clear(hidden)
	end)

	-- Before the camera update: decide the mode and set the shoulder offset the camera reads.
	RunService:BindToRenderStep(
		"GGECombatCameraMode",
		Enum.RenderPriority.Camera.Value - 1,
		function(dt: number)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local tool = character and character:FindFirstChildOfClass("Tool")
			local key = tool and tool:GetAttribute("GGEWeapon")
			local weapon = if type(key) == "string" then (config.Weapons :: any)[key] else nil
			local position = if root and root:IsA("BasePart") then root.Position else Vector3.zero
			mode = CameraPolicy.Mode({
				armed = weapon ~= nil,
				alive = humanoid ~= nil and humanoid.Health > 0,
				inSafeZone = Zones.IsInSafeZone({ x = position.X, y = position.Y, z = position.Z }),
				menuOpen = GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() ~= nil,
				aimHeld = aimHeld,
				scoped = weapon ~= nil and weapon.scope == true,
				reloading = tool ~= nil and tool:GetAttribute("Reloading") == true,
			})
			bind(mode ~= "off")
			local target = if mode == "off" then Vector3.zero elseif mode == "hip" then SHOULDER else ADS
			if mode ~= "off" and character and character:GetAttribute("GGEStance") == "crouch" then
				target -= Vector3.new(0, settings.CROUCH_DROP, 0)
			end
			offset = offset:Lerp(target, CameraPolicy.Blend(dt, settings.BLEND_SPEED))
			if mode == "off" and offset.Magnitude < 0.01 then
				offset = Vector3.zero
			end
			if humanoid and humanoid.CameraOffset ~= offset then
				humanoid.CameraOffset = offset
			end
			if player:GetAttribute("GGEAim") ~= mode then
				player:SetAttribute("GGEAim", mode)
			end
		end
	)

	-- After the camera (and WeaponFX's kick at Camera+1): cursor lock, facing, field of view, scope.
	RunService:BindToRenderStep(
		"GGECombatCameraView",
		Enum.RenderPriority.Camera.Value + 2,
		function(dt: number)
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			if mode ~= "off" then
				if not owned then
					owned = true
					savedRotation = gameSettings.RotationType
					baseFov = baseFov or camera.FieldOfView
					savedZoom = { player.CameraMinZoomDistance, player.CameraMaxZoomDistance }
					zoom = (camera.CFrame.Position - camera.Focus.Position).Magnitude
				end
				-- Fixed, smoothed combat framing: pin the zoom range to one blended distance.
				local wanted = if mode == "hip" then settings.HIP_ZOOM else settings.ADS_ZOOM
				zoom = (zoom or wanted)
					+ (wanted - (zoom or wanted)) * CameraPolicy.Blend(dt, settings.FOV_SPEED)
				player.CameraMinZoomDistance = zoom :: number
				player.CameraMaxZoomDistance = zoom :: number
				if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
					UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
				end
				if gameSettings.RotationType ~= Enum.RotationType.CameraRelative then
					gameSettings.RotationType = Enum.RotationType.CameraRelative
				end
			elseif owned then
				owned = false
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				gameSettings.RotationType = savedRotation or Enum.RotationType.MovementRelative
				if savedZoom then
					player.CameraMaxZoomDistance = savedZoom[2]
					player.CameraMinZoomDistance = savedZoom[1]
					savedZoom, zoom = nil, nil
				end
			end
			local character = player.Character
			local sprinting = character ~= nil and character:GetAttribute("GGEStance") == "sprint"
			if sprinting and not baseFov then
				baseFov = camera.FieldOfView -- restored once the sprint ends
			end
			local base = baseFov or camera.FieldOfView
			local fov = if mode == "scope"
				then settings.SCOPE_FOV
				elseif mode == "ads" then settings.ADS_FOV
				elseif sprinting then base + settings.SPRINT_FOV_BONUS
				else base
			if math.abs(camera.FieldOfView - fov) > 0.05 then
				camera.FieldOfView += (fov - camera.FieldOfView) * CameraPolicy.Blend(dt, settings.FOV_SPEED)
			elseif mode == "off" and baseFov and not sprinting then
				camera.FieldOfView = baseFov
				baseFov = nil
			end
			local scoped = mode == "scope" and camera.FieldOfView < settings.ADS_FOV - 4
			scope.Enabled = scoped
			setHidden(character, scoped)
			if scoped ~= scopedShown then
				scopedShown = scoped
				hideHud(scoped)
			end
			if scoped then
				local tool = character and character:FindFirstChildOfClass("Tool")
				local ammo = tool and tool:GetAttribute("Ammo")
				local magazine = tool and tool:GetAttribute("Magazine")
				scopeAmmo.Text = if ammo
					then string.format("%d / %d", ammo :: number, (magazine or ammo) :: number)
					else ""
			end
		end
	)
end

return CombatCamera
