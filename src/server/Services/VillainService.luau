--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local defaults = require(Shared.Config.Villain)
local Village = require(Shared.Config.Village)
local Noise = require(script.Parent.Parent.Villain.Noise)
local Combat = require(Shared.Config.Combat)
local Catch = require(Shared.Config.Catch)
local Zones = require(Shared.World.Zones)
local Log = require(Shared.Util.Log)
local Remotes = require(Shared.Remotes)
local Navigator = require(script.Parent.Parent.Villain.Navigator)
local Perception = require(script.Parent.Parent.Villain.Perception)
local Policy = require(script.Parent.Parent.Villain.Policy)
local CharacterCollision = require(script.Parent.CharacterCollision)
local Rig = require(script.Parent.Parent.Villain.Rig)

type DataService = typeof(require(script.Parent.DataService))
type RoundService = typeof(require(script.Parent.RoundService))
local data: DataService
local round: RoundService
type ShieldService = typeof(require(script.Parent.ShieldService))
local shields: ShieldService?
local VillainService = {}

function VillainService.Init(services: { [string]: any })
	data = services.DataService
	round = services.RoundService
	shields = services.ShieldService
end

local function toPosition(position: Vector3): Policy.Position
	return { x = position.X, y = position.Y, z = position.Z }
end

local function remember(goal: Vector3?, center: Vector3): Perception.Memory
	return { goal = if goal then toPosition(goal) else nil, center = toPosition(center) }
end

