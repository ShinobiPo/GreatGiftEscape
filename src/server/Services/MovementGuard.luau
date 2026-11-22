--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.GameConfig).Movement
local Remotes = require(Shared.Remotes)
local MovementBudget = require(script.Parent.MovementBudget)

local MovementGuard = {}
local budget = MovementBudget.new(config.MAX_HORIZONTAL_SPEED, config.BURST_STUDS)
local characters: { [Player]: Model } = {}
local nextNotice: { [Player]: number } = {}
local notice: RemoteEvent
local lobbySpawn: SpawnLocation? = nil

function MovementGuard.Init(_services: { [string]: any }) end

-- Server-only hook for a deliberate relocation. Supply the server-selected
-- destination so the next replicated sample still has to pass the budget.
function MovementGuard.Rebase(player: Player, destination: Vector3)
	local character = player.Character
	if player.Parent == Players and character then
		characters[player] = character
		budget.Reset(player, { x = destination.X, y = destination.Y, z = destination.Z }, os.clock())
	end
end

function MovementGuard.Observe(player: Player, character: Model, root: BasePart): boolean
	if player.Parent ~= Players or player.Character ~= character or not root:IsDescendantOf(Workspace) then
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
	local position = root.Position
	local now = os.clock()
	local accepted, anchor = budget.Observe(player, { x = position.X, y = position.Y, z = position.Z }, now)
	if anchor then
		local finiteY = MovementBudget.IsFinite(position.Y)
		local target = CFrame.new(anchor.x, if finiteY then position.Y else anchor.y, anchor.z)
		if finiteY and MovementBudget.IsFinite(position.X) and MovementBudget.IsFinite(position.Z) then
			target *= root.CFrame.Rotation
		end
		root.CFrame = target
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		local corrected = root.Position
		budget.ConfirmCorrection(player, corrected.X, corrected.Z, now)

		if now >= (nextNotice[player] or 0) then
			nextNotice[player] = now + config.NOTICE_INTERVAL
			notice:FireClient(player, "movement", "Movement interrupted. Try again.")
		end
	end
	return accepted
end

function MovementGuard.Start()
	local spawn = Workspace:WaitForChild("LobbySpawn")
	assert(spawn:IsA("SpawnLocation"), "Workspace.LobbySpawn must be a SpawnLocation")
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	notice = folder:WaitForChild(Remotes.NOTICE) :: RemoteEvent
	lobbySpawn = spawn

	Players.PlayerRemoving:Connect(function(player)
		characters[player] = nil
		nextNotice[player] = nil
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
				MovementGuard.Observe(player, character, root)
			end
		end
	end)
end

return MovementGuard
