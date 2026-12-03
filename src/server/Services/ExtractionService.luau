--!strict
-- selene: allow(incorrect_standard_library_use)
local config = if script
	then require(game:GetService("ReplicatedStorage").Shared.Config.Extraction)
	else require("../../shared/Config/Extraction")

type Channel = {
	point: string,
	character: Model,
	carried: number,
	revision: number,
	started: number,
	duration: number,
}

local ExtractionService = {}

-- The channel owns the single transition that permits a payout. The optional timing overrides the configured
-- base and per-gift seconds (tests pin their own timings).
function ExtractionService.NewChannels<Key>(timing: { base: number, perGift: number }?)
	local base = if timing then timing.base else config.BASE_SECONDS
	local perGift = if timing then timing.perGift else config.PER_GIFT_SECONDS
	local channels: { [Key]: Channel } = {}
	local attempts: { [Key]: { number } } = {}
	local state = {}

	function state.Admit(player: Key, now: number): boolean
		local times = attempts[player]
		if not times then
			times = {}
			attempts[player] = times
		end
		while times[1] and now - times[1] >= config.REQUEST_WINDOW_SECONDS do
			table.remove(times, 1)
		end
		if #times >= config.REQUESTS_PER_WINDOW then
			return false
		end
		table.insert(times, now)
		return true
	end

	function state.Get(player: Key): Channel?
		return channels[player]
	end

	function state.Begin(
		player: Key,
		character: Model,
		point: string,
		carried: number,
		revision: number,
		now: number,
		arrivalSeconds: number?
	): boolean
		if channels[player] or carried <= 0 then
			return false
		end
		channels[player] = {
			point = point,
			character = character,
			carried = carried,
			revision = revision,
			started = now,
			duration = (arrivalSeconds or 0) + base + perGift * carried,
		}
		return true
	end

	function state.Cancel(player: Key): boolean
		local wasActive = channels[player] ~= nil
		channels[player] = nil
		return wasActive
	end

	function state.Forget(player: Key)
		state.Cancel(player)
		attempts[player] = nil
	end

	function state.Advance(
		player: Key,
		character: Model?,
		point: string?,
		revision: number,
		eligible: boolean,
		now: number
	): (string?, number?)
		local channel = channels[player]
		if not channel then
			return nil
		end
		if
			not eligible
			or character ~= channel.character
			or point ~= channel.point
			or revision ~= channel.revision
		then
			state.Cancel(player)
			return "cancelled"
		end
		local progress = (now - channel.started) / channel.duration
		if progress >= 1 then
			state.Cancel(player)
			return "completed", 1
		end
		return "channeling", progress
	end

	return state
end

function ExtractionService.GetWalkSpeed(carried: number): number
	return math.clamp(
		config.BASE_WALK_SPEED - config.SLOW_PER_GIFT * carried,
		config.MIN_CARRY_SPEED,
		config.BASE_WALK_SPEED
	)
end

type DataService = typeof(require(script.Parent.DataService))
type RoundService = typeof(require(script.Parent.RoundService))
type MovementGuard = typeof(require(script.Parent.MovementGuard))
type ShieldService = typeof(require(script.Parent.ShieldService))
local data: DataService
local round: RoundService
local movement: MovementGuard
local expedition: any = nil -- ExpeditionService: secures carried equipment on extraction
local shields: ShieldService?

function ExtractionService.Init(services: { [string]: any })
	data = services.DataService
	round = services.RoundService
	movement = services.MovementGuard
	shields = services.ShieldService
	expedition = services.ExpeditionService
end

