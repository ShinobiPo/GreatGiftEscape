--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.GameConfig).Presents
local Log = require(Shared.Util.Log)
local Noise = require(script.Parent.Parent.Villain.Noise)
local Village = require(Shared.Config.Village)
local Remotes = require(Shared.Remotes)
local PresentTypes = require(Shared.Presents.PresentTypes)
local RespawnTickets = require(script.Parent.RespawnTickets)

type DataService = typeof(require(script.Parent.DataService))
type RoundService = typeof(require(script.Parent.RoundService))
type MovementGuard = typeof(require(script.Parent.MovementGuard))
local movement: MovementGuard
local data: DataService
local expedition: any = nil -- ExpeditionService: presents may also hold a blaster
local round: RoundService
local PresentService = {}
local resetWorld: (() -> number)? = nil

function PresentService.DespawnAll(): number
	local reset = resetWorld
	return if reset then reset() else 0
end

function PresentService.Init(services: { [string]: any })
	data = services.DataService
	movement = services.MovementGuard
	round = services.RoundService
	expedition = services.ExpeditionService
end

function PresentService.Start()
	local markerFolder = Workspace:WaitForChild("PresentSpawns")
	local remoteFolder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local carryChanged = remoteFolder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent
	local markers: { BasePart } = {}
	-- Each marker remembers its folder; a marker moved or removed by the map stops hosting presents.
	local homes: { [BasePart]: Instance } = {}
	local Depot = require(Shared.Config.Depot)
	local depotLoot = Workspace:FindFirstChild("LootSpawns")
	local depotActive = Depot.ENABLED
		and Workspace:FindFirstChild("NorthpoleDepot") ~= nil
		and depotLoot ~= nil
	if not (depotActive and Depot.PRESENTS_IN_DEPOT_ONLY) then
		for _, marker in markerFolder:GetChildren() do
			if marker:IsA("BasePart") and marker.Anchored then
				table.insert(markers, marker)
				homes[marker] = markerFolder
			end
		end
	end
	if depotActive and depotLoot then
		-- Northpole Depot loot markers host presents (weights by LootTier) until their own pickups ship.
		for _, marker in depotLoot:GetChildren() do
			local kind = marker:GetAttribute("PickupKind")
			if
				marker:IsA("BasePart")
				and type(kind) == "string"
				and (Depot.PRESENT_PICKUP_KINDS :: any)[kind]
			then
				table.insert(markers, marker)
				homes[marker] = depotLoot
			end
		end
		Log.info("PresentService", "Northpole Depot present markers:", #markers)
	end
	table.sort(markers, function(a, b)
		return a.Name < b.Name
	end)

	local folder = Instance.new("Folder")
	folder.Name = "Presents"
	folder:SetAttribute("ActiveCount", 0)
	folder.Parent = Workspace

	local catalogue = config.TYPES :: {
		[string]: { coinValue: number, spawnWeight: number, color: { number }, size: { number } },
	}
	local random = Random.new()
	local active: { [BasePart]: Part } = {}
	local pending = RespawnTickets.new(os.clock, function()
		return random:NextNumber()
	end)
	local activeCount = 0
	local attempts: { [Player]: { number } } = {}
	local rejectionTimes: { [Player]: { [string]: number } } = {}

	Players.PlayerRemoving:Connect(function(player)
		attempts[player] = nil
		rejectionTimes[player] = nil
	end)

	local function reject(player: Player, marker: BasePart, reason: string)
		local now = os.clock()
		local times = rejectionTimes[player]
		if not times then
			times = {}
			rejectionTimes[player] = times
		end
		local last = times[reason]
		if not last or now - last >= config.REJECTION_LOG_INTERVAL then
			times[reason] = now
			Log.info(
				"PresentService",
				if reason == "speed"
					then string.format("reject speed by %d", player.UserId)
					else string.format("reject %s %s by %d", reason, marker.Name, player.UserId)
			)
		end
	end

	local function admit(player: Player): boolean
		local now = os.clock()
		local times = attempts[player]
		if not times then
			times = {}
			attempts[player] = times
		end
		while times[1] and now - times[1] >= 1 do
			table.remove(times, 1)
		end
		if #times >= config.PICKUP_ATTEMPTS_PER_SECOND then
			return false
		end
		table.insert(times, now)
		return true
	end

	local function isAvailable(marker: BasePart): boolean
		return not active[marker] and marker.Parent ~= nil and marker.Parent == homes[marker]
	end

	local function nextIndex(count: number): number
		return random:NextInteger(1, count)
	end

	local function chooseMarker(previous: BasePart?): BasePart?
		return RespawnTickets.ChooseMarker(
			markers,
			isAvailable,
			activeCount,
			config.MAX_ACTIVE,
			nextIndex,
			previous
		)
	end

	local districtCatalogues: { [string]: PresentTypes.Catalogue } = {}
	for name, district in Village.DISTRICTS do
		local localCatalogue: PresentTypes.Catalogue = {}
		for typeId, weight in district.gifts do
			local definition = table.clone(catalogue[typeId])
			definition.spawnWeight = weight
			localCatalogue[typeId] = definition
		end
		districtCatalogues[name] = localCatalogue
	end

	local tierCatalogues: { [string]: PresentTypes.Catalogue } = {}
	for tier, weights in Depot.TIER_GIFTS :: { [string]: { [string]: number } } do
		local localCatalogue: PresentTypes.Catalogue = {}
		for typeId, weight in weights do
			local definition = table.clone(catalogue[typeId])
			definition.spawnWeight = weight
			localCatalogue[typeId] = definition
		end
		tierCatalogues[tier] = localCatalogue
	end

	local function spawnPresent(marker: BasePart)
		local district = marker:GetAttribute("GiftDistrict")
		local tier = marker:GetAttribute("LootTier")
		local pool = if typeof(district) == "string"
			then districtCatalogues[district]
			elseif typeof(tier) == "string" then tierCatalogues[tier]
			else nil
		local typeId = PresentTypes.Pick(pool or { Standard = catalogue.Standard }, random:NextNumber())
		local definition = catalogue[typeId]
		local present = Instance.new("Part")
		present.Name = "Present_" .. marker.Name
		present.Anchored = true
		present.CanCollide = false
		present.Size = Vector3.new(table.unpack(definition.size))
		present.Position = marker.Position + Vector3.new(0, (present.Size.Y - marker.Size.Y) / 2, 0)
		if typeof(tier) == "string" then
			-- Depot markers sit at standing height: rest the present on the floor below.
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { marker.Parent :: Instance, folder }
			local hit = Workspace:Raycast(marker.Position, Vector3.new(0, -8, 0), params)
			local floorY = if hit then hit.Position.Y else marker.Position.Y - 3
			present.Position = Vector3.new(marker.Position.X, floorY + present.Size.Y / 2, marker.Position.Z)
		end
		present.Color = Color3.fromRGB(table.unpack(definition.color))
		present:SetAttribute("PresentType", typeId)
		present:SetAttribute("SpawnMarker", marker.Name)

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Pick up"
		prompt.ObjectText = string.format("%s gift ? %d coins", typeId, definition.coinValue)
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = config.PICKUP_RANGE
		prompt.Parent = present

		prompt.Triggered:Connect(function(player)
			if player.Parent ~= Players then
				return
			end
			if not admit(player) then
				reject(player, marker, "rate")
				return
			end
			if not round.IsRoundActive() then
				reject(player, marker, "round")
				return
			end
			if active[marker] ~= present then
				reject(player, marker, "taken")
				return
			end
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				not character
				or not humanoid
				or humanoid.Health <= 0
				or not root
				or not root:IsA("BasePart")
			then
				reject(player, marker, "alive")
				return
			end
			local position = root.Position
			if not movement.Observe(player, character, root) then
				reject(player, marker, "speed")
				return
			end
			local distance = (position - present.Position).Magnitude
			if not (distance <= config.PICKUP_RANGE + config.PICKUP_TOLERANCE) then
				reject(player, marker, "distance")
				return
			end

			local ray = RaycastParams.new()
			ray.FilterType = Enum.RaycastFilterType.Exclude
			ray.FilterDescendantsInstances = { character, folder }
			ray.RespectCanCollide = true
			if Workspace:Raycast(position, present.Position - position, ray) then
				reject(player, marker, "obstructed")
				return
			end

			local state = data.Get(player)
			if not state then
				reject(player, marker, "session")
				return
			end
			-- Inventory insertion and removing this marker's claim run without yielding.
			if not data.AddPresent(player, typeId) then
				reject(player, marker, "capacity")
				return
			end
			Noise.Emit(position, player)
			active[marker] = nil
			activeCount -= 1
			local ticket = pending.Schedule(config.RESPAWN_SECONDS, config.RESPAWN_JITTER_SECONDS)
			present:Destroy()
			folder:SetAttribute("ActiveCount", activeCount)

			local carried = data.GetCarriedCount(player)
			carryChanged:FireClient(player, carried, state.capacity)
			if expedition then
				expedition.OnPresentCollected(player, typeId)
			end
			Log.info(
				"PresentService",
				string.format(
					"pickup %s by %d -> carried %d/%d",
					marker.Name,
					player.UserId,
					carried,
					state.capacity
				)
			)

			task.delay(math.max(0, ticket.deadline - os.clock()), function()
				if pending.Take(ticket) and round.IsRoundActive() then
					local destination = chooseMarker(marker)
					if destination then
						spawnPresent(destination)
					end
				end
			end)
		end)

		active[marker] = present
		activeCount += 1
		present.Parent = folder
		folder:SetAttribute("ActiveCount", activeCount)
	end

	resetWorld = function()
		pending.CancelAll()
		table.clear(active)
		activeCount = 0
		local presents = folder:GetChildren()
		for _, present in presents do
			present:Destroy()
		end
		folder:SetAttribute("ActiveCount", 0)
		return #presents
	end

	local function fillEmptyMarkers()
		while true do
			local marker = chooseMarker(nil)
			if not marker then
				return
			end
			spawnPresent(marker)
		end
	end

	round.PhaseChanged:Connect(function(phase: string)
		if phase == "Round" and round.IsRoundActive() then
			fillEmptyMarkers()
		end
	end)
	if round.IsRoundActive() then
		fillEmptyMarkers()
	end
end

return PresentService
