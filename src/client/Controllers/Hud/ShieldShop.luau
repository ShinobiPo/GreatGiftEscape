--!strict
-- Shield Supply panel (Figma "04 / Shield Purchase"), opened from a button shown inside Santa's
-- Outpost. Display and intent only: the server validates location, coins, round state and tier.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Shields = require(Shared.Config.Shields)
local Theme = require(script.Parent.Theme)

local C = Theme.Colors
local ShieldShop = {}

export type Shop = {
	SetInOutpost: (boolean) -> (),
	SetCoins: (number) -> (),
	SetShield: (string?, number) -> (),
	Fit: (Vector2) -> (),
}

function ShieldShop.Create(openParent: Instance, overlayParent: Instance, purchase: RemoteEvent): Shop
	local open = Instance.new("TextButton")
	open.Name = "ShieldSupplyButton"
	open.LayoutOrder = 2
	open.Size = UDim2.fromOffset(176, 40)
	open.BackgroundColor3 = C.Gold
	open.AutoButtonColor = true
	open.BorderSizePixel = 0
	open.FontFace = Theme.UIBold
	open.TextSize = 14
	open.TextColor3 = C.Ink
	open.Text = "SHIELD SUPPLY"
	open.Visible = false
	local openCorner = Instance.new("UICorner")
	openCorner.CornerRadius = UDim.new(0, Theme.Radius)
	openCorner.Parent = open
	open.Parent = openParent

	local panel = Theme.Panel(overlayParent, "ShieldSupply", Vector2.new(456, 236))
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
		UDim2.fromOffset(240, 14)
	)
	kicker.Text = "SANTA'S OUTPOST"
	local title = Theme.Text(
		panel,
		"Title",
		Theme.Display,
		24,
		C.Snow,
		UDim2.fromOffset(18, 26),
		UDim2.fromOffset(240, 30)
	)
	title.Text = "SHIELD SUPPLY"
	local balance = Theme.Text(
		panel,
		"Balance",
		Theme.UIBold,
		13,
		C.Gold,
		UDim2.new(1, -170, 0, 14),
		UDim2.fromOffset(110, 16),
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
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 8)
	closeCorner.Parent = close
	close.Parent = panel

	local footer =
		Theme.Text(panel, "Footer", Theme.UI, 12, C.Muted, UDim2.new(0, 18, 1, -30), UDim2.new(1, -36, 0, 18))
	footer.Text = "Shields absorb damage before health. Lost on death or when broken."

	local coins = 0
	local currentTier: string? = nil
	local currentCapacity = 0
	type Card = {
		button: TextButton,
		stroke: UIStroke,
		price: TextLabel,
		tierCapacity: number,
		tierPrice: number,
	}
	local cards: { [string]: Card } = {}

	local function refresh()
		balance.Text = string.format("%d COINS", coins)
		for id, card in cards do
			local owned = currentTier ~= nil and currentCapacity >= card.tierCapacity
			local affordable = coins >= card.tierPrice
			card.button.AutoButtonColor = affordable and not owned
			card.stroke.Color = if currentTier == id
				then C.Cyan
				elseif affordable and not owned then C.Gold
				else C.Stroke
			card.price.Text = if currentTier == id
				then "EQUIPPED"
				elseif owned then "OWNED"
				else string.format("%d COINS", card.tierPrice)
			card.price.TextColor3 = if owned then C.Cyan elseif affordable then C.Gold else C.Cranberry
		end
	end

	for index, tier in Shields.TIERS do
		local button = Instance.new("TextButton")
		button.Name = tier.id
		button.Text = ""
		button.Size = UDim2.fromOffset(132, 116)
		button.Position = UDim2.fromOffset(18 + (index - 1) * 144, 66)
		button.BackgroundColor3 = C.Panel
		button.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, Theme.Radius)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Thickness = 2
		stroke.Color = C.Stroke
		stroke.Parent = button
		local name = Theme.Text(
			button,
			"Tier",
			Theme.UIBold,
			11,
			C.Muted,
			UDim2.fromOffset(12, 8),
			UDim2.new(1, -20, 0, 14)
		)
		name.Text = string.upper(tier.id)
		local capacity = Theme.Text(
			button,
			"Capacity",
			Theme.Display,
			34,
			C.Snow,
			UDim2.fromOffset(12, 22),
			UDim2.new(1, -20, 0, 40)
		)
		capacity.Text = tostring(tier.capacity)
		local slow = Theme.Text(
			button,
			"Mobility",
			Theme.UI,
			11,
			C.Muted,
			UDim2.fromOffset(12, 62),
			UDim2.new(1, -20, 0, 14)
		)
		slow.Text = string.format("Shield · %d%% slower", math.floor((1 - tier.speedMultiplier) * 100 + 0.5))
		local price = Theme.Text(
			button,
			"Price",
			Theme.UIBold,
			13,
			C.Gold,
			UDim2.fromOffset(12, 86),
			UDim2.new(1, -20, 0, 18)
		)
		cards[tier.id] = {
			button = button,
			stroke = stroke,
			price = price,
			tierCapacity = tier.capacity,
			tierPrice = tier.price,
		}
		button.Activated:Connect(function()
			purchase:FireServer(tier.id)
		end)
		button.Parent = panel
	end

	open.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)
	refresh()

	local shop = {}
	function shop.SetInOutpost(inside: boolean)
		open.Visible = inside
		if not inside then
			panel.Visible = false
		end
	end
	function shop.SetCoins(value: number)
		coins = value
		refresh()
	end
	function shop.SetShield(tierId: string?, capacity: number)
		currentTier, currentCapacity = tierId, if tierId then capacity else 0
		refresh()
	end
	-- Keep the panel readable on small screens: shrink to fit the viewport, never above 1.
	function shop.Fit(view: Vector2)
		scale.Scale = math.clamp(math.min((view.X - 32) / 456, (view.Y - 32) / 236), 0.6, 1)
	end
	return shop :: any
end

return ShieldShop
