--!strict
local Binding = {}

function Binding.new(physics: PhysicsService, players: Players, disablePlayerCollision: boolean)
	local PLAYER_GROUP = "GGEPlayers"
	local VILLAIN_GROUP = "GGEVillain"

	local CharacterCollision = { VillainGroup = VILLAIN_GROUP }

	function CharacterCollision.Init(_services: { [string]: any })
		for _, group in { PLAYER_GROUP, VILLAIN_GROUP } do
			if not physics:IsCollisionGroupRegistered(group) then
				physics:RegisterCollisionGroup(group)
			end
		end
		physics:CollisionGroupSetCollidable(PLAYER_GROUP, VILLAIN_GROUP, false)
		physics:CollisionGroupSetCollidable(PLAYER_GROUP, PLAYER_GROUP, not disablePlayerCollision)
	end

	function CharacterCollision.Start()
		local cleanup: { [Player]: () -> () } = {}
		local function bind(player: Player)
			if cleanup[player] then
				return
			end
			local playerConnections: { RBXScriptConnection } = {}
			local descendants: RBXScriptConnection?
			local currentCharacter: Model?
			local function characterAdded(character: Model)
				currentCharacter = character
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
				player.CharacterRemoving:Connect(function(character)
					if currentCharacter == character and descendants then
						currentCharacter = nil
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

		players.PlayerRemoving:Connect(function(player)
			local disconnect = cleanup[player]
			if disconnect then
				disconnect()
				cleanup[player] = nil
			end
		end)
		players.PlayerAdded:Connect(bind)
		for _, player in players:GetPlayers() do
			bind(player)
		end
	end

	return CharacterCollision
end

return Binding
