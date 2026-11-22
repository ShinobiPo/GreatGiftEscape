--!strict
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local config = require(ReplicatedStorage:WaitForChild("Shared").Config.GameConfig).CharacterCollision
local PLAYER_GROUP = "GGEPlayers"
local VILLAIN_GROUP = "GGEVillain"

local CharacterCollision = { VillainGroup = VILLAIN_GROUP }

function CharacterCollision.Init(_services: { [string]: any })
	for _, group in { PLAYER_GROUP, VILLAIN_GROUP } do
		if not PhysicsService:IsCollisionGroupRegistered(group) then
			PhysicsService:RegisterCollisionGroup(group)
		end
	end
	PhysicsService:CollisionGroupSetCollidable(PLAYER_GROUP, VILLAIN_GROUP, false)
	PhysicsService:CollisionGroupSetCollidable(
		PLAYER_GROUP,
		PLAYER_GROUP,
		not config.DISABLE_PLAYER_COLLISION
	)
end

function CharacterCollision.Start()
	local cleanup: { [Player]: () -> () } = {}
	local function bind(player: Player)
		if cleanup[player] then
			return
		end
		local playerConnections: { RBXScriptConnection } = {}
		local descendants: RBXScriptConnection?
		local function characterAdded(character: Model)
			if descendants then
				descendants:Disconnect()
			end
			local function assign(part: Instance)
				if part:IsA("BasePart") then
					part.CollisionGroup = PLAYER_GROUP
				end
			end
			descendants = character.DescendantAdded:Connect(assign)
			for _, part in character:GetDescendants() do
				assign(part)
			end
		end
		table.insert(playerConnections, player.CharacterAdded:Connect(characterAdded))
		table.insert(
			playerConnections,
			player.CharacterRemoving:Connect(function()
				if descendants then
					descendants:Disconnect()
					descendants = nil
				end
			end)
		)
		cleanup[player] = function()
			if descendants then
				descendants:Disconnect()
			end
			for _, connection in playerConnections do
				connection:Disconnect()
			end
		end
		if player.Character then
			characterAdded(player.Character)
		end
	end

	Players.PlayerRemoving:Connect(function(player)
		local disconnect = cleanup[player]
		if disconnect then
			disconnect()
			cleanup[player] = nil
		end
	end)
	Players.PlayerAdded:Connect(bind)
	for _, player in Players:GetPlayers() do
		bind(player)
	end
end

return CharacterCollision
