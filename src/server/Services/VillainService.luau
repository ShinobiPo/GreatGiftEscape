--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.GameConfig).Villain
local Log = require(Shared.Util.Log)
local Remotes = require(Shared.Remotes)
local Navigator = require(script.Parent.Parent.Villain.Navigator)
local Policy = require(script.Parent.Parent.Villain.Policy)
local Rig = require(script.Parent.Parent.Villain.Rig)

type DataService = typeof(require(script.Parent.DataService))
type RoundService = typeof(require(script.Parent.RoundService))
local data: DataService
local round: RoundService
local VillainService = {}

function VillainService.Init(services: { [string]: any })
	data = services.DataService
	round = services.RoundService
end

local function inBounds(position: Vector3): boolean
	return Policy.Inside(position.X, position.Z, config.BOUNDS)
end

local function toPosition(position: Vector3): Policy.Position
	return { x = position.X, y = position.Y, z = position.Z }
end

local function checkPatrolClearance(floorY: number)
	local sleigh = Workspace:FindFirstChild("Sleigh")
	local zone = sleigh and sleigh:FindFirstChild("BankZone")
	if not zone or not zone:IsA("BasePart") then
		return
	end

	local half = toPosition(zone.Size / 2)
	local closest = math.huge
	for index, point in config.PATROL do
		local following = config.PATROL[index % #config.PATROL + 1]
		local start = zone.CFrame:PointToObjectSpace(Vector3.new(point.x, floorY, point.z))
		local finish = zone.CFrame:PointToObjectSpace(Vector3.new(following.x, floorY, following.z))
		closest = math.min(closest, Policy.SegmentBoxDistance(toPosition(start), toPosition(finish), half))
	end
	if closest < config.PATROL_BANK_CLEARANCE then
		Log.warn(
			"VillainService",
			string.format(
				"patrol comes within %.2f studs of BankZone (configured minimum %g)",
				closest,
				config.PATROL_BANK_CLEARANCE
			)
		)
	end
end

function VillainService.Start()
	local spawn = Workspace:WaitForChild("VillainSpawn")
	assert(spawn:IsA("BasePart"), "Workspace.VillainSpawn must be a BasePart")
	local floor = spawn.Position - Vector3.new(0, spawn.Size.Y / 2, 0)
	checkPatrolClearance(floor.Y)
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent
	local notice = folder:WaitForChild(Remotes.NOTICE) :: RemoteEvent

	local function speedFor(playerCount: number): number
		return Policy.WalkSpeed(
			playerCount,
			config.MULTI_MIN_PLAYERS,
			config.WALK_SPEED_SOLO,
			config.WALK_SPEED_MULTI
		)
	end

	local speed = speedFor(#Players:GetPlayers())
	local model, humanoid, root = Rig.Spawn(Workspace, floor, config.DISPLAY_NAME, speed)
	local home = root.CFrame
	local pathComputes = 0
	model:SetAttribute("PathComputes", pathComputes)
	local allowPath = Policy.NewPathBudget(os.clock, config.PATH_RECOMPUTE_PER_SECOND)
	local navigation = Navigator.new(function()
		if not allowPath() then
			return false
		end
		pathComputes += 1
		model:SetAttribute("PathComputes", pathComputes)
		return true
	end, inBounds, config.AGENT_RADIUS, config.AGENT_HEIGHT, config.PATH_TARGET_MOVE, config.WAYPOINT_RADIUS)

	local cooldowns: { [Player]: number } = {}
	local interest =
		Policy.NewInterest(os.clock, config.LOSE_INTEREST_SECONDS, config.LOSE_INTEREST_IGNORE_SECONDS)
	Players.PlayerRemoving:Connect(function(player)
		cooldowns[player] = nil
		interest.Forget(player.UserId)
	end)

	local state, targetId = "Idle", 0
	local recoverUntil, patrolUntil = 0, 0
	local patrolIndex = 1
	local lastLogAt = -math.huge
	local lastMotionAt, lastMotionPosition = os.clock(), root.Position
	local stuckRetries = 0
	local direct = false

	local function stop()
		navigation.Reset()
		direct = false
		humanoid:MoveTo(root.Position)
	end

	local function setState(nextState: string, nextTarget: number, now: number)
		if state == nextState and targetId == nextTarget then
			return
		end
		local previous = state
		state, targetId = nextState, nextTarget
		interest.Track(if nextState == "Chase" then nextTarget else nil)
		model:SetAttribute("State", state)
		model:SetAttribute("TargetUserId", targetId)
		stop()
		lastMotionAt, lastMotionPosition = now, root.Position
		stuckRetries = 0
		if now - lastLogAt >= config.LOG_INTERVAL then
			lastLogAt = now
			Log.info("VillainService", string.format("%s -> %s target %d", previous, state, targetId))
		end
	end

	local function returnHome()
		stop()
		model:PivotTo(home)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end

	local function nextPatrol(now: number)
		patrolIndex = patrolIndex % #config.PATROL + 1
		stop()
		lastMotionAt, lastMotionPosition = now, root.Position
	end

	local function findTarget(players: { Player }, now: number): (Policy.Candidate?, Player?, BasePart?)
		local candidates: { Policy.Candidate } = {}
		local playersById: { [number]: Player } = {}
		local rootsById: { [number]: BasePart } = {}
		for _, player in players do
			local carried = data.GetCarriedCount(player)
			local character = player.Character
			local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
			local targetHumanoid = character and character:FindFirstChildOfClass("Humanoid")
			if
				carried > 0
				and targetRoot
				and targetRoot:IsA("BasePart")
				and not interest.IsIgnored(player.UserId)
			then
				table.insert(candidates, {
					userId = player.UserId,
					position = toPosition(targetRoot.Position),
					alive = targetHumanoid ~= nil and targetHumanoid.Health > 0,
					carried = carried,
					cooldownUntil = cooldowns[player] or -math.huge,
				})
				playersById[player.UserId], rootsById[player.UserId] = player, targetRoot
			end
		end
		local target =
			Policy.Nearest(toPosition(root.Position), candidates, config.BOUNDS, now, config.CHASE_RADIUS)
		if target then
			return target, playersById[target.userId], rootsById[target.userId]
		end
		return nil, nil, nil
	end

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.RespectCanCollide = true

	local function tick(now: number)
		local players = Players:GetPlayers()
		local desiredSpeed = speedFor(#players)
		if humanoid.Health <= 0 or root.Parent ~= model or model.Parent ~= Workspace then
			Log.warn("VillainService", "Rig was lost; respawning at VillainSpawn")
			model:Destroy()
			model, humanoid, root = Rig.Spawn(Workspace, floor, config.DISPLAY_NAME, desiredSpeed)
			model:SetAttribute("PathComputes", pathComputes)
			setState("Idle", 0, now)
			returnHome()
		end
		if speed ~= desiredSpeed then
			speed = desiredSpeed
			humanoid.WalkSpeed = speed
			Log.info("VillainService", string.format("WalkSpeed %g (%d connected)", speed, #players))
		end
		if not round.IsRoundActive() then
			if state ~= "Idle" or (root.Position - home.Position).Magnitude >= config.STUCK_DISTANCE then
				setState("Idle", 0, now)
				returnHome()
			end
			recoverUntil, patrolUntil = 0, 0
			patrolIndex = 1
			return
		end
		if not inBounds(root.Position) then
			returnHome()
			lastMotionAt, lastMotionPosition = now, root.Position
		end
		if now < recoverUntil then
			return
		end

		local candidate, player, targetRoot
		if now >= patrolUntil then
			candidate, player, targetRoot = findTarget(players, now)
			if candidate and candidate.userId == targetId then
				local lostTarget = interest.Expire()
				if lostTarget then
					Log.info("VillainService", string.format("lost interest in %d", lostTarget))
					candidate, player, targetRoot = nil, nil, nil
				end
			end
		end
		local patrolPoint = config.PATROL[patrolIndex]
		local goal = Vector3.new(patrolPoint.x, floor.Y, patrolPoint.z)
		local hasSight = false
		if candidate and player and targetRoot then
			setState("Chase", candidate.userId, now)
			goal = targetRoot.Position
			if (goal - root.Position).Magnitude <= math.max(config.DIRECT_RANGE, config.CATCH_RANGE) then
				ray.FilterDescendantsInstances = { model, targetRoot.Parent :: Instance }
				hasSight = Workspace:Raycast(root.Position, goal - root.Position, ray) == nil
			end

			if
				hasSight
				and Policy.CanCatch(
					round.IsRoundActive(),
					toPosition(root.Position),
					candidate,
					config.BOUNDS,
					now,
					config.CATCH_RANGE
				)
			then
				-- Like banking, stealing consumes server-owned records without a yield.
				local stolen, remaining, capacity = data.StealCarried(player, config.STEAL_FRACTION)
				if stolen > 0 then
					cooldowns[player] = now + config.CATCH_COOLDOWN
					recoverUntil = now + config.RECOVER_SECONDS
					setState("Recover", 0, now)
					carryChanged:FireClient(player, remaining, capacity)
					local noun = if stolen == 1 then "gift" else "gifts"
					notice:FireClient(
						player,
						"caught",
						string.format("%s snatched %d %s!", config.DISPLAY_NAME, stolen, noun)
					)
					Log.info(
						"VillainService",
						string.format("caught %d -> stole %d (carried %d)", player.UserId, stolen, remaining)
					)
					return
				end
			end
		else
			setState("Patrol", 0, now)
		end

		if hasSight and (goal - root.Position).Magnitude <= config.DIRECT_RANGE then
			if not direct then
				navigation.Reset()
				direct = true
			end
			humanoid:MoveTo(goal)
		else
			if direct then
				stop()
			end
			local result = navigation.Follow(humanoid, root, goal)
			if result == "failed" then
				if state == "Chase" then
					patrolUntil = now + config.STUCK_SECONDS
					setState("Patrol", 0, now)
				end
				nextPatrol(now)
				return
			elseif result == "arrived" and state == "Patrol" then
				nextPatrol(now)
				stuckRetries = 0
				return
			end
		end

		if Navigator.HorizontalDistance(root.Position, lastMotionPosition) >= config.STUCK_DISTANCE then
			lastMotionAt, lastMotionPosition = now, root.Position
			stuckRetries = 0
		elseif now - lastMotionAt >= config.STUCK_SECONDS then
			lastMotionAt, lastMotionPosition = now, root.Position
			stuckRetries += 1
			stop()
			if stuckRetries >= config.STUCK_RETRIES then
				patrolUntil = now + config.STUCK_SECONDS
				setState("Patrol", 0, now)
				nextPatrol(now)
				stuckRetries = 0
			end
		end
	end

	while true do
		tick(os.clock())
		task.wait(config.TICK_SECONDS)
	end
end

return VillainService
