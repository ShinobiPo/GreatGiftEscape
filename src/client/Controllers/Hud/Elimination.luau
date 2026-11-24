--!strict
-- Elimination feedback: when the local character dies, dim the screen and count down the server's
-- respawn penalty (Config/Combat.RespawnSeconds, which the server applies as Players.RespawnTime). Carried gifts are
-- dropped by the server; secured coins are kept. Display only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)
local Combat = require(ReplicatedStorage:WaitForChild("Shared").Config.Combat)

local C = Theme.Colors
local Elimination = {}

function Elimination.Start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "GGEElimination"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 8
	gui.Enabled = false

	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = C.Ink
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.Parent = gui

	local card = Theme.Panel(shade, "Card", Vector2.new(360, 150))
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.45)
	local stroke = card:FindFirstChild("Stroke") :: UIStroke
	stroke.Color = C.Cranberry
	stroke.Thickness = 2
	local title = Theme.Text(
		card,
		"Title",
		Theme.Display,
		34,
		C.Cranberry,
		UDim2.fromOffset(0, 14),
		UDim2.new(1, 0, 0, 40),
		Enum.TextXAlignment.Center
	)
	title.Text = "ELIMINATED"
	local note = Theme.Text(
		card,
		"Note",
		Theme.UI,
		14,
		C.Muted,
		UDim2.fromOffset(16, 58),
		UDim2.new(1, -32, 0, 20),
		Enum.TextXAlignment.Center
	)
	note.Text = "Carried gifts dropped. Secured coins kept."
	local countdown = Theme.Text(
		card,
		"Countdown",
		Theme.UIBold,
		18,
		C.Snow,
		UDim2.fromOffset(16, 92),
		UDim2.new(1, -32, 0, 40),
		Enum.TextXAlignment.Center
	)
	gui.Parent = player:WaitForChild("PlayerGui")

	local version = 0
	local function onCharacter(character: Model)
		version += 1
		gui.Enabled = false
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid or not humanoid:IsA("Humanoid") then
			return
		end
		humanoid.Died:Once(function()
			version += 1
			local mine = version
			local seconds = math.max(0, math.ceil(Combat.RespawnSeconds))
			gui.Enabled = true
			while seconds > 0 and version == mine do
				countdown.Text = string.format("Respawning at Santa's Outpost in %d", seconds)
				task.wait(1)
				seconds -= 1
			end
			if version == mine then
				countdown.Text = "Respawning…"
			end
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

return Elimination
