--!strict
-- Loadout panel (Santa's Outpost): choose which owned blasters to carry out. Sends a SetLoadout intent
-- only; the server validates ownership, slot count and that the player is not deployed.
-- Shows stash counts, what is deployed (at risk) and the expedition rules in one place. One row per
-- owned stack (a blaster at a rarity), coloured by rarity; picking a second rarity of the same blaster
-- swaps it in, since the server allows one stack per blaster type.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Combat = require(Shared.Config.Combat)
local Expedition = require(Shared.Config.Expedition)
local ItemCatalog = require(Shared.Expedition.ItemCatalog)
local Theme = require(script.Parent.Theme)

local C = Theme.Colors
local Loadout = {}

export type Panel = {
	SetInOutpost: (boolean) -> (),
	Fit: (Vector2) -> (),
}

local WIDTH, HEIGHT = 456, 300

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function Loadout.Create(
	openParent: Instance,
	overlayParent: Instance,
	setLoadout: RemoteEvent,
	inventoryChanged: RemoteEvent,
	getInventory: RemoteFunction
): Panel
	local open = Instance.new("TextButton")
	open.Name = "LoadoutButton"
	open.LayoutOrder = 3
	open.Size = UDim2.fromOffset(176, 40)
	open.BackgroundColor3 = C.Panel
	open.AutoButtonColor = true
	open.BorderSizePixel = 0
	open.FontFace = Theme.UIBold
	open.TextSize = 14
	open.TextColor3 = C.Snow
	open.Text = "LOADOUT"
	open.Visible = false
	corner(open, Theme.Radius)
	local openStroke = Instance.new("UIStroke")
	openStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	openStroke.Color = C.Gold
	openStroke.Parent = open
	open.Parent = openParent

	local panel = Theme.Panel(overlayParent, "Loadout", Vector2.new(WIDTH, HEIGHT))
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Visible = false
	panel.ZIndex = 5
	local scale = Instance.new("UIScale")
	scale.Parent = panel

	local kicker = Theme.Text(
		panel,
		"Kicker",
		Theme.UIBold,
		11,
		C.Gold,
		UDim2.fromOffset(18, 12),
		UDim2.fromOffset(260, 14)
	)
	kicker.Text = "SANTA'S OUTPOST"
	local title = Theme.Text(
		panel,
		"Title",
		Theme.Display,
		24,
		C.Snow,
		UDim2.fromOffset(18, 26),
		UDim2.fromOffset(260, 30)
	)
	title.Text = "LOADOUT"
	local status = Theme.Text(
		panel,
		"Status",
		Theme.UIBold,
		12,
		C.Muted,
		UDim2.new(1, -230, 0, 16),
		UDim2.fromOffset(170, 16),
		Enum.TextXAlignment.Right
	)
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Size = UDim2.fromOffset(36, 36)
	close.Position = UDim2.new(1, -48, 0, 10)
	close.BackgroundColor3 = C.Panel
	close.BorderSizePixel = 0
	close.FontFace = Theme.UIBold
	close.TextSize = 16
	close.TextColor3 = C.Snow
	close.Text = "X"
	corner(close, 8)
	close.Parent = panel

	local footer =
		Theme.Text(panel, "Footer", Theme.UI, 12, C.Muted, UDim2.new(0, 18, 1, -46), UDim2.new(1, -36, 0, 36))
	footer.TextWrapped = true
	footer.TextTruncate = Enum.TextTruncate.None
	footer.Text = string.format(
		"Carry up to %d blasters. Leaving the Outpost deploys them: eliminated means lost. Extract to keep your gear and anything you find.",
		Expedition.LOADOUT_SLOTS
	)

	type Row = { button: TextButton, stroke: UIStroke, count: TextLabel, action: TextLabel }
	local rows: { [string]: Row } = {}
	local snapshot: { [string]: any } =
		{ stash = {}, loadout = {}, active = false, deployed = {}, found = {} }

	local list = Instance.new("ScrollingFrame")
	list.Name = "Rows"
	list.Position = UDim2.fromOffset(18, 68)
	list.Size = UDim2.new(1, -36, 0, HEIGHT - 68 - 56)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	list.Parent = panel

	local function selected(key: string): boolean
		return table.find(snapshot.loadout, key) ~= nil
	end

	local function rarityColor(rarity: string): Color3
		local tier = (Combat.Rarity :: any)[rarity]
		local c = tier and tier.color
		return if c then Color3.fromRGB(c[1], c[2], c[3]) else C.Snow
	end

	-- Sort: blaster order (Combat.Loadout), then highest rarity first.
	local function order(key: string): number
		local weapon, rarity = ItemCatalog.Parse(Combat.Weapons, Combat.RarityOrder, key)
		local w = (weapon and table.find(Combat.Loadout, weapon)) or 9
		local r = (rarity and table.find(Combat.RarityOrder, rarity)) or 0
		return w * 10 + (9 - r)
	end

	local function makeRow(key: string): Row
		local weaponKey, rarity = ItemCatalog.Parse(Combat.Weapons, Combat.RarityOrder, key)
		local weapon = weaponKey and (Combat.Weapons :: any)[weaponKey]
		local button = Instance.new("TextButton")
		button.Name = key
		button.Text = ""
		button.LayoutOrder = order(key)
		button.Size = UDim2.new(1, -6, 0, 52)
		button.BackgroundColor3 = C.Panel
		button.BorderSizePixel = 0
		corner(button, 10)
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = C.Stroke
		stroke.Parent = button
		local accent = Instance.new("Frame")
		accent.Name = "Rarity"
		accent.Size = UDim2.new(0, 4, 1, -16)
		accent.Position = UDim2.fromOffset(6, 8)
		accent.BorderSizePixel = 0
		accent.BackgroundColor3 = rarityColor(rarity or "Common")
		accent.Parent = button
		local name = Theme.Text(
			button,
			"Name",
			Theme.UIBold,
			15,
			C.Snow,
			UDim2.fromOffset(18, 7),
			UDim2.new(1, -150, 0, 20)
		)
		name.Text = if weapon then weapon.label else key
		local tag = Theme.Text(
			button,
			"RarityTag",
			Theme.UIBold,
			11,
			rarityColor(rarity or "Common"),
			UDim2.fromOffset(18, 30),
			UDim2.fromOffset(80, 14)
		)
		tag.Text = string.upper(rarity or "")
		local count = Theme.Text(
			button,
			"Count",
			Theme.UI,
			12,
			C.Muted,
			UDim2.fromOffset(100, 29),
			UDim2.new(1, -250, 0, 16)
		)
		local action = Theme.Text(
			button,
			"Action",
			Theme.UIBold,
			13,
			C.Snow,
			UDim2.new(1, -124, 0, 16),
			UDim2.fromOffset(110, 20),
			Enum.TextXAlignment.Right
		)
		button.Parent = list
		button.Activated:Connect(function()
			if snapshot.active or (snapshot.stash[key] or 0) < 1 then
				return
			end
			local picks = table.clone(snapshot.loadout)
			local at = table.find(picks, key)
			if at then
				table.remove(picks, at)
			else
				-- Swap out another rarity of the same blaster, else make room in the slots.
				for index = #picks, 1, -1 do
					if ItemCatalog.Parse(Combat.Weapons, Combat.RarityOrder, picks[index]) == weaponKey then
						table.remove(picks, index)
					end
				end
				if #picks >= Expedition.LOADOUT_SLOTS then
					table.remove(picks, #picks)
				end
				table.insert(picks, key)
			end
			setLoadout:FireServer(picks)
		end)
		return { button = button, stroke = stroke, count = count, action = action }
	end

	local function refresh()
		local active = snapshot.active == true
		status.Text = if active then "DEPLOYED · GEAR AT RISK" else "AT HOME · SAFE"
		status.TextColor3 = if active then C.Cranberry else C.Evergreen
		-- Rows for every stack the player has anywhere (stash, deployed, found, loadout).
		local keys: { [string]: boolean } = {}
		for _, bucket in { snapshot.stash, snapshot.deployed, snapshot.found } do
			for key, amount in bucket :: { [string]: number } do
				if amount > 0 then
					keys[key] = true
				end
			end
		end
		for _, key in snapshot.loadout :: { string } do
			keys[key] = true
		end
		for key, row in rows do
			if not keys[key] then
				row.button:Destroy()
				rows[key] = nil
			end
		end
		for key in keys do
			if not rows[key] and ItemCatalog.Parse(Combat.Weapons, Combat.RarityOrder, key) then
				rows[key] = makeRow(key)
			end
		end
		for key, row in rows do
			local owned = (snapshot.stash[key] or 0) :: number
			local deployed = ((snapshot.deployed[key] or 0) + (snapshot.found[key] or 0)) :: number
			row.count.Text = if deployed > 0
				then string.format("Stash ×%d · Deployed ×%d", owned, deployed)
				else string.format("Stash ×%d", owned)
			local isSelected = selected(key)
			row.action.Text = if active and deployed > 0
				then "AT RISK"
				elseif isSelected then "EQUIPPED"
				elseif owned > 0 then "EQUIP"
				else "NOT OWNED"
			row.action.TextColor3 = if active and deployed > 0
				then C.Cranberry
				elseif isSelected then C.Gold
				elseif owned > 0 then C.Snow
				else C.Muted
			row.stroke.Color = if isSelected then C.Gold else C.Stroke
			row.button.AutoButtonColor = not active and owned > 0
		end
	end

	inventoryChanged.OnClientEvent:Connect(function(value: unknown)
		if type(value) == "table" then
			snapshot = value :: any
			refresh()
		end
	end)
	task.spawn(function()
		local ok, value = pcall(function()
			return getInventory:InvokeServer()
		end)
		if ok and type(value) == "table" then
			snapshot = value
			refresh()
		end
	end)
	open.Activated:Connect(function()
		panel.Visible = not panel.Visible
		refresh()
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)
	refresh()

	local api = {}
	function api.SetInOutpost(inside: boolean)
		open.Visible = inside
		if not inside then
			panel.Visible = false
		end
	end
	function api.Fit(view: Vector2)
		scale.Scale = math.clamp(math.min((view.X - 32) / WIDTH, (view.Y - 32) / HEIGHT), 0.6, 1)
	end
	return api :: any
end

return Loadout
