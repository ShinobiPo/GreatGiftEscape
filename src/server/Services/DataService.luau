--!strict
-- DataService owns per-player state for the lifetime of this server session.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Remotes = require(Shared.Remotes)
local Log = require(Shared.Util.Log)
local PlayerSessions = require(script.Parent.PlayerSessions)

local catalogue = GameConfig.Presents.TYPES
local sessions = PlayerSessions.new(
	GameConfig.Carry.BASE_CAPACITY,
	GameConfig.PlayerState.REQUESTS_PER_SECOND,
	os.clock,
	function(typeId)
		local definition = catalogue[typeId]
		return if definition then definition.coinValue else nil
	end
)

local DataService = {
	AddPresent = sessions.AddPresent,
	GetCarriedCount = sessions.GetCarriedCount,
	GetCarriedValue = sessions.GetCarriedValue,
	GetCarriedRevision = sessions.GetCarriedRevision,
	ClearCarried = sessions.ClearCarried,
	BankCarried = sessions.BankCarried,
	StartRound = sessions.StartRound,
	FinishRound = sessions.FinishRound,
	StealCarried = sessions.StealCarried,
	SpendCoins = sessions.SpendCoins,
	AddCoins = sessions.AddCoins,
}

export type PlayerState = PlayerSessions.PlayerState

local profiles: any = nil -- ProfileService: copies secured coins into the profile before leaving

function DataService.Init(services: { [string]: any })
	profiles = services.ProfileService
end

function DataService.Start()
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local remote = folder:WaitForChild(Remotes.GET_PLAYER_STATE) :: RemoteFunction
	local coinsChanged = folder:WaitForChild(Remotes.COINS_CHANGED) :: RemoteEvent
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent

	local function onPlayerAdded(player: Player)
		local state = sessions.Join(player)
		if state then
			Log.info("DataService", "created state for", player.UserId)
			coinsChanged:FireClient(player, state.coins)
			carryChanged:FireClient(player, state.carried, state.capacity)
		end
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		if profiles then
			profiles.Capture(player)
		end
		if sessions.Leave(player) then
			Log.info("DataService", "cleared state for", player.UserId)
		end
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	remote.OnServerInvoke = sessions.Request
end

function DataService.Get(player: Player): PlayerState?
	return sessions.Get(player)
end

return DataService
