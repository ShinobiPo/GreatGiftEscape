--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local GameConfig = require(Shared.Config.GameConfig)
local ResultsPanel = require(script.Parent.ResultsPanel)

local HudController = {}

local function label(parent: Frame, name: string, size: UDim2, position: UDim2, maxSize: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Size = size
	text.Position = position
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextColor3 = Color3.fromRGB(249, 252, 255)
	text.TextScaled = true

	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = maxSize
	constraint.Parent = text
	text.Parent = parent
	return text
end

function HudController.Start()
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local results = folder:WaitForChild(Remotes.ROUND_RESULTS) :: RemoteEvent
	local roundChanged = folder:WaitForChild(Remotes.ROUND_STATE_CHANGED) :: RemoteEvent
	local coinsChanged = folder:WaitForChild(Remotes.COINS_CHANGED) :: RemoteEvent
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent
	local notice = folder:WaitForChild(Remotes.NOTICE) :: RemoteEvent
	local getPlayerState = folder:WaitForChild(Remotes.GET_PLAYER_STATE) :: RemoteFunction

	local gui = Instance.new("ScreenGui")
	gui.Name = "GiftEscapeHud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

	local panel = Instance.new("Frame")
	panel.Name = "Status"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 8)
	panel.Size = UDim2.fromScale(0.9, 0.24)
	panel.BackgroundColor3 = Color3.fromRGB(22, 35, 54)
	panel.BorderSizePixel = 0
	panel.Parent = gui

	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(384, 96)
	bounds.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel

	local timer = label(panel, "Timer", UDim2.fromScale(0.94, 0.52), UDim2.fromScale(0.03, 0.04), 32)
	local coins = label(panel, "Coins", UDim2.fromScale(0.46, 0.33), UDim2.fromScale(0.04, 0.59), 20)
	local carry = label(panel, "Carry", UDim2.fromScale(0.46, 0.33), UDim2.fromScale(0.50, 0.59), 20)
	timer.Text = "--"
	coins.Text = "Coins --"
	carry.Text = "Gifts --/--"

	local toast = label(panel, "Notice", UDim2.fromScale(1, 0.42), UDim2.new(0, 0, 1, 5), 18)
	toast.BackgroundColor3 = Color3.fromRGB(54, 33, 55)
	toast.BackgroundTransparency = 0
	toast.BorderSizePixel = 0
	toast.TextWrapped = true
	toast.Visible = false
	corner:Clone().Parent = toast
	local noticeVersion = 0
	notice.OnClientEvent:Connect(function(_kind: string, text: string)
		noticeVersion += 1
		local version = noticeVersion
		toast.Text = text
		toast.Visible = true
		task.delay(GameConfig.Hud.NOTICE_SECONDS, function()
			if noticeVersion == version then
				toast.Visible = false
			end
		end)
	end)

	results.OnClientEvent:Connect(ResultsPanel.Create(panel, GameConfig.Round.RESULTS_TOP_N))

	local hasCoins = false
	local hasCarry = false
	local function showCoins(value: number)
		hasCoins = true
		coins.Text = string.format("Coins %d", value)
	end
	local function showCarry(carried: number, capacity: number)
		hasCarry = true
		carry.Text = string.format("Gifts %d/%d", carried, capacity)
	end

	roundChanged.OnClientEvent:Connect(function(phase: string, secondsLeft: number)
		timer.Text =
			string.format("%s %d:%02d", string.upper(phase), math.floor(secondsLeft / 60), secondsLeft % 60)
	end)
	coinsChanged.OnClientEvent:Connect(showCoins)
	carryChanged.OnClientEvent:Connect(showCarry)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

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
