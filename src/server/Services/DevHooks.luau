--!strict
-- Studio-only test hooks for multiplayer QA (shield purchase, contested extraction). Created only when
-- RunService:IsStudio() and the place is a marked GGE dev place, never the ASCENSION place. The hook is a
-- BindableFunction in ServerStorage: clients cannot see or call it, and there is no remote. Live servers
-- never create it. Usage from a server command: ServerStorage.GGEDevHook:Invoke("coins", player, 200)
-- or :Invoke("gift", player, 1), or :Invoke("item", player, "NorthStar@Legendary") (stash, secured).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Log = require(Shared.Util.Log)

local ASCENSION_PLACE_ID = 70715757226964
local MAX_COINS = 1000
local MAX_GIFTS = 5

type DataService = typeof(require(script.Parent.DataService))

local DevHooks = {}

local data: DataService
local expedition: any = nil

function DevHooks.Init(services: { [string]: any })
	data = services.DataService
	expedition = services.ExpeditionService
end

function DevHooks.Enabled(): boolean
	return RunService:IsStudio()
		and Workspace:GetAttribute("GGE_DevPlace") == true
		and game.PlaceId ~= ASCENSION_PLACE_ID
end

function DevHooks.Start()
	if not DevHooks.Enabled() then
		return
	end
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local coinsChanged = folder:WaitForChild(Remotes.COINS_CHANGED) :: RemoteEvent
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent

	local hook = Instance.new("BindableFunction")
	hook.Name = "GGEDevHook"
	hook.OnInvoke = function(action: unknown, player: unknown, amount: unknown): any
		if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
			return "bad player"
		end
		local target = player :: Player
		local count = if type(amount) == "number" then math.floor(amount) else 0
		if action == "coins" then
			local balance = data.AddCoins(target, math.clamp(count, 1, MAX_COINS))
			if balance then
				coinsChanged:FireClient(target, balance)
			end
			Log.info(
				"DevHooks",
				string.format("studio coins +%d for %d -> %s", count, target.UserId, tostring(balance))
			)
			return balance
		elseif action == "gift" then
			local added = 0
			for _ = 1, math.clamp(count, 1, MAX_GIFTS) do
				if not data.AddPresent(target, "Standard") then
					break
				end
				added += 1
				if expedition and expedition.OnPresentCollected then
					expedition.OnPresentCollected(target, "Standard")
				end
			end
			local state = data.Get(target)
			if state then
				carryChanged:FireClient(target, data.GetCarriedCount(target), state.capacity)
			end
			Log.info("DevHooks", string.format("studio gifts +%d for %d", added, target.UserId))
			return added
		end
		if action == "item" and type(amount) == "string" and expedition and expedition.DevGrant then
			local granted = expedition.DevGrant(target, amount)
			Log.info(
				"DevHooks",
				string.format("studio item %s for %d -> %s", amount, target.UserId, tostring(granted))
			)
			return granted
		end
		return "unknown action"
	end
	hook.Parent = ServerStorage
	Log.info("DevHooks", "Studio test hook ready (ServerStorage.GGEDevHook)")
end

return DevHooks
