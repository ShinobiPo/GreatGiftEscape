--!strict
-- Gameplay HUD from the Figma design (GGE / Components). Display only: it reads server events,
-- replicated Humanoid health, Tool attributes and guard attributes. Its only intent is the
-- Shield Supply purchase request, which the server validates.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local GameConfig = require(Shared.Config.GameConfig)
local Combat = require(Shared.Config.Combat)
local Village = require(Shared.Config.Village)
local HudModel = require(Shared.Hud.HudModel)
local ResultsPanel = require(script.Parent.ResultsPanel)
local Theme = require(script.Parent.Hud.Theme)
local ShieldShop = require(script.Parent.Hud.ShieldShop)
local LoadoutPanel = require(script.Parent.Hud.Loadout)
local Shields = require(Shared.Config.Shields)

local HudController = {}

local C = Theme.Colors
local hudConfig = GameConfig.Hud
local extraction = GameConfig.Extraction

-- One container per screen corner or edge; each carries its own UIScale so the layout scales
-- around its anchor and never drifts off-screen.
local function anchorFrame(root: Instance, name: string, anchor: Vector2, scale: UIScale): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = anchor
	frame.Position = UDim2.new(anchor.X, 0, anchor.Y, 0)
	frame.Size = UDim2.fromOffset(0, 0)
	frame.AutomaticSize = Enum.AutomaticSize.XY
	scale:Clone().Parent = frame
	frame.Parent = root
	return frame
end

local function list(parent: Instance, direction: Enum.FillDirection, align: Enum.HorizontalAlignment)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = direction
	layout.HorizontalAlignment = align
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, Theme.Gap)
	layout.Parent = parent
end

