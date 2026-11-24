--!strict
-- Loadout panel (Santa's Outpost): choose which owned blasters to carry out. Sends a SetLoadout intent
-- only; the server validates ownership, slot count and that the player is not deployed.
-- Shows stash counts, what is deployed (at risk) and the expedition rules in one place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Combat = require(Shared.Config.Combat)
local Expedition = require(Shared.Config.Expedition)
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

	local function selected(key: string): boolean
		return table.find(snapshot.loadout, key) ~= nil
	end

	local function refresh()
		local active = snapshot.active == true
		status.Text = if active then "DEPLOYED · GEAR AT RISK" else "AT HOME · SAFE"
		status.TextColor3 = if active then C.Cranberry else C.Evergreen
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

	for index, key in Combat.Loadout do
		local weapon = (Combat.Weapons :: any)[key]
		local button = Instance.new("TextButton")
		button.Name = key
		button.Text = ""
		button.Size = UDim2.new(1, -36, 0, 52)
		button.Position = UDim2.fromOffset(18, 68 + (index - 1) * 60)
		button.BackgroundColor3 = C.Panel
		button.BorderSizePixel = 0
		corner(button, 10)
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = C.Stroke
		stroke.Parent = button
		local name = Theme.Text(
			button,
			"Name",
			Theme.UIBold,
			15,
			C.Snow,
			UDim2.fromOffset(14, 7),
			UDim2.new(1, -140, 0, 20)
		)
		name.Text = if weapon then weapon.label else key
		local count = Theme.Text(
			button,
			"Count",
			Theme.UI,
			12,
			C.Muted,
			UDim2.fromOffset(14, 28),
			UDim2.new(1, -140, 0, 16)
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
		button.Parent = panel
		rows[key] = { button = button, stroke = stroke, count = count, action = action }
		button.Activated:Connect(function()
			if snapshot.active or (snapshot.stash[key] or 0) < 1 then
				return
			end
			local list = table.clone(snapshot.loadout)
			local at = table.find(list, key)
			if at then
				table.remove(list, at)
			else
				if #list >= Expedition.LOADOUT_SLOTS then
					table.remove(list, #list)
				end
				table.insert(list, key)
			end
			setLoadout:FireServer(list)
		end)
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