local function runGuard(
	name: string,
	config: typeof(defaults),
	floor: Vector3,
	startIndex: number,
	allowPath: () -> boolean,
	cooldowns: { [Player]: number }
)
	local function inBounds(position: Vector3): boolean
		return Policy.Inside(position.X, position.Z, config.BOUNDS)
			and not Zones.IsInSafeZone(toPosition(position))
	end
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent
	local notice = folder:WaitForChild(Remotes.NOTICE) :: RemoteEvent

	local function chaseSpeedFor(playerCount: number): number
		return Policy.WalkSpeed(
			playerCount,
			config.MULTI_MIN_PLAYERS,
			config.CHASE_SPEED_SOLO,
			config.CHASE_SPEED_MULTI
		)
	end

	local model, humanoid, root =
		Rig.Spawn(Workspace, floor, config.DISPLAY_NAME, config.PATROL_SPEED, CharacterCollision.VillainGroup)
	model.Name = name
	local home = root.CFrame
	local pathComputes = 0
	model:SetAttribute("PathComputes", pathComputes)
	model:SetAttribute("SearchPhase", "")
	local navigation = Navigator.new(
		function()
			if not allowPath() then
				return false
			end
			pathComputes += 1
			model:SetAttribute("PathComputes", pathComputes)
			return true
		end,
		inBounds,
		config.AGENT_RADIUS,
		config.AGENT_HEIGHT,
		config.PATH_TARGET_MOVE,
		config.WAYPOINT_RADIUS,
		home.Y - floor.Y,
		config.GOAL_VERTICAL_TOLERANCE
	)

	local groundedPositions: { [Player]: { root: BasePart, position: Policy.Position } } = {}
	local pursuit = Perception.new(
		os.clock,
		config.MAX_CHASE_SECONDS,
		config.IGNORE_SECONDS,
		config.INVESTIGATE_SECONDS,
		config.SEARCH_SECONDS,
		config.TELEGRAPH_SECONDS
	)
	local heard: { [Player]: { root: BasePart, position: Vector3 } } = {}
	local provoked: { [Player]: { root: BasePart, untilTime: number } } = {}
	local distraction: Vector3? = nil
	local distractionUntil = 0
	Noise.Heard:Connect(function(position: Vector3, player: Player?, duration: number?, struckGuard: Model?)
		if
			not round.IsRoundActive()
			or not inBounds(position)
			or humanoid.Health <= 0
			or (struckGuard ~= nil and struckGuard ~= model)
			or (struckGuard == nil and (position - root.Position).Magnitude > config.NOISE_RADIUS)
		then
			return
		end
		local character = player and player.Character
		local carrier = character and character:FindFirstChild("HumanoidRootPart")
		if player and carrier and carrier:IsA("BasePart") then
			heard[player] = { root = carrier, position = position }
			if struckGuard then
				provoked[player] = { root = carrier, untilTime = os.clock() + config.MAX_CHASE_SECONDS }
			end
		end
		if duration then
			distraction = position
			distractionUntil = os.clock() + duration
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		cooldowns[player] = nil
		groundedPositions[player] = nil
		heard[player] = nil
		provoked[player] = nil
		pursuit.Forget(player.UserId)
	end)

	local search = Policy.NewSearch(
		config.UNREACHABLE_WAIT_SECONDS,
		config.SEARCH_APPROACH_SECONDS,
		config.SEARCH_ALTERNATE_SECONDS
	)
	local fallbackGoals: { Vector3 } = {}
	local fallbackIndex = 1
	local fallbackCenter: Vector3? = nil
	local searchPhase = ""
	local fallbackGoal: Vector3? = nil
	local retryGoal: Vector3? = nil
	local nextRecheck = 0
	local failedPrimary: Vector3? = nil
	local alternatives: { [number]: boolean } = {}
	local alternateId: number? = nil
	local alternateGoal: Vector3? = nil
	local state, targetId = "Idle", 0
	local recoverUntil = 0
	local patrolIndex = startIndex
	local lastLogAt = -math.huge
	local lastMotionAt, lastMotionPosition = os.clock(), root.Position
	local stuckRetries = 0
	local direct = false
	local memoryGoals: { Vector3 }? = nil
	local memoryIndex, visited = 1, 0

	local announcedAt = 0
	local chaseSpeed = config.PATROL_SPEED
	local function publishPursuit(playerCount: number)
		local phase = pursuit.Snapshot()
		if model:GetAttribute("PursuitState") ~= phase then
			model:SetAttribute("PursuitState", phase)
			announcedAt = os.clock()
			if phase == "Chase" then
				chaseSpeed = chaseSpeedFor(playerCount)
			end
		end
	end
	publishPursuit(#Players:GetPlayers())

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
		memoryGoals, memoryIndex, visited = nil, 1, 0
		search.Reset(now)
		searchPhase = if nextState == "Searching" then "Probe" else ""
		model:SetAttribute("SearchPhase", searchPhase)
		fallbackGoals, fallbackIndex, fallbackCenter, fallbackGoal = {}, 1, nil, nil
		retryGoal, nextRecheck, failedPrimary = nil, now, nil
		alternatives, alternateId, alternateGoal = {}, nil, nil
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
		if inBounds(root.Position) then
			navigation.Follow(humanoid, root, floor)
		else
			humanoid:MoveTo(home.Position)
		end
	end

	local function nextPatrol(now: number)
		patrolIndex = patrolIndex % #config.PATROL + 1
		stop()
		lastMotionAt, lastMotionPosition = now, root.Position
	end

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.RespectCanCollide = true

	local function sightObstruction(targetRoot: BasePart): RaycastResult?
		ray.FilterDescendantsInstances = { model, targetRoot.Parent :: Instance }
		return Workspace:Raycast(root.Position, targetRoot.Position - root.Position, ray)
	end

	type Observation = {
		candidate: Policy.Candidate,
		player: Player,
		root: BasePart,
		sight: boolean,
		noise: Vector3?,
		obstruction: RaycastResult?,
		retaliating: boolean,
	}

	local function observePlayers(players: { Player }, now: number): ({ Observation }, { [number]: boolean })
		local observations: { Observation } = {}
		local eligible: { [number]: boolean } = {}
		for _, player in players do
			local pickup = heard[player]
			heard[player] = nil
			local carried = data.GetCarriedCount(player)
			local character = player.Character
			local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
			local targetHumanoid = character and character:FindFirstChildOfClass("Humanoid")
			local cooldown = cooldowns[player] or -math.huge
			if
				not targetRoot
				or not targetRoot:IsA("BasePart")
				or not targetHumanoid
				or targetHumanoid.Health <= 0
				or Zones.IsInSafeZone(toPosition(targetRoot.Position))
				or now < cooldown
			then
				groundedPositions[player] = nil
				continue
			end
			-- Carriers draw the full chase radius; empty-handed players are attacked only up close.
			local grudge = provoked[player]
			local retaliating = grudge ~= nil and grudge.root == targetRoot and now < grudge.untilTime
			if not retaliating then
				provoked[player] = nil
			end
			local hostile = carried <= 0
				and (retaliating or (targetRoot.Position - root.Position).Magnitude <= config.HOSTILE_RADIUS)
			if carried <= 0 and not hostile then
				groundedPositions[player] = nil
				continue
			end
			eligible[player.UserId] = true
			if not inBounds(targetRoot.Position) or pursuit.IsIgnored(player.UserId) then
				continue
			end
			local position = targetRoot.Position
			local inSightRange = (position - root.Position).Magnitude <= config.CHASE_RADIUS
			local obstruction = if inSightRange then sightObstruction(targetRoot) else nil
			local sight = inSightRange and obstruction == nil
			local sound = if pickup and pickup.root == targetRoot then pickup.position else nil
			if sight and targetHumanoid.FloorMaterial ~= Enum.Material.Air then
				groundedPositions[player] = { root = targetRoot, position = toPosition(position) }
			end
			table.insert(observations, {
				candidate = {
					userId = player.UserId,
					position = toPosition(position),
					alive = true,
					carried = carried,
					hostile = hostile,
					cooldownUntil = cooldown,
				},
				player = player,
				root = targetRoot,
				sight = sight,
				noise = sound,
				obstruction = obstruction,
				retaliating = retaliating,
			})
		end
		return observations, eligible
	end

	local function findTarget(
		observations: { Observation },
		onlyId: number?,
		excluded: { [number]: boolean }?,
		sightOnly: boolean
	): Observation?
		local best: Observation? = nil
		local bestDistance = math.huge
		for _, observation in observations do
			local id = observation.candidate.userId
			local point = if observation.sight then observation.root.Position else observation.noise
			if
				point
				and (observation.sight or not sightOnly)
				and (not onlyId or onlyId == id)
				and (not excluded or not excluded[id])
				and not pursuit.IsIgnored(id)
			then
				local distance = (point - root.Position).Magnitude
				if
					distance < bestDistance
					or (distance == bestDistance and best and id < best.candidate.userId)
				then
					best, bestDistance = observation, distance
				end
			end
		end
		return best
	end

	local floorRay = RaycastParams.new()
	floorRay.FilterType = Enum.RaycastFilterType.Exclude
	floorRay.RespectCanCollide = true
	floorRay.CollisionGroup = CharacterCollision.VillainGroup

	local clearance = OverlapParams.new()
	clearance.RespectCanCollide = true
	clearance.CollisionGroup = CharacterCollision.VillainGroup
	clearance.MaxParts = 1
	local rootHeight = home.Y - floor.Y

	local function usableFallback(goal: Vector3): boolean
		if
			not inBounds(goal)
			or math.abs(goal.Y - (root.Position.Y - rootHeight)) > config.GOAL_VERTICAL_TOLERANCE
		then
			return false
		end
		clearance.FilterDescendantsInstances = { model }
		local size = Vector3.new(root.Size.X, config.AGENT_HEIGHT - config.SEARCH_FINAL_RADIUS, root.Size.X)
		local center = goal + Vector3.new(0, size.Y / 2 + config.SEARCH_FINAL_RADIUS, 0)
		return #Workspace:GetPartBoundsInBox(CFrame.new(center), size, clearance) == 0
	end

	local function canWalkToFallback(goal: Vector3): boolean
		local start = root.Position
		local travel = Vector3.new(goal.X - start.X, 0, goal.Z - start.Z)
		local distance = travel.Magnitude
		if distance > config.DIRECT_RANGE then
			return false
		end
		local torsoSize = root.Size
		if distance > 0 and Workspace:Blockcast(CFrame.new(start), torsoSize, travel, floorRay) then
			return false
		end
		local steps = math.max(1, math.ceil(distance / config.SEARCH_FLOOR_SAMPLE_STEP))
		for step = 1, steps do
			local ground =
				Navigator.Project(start + travel * (step / steps), config.GOAL_PROJECTION_DEPTH, floorRay)
			if
				not ground
				or not inBounds(ground)
				or math.abs(ground.Y - (start.Y - rootHeight)) > config.SEARCH_FINAL_RADIUS
			then
				return false
			end
		end
		return true
	end

	local function resolveGoal(player: Player, targetRoot: BasePart): (Vector3?, Vector3, boolean, Instance?)
		local character = targetRoot.Parent :: Model
		floorRay.FilterDescendantsInstances = { model, character }
		local targetHumanoid = character:FindFirstChildOfClass("Humanoid")
		local grounded = targetHumanoid ~= nil and targetHumanoid.FloorMaterial ~= Enum.Material.Air
		local current = toPosition(targetRoot.Position)
		local previous = groundedPositions[player]
		local origin = Policy.GoalOrigin(
			grounded,
			current,
			if previous and previous.root == targetRoot then previous.position else nil
		)
		local center = Vector3.new(origin.x, origin.y, origin.z)
		local projected, support = Navigator.Project(center, config.GOAL_PROJECTION_DEPTH, floorRay)
		return projected, center, grounded, support
	end

	local function resumeChase(id: number, now: number, goal: Vector3, points: { PathWaypoint })
		setState("Chase", id, now)
		navigation.Use(goal, points)
	end

	local function updateSearch(
		id: number,
		goal: Vector3?,
		center: Vector3,
		grounded: boolean,
		observations: { Observation },
		now: number
	): boolean
		local arrived = fallbackGoal ~= nil
			and navigation.AtGoal(root.Position, fallbackGoal, config.SEARCH_FINAL_RADIUS)
		local exhausted = fallbackCenter ~= nil and not fallbackGoal and not fallbackGoals[fallbackIndex]
		local phase = search.Update(now, arrived, exhausted)
		local visiblePhase = if phase == "Probe" and fallbackGoal then "Approach" else phase
		if searchPhase ~= visiblePhase then
			searchPhase = visiblePhase
			model:SetAttribute("SearchPhase", searchPhase)
			if phase == "Alternate" then
				stop()
			end
		end
		if phase == "Done" then
			pursuit.Ignore(id)
			setState("Patrol", 0, now)
			return false
		end
		if phase == "Alternate" then
			-- Keep the old target excluded while finding a proven route to another carrier.
			alternatives[id] = true
			local alternate = findTarget(observations, alternateId, alternatives, true)
			if not alternate then
				if alternateId then
					alternatives[alternateId] = true
					alternateId, alternateGoal = nil, nil
					navigation.Reset()
					return true
				end
				pursuit.Ignore(id)
				setState("Patrol", 0, now)
				return false
			end
			local candidate = alternate.candidate
			local projected, _, onGround = resolveGoal(alternate.player, alternate.root)
			if not projected or not onGround then
				alternatives[candidate.userId] = true
				alternateId, alternateGoal = nil, nil
				navigation.Reset()
				return true
			end
			alternateId = candidate.userId
			local pending = alternateGoal or projected
			alternateGoal = pending
			local points = navigation.Probe(root.Position, pending)
			if points then
				if #points > 0 and (projected - pending).Magnitude < config.PATH_TARGET_MOVE then
					pursuit.Ignore(id)
					pursuit.Observe(
						candidate.userId,
						remember(projected, alternate.root.Position),
						true,
						false
					)
					resumeChase(candidate.userId, now, pending, points)
				else
					-- A stale result for a moving target is not evidence that the new position is unreachable.
					if #points == 0 and (projected - pending).Magnitude < config.PATH_TARGET_MOVE then
						pursuit.Ignore(candidate.userId)
					end
					alternatives[candidate.userId] = true
					alternateId, alternateGoal = nil, nil
				end
			end
			return true
		end

		local oldCenter = fallbackCenter
		if
			phase == "Probe"
			and (
				not oldCenter
				or (not fallbackGoal and (center - oldCenter).Magnitude >= config.PATH_TARGET_MOVE)
			)
		then
			stop()
			fallbackCenter = center
			fallbackGoals = Navigator.Fallbacks(
				center,
				root.Position,
				config.GOAL_SAMPLE_RADII,
				config.GOAL_PROJECTION_DEPTH,
				floorRay,
				usableFallback
			)
			fallbackIndex, fallbackGoal, retryGoal = 1, nil, nil
		end

		local sample = fallbackGoals[fallbackIndex]
		if
			not retryGoal
			and grounded
			and goal
			and now >= nextRecheck
			and not navigation.AtGoal(root.Position, goal)
			and (phase == "Wait" or fallbackGoal ~= nil)
		then
			retryGoal = goal
		end
		local retry = retryGoal
		if retry then
			local points = navigation.Probe(root.Position, retry)
			if points then
				retryGoal, nextRecheck = nil, now + config.SEARCH_RECHECK_SECONDS
				local previous = failedPrimary
				local reachableFloor = math.abs(retry.Y - (root.Position.Y - rootHeight))
					<= config.GOAL_VERTICAL_TOLERANCE
				local targetMoved = previous and (retry - previous).Magnitude >= config.PATH_TARGET_MOVE
				if
					#points > 0
					and (reachableFloor or targetMoved)
					and grounded
					and goal
					and (goal - retry).Magnitude < config.GOAL_VERTICAL_TOLERANCE
					and not navigation.AtGoal(root.Position, retry)
				then
					resumeChase(id, now, retry, points)
					return true
				end
			end
		elseif phase == "Probe" and not fallbackGoal and sample then
			if canWalkToFallback(sample) then
				fallbackGoal = sample
				navigation.Use(sample, {}, config.SEARCH_FINAL_RADIUS)
			else
				local points = navigation.Probe(root.Position, sample)
				if points then
					if #points > 0 then
						fallbackGoal = sample
						navigation.Use(sample, points, config.SEARCH_FINAL_RADIUS)
					else
						fallbackIndex += 1
					end
				end
			end
		end

		if fallbackGoal and phase == "Probe" then
			navigation.Move(humanoid, root)
			return false
		end
		return true
	end

	local function canCatchTarget(
		observation: Observation,
		projected: Vector3?,
		grounded: boolean,
		support: Instance?,
		now: number
	): boolean
		local candidate, targetRoot = observation.candidate, observation.root
		local goal = targetRoot.Position
		if (goal - root.Position).Magnitude > config.DIRECT_RANGE then
			return false
		end
		local hasSight = observation.sight
		local obstruction = observation.obstruction
		local npcPosition = toPosition(root.Position)
		local active = round.IsRoundActive()
		local canCatch = hasSight
			and Policy.CanCatch(active, npcPosition, candidate, config.BOUNDS, now, config.CATCH_RANGE)
		if not canCatch and grounded and projected and support then
			local rise = projected.Y - (root.Position.Y - rootHeight)
			canCatch = Policy.CanCatchLow(
				active,
				npcPosition,
				candidate,
				config.BOUNDS,
				now,
				rise,
				not obstruction or obstruction.Instance == support,
				config.LOW_CATCH_HORIZONTAL_RANGE,
				config.LOW_CATCH_MAX_RISE,
				config.LOW_CATCH_MAX_ROOT_DELTA
			)
			if canCatch and obstruction then
				ray.FilterDescendantsInstances = { model, targetRoot.Parent :: Instance }
				local lift = Vector3.new(0, goal.Y - root.Position.Y, 0)
				local raised = root.Position + lift
				canCatch = support:IsA("BasePart")
					and Workspace:Raycast(root.Position, lift, ray) == nil
					and Workspace:Raycast(raised, goal - raised, ray) == nil
				if canCatch then
					ray.FilterDescendantsInstances = { model, targetRoot.Parent :: Instance, support }
					canCatch = Workspace:Raycast(root.Position, goal - root.Position, ray) == nil
				end
			end
		end
		return canCatch
	end

	-- A catch steals half the carried gifts (rounded up) and hits for ATTACK_DAMAGE through shields.
	-- Damage can eliminate; CombatService then drops any remaining carried gifts. Secured coins stay.
	local function takeGifts(observation: Observation, now: number): boolean
		local player = observation.player
		local character = player.Character
		local victim = character and character:FindFirstChildOfClass("Humanoid")
		if not victim or victim.Health <= 0 then
			return false
		end
		-- Like banking, stealing consumes server-owned records without a yield.
		local stolen, remaining, capacity = data.StealCarried(player, Catch.FRACTION)
		local damage = config.ATTACK_DAMAGE
		if shields then
			damage = shields.Absorb(player, damage)
		end
		if damage > 0 then
			victim:TakeDamage(damage)
			-- Health can land on exactly 0 and be regenerated before the death is processed; finish it.
			if victim.Health <= 0 then
				victim.Health = 0
				victim:ChangeState(Enum.HumanoidStateType.Dead)
			end
		end
		cooldowns[player] = now + config.CATCH_COOLDOWN
		recoverUntil = now + config.RECOVER_SECONDS
		pursuit.Release()
		setState("Recover", 0, now)
		if stolen > 0 then
			carryChanged:FireClient(player, remaining, capacity)
		end
		local noun = if stolen == 1 then "gift" else "gifts"
		notice:FireClient(
			player,
			"caught",
			if stolen > 0
				then string.format("%s snatched %d %s and hit you!", config.DISPLAY_NAME, stolen, noun)
				else string.format("%s hit you!", config.DISPLAY_NAME)
		)
		Log.info(
			"VillainService",
			string.format(
				"caught %d -> stole %d (carried %d), damage %d, health %d",
				player.UserId,
				stolen,
				remaining,
				damage,
				victim.Health
			)
		)
		return true
	end

	local function walkMemory(phase: Perception.State, memory: Perception.Memory, now: number): boolean
		if not memoryGoals then
			floorRay.FilterDescendantsInstances = { model }
			local investigating = phase == "Investigate"
			local center = Vector3.new(memory.center.x, memory.center.y, memory.center.z)
			local samples = Navigator.Fallbacks(
				center,
				root.Position,
				if investigating then config.GOAL_SAMPLE_RADII else config.SEARCH_POINT_RADII,
				config.GOAL_PROJECTION_DEPTH,
				floorRay,
				usableFallback
			)
			local goals: { Vector3 } = {}
			if investigating and memory.goal then
				local goal = Vector3.new(memory.goal.x, memory.goal.y, memory.goal.z)
				if inBounds(goal) then
					table.insert(goals, goal)
				end
			end
			local spacing = if investigating then config.SEARCH_FINAL_RADIUS else config.SEARCH_POINT_SPACING
			local outerRadius = config.SEARCH_POINT_RADII[#config.SEARCH_POINT_RADII]
			for _, point in samples do
				local distance = Navigator.HorizontalDistance(point, center)
				local distinct = investigating
					or (distance >= spacing and distance <= outerRadius + config.SEARCH_FINAL_RADIUS)
				for _, previous in goals do
					if Navigator.HorizontalDistance(point, previous) < spacing then
						distinct = false
						break
					end
				end
				if distinct then
					table.insert(goals, point)
				end
			end
			memoryGoals = goals
		end
		local goal = memoryGoals[memoryIndex]
		if not goal then
			pursuit.Update(true, phase == "Search")
			return false
		end
		local result = navigation.Follow(humanoid, root, goal)
		if phase == "Investigate" and result == "arrived" then
			humanoid:MoveTo(root.Position)
			return false
		end
		if result == "arrived" then
			visited += 1
			if visited >= config.SEARCH_POINT_COUNT then
				pursuit.Update(true, true)
			end
		end
		if result ~= "moving" then
			memoryIndex += 1
			lastMotionAt, lastMotionPosition = now, root.Position
			stop()
		end
		return result == "moving"
	end

	local function updateMotion(now: number)
		if Navigator.HorizontalDistance(root.Position, lastMotionPosition) >= config.STUCK_DISTANCE then
			lastMotionAt, lastMotionPosition = now, root.Position
			stuckRetries = 0
			return
		end
		if now - lastMotionAt < config.STUCK_SECONDS then
			return
		end
		lastMotionAt, lastMotionPosition = now, root.Position
		stuckRetries += 1
		stop()
		if state == "Searching" then
			fallbackGoal, retryGoal = nil, nil
			fallbackIndex += 1
		elseif state == "Investigate" or state == "Search" then
			memoryIndex += 1
		elseif stuckRetries >= config.STUCK_RETRIES then
			if state == "Chase" then
				setState("Searching", targetId, now)
			elseif state == "Patrol" then
				nextPatrol(now)
			end
			stuckRetries = 0
		end
	end

	local defeatedUntil: number? = nil
	local function tick(now: number)
		local players = Players:GetPlayers()
		if humanoid.Health <= 0 and root.Parent == model and model.Parent == Workspace then
			if not defeatedUntil then
				defeatedUntil = now + Combat.VillainRecovery
				pursuit.Reset()
				setState("Defeated", 0, now)
			end
			if round.IsRoundActive() and now < defeatedUntil then
				return
			end
		end
		if humanoid.Health <= 0 or root.Parent ~= model or model.Parent ~= Workspace then
			defeatedUntil = nil
			Log.warn("VillainService", "Rig was lost; respawning at VillainSpawn")
			model:Destroy()
			model, humanoid, root = Rig.Spawn(
				Workspace,
				floor,
				config.DISPLAY_NAME,
				config.PATROL_SPEED,
				CharacterCollision.VillainGroup
			)
			model.Name = name
			model:SetAttribute("PathComputes", pathComputes)
			model:SetAttribute("SearchPhase", "")
			table.clear(heard)
			table.clear(provoked)
			pursuit.Reset()
			setState("Idle", 0, now)
			returnHome()
		end
		if not round.IsRoundActive() then
			table.clear(groundedPositions)
			table.clear(heard)
			table.clear(provoked)
			pursuit.Reset()
			if state ~= "Idle" then
				setState("Idle", 0, now)
			end
			if Navigator.HorizontalDistance(root.Position, home.Position) >= config.STUCK_DISTANCE then
				navigation.Follow(humanoid, root, floor)
			end
			distraction = nil
			recoverUntil, patrolIndex = 0, startIndex
			return
		end
		if not inBounds(root.Position) then
			pursuit.Release()
			setState("Idle", 0, now)
			returnHome()
		end
		if now < recoverUntil then
			table.clear(heard)
			return
		end

		pursuit.Expire()
		local observations, eligible = observePlayers(players, now)
		local _, tracked = pursuit.Snapshot()
		if tracked and not eligible[tracked] then
			pursuit.Release()
			tracked = nil
		end
		local observation = findTarget(observations, tracked, nil, false)
		for _, attacker in observations do
			if
				attacker.retaliating
				and attacker.noise
				and (not observation or not observation.retaliating)
			then
				observation = attacker
				break
			end
		end
		local visible = observation and observation.sight
		if observation then
			local projected, center, grounded, support
			local carrier = observation.root
			local id = observation.candidate.userId
			if visible then
				projected, center, grounded, support = resolveGoal(observation.player, carrier)
			else
				center = observation.noise :: Vector3
				floorRay.FilterDescendantsInstances = { model, carrier.Parent :: Instance }
				projected = Navigator.Project(center, config.GOAL_PROJECTION_DEPTH, floorRay)
			end
			local memory = remember(projected, if visible then carrier.Position else center)
			if pursuit.Observe(id, memory, observation.sight, observation.noise ~= nil) then
				if state ~= "Searching" or targetId ~= id then
					setState("Chase", id, now)
				end
				if visible and canCatchTarget(observation, projected, grounded == true, support, now) then
					if takeGifts(observation, now) then
						return
					end
				end

				local directChase = visible
					and grounded
					and projected ~= nil
					and math.abs(projected.Y - (root.Position.Y - rootHeight)) <= config.GOAL_VERTICAL_TOLERANCE
					and (carrier.Position - root.Position).Magnitude <= config.DIRECT_RANGE
				if directChase then
					setState("Chase", id, now)
					if not direct then
						navigation.Reset()
						direct = true
					end
					humanoid:MoveTo(carrier.Position)
				elseif visible and state == "Searching" then
					if updateSearch(id, projected, center, grounded == true, observations, now) then
						lastMotionAt, lastMotionPosition = now, root.Position
						return
					end
				else
					if direct then
						stop()
					end
					local result = if projected and inBounds(projected)
						then navigation.Follow(humanoid, root, projected)
						else "failed"
					if visible and (result == "failed" or result == "arrived") then
						setState("Searching", id, now)
						failedPrimary = projected
						return
					end
				end
				updateMotion(now)
				return
			end
		end

		-- The low-platform check can establish sight along the raised route
		-- when the carrier's own support blocks the straight torso ray.
		for _, hidden in observations do
			if
				(not tracked or hidden.candidate.userId == tracked)
				and hidden.obstruction
				and (hidden.root.Position - root.Position).Magnitude <= config.DIRECT_RANGE
			then
				local projected, _, grounded, support = resolveGoal(hidden.player, hidden.root)
				if canCatchTarget(hidden, projected, grounded, support, now) and takeGifts(hidden, now) then
					return
				end
			end
		end

		pursuit.Update(tracked ~= nil and eligible[tracked] == true, false)
		local phase, id, memory = pursuit.Snapshot()
		if memory then
			setState(phase, id or 0, now)
			if not walkMemory(phase, memory, now) then
				return
			end
		elseif distraction and now < distractionUntil then
			setState("Investigate", 0, now)
			navigation.Follow(humanoid, root, Vector3.new(distraction.X, floor.Y, distraction.Z))
		else
			setState(phase, id or 0, now)
			local patrolPoint = config.PATROL[patrolIndex]
			local goal = Vector3.new(patrolPoint.x, floor.Y, patrolPoint.z)
			local result = navigation.Follow(humanoid, root, goal)
			if result == "failed" or result == "arrived" then
				nextPatrol(now)
				stuckRetries = 0
				return
			end
		end
		updateMotion(now)
	end

	while true do
		tick(os.clock())
		publishPursuit(#Players:GetPlayers())
		local desiredSpeed = if pursuit.CanAccelerate()
				and os.clock() - announcedAt >= config.TELEGRAPH_SECONDS
			then chaseSpeed
			else config.PATROL_SPEED
		if humanoid.WalkSpeed ~= desiredSpeed then
			humanoid.WalkSpeed = desiredSpeed
		end
		task.wait(config.TICK_SECONDS)
	end
end

function VillainService.Start()
	local allowPath = Policy.NewPathBudget(os.clock, defaults.PATH_RECOMPUTE_PER_SECOND)
	local cooldowns: { [Player]: number } = {}
	for districtName, district in Village.DISTRICTS do
		local requires = (district :: any).requires
		if type(requires) == "string" and not game:GetService("Workspace"):FindFirstChild(requires) then
			continue -- map-specific district (Northpole Depot) not present in this place
		end
		local settings = table.clone(defaults)
		settings.BOUNDS = district.bounds
		settings.PATROL = district.patrol
		settings.PATROL_SPEED = district.patrolSpeed
		settings.CHASE_SPEED_SOLO = district.chaseSpeed
		settings.CHASE_SPEED_MULTI = district.chaseSpeed
		settings.CHASE_RADIUS = district.sight
		settings.NOISE_RADIUS = district.noise
		settings.MAX_CHASE_SECONDS = district.pursuit
		for index = 1, district.guards do
			local spawn = assert(district.spawns[index], "Missing guard spawn: " .. districtName)
			local name = if districtName == "Neighborhood"
				then "Villain"
				else districtName .. "Guard" .. index
			task.spawn(
				runGuard,
				name,
				settings,
				Vector3.new(spawn.x, 0, spawn.z),
				index,
				allowPath,
				cooldowns
			)
		end
	end
end

return VillainService