function ExtractionService.Start()
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local Workspace = game:GetService("Workspace")

	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local Remotes = require(Shared.Remotes)
	local Zones = require(Shared.World.Zones)
	local Village = require(Shared.Config.Village)
	local StancePolicy = require(Shared.Combat.StancePolicy)
	local stanceConfig = require(Shared.Config.Combat).Stance
	local movementCap = require(Shared.Config.Movement).MAX_HORIZONTAL_SPEED
	local Noise = require(script.Parent.Parent.Villain.Noise)
	local Log = require(Shared.Util.Log)
	local roundConfig = require(Shared.Config.Round)
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local request = folder:WaitForChild(Remotes.REQUEST_EXTRACT) :: RemoteEvent
	local retired = folder:WaitForChild(Remotes.REQUEST_BANK) :: RemoteEvent
	local changed = folder:WaitForChild(Remotes.EXTRACTION_CHANGED) :: RemoteEvent
	local coinsChanged = folder:WaitForChild(Remotes.COINS_CHANGED) :: RemoteEvent
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent
	local notice = folder:WaitForChild(Remotes.NOTICE) :: RemoteEvent

	local state = ExtractionService.NewChannels()
	local rejectionTimes: { [Player]: { [string]: number } } = {}
	local slowed: { [Player]: Humanoid } = {}
	local nextProgress: { [Player]: number } = {}
	local arrivalShown: { [Player]: number } = {}
	local escapeUntil: { [Player]: number } = {}
	local nextSignal = 0
	local village = Workspace:WaitForChild("Village")
	local ice = village:FindFirstChild("IcePatch")
	local activePoint: string? = nil
	local rotateAt = math.huge
	-- Northpole Depot: its three ExtractionSpawns pads replace the legacy village points.
	local Depot = require(Shared.Config.Depot)
	local pads = Workspace:FindFirstChild("ExtractionSpawns")
	if Depot.ENABLED and Workspace:FindFirstChild("NorthpoleDepot") and pads then
		local list = {}
		for _, pad in pads:GetChildren() do
			if pad:IsA("BasePart") then
				local radius = pad:GetAttribute("Radius")
				table.insert(list, {
					id = (Depot.EXTRACTION_POINTS :: any)[pad.Name] or string.lower(pad.Name),
					position = { x = pad.Position.X, y = pad.Position.Y, z = pad.Position.Z },
					radius = if type(radius) == "number" then radius else 8,
				})
			end
		end
		table.sort(list, function(a, b)
			return a.id < b.id
		end)
		if #list >= 2 then
			Zones.UseExtractionPoints(list)
			Log.info("ExtractionService", "Northpole Depot pads:", #list)
		end
	end
	local points = Zones.ListExtractionPoints()
	-- Damage taken while channeling interrupts the extraction (contested extraction).
	local interrupted: { [Player]: boolean } = {}
	if config.INTERRUPT_ON_DAMAGE and shields then
		(shields :: any).Damaged:Connect(function(player: Player)
			if state.Get(player) then
				interrupted[player] = true
			end
		end)
	end
	local random = Random.new()
	local beacons = Instance.new("Folder")
	beacons.Name = "ExtractionBeacons"
	beacons.Parent = Workspace
	local markers: { [string]: { pillar: Part, label: TextLabel, prompt: ProximityPrompt, signal: Sound } } =
		{}

	local function reject(player: Player, reason: string, now: number)
		local times = rejectionTimes[player]
		if not times then
			times = {}
			rejectionTimes[player] = times
		end
		if now >= (times[reason] or -math.huge) then
			times[reason] = now + config.REJECTION_LOG_INTERVAL
			Log.info("ExtractionService", string.format("reject %s by %d", reason, player.UserId))
		end
	end

	-- Presentation only: each landing beacon publishes how many players are extracting there, when
	-- Santa's sleigh was called and how many deliveries completed. Clients animate the sleigh, reindeer
	-- and elf from these attributes (SleighFX); banking never depends on them.
	local channelers: { [string]: { [Player]: boolean } } = {}
	local function sleigh(point: string?, player: Player, active: boolean, delivered: boolean?)
		if not point then
			return
		end
		local set = channelers[point]
		if not set then
			set = {}
			channelers[point] = set
		end
		local wasEmpty = next(set) == nil
		set[player] = if active then true else nil
		local marker = markers[point]
		if not marker then
			return
		end
		local count = 0
		for _ in set do
			count += 1
		end
		local pillar = marker.pillar
		if count > 0 and wasEmpty then
			pillar:SetAttribute("SleighArriveAt", Workspace:GetServerTimeNow())
		end
		if delivered then
			pillar:SetAttribute("SleighDelivered", (pillar:GetAttribute("SleighDelivered") or 0) + 1)
		end
		pillar:SetAttribute("SleighChannels", count)
	end

	local function restore(player: Player)
		local humanoid = slowed[player]
		if humanoid then
			humanoid.WalkSpeed = config.BASE_WALK_SPEED
			slowed[player] = nil
		end
	end

	local function inPoint(point: string, position: Vector3): boolean
		local pos = { x = position.X, y = position.Y, z = position.Z }
		return not Zones.IsInSafeZone(pos) and Zones.IsInExtractionRadius(point, pos)
	end

	local function begin(player: Player, ...: unknown)
		if player.Parent ~= Players then
			return
		end
		local now = os.clock()
		if not state.Admit(player, now) then
			reject(player, "rate", now)
			return
		end
		if select("#", ...) ~= 0 then
			reject(player, "args", now)
			return
		end
		local point = activePoint
		if not point or not round.IsRoundActive() or now >= rotateAt then
			reject(player, "round", now)
			return
		end
		if state.Get(player) or (expedition and expedition.IsDeploying(player)) then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
			reject(player, "alive", now)
			return
		end
		if not movement.Observe(player, character, root) then
			reject(player, "speed", now)
			return
		end
		if not inPoint(point, root.Position) then
			reject(player, "distance", now)
			return
		end
		if
			not state.Begin(
				player,
				character,
				point,
				data.GetCarriedCount(player),
				data.GetCarriedRevision(player),
				now,
				config.ARRIVAL_SECONDS
			)
		then
			reject(player, "empty", now)
			return
		end
		interrupted[player] = nil
		nextProgress[player] = now + config.PROGRESS_INTERVAL
		changed:FireClient(player, point, "channeling", 0)
		sleigh(point, player, true)
		arrivalShown[player] = config.ARRIVAL_SECONDS
		if now >= nextSignal then
			nextSignal = now + config.ACTIVATION_NOTICE_INTERVAL
			local marker = markers[point]
			marker.signal:Play()
			Noise.Emit(marker.pillar.Position, nil, config.SIGNAL_DURATION)
			notice:FireAllClients(
				"extraction",
				string.format("Extraction arriving at %s in %ds.", point, config.ARRIVAL_SECONDS)
			)
		else
			notice:FireClient(
				player,
				"extraction",
				string.format("Arrival in %ds. Stay in range.", config.ARRIVAL_SECONDS)
			)
		end
	end

	for _, point in points do
		local pos = point.position
		local pillar = Instance.new("Part")
		pillar.Name = point.id
		pillar.Anchored = true
		pillar.CanCollide = false
		pillar.CanTouch = false
		pillar.CanQuery = false
		pillar.Size = Vector3.new(config.BEACON_WIDTH, config.BEACON_HEIGHT, config.BEACON_WIDTH)
		pillar.Position = Vector3.new(pos.x, pos.y, pos.z)

		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(180, 32)
		billboard.StudsOffsetWorldSpace = Vector3.new(0, config.BEACON_LABEL_OFFSET, 0)
		billboard.MaxDistance = config.BEACON_VIEW_DISTANCE
		billboard.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0
		label.Parent = billboard
		billboard.Parent = pillar

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Extract gifts"
		prompt.ObjectText = "Extraction"
		prompt.MaxActivationDistance = point.radius
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		prompt.Triggered:Connect(function(player)
			if activePoint == point.id then
				begin(player)
			end
		end)
		prompt.Parent = pillar

		local signal = Instance.new("Sound")
		signal.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		signal.RollOffMaxDistance = 90
		signal.Volume = 0.65
		signal.Parent = pillar
		markers[point.id] = { pillar = pillar, label = label, prompt = prompt, signal = signal }
		pillar.Parent = beacons
	end

	local function setPoint(point: string?)
		activePoint = point
		nextSignal = 0
		table.clear(arrivalShown)
		for id, marker in markers do
			local active = id == point
			marker.pillar.Material = if active then Enum.Material.Neon else Enum.Material.SmoothPlastic
			marker.pillar.Color = if active then Color3.fromRGB(76, 255, 170) else Color3.fromRGB(85, 85, 85)
			marker.label.Text = if active then "Extraction: " .. id else "Offline: " .. id
			marker.prompt.Enabled = active
		end
		for _, player in Players:GetPlayers() do
			if state.Cancel(player) then
				nextProgress[player] = nil
				changed:FireClient(player, point, "cancelled")
			end
			for id in channelers do
				sleigh(id, player, false)
			end
		end
		changed:FireAllClients(point, if point then "active" else "inactive")
		if point then
			local where = if point:find(" ") then "at the " .. point else "on the " .. point .. " side"
			notice:FireAllClients("extraction", "Extraction is open " .. where .. ".")
		end
	end

	local function phaseChanged()
		rotateAt = math.huge
		if round.IsRoundActive() then
			local _, seconds = round.GetState()
			local durationScale = seconds / roundConfig.ROUND_SECONDS
			rotateAt = os.clock() + config.ROTATE_SECONDS * durationScale
			setPoint(points[random:NextInteger(1, #points)].id)
		else
			setPoint(nil)
			table.clear(escapeUntil)
			for player in slowed do
				restore(player)
			end
		end
	end

	Players.PlayerRemoving:Connect(function(player)
		state.Forget(player)
		for id in channelers do
			sleigh(id, player, false)
		end
		restore(player)
		rejectionTimes[player] = nil
		nextProgress[player] = nil
		arrivalShown[player] = nil
		escapeUntil[player] = nil
		interrupted[player] = nil
	end)
	request.OnServerEvent:Connect(begin)
	retired.OnServerEvent:Connect(function(player)
		if player.Parent == Players then
			local now = os.clock()
			reject(player, if state.Admit(player, now) then "retired" else "rate", now)
		end
	end)
	round.PhaseChanged:Connect(phaseChanged)
	phaseChanged()

	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local running = round.IsRoundActive()
		-- Rotate to another pad, but never under a player who is extracting at the active one.
		local busy = false
		for _, player in Players:GetPlayers() do
			if state.Get(player) then
				busy = true
			end
		end
		if running and now >= rotateAt and not busy then
			rotateAt = math.huge
			local choices = {}
			for _, candidate in points do
				if candidate.id ~= activePoint then
					table.insert(choices, candidate.id)
				end
			end
			setPoint(choices[random:NextInteger(1, #choices)])
			if round.IsRoundActive() then
				rotateAt = now + config.ROTATE_SECONDS
			end
		end
		local point = if running then activePoint else nil
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local alive = humanoid and humanoid.Health > 0
			local carried = if running then data.GetCarriedCount(player) else 0
			local escaping = escapeUntil[player]
			if escaping and now >= escaping then
				escapeUntil[player] = nil
			end
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local speed = if escaping and now < escaping
				then config.BASE_WALK_SPEED
				else ExtractionService.GetWalkSpeed(carried)
			-- Equipped shields add a modest slow-down (never a speed-up, so MovementGuard is unaffected).
			speed *= if shields then shields.GetSpeedMultiplier(player) else 1
			if
				running
				and ice
				and ice:IsA("BasePart")
				and ice:GetAttribute("Active")
				and root
				and root:IsA("BasePart")
			then
				local offset = ice.CFrame:PointToObjectSpace(root.Position)
				if
					math.abs(offset.X) <= ice.Size.X / 2
					and math.abs(offset.Z) <= ice.Size.Z / 2
					and offset.Y < 5
				then
					speed *= Village.INTERACTIONS.IceSpeedMultiplier
				end
			end
			-- Server-owned stance (CombatService): sprint stays under the movement guard cap.
			if character and alive then
				local stance = StancePolicy.Read(character:GetAttribute("GGEStance"))
				speed = StancePolicy.Speed(speed, stance, stanceConfig, movementCap)
			end
			if slowed[player] ~= humanoid or not alive or speed == config.BASE_WALK_SPEED then
				restore(player)
			end
			if humanoid and alive and speed ~= config.BASE_WALK_SPEED then
				if humanoid.WalkSpeed ~= speed then
					humanoid.WalkSpeed = speed
				end
				slowed[player] = humanoid
			end
			local channel = state.Get(player)
			if channel then
				local eligible = point ~= nil
					and alive == true
					and character ~= nil
					and root ~= nil
					and root:IsA("BasePart")
					and inPoint(point, root.Position)
					and movement.Observe(player, character, root)
					and not interrupted[player]
				-- Read the revision after movement validation. Advance checks it and consumes
				-- the channel, then BankCarried runs in the same non-yielding path.
				local revision = data.GetCarriedRevision(player)
				local status, progress = state.Advance(player, character, point, revision, eligible, now)
				if status == "completed" then
					nextProgress[player] = nil
					local count, value, coins, capacity = data.BankCarried(player)
					arrivalShown[player] = nil
					escapeUntil[player] = now + config.ESCAPE_SECONDS
					restore(player)
					coinsChanged:FireClient(player, coins)
					carryChanged:FireClient(player, 0, capacity)
					changed:FireClient(player, point, status, progress)
					sleigh(point, player, false, true)
					notice:FireClient(
						player,
						"extraction",
						if expedition
							then string.format("Extracted %d gifts. +%d coins.", count, value)
							else string.format(
								"Extracted %d gifts. +%d coins. Get to cover!",
								count,
								value
							)
					)
					-- Secures carried equipment and flies the player home (same non-yielding step).
					if expedition then
						expedition.OnExtracted(player)
					end
					Log.info(
						"ExtractionService",
						string.format("extracted by %d -> %d gifts, +%d coins", player.UserId, count, value)
					)
				elseif status == "cancelled" then
					arrivalShown[player] = nil
					nextProgress[player] = nil
					changed:FireClient(player, point, status)
					sleigh(point, player, false)
					if running and alive and interrupted[player] then
						notice:FireClient(player, "extraction", "Extraction interrupted: you took damage!")
					elseif running and alive and carried >= channel.carried then
						notice:FireClient(player, "extraction", "Extraction interrupted.")
					end
					interrupted[player] = nil
				elseif status and now >= (nextProgress[player] or 0) then
					nextProgress[player] = now + config.PROGRESS_INTERVAL
					local seconds = math.max(0, math.ceil(channel.started + config.ARRIVAL_SECONDS - now))
					if arrivalShown[player] ~= seconds then
						arrivalShown[player] = seconds
						notice:FireClient(
							player,
							"extraction",
							if seconds > 0
								then string.format("Arrival in %ds.", seconds)
								else "Extraction arrived. Stay in range!"
						)
					end
					changed:FireClient(player, point, status, progress)
				end
			end
		end
	end)
end

return ExtractionService
