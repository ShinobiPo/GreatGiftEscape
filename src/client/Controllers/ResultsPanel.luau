--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Leaderboard = require(Shared.Round.Leaderboard)

local ResultsPanel = {}

local function label(parent: Frame, textSize: number, height: number, top: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Position = UDim2.fromScale(0.04, top)
	text.Size = UDim2.fromScale(0.92, height)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.TextTruncate = Enum.TextTruncate.AtEnd
	text.Font = Enum.Font.GothamMedium
	text.TextColor3 = Color3.fromRGB(249, 252, 255)
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = textSize
	cap.Parent = text
	text.Parent = parent
	return text
end

function ResultsPanel.Create(
	status: Frame,
	topLimit: number
): ({ Leaderboard.Entry }?, Leaderboard.Entry?) -> ()
	local panel = Instance.new("Frame")
	panel.Name = "RoundResults"
	panel.Position = UDim2.new(0, 0, 1.42, 10)
	panel.Size = UDim2.fromScale(1, 1.65)
	panel.BackgroundColor3 = status.BackgroundColor3
	panel.BorderSizePixel = 0
	panel.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel
	panel.Parent = status

	local title = label(panel, 22, 0.18, 0.02)
	title.Text = "Round results"
	title.Font = Enum.Font.GothamBold
	local empty = label(panel, 17, 0.33, 0.27)
	empty.Text = "No gifts banked this round"

	local rowCount = topLimit + 1
	local rowHeight = 0.75 / rowCount
	local rows: { TextLabel } = {}
	for index = 1, rowCount do
		rows[index] = label(panel, 16, rowHeight, 0.21 + (index - 1) * rowHeight)
	end

	local function showRow(row: TextLabel, entry: Leaderboard.Entry, isOwn: boolean)
		local name = if isOwn then entry.name .. " (you)" else entry.name
		row.Text = string.format(
			"#%d  %s  ·  %d gifts  ·  %d coins",
			entry.rank,
			name,
			entry.giftsBanked,
			entry.coinsBanked
		)
		row.TextColor3 = if isOwn then Color3.fromRGB(255, 218, 146) else Color3.fromRGB(249, 252, 255)
		row.Font = if isOwn then Enum.Font.GothamBold else Enum.Font.GothamMedium
		row.Visible = true
	end

	return function(top: { Leaderboard.Entry }?, own: Leaderboard.Entry?)
		panel.Visible = top ~= nil
		if not top then
			return
		end
		empty.Visible = #top == 0
		for _, row in rows do
			row.Visible = false
		end
		for index, entry in top do
			showRow(rows[index], entry, own ~= nil and own.rank == entry.rank)
		end
		if own and own.rank > #top then
			showRow(rows[#top + 1], own, true)
		end
	end
end

return ResultsPanel
