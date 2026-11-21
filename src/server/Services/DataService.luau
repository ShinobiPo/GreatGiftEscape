--!strict
-- DataService owns per-player state for the lifetime of this server session.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Remotes = require(Shared.Remotes)
local PlayerSessions = require(script.Parent.PlayerSessions)

local DataService = {}
local sessions =
	PlayerSessions.new(GameConfig.Carry.BASE_CAPACITY, GameConfig.PlayerState.REQUESTS_PER_SECOND, os.clock)

export type PlayerState = PlayerSessions.PlayerState

function DataService.Init(_services: { [string]: any }) end

function DataService.Start()
	Players.PlayerAdded:Connect(sessions.Join)
	Players.PlayerRemoving:Connect(sessions.Leave)
	for _, player in Players:GetPlayers() do
		sessions.Join(player)
	end

	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local remote = folder:WaitForChild(Remotes.GET_PLAYER_STATE) :: RemoteFunction
	remote.OnServerInvoke = sessions.Request
end

function DataService.Get(player: Player): PlayerState?
	return sessions.Get(player)
end

return DataService
