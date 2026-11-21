--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Log = require(Shared.Util.Log)
local Remotes = require(Shared.Remotes)
local RoundCycle = require(Shared.Round.RoundCycle)

local INTERMISSION, ROUND, RESULTS = "Intermission", "Round", "Results"
local phaseChanged = Instance.new("BindableEvent")
local RoundService = { PhaseChanged = phaseChanged.Event }
local cycle: RoundCycle.Cycle? = nil

function RoundService.Init(_services: { [string]: any }) end

function RoundService.GetState(): (string, number)
	local currentCycle = cycle
	if currentCycle then
		local phase, secondsLeft = currentCycle.Get()
		return phase, secondsLeft
	end
	return INTERMISSION, GameConfig.Round.INTERMISSION_SECONDS
end

function RoundService.IsRoundActive(): boolean
	local phase, secondsLeft = RoundService.GetState()
	return phase == ROUND and secondsLeft > 0
end

function RoundService.Start()
	local config = GameConfig.Round
	local scale = 1
	if RunService:IsStudio() then
		local override = ServerStorage:GetAttribute("GGE_StudioRoundScale")
		if typeof(override) == "number" and override == override then
			scale = math.clamp(override, config.STUDIO_MIN_SCALE, 1)
			Log.info("RoundService", string.format("STUDIO test durations x%g", scale))
		end
	end

	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local event = folder:WaitForChild(Remotes.ROUND_STATE_CHANGED) :: RemoteEvent
	local currentCycle = RoundCycle.new({
		{ name = INTERMISSION, seconds = config.INTERMISSION_SECONDS * scale },
		{ name = ROUND, seconds = config.ROUND_SECONDS * scale },
		{ name = RESULTS, seconds = config.RESULTS_SECONDS * scale },
	}, os.clock)
	cycle = currentCycle

	local function syncPlayer(player: Player)
		local phase, secondsLeft = RoundService.GetState()
		event:FireClient(player, phase, secondsLeft)
	end

	Players.PlayerAdded:Connect(syncPlayer)
	for _, player in Players:GetPlayers() do
		syncPlayer(player)
	end

	local lastPhase, lastSeconds, _, lastRevision, firstDuration = currentCycle.Get()
	Log.info("RoundService", string.format("-> %s (%gs)", lastPhase, firstDuration))
	phaseChanged:Fire(lastPhase)

	while true do
		currentCycle.Step(#Players:GetPlayers() >= config.MIN_PLAYERS)
		local phase, secondsLeft, deadline, revision, duration = currentCycle.Get()
		if revision ~= lastRevision then
			-- Zero belongs to the outgoing phase. Send it before the new phase's starting value.
			if lastSeconds ~= 0 then
				event:FireAllClients(lastPhase, 0)
			end
			event:FireAllClients(phase, secondsLeft)
			Log.info("RoundService", string.format("-> %s (%gs)", phase, duration))
			phaseChanged:Fire(phase)
		elseif secondsLeft ~= lastSeconds then
			event:FireAllClients(phase, secondsLeft)
		end
		lastPhase, lastSeconds, lastRevision = phase, secondsLeft, revision

		local nextTick = deadline - math.max(0, secondsLeft - 1)
		task.wait(math.max(0, nextTick - os.clock()))
	end
end

return RoundService