local function capitalize(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

function HudController.Start()
	local player = Players.LocalPlayer
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local results = folder:WaitForChild(Remotes.ROUND_RESULTS) :: RemoteEvent
	local roundChanged = folder:WaitForChild(Remotes.ROUND_STATE_CHANGED) :: RemoteEvent
	local coinsChanged = folder:WaitForChild(Remotes.COINS_CHANGED) :: RemoteEvent
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent
	local extractionChanged = folder:WaitForChild(Remotes.EXTRACTION_CHANGED) :: RemoteEvent
	local shot = folder:WaitForChild(Remotes.COMBAT_SHOT) :: RemoteEvent
	local notice = folder:WaitForChild(Remotes.NOTICE) :: RemoteEvent
	local getPlayerState = folder:WaitForChild(Remotes.GET_PLAYER_STATE) :: RemoteFunction
	local shieldChanged = folder:WaitForChild(Remotes.SHIELD_CHANGED) :: RemoteEvent
	local purchaseShield = folder:WaitForChild(Remotes.PURCHASE_SHIELD) :: RemoteEvent

	-- The HUD hotbar replaces Roblox's default backpack bar (same tools, same 1-3 keys).
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "GiftEscapeHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[side] = UDim.new(0, Theme.Margin)
	end
	padding.Parent = root
	root.Parent = gui

	local scale = Instance.new("UIScale")
	local topLeft = anchorFrame(root, "TopLeft", Vector2.new(0, 0), scale)
	local topCenter = anchorFrame(root, "TopCenter", Vector2.new(0.5, 0), scale)
	local topRight = anchorFrame(root, "TopRight", Vector2.new(1, 0), scale)
	local bottomLeft = anchorFrame(root, "BottomLeft", Vector2.new(0, 1), scale)
	local bottomCenter = anchorFrame(root, "BottomCenter", Vector2.new(0.5, 1), scale)
	local bottomRight = anchorFrame(root, "BottomRight", Vector2.new(1, 1), scale)
	list(topCenter, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Center)
	list(topRight, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Right)
	list(bottomCenter, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center)
	list(topLeft, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Left)
	local shop: ShieldShop.Shop? = ShieldShop.Create(topLeft, root, purchaseShield)
	local loadout = LoadoutPanel.Create(
		topLeft,
		root,
		folder:WaitForChild(Remotes.SET_LOADOUT) :: RemoteEvent,
		folder:WaitForChild(Remotes.INVENTORY_CHANGED) :: RemoteEvent,
		folder:WaitForChild(Remotes.GET_INVENTORY) :: RemoteFunction
	)

	local function rescale()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local view = camera.ViewportSize
		local ref = hudConfig.REFERENCE_SIZE
		local value =
			math.clamp(math.min(view.X / ref.x, view.Y / ref.y), hudConfig.MIN_SCALE, hudConfig.MAX_SCALE)
		-- Studio's device emulator and touch laptops also report a keyboard, so touch alone decides.
		local touch = UserInputService.TouchEnabled
		if touch then
			value = math.max(value, hudConfig.TOUCH_MIN_SCALE)
		end
		bottomLeft.Position = UDim2.new(0, 0, 1, if touch then -hudConfig.TOUCH_THUMBSTICK_CLEARANCE else 0)
		for _, container in root:GetChildren() do
			local s = container:FindFirstChildOfClass("UIScale")
			if s and container:IsA("Frame") and container.BackgroundTransparency == 1 then
				s.Scale = value
			end
		end
		if shop then
			shop.Fit(view)
		end
		loadout.Fit(view)
	end

	-- HUD/Signal Chip: current risk zone.
	local zoneChip = Theme.Panel(topLeft, "RiskZone", Vector2.new(176, 48))
	zoneChip.LayoutOrder = 1
	local zoneRisk = Theme.Text(
		zoneChip,
		"Risk",
		Theme.UIBold,
		11,
		C.Gold,
		UDim2.fromOffset(14, 6),
		UDim2.new(1, -24, 0, 14)
	)
	local zoneName = Theme.Text(
		zoneChip,
		"Zone",
		Theme.Display,
		19,
		C.Snow,
		UDim2.fromOffset(14, 20),
		UDim2.new(1, -24, 0, 22)
	)
	local zoneBar = Instance.new("Frame")
	zoneBar.Name = "Accent"
	zoneBar.BorderSizePixel = 0
	zoneBar.Size = UDim2.new(0, 3, 1, -16)
	zoneBar.Position = UDim2.fromOffset(4, 8)
	zoneBar.Parent = zoneChip

	-- HUD/Extraction: round clock, open landing zone, or Santa's arrival countdown.
	local extractPanel = Theme.Panel(topCenter, "Extraction", Vector2.new(196, 88))
	extractPanel.LayoutOrder = 1
	local extractAccent = Instance.new("Frame")
	extractAccent.Name = "Accent"
	extractAccent.BorderSizePixel = 0
	extractAccent.Size = UDim2.new(0, 3, 1, -16)
	extractAccent.Position = UDim2.fromOffset(4, 8)
	extractAccent.Parent = extractPanel
	local extractTitle = Theme.Text(
		extractPanel,
		"Title",
		Theme.UIBold,
		11,
		C.Gold,
		UDim2.fromOffset(16, 6),
		UDim2.new(1, -24, 0, 14)
	)
	local extractClock = Theme.Text(
		extractPanel,
		"Clock",
		Theme.Display,
		32,
		C.Snow,
		UDim2.fromOffset(16, 20),
		UDim2.new(1, -24, 0, 38)
	)
	local extractHint = Theme.Text(
		extractPanel,
		"Hint",
		Theme.UI,
		12,
		C.Muted,
		UDim2.fromOffset(16, 62),
		UDim2.new(1, -24, 0, 16)
	)
	extractClock.Name = "Timer" -- kept for existing Studio test probes that read the round clock

	local toast = Theme.Panel(topCenter, "Notice", Vector2.new(300, 34))
	toast.LayoutOrder = 2
	toast.Visible = false
	local toastText = Theme.Text(
		toast,
		"Text",
		Theme.UIBold,
		14,
		C.Snow,
		UDim2.fromOffset(12, 0),
		UDim2.new(1, -24, 1, 0),
		Enum.TextXAlignment.Center
	)
	toastText.TextWrapped = true

	local profilePanel = Theme.Panel(topCenter, "ProfileStatus", Vector2.new(300, 34))
	profilePanel.LayoutOrder = 3
	local profileText = Theme.Text(
		profilePanel,
		"Text",
		Theme.UIBold,
		13,
		C.Snow,
		UDim2.fromOffset(12, 0),
		UDim2.new(1, -24, 1, 0),
		Enum.TextXAlignment.Center
	)
	profileText.TextWrapped = true
	local function renderProfileStatus()
		local status = player:GetAttribute("GGEProfileStatus")
		profileText.Text = if status == "temporary"
			then "Saved profile unavailable. Progress cannot be saved."
			elseif status == "retrying" then "Progress save delayed. Retrying."
			elseif status == "memory" then "Studio test profile. Progress is temporary."
			elseif status == "loading" then "Loading saved profile."
			else ""
		profilePanel.Visible = profileText.Text ~= ""
	end
	player:GetAttributeChangedSignal("GGEProfileStatus"):Connect(renderProfileStatus)
	renderProfileStatus()

	-- HUD/Loot Counter: carried gifts and secured (extracted) coins.
	local loot = Theme.Panel(topRight, "Loot", Vector2.new(172, 48))
	loot.LayoutOrder = 1
	local giftsLabel = Theme.Text(
		loot,
		"GiftsLabel",
		Theme.UIBold,
		10,
		C.Muted,
		UDim2.fromOffset(12, 6),
		UDim2.fromOffset(70, 12)
	)
	giftsLabel.Text = "GIFTS"
	local gifts = Theme.Text(
		loot,
		"Gifts",
		Theme.Display,
		20,
		C.Snow,
		UDim2.fromOffset(12, 18),
		UDim2.fromOffset(70, 24)
	)
	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.BorderSizePixel = 0
	divider.BackgroundColor3 = C.Stroke
	divider.Size = UDim2.new(0, 1, 1, -16)
	divider.Position = UDim2.new(0.5, 0, 0, 8)
	divider.Parent = loot
	local securedLabel = Theme.Text(
		loot,
		"SecuredLabel",
		Theme.UIBold,
		10,
		C.Gold,
		UDim2.new(0.5, 12, 0, 6),
		UDim2.fromOffset(70, 12)
	)
	securedLabel.Text = "SECURED"
	local secured = Theme.Text(
		loot,
		"Secured",
		Theme.Display,
		20,
		C.Gold,
		UDim2.new(0.5, 12, 0, 18),
		UDim2.fromOffset(70, 24)
	)
	gifts.Text, secured.Text = "–", "–"

	-- HUD/Villain Threat.
	local threat = Theme.Panel(topRight, "Threat", Vector2.new(172, 44))
	threat.LayoutOrder = 2
	threat.Visible = false
	local threatStroke = threat:FindFirstChild("Stroke") :: UIStroke
	local threatTitle = Theme.Text(
		threat,
		"Title",
		Theme.UIBold,
		10,
		C.Cranberry,
		UDim2.fromOffset(12, 5),
		UDim2.new(1, -20, 0, 12)
	)
	threatTitle.Text = "VILLAIN THREAT"
	local threatText = Theme.Text(
		threat,
		"Text",
		Theme.UIBold,
		14,
		C.Snow,
		UDim2.fromOffset(12, 18),
		UDim2.new(1, -20, 0, 20)
	)

	-- HUD/Vitals: real Humanoid health plus the server-owned shield (row shown only while equipped).
	local vitals = Theme.Panel(bottomLeft, "Vitals", Vector2.new(176, 48))
	local vitalsStroke = vitals:FindFirstChild("Stroke") :: UIStroke
	local healthLabel = Theme.Text(
		vitals,
		"HealthLabel",
		Theme.UIBold,
		11,
		C.Snow,
		UDim2.fromOffset(12, 7),
		UDim2.fromOffset(90, 14)
	)
	healthLabel.Text = "HEALTH"
	local healthValue = Theme.Text(
		vitals,
		"HealthValue",
		Theme.UIBold,
		11,
		C.Snow,
		UDim2.new(1, -92, 0, 7),
		UDim2.fromOffset(80, 14),
		Enum.TextXAlignment.Right
	)
	local healthTrack, healthFill =
		Theme.Bar(vitals, "HealthBar", C.Cranberry, UDim2.fromOffset(12, 27), UDim2.new(1, -24, 0, 8))
	local protected = Theme.Text(
		vitals,
		"Protected",
		Theme.UIBold,
		10,
		C.Cyan,
		UDim2.fromOffset(70, 7),
		UDim2.fromOffset(60, 14)
	)
	protected.Text = "PROTECTED"
	protected.Visible = false
	local shieldLabel = Theme.Text(
		vitals,
		"ShieldLabel",
		Theme.UIBold,
		11,
		C.Cyan,
		UDim2.fromOffset(12, 44),
		UDim2.fromOffset(100, 14)
	)
	local shieldValue = Theme.Text(
		vitals,
		"ShieldValue",
		Theme.UIBold,
		11,
		C.Cyan,
		UDim2.new(1, -92, 0, 44),
		UDim2.fromOffset(80, 14),
		Enum.TextXAlignment.Right
	)
	local shieldTrack, shieldFill =
		Theme.Bar(vitals, "ShieldBar", C.Cyan, UDim2.fromOffset(12, 63), UDim2.new(1, -24, 0, 8))
	local labels: { [string]: string } = {}
	for _, tier in Shields.TIERS do
		labels[tier.id] = tier.label
	end
	-- Screen-edge flash for the local player's own shield hits and breaks.
	local edgeGui = Instance.new("ScreenGui")
	edgeGui.Name = "GGEShieldEdge"
	edgeGui.IgnoreGuiInset = true
	edgeGui.ResetOnSpawn = false
	edgeGui.DisplayOrder = 3
	local edge = Instance.new("Frame")
	edge.Size = UDim2.fromScale(1, 1)
	edge.BackgroundTransparency = 1
	local edgeStroke = Instance.new("UIStroke")
	edgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edgeStroke.Thickness = 0
	edgeStroke.Color = C.Cyan
	edgeStroke.Parent = edge
	edge.Parent = edgeGui
	edgeGui.Parent = player:WaitForChild("PlayerGui")
	local function edgeFlash(broken: boolean)
		edgeStroke.Thickness = if broken then 34 else 18
		edgeStroke.Transparency = if broken then 0.15 else 0.45
		TweenService:Create(edgeStroke, TweenInfo.new(if broken then 0.6 else 0.3), { Transparency = 1 })
			:Play()
	end

	local shieldVersion = 0
	local vitalsHome: UDim2? = nil
	local function showShield(tierId: string?, capacity: number, maximum: number, event: string)
		local equipped = tierId ~= nil and capacity > 0
		shieldLabel.Visible, shieldValue.Visible, shieldTrack.Visible = equipped, equipped, equipped
		vitals.Size = UDim2.fromOffset(176, if equipped then 82 else 48)
		-- Shield sits above health while equipped (the order players read first).
		local healthY = if equipped then 44 else 7
		shieldLabel.Position = UDim2.fromOffset(12, 7)
		shieldValue.Position = UDim2.new(1, -92, 0, 7)
		shieldTrack.Position = UDim2.fromOffset(12, 27)
		healthLabel.Position = UDim2.fromOffset(12, healthY)
		healthValue.Position = UDim2.new(1, -92, 0, healthY)
		protected.Position = UDim2.fromOffset(70, healthY)
		healthTrack.Position = UDim2.fromOffset(12, healthY + 20)
		if equipped and tierId then
			shieldLabel.Text = string.upper(labels[tierId] or tierId)
			shieldValue.Text = string.format("%d / %d", math.ceil(capacity), maximum)
			shieldFill.Size = UDim2.fromScale(HudModel.Fraction(capacity, maximum), 1)
		end
		if shop then
			shop.SetShield(if equipped then tierId else nil, capacity)
		end
		-- Hit and break feedback: a short border flash (cyan on hit, cranberry on break).
		if event == "hit" or event == "broken" then
			edgeFlash(event == "broken")
			if event == "broken" then
				-- A short shake of the vitals panel.
				local home = vitalsHome or vitals.Position
				vitalsHome = home
				for step = 1, 6 do
					task.delay(step * 0.035, function()
						vitals.Position = if step == 6
							then home
							else home + UDim2.fromOffset(if step % 2 == 0 then 4 else -4, 0)
					end)
				end
			end
			shieldVersion += 1
			local version = shieldVersion
			vitalsStroke.Color = if event == "broken" then C.Cranberry else C.Cyan
			vitalsStroke.Thickness = 2
			task.delay(if event == "broken" then 0.9 else 0.25, function()
				if shieldVersion == version then
					vitalsStroke.Color = C.Stroke
					vitalsStroke.Thickness = 1
				end
			end)
		end
	end
	showShield(nil, 0, 0, "init")
	shieldChanged.OnClientEvent:Connect(showShield)

	-- HUD/Throwable Slot: throwables are not implemented; placeholder only when explicitly enabled.
	if hudConfig.SHOW_UNAVAILABLE then
		local throwable = Theme.Panel(bottomRight, "Throwable", Vector2.new(56, 64))
		local label = Theme.Text(
			throwable,
			"Label",
			Theme.UIBold,
			10,
			C.Muted,
			UDim2.fromOffset(0, 0),
			UDim2.fromScale(1, 1),
			Enum.TextXAlignment.Center
		)
		label.TextWrapped = true
		label.Text = "THROW\nSOON"
	end

	-- HUD/Weapon Slot ×3: the server-issued Combat tools, in loadout order.
	-- Each slot carries an ammo bar under the count: it drains per shot and refills over the server reload
	-- time, so the reload reads at a glance. The equipped slot is larger with a gold frame.
	type Slot = {
		button: TextButton,
		stroke: UIStroke,
		name: TextLabel,
		ammo: TextLabel,
		fill: Frame,
		tool: Tool?,
		reloadAt: number?,
		reload: number,
	}
	local slots: { Slot } = {}
	local hitUntil = 0
	for index, key in Combat.Loadout do
		local weapon = Combat.Weapons[key]
		local button = Instance.new("TextButton")
		button.Name = "Weapon" .. index
		button.Text = ""
		button.AutoButtonColor = false
		button.LayoutOrder = index
		button.Size = UDim2.fromOffset(96, 64)
		button.BackgroundColor3 = C.Ink
		button.BackgroundTransparency = 0.08
		button.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, Theme.Radius)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = C.Stroke
		stroke.Thickness = 1
		stroke.Parent = button
		local keyLabel = Theme.Text(
			button,
			"Key",
			Theme.UIBold,
			10,
			C.Muted,
			UDim2.fromOffset(8, 4),
			UDim2.fromOffset(20, 12)
		)
		keyLabel.Text = tostring(index)
		local name = Theme.Text(
			button,
			"Name",
			Theme.UIBold,
			13,
			C.Snow,
			UDim2.fromOffset(8, 20),
			UDim2.new(1, -14, 0, 18)
		)
		name.Text = if weapon then weapon.label else key
		-- Long names ("Gingerbread Breaker") shrink to fit instead of truncating.
		name.TextScaled = true
		local fit = Instance.new("UITextSizeConstraint")
		fit.MaxTextSize = 13
		fit.MinTextSize = 9
		fit.Parent = name
		local ammo = Theme.Text(
			button,
			"Ammo",
			Theme.UIBold,
			12,
			C.Muted,
			UDim2.fromOffset(8, 40),
			UDim2.new(1, -14, 0, 16)
		)
		ammo.Text = "– / –"
		local _, fill = Theme.Bar(button, "AmmoBar", C.Gold, UDim2.new(0, 8, 1, -8), UDim2.new(1, -16, 0, 3))
		button.Visible = false
		button.Parent = bottomCenter
		slots[index] = {
			button = button,
			stroke = stroke,
			name = name,
			ammo = ammo,
			fill = fill,
			tool = nil,
			reloadAt = nil,
			reload = if weapon then weapon.reload else 1.5,
		}
	end

	local function equippedTool(): Tool?
		local character = player.Character
		return if character then character:FindFirstChildOfClass("Tool") else nil
	end

	-- HUD/Ammo readout (reference sheet 2): the equipped blaster's magazine in large type with its name
	-- underneath, left of the hotbar. Reserve ammo is deferred, so it shows the magazine only.
	local readout = Theme.Panel(bottomCenter, "AmmoReadout", Vector2.new(124, 72))
	readout.LayoutOrder = 0
	readout.Visible = false
	local readoutAmmo = Theme.Text(
		readout,
		"Ammo",
		Theme.UIBold,
		26,
		C.Snow,
		UDim2.fromOffset(10, 8),
		UDim2.new(1, -20, 0, 32),
		Enum.TextXAlignment.Right
	)
	local readoutName = Theme.Text(
		readout,
		"WeaponName",
		Theme.UIBold,
		11,
		C.Muted,
		UDim2.fromOffset(10, 44),
		UDim2.new(1, -20, 0, 16),
		Enum.TextXAlignment.Right
	)

	local function refreshSlots()
		local current = equippedTool()
		readout.Visible = current ~= nil
		if current then
			local ammo, magazine = current:GetAttribute("Ammo"), current:GetAttribute("Magazine")
			local reloading = current:GetAttribute("Reloading") == true
			readoutAmmo.Text = if reloading
				then "RELOAD"
				else string.format(
					"%d / %d",
					if type(ammo) == "number" then ammo else 0,
					if type(magazine) == "number" then magazine else 0
				)
			readoutAmmo.TextColor3 = if reloading then C.Cyan elseif ammo == 0 then C.Cranberry else C.Snow
			-- Per-item rarity: "EPIC · NORTH STAR" in the rarity colour.
			local rarity = current:GetAttribute("Rarity")
			local tier = if type(rarity) == "string" then (Combat.Rarity :: any)[rarity] else nil
			readoutName.Text = if tier
				then string.format("%s · %s", string.upper(rarity :: string), string.upper(current.Name))
				else string.upper(current.Name)
			readoutName.TextColor3 = if tier
				then Color3.fromRGB(tier.color[1], tier.color[2], tier.color[3])
				else C.Muted
		end
		for _, slot in slots do
			local tool = slot.tool
			slot.button.Visible = tool ~= nil and tool.Parent ~= nil
			if tool then
				local active = tool == current
				slot.stroke.Color = if active then C.Gold else C.Stroke
				slot.stroke.Thickness = if active then 2 else 1
				slot.button.Size = if active then UDim2.fromOffset(108, 72) else UDim2.fromOffset(96, 64)
				slot.button.BackgroundColor3 = if active then C.Panel else C.Ink
				local ammo, magazine = tool:GetAttribute("Ammo"), tool:GetAttribute("Magazine")
				local reloading = tool:GetAttribute("Reloading") == true
				if reloading and not slot.reloadAt then
					slot.reloadAt = os.clock()
				elseif not reloading then
					slot.reloadAt = nil
				end
				local fraction = if type(ammo) == "number"
						and type(magazine) == "number"
						and magazine > 0
					then ammo / magazine
					else 0
				local low = fraction <= 0.25
				slot.fill.Size = UDim2.fromScale(if reloading then 0 else fraction, 1)
				slot.fill.BackgroundColor3 = if reloading then C.Cyan elseif low then C.Cranberry else C.Gold
				if reloading then
					slot.ammo.Text = "RELOADING"
					slot.ammo.TextColor3 = C.Cyan
				elseif active and os.clock() < hitUntil then
					slot.ammo.Text = "HIT"
					slot.ammo.TextColor3 = C.Gold
				else
					slot.ammo.Text = string.format(
						"%02d / %02d",
						if type(ammo) == "number" then ammo else 0,
						if type(magazine) == "number" then magazine else 0
					)
					slot.ammo.TextColor3 = if active and low
						then C.Cranberry
						elseif active then C.Gold
						elseif ammo == 0 then C.Cranberry
						else C.Muted
				end
			end
		end
	end

	local function track(item: Instance)
		if not item:IsA("Tool") then
			return
		end
		local key = item:GetAttribute("GGEWeapon")
		local index = if type(key) == "string" then table.find(Combat.Loadout, key) else nil
		if not index or item:GetAttribute("GGEHudBound") then
			refreshSlots()
			return
		end
		item:SetAttribute("GGEHudBound", true)
		slots[index].tool = item
		item:GetAttributeChangedSignal("Ammo"):Connect(refreshSlots)
		item:GetAttributeChangedSignal("Reloading"):Connect(refreshSlots)
		item.AncestryChanged:Connect(refreshSlots)
		refreshSlots()
	end

	local function equip(index: number)
		local slot = slots[index]
		local tool = slot and slot.tool
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not tool or not humanoid or humanoid.Health <= 0 then
			return
		end
		if tool.Parent == character then
			humanoid:UnequipTools()
		elseif tool.Parent == player:FindFirstChildOfClass("Backpack") then
			humanoid:EquipTool(tool)
		end
	end

	local function cycle(step: number)
		local current = equippedTool()
		local from = 0
		for index, slot in slots do
			if slot.tool == current then
				from = index
			end
		end
		for offset = 1, #slots do
			local index = (from - 1 + step * offset) % #slots + 1
			if slots[index].tool and slots[index].tool ~= current then
				equip(index)
				return
			end
		end
	end

	for index, slot in slots do
		slot.button.Activated:Connect(function()
			equip(index)
		end)
	end
	local keys = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }
	ContextActionService:BindAction(
		"GGEHotbar",
		function(_, inputState, input)
			if inputState ~= Enum.UserInputState.Begin then
				return Enum.ContextActionResult.Pass
			end
			if input.KeyCode == Enum.KeyCode.ButtonL1 then
				cycle(-1)
			elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
				cycle(1)
			else
				local index = table.find(keys, input.KeyCode)
				if index then
					equip(index)
				end
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.KeyCode.One,
		Enum.KeyCode.Two,
		Enum.KeyCode.Three,
		Enum.KeyCode.ButtonL1,
		Enum.KeyCode.ButtonR1
	)

	local function watchContainer(container: Instance)
		container.ChildAdded:Connect(track)
		for _, item in container:GetChildren() do
			track(item)
		end
	end
	player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			watchContainer(child)
		end
	end)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		watchContainer(backpack)
	end

	shot.OnClientEvent:Connect(
		function(userId: number, _visual: string, _origin: Vector3, _ends: { Vector3 }, hit: boolean)
			if hit and userId == player.UserId then
				hitUntil = os.clock() + 0.45
				refreshSlots()
				task.delay(0.46, refreshSlots)
			end
		end
	)

	-- Health and spawn protection from the replicated Humanoid.
	local healthConnections: { RBXScriptConnection } = {}
	local function showHealth(humanoid: Humanoid)
		local value = math.max(0, math.ceil(humanoid.Health))
		healthValue.Text = string.format("%d / %d", value, math.ceil(humanoid.MaxHealth))
		healthFill.Size = UDim2.fromScale(HudModel.Fraction(humanoid.Health, humanoid.MaxHealth), 1)
	end
	local function onCharacter(character: Model)
		for _, connection in healthConnections do
			connection:Disconnect()
		end
		table.clear(healthConnections)
		watchContainer(character)
		local function protection()
			protected.Visible = character:FindFirstChild("GGESpawnProtection") ~= nil
		end
		table.insert(healthConnections, character.ChildAdded:Connect(protection))
		table.insert(healthConnections, character.ChildRemoved:Connect(protection))
		protection()
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			table.insert(
				healthConnections,
				humanoid.HealthChanged:Connect(function()
					showHealth(humanoid)
				end)
			)
			table.insert(
				healthConnections,
				humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function()
					showHealth(humanoid)
				end)
			)
			showHealth(humanoid)
		end
		refreshSlots()
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end

	-- Loot counter.
	local carried = 0
	local hasCoins, hasCarry = false, false
	local function showCoins(value: number)
		hasCoins = true
		secured.Text = tostring(value)
		if shop then
			shop.SetCoins(value)
		end
	end
	local function showCarry(count: number, capacity: number)
		hasCarry = true
		carried = count
		gifts.Text = string.format("%d / %d", count, capacity)
		gifts.TextColor3 = if count >= capacity and capacity > 0 then C.Gold else C.Snow
	end
	coinsChanged.OnClientEvent:Connect(showCoins)
	carryChanged.OnClientEvent:Connect(showCarry)

	-- Round clock and extraction state.
	local phase, roundSeconds = "", 0
	local activePoint: string? = nil
	local channel: { carried: number, progress: number }? = nil
	local function renderExtraction()
		if channel then
			local seconds, arriving = HudModel.ExtractionCountdown(
				channel.carried,
				channel.progress,
				extraction.ARRIVAL_SECONDS,
				extraction.BASE_SECONDS,
				extraction.PER_GIFT_SECONDS
			)
			extractTitle.Text = if arriving then "SANTA ARRIVAL" else "LOADING THE SLEIGH"
			extractTitle.TextColor3 = C.Gold
			extractAccent.BackgroundColor3 = C.Gold
			extractClock.Text = HudModel.Clock(seconds)
			extractHint.Text = "Hold the landing zone"
		elseif phase == "Round" then
			extractTitle.Text = if activePoint then "EXTRACTION OPEN" else "ROUND"
			extractTitle.TextColor3 = if activePoint then C.Evergreen else C.Muted
			extractAccent.BackgroundColor3 = if activePoint then C.Evergreen else C.Stroke
			extractClock.Text = HudModel.Clock(roundSeconds)
			extractHint.Text = if activePoint
				then "Landing zone: " .. capitalize(activePoint) .. (if activePoint:find(" ")
					then ""
					else " side")
				else "Find gifts, then extract"
		else
			extractTitle.Text = string.upper(if phase ~= "" then phase else "Waiting")
			extractTitle.TextColor3 = C.Muted
			extractAccent.BackgroundColor3 = C.Stroke
			extractClock.Text = HudModel.Clock(roundSeconds)
			extractHint.Text = if phase == "Results" then "Round over" else "Gear up in Santa's Outpost"
		end
	end
	roundChanged.OnClientEvent:Connect(function(nextPhase: string, secondsLeft: number)
		phase, roundSeconds = nextPhase, secondsLeft
		if phase ~= "Round" then
			channel = nil
		end
		renderExtraction()
	end)
	extractionChanged.OnClientEvent:Connect(function(point: string?, status: string, progress: number?)
		if status == "active" or status == "inactive" then
			activePoint = point
			channel = nil
		elseif status == "channeling" then
			activePoint = point
			local value = if type(progress) == "number" then progress else 0
			channel = { carried = if channel then channel.carried else carried, progress = value }
		else -- completed or cancelled
			channel = nil
		end
		renderExtraction()
	end)
	renderExtraction()

	-- Notices (existing server Notice remote), restyled as the Figma toast.
	local noticeVersion = 0
	notice.OnClientEvent:Connect(function(kind: string, text: string)
		noticeVersion += 1
		local version = noticeVersion
		toastText.Text = text
		local stroke = toast:FindFirstChild("Stroke") :: UIStroke
		stroke.Color = if kind == "caught"
			then C.Cranberry
			elseif kind == "extraction" then C.Gold
			elseif kind == "expedition" then C.Cyan
			else C.Stroke
		toast.Visible = true
		task.delay(hudConfig.NOTICE_SECONDS, function()
			if noticeVersion == version then
				toast.Visible = false
			end
		end)
	end)

	-- Round results keep the existing panel, hosted below the top-centre stack.
	local resultsHost = Instance.new("Frame")
	resultsHost.Name = "Status"
	resultsHost.BackgroundColor3 = C.Ink
	resultsHost.BackgroundTransparency = 1
	resultsHost.AnchorPoint = Vector2.new(0.5, 0)
	resultsHost.Position = UDim2.new(0.5, 0, 0, 0)
	resultsHost.Size = UDim2.fromOffset(384, 96)
	resultsHost.Parent = root
	results.OnClientEvent:Connect(ResultsPanel.Create(resultsHost, GameConfig.Round.RESULTS_TOP_N))

	-- Reload progress: refill the ammo bar over the weapon's reload time.
	RunService.RenderStepped:Connect(function()
		for _, slot in slots do
			if slot.reloadAt then
				local progress = math.clamp((os.clock() - slot.reloadAt) / slot.reload, 0, 1)
				slot.fill.Size = UDim2.fromScale(progress, 1)
			end
		end
	end)

	-- Risk zone and villain threat, sampled a few times per second from replicated state.
	local zones = Village.DISTRICTS
	local lastZone = ""
	local nextSample = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextSample then
			return
		end
		nextSample = now + 0.2
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not rootPart or not rootPart:IsA("BasePart") then
			return
		end
		local p = rootPart.Position
		local pos = { x = p.X, y = p.Y, z = p.Z }
		local zone = HudModel.ZoneAt(
			pos,
			GameConfig.Outpost.BOUNDS,
			zones,
			hudConfig.DISTRICTS,
			hudConfig.OUTPOST_LABEL,
			hudConfig.OPEN_GROUND_LABEL
		)
		local key = zone.label .. zone.risk
		if key ~= lastZone then
			lastZone = key
			local color = Theme.Risk[zone.risk] or C.Muted
			zoneRisk.Text = string.upper(zone.risk) .. (if zone.risk == "Safe" then " ZONE" else " RISK")
			zoneRisk.TextColor3 = color
			zoneBar.BackgroundColor3 = color
			zoneName.Text = zone.label
			if shop then
				shop.SetInOutpost(zone.risk == "Safe")
			end
			loadout.SetInOutpost(zone.risk == "Safe")
		end

		local guards = {}
		for _, model in Workspace:GetChildren() do
			local pursuit = model:GetAttribute("PursuitState")
			local guardRoot = model:FindFirstChild("HumanoidRootPart")
			if type(pursuit) == "string" and guardRoot and guardRoot:IsA("BasePart") then
				local target = model:GetAttribute("TargetUserId")
				local gp = guardRoot.Position
				table.insert(guards, {
					position = { x = gp.X, y = gp.Y, z = gp.Z },
					pursuit = pursuit,
					targetUserId = if type(target) == "number" then target else 0,
				})
			end
		end
		local found = HudModel.ThreatFor(player.UserId, pos, guards, hudConfig.THREAT_NEARBY_STUDS)
		threat.Visible = found ~= nil
		if found then
			threatText.Text = found.text
			local color = if found.level == "high" then C.Cranberry else C.Gold
			threatStroke.Color = color
			threatTitle.TextColor3 = color
			threatStroke.Thickness = if found.level == "high" then 2 else 1
		end
	end)

	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	rescale()
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Prefer events received while the startup snapshot request is in flight.
	local ok, state = pcall(function()
		return getPlayerState:InvokeServer()
	end)
	if ok and state then
		if not hasCoins then
			showCoins(state.coins)
		end
		if not hasCarry then
			showCarry(state.carried, state.capacity)
		end
	end
end

return HudController
