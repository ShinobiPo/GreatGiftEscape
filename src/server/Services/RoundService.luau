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
local Leaderboard = require(Shared.Round.Leaderboard)

type DataService = typeof(require(script.Parent.DataService))
type PresentService = typeof(require(script.Parent.PresentService))
local data: DataService
local presents: PresentService

local INTERMISSION, ROUND, RESULTS = "Intermission", "Round", "Results"
local phaseChanged = Instance.new("BindableEvent")
local RoundService = { PhaseChanged = phaseChanged.Event }
local cycle: RoundCycle.Cycle? = nil

function RoundService.Init(services: { [string]: any })
	data = services.DataService
	presents = services.PresentService
end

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
	local resultsEvent = folder:WaitForChild(Remotes.ROUND_RESULTS) :: RemoteEvent
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent
	local notice = folder:WaitForChild(Remotes.NOTICE) :: RemoteEvent
	local results: Leaderboard.Rankings? = nil

	local function sendResults(player: Player)
		local snapshot = results
		if snapshot then
			resultsEvent:FireClient(player, snapshot.top, snapshot.byUserId[player.UserId])
		end
	end

	local function endRound(players: { Player }): Leaderboard.Rankings
		local rankings = Leaderboard.Build(data.FinishRound(), config.RESULTS_TOP_N)
		local cleared, affected = 0, 0
		for _, player in players do
			local removed = data.ClearCarried(player)
			local count = #removed
			if count > 0 then
				cleared += count
				affected += 1
				local state = data.Get(player)
				if state then
					carryChanged:FireClient(player, 0, state.capacity)
					local kind = if count == 1 then "gift" else "gifts"
					notice:FireClient(
						player,
						"lost",
						string.format("Round over: %d unbanked %s lost", count, kind)
					)
				end
			end
		end
		local despawned = presents.DespawnAll()
		Log.info(
			"RoundService",
			string.format(
				"reset: cleared %d carried gifts from %d players, despawned %d presents",
				cleared,
				affected,
				despawned
			)
		)
		return rankings
	end

	local currentCycle = RoundCycle.new({
		{ name = INTERMISSION, seconds = config.INTERMISSION_SECONDS * scale },
		{ name = ROUND, seconds = config.ROUND_SECONDS * scale },
		{ name = RESULTS, seconds = config.RESULTS_SECONDS * scale },
	}, os.clock)
	cycle = currentCycle

	local function syncPlayer(player: Player)
		local phase, secondsLeft = RoundService.GetState()
		event:FireClient(player, phase, secondsLeft)
		if phase == RESULTS then
			sendResults(player)
		end
	end

	Players.PlayerAdded:Connect(syncPlayer)
	for _, player in Players:GetPlayers() do
		syncPlayer(player)
	end

	local lastPhase, lastSeconds, _, lastRevision, firstDuration = currentCycle.Get()
	Log.info("RoundService", string.format("-> %s (%gs)", lastPhase, firstDuration))
	phaseChanged:Fire(lastPhase)

	while true do
		local players = Players:GetPlayers()
		currentCycle.Step(#players >= config.MIN_PLAYERS)
		local phase, secondsLeft, deadline, revision, duration = currentCycle.Get()
		if revision ~= lastRevision then
			-- Finalize synchronously before publishing the new phase or starting another round.
			local finished = if lastPhase == ROUND then endRound(players) else nil
			if phase == ROUND then
				data.StartRound()
			end
			results = if phase == RESULTS
				then (finished or Leaderboard.Build({}, config.RESULTS_TOP_N))
				else nil
			if lastPhase == RESULTS and phase ~= RESULTS then
				resultsEvent:FireAllClients()
			end
			-- Zero belongs to the outgoing phase. Send it before the new phase's starting value.
			if lastSeconds ~= 0 then
				event:FireAllClients(lastPhase, 0)
			end
			event:FireAllClients(phase, secondsLeft)
			Log.info("RoundService", string.format("-> %s (%gs)", phase, duration))
			phaseChanged:Fire(phase)
			local snapshot = results
			if snapshot then
				local winner = snapshot.top[1]
				if winner then
					Log.info(
						"RoundService",
						string.format(
							"results: #1 %s %d gifts (%d coins)",
							winner.name,
							winner.giftsBanked,
							winner.coinsBanked
						)
					)
				else
					Log.info("RoundService", "results: No gifts banked this round")
				end
				for _, player in players do
					sendResults(player)
				end
			end
		elseif secondsLeft ~= lastSeconds then
			event:FireAllClients(phase, secondsLeft)
		end
		lastPhase, lastSeconds, lastRevision = phase, secondsLeft, revision

		local nextTick = deadline - math.max(0, secondsLeft - 1)
		task.wait(math.max(0, nextTick - os.clock()))
	end
end

return RoundService
