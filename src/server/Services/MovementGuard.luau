--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.GameConfig).Movement
local MovementBudget = require(script.Parent.MovementBudget)

local MovementGuard = {}
local budget = MovementBudget.new(config.MAX_HORIZONTAL_SPEED, config.BURST_STUDS, config.RECOVERY_RADIUS)
local characters: { [Player]: Model } = {}
local lobbySpawn: SpawnLocation? = nil

function MovementGuard.Init(_services: { [string]: any }) end

-- Server-only hook for a deliberate relocation. Supply the server-selected
-- destination so the next replicated sample still has to pass the budget.
function MovementGuard.Rebase(player: Player, destination: Vector3)
	local character = player.Character
	if player.Parent == Players and character then
		characters[player] = character
		budget.Reset(player, destination.X, destination.Z, os.clock())
	end
end

function MovementGuard.Observe(player: Player, character: Model, position: Vector3): boolean
	if player.Parent ~= Players or player.Character ~= character then
		return false
	end
	if characters[player] ~= character then
		local spawn = lobbySpawn
		if not spawn then
			return false
		end
		-- A fresh character starts at the known map spawn, even if its
		-- first replicated position already moved.
		MovementGuard.Rebase(player, spawn.Position)
	end
	return budget.Observe(player, position.X, position.Z, os.clock())
end

function MovementGuard.Start()
	local spawn = Workspace:WaitForChild("LobbySpawn")
	assert(spawn:IsA("SpawnLocation"), "Workspace.LobbySpawn must be a SpawnLocation")
	lobbySpawn = spawn

	Players.PlayerRemoving:Connect(function(player)
		characters[player] = nil
		budget.Forget(player)
	end)

	local nextSample = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextSample then
			return
		end
		nextSample = now + config.SAMPLE_SECONDS

		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if character and root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
				MovementGuard.Observe(player, character, root.Position)
			end
		end
	end)
end

return MovementGuard
