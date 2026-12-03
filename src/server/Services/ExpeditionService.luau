--!strict
-- Equipment ownership and expeditions (vertical slice 1, see docs/Game_Design.md "Expedition loop").
--
-- Santa's Outpost is home: blasters held there are the loadout, owned in the stash and never at risk.
-- Leaving the Outpost during a round deploys: one of each loadout item moves into escrow. Elimination
-- (or leaving the server) forfeits the escrow plus any unsecured finds; a completed extraction secures
-- them into the stash and flies the player home; round end recalls deployed gear and drops finds.
-- All transactions are the pure, non-yielding Shared.Expedition.Inventory functions keyed by an
-- expedition id, so repeated or late events cannot duplicate or wipe items.
--
-- Storage: the inventory lives in the player's saved profile (ProfileService, DEV store). Until the
-- profile has loaded the player holds a starter kit and cannot deploy. A profile that loads with an
-- active expedition (the previous session ended while deployed) is resolved as lost.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Combat = require(Shared.Config.Combat)
local settings = require(Shared.Config.Expedition)
local Inventory = require(Shared.Expedition.Inventory)
local ItemCatalog = require(Shared.Expedition.ItemCatalog)
local Zones = require(Shared.World.Zones)
local SpawnPicker = require(Shared.World.SpawnPicker)
local Depot = require(Shared.Config.Depot)
local Log = require(Shared.Util.Log)

local ExpeditionService = {}

type Record = Inventory.Record

local S = settings :: any
-- Valid inventory keys: every blaster at every rarity (per-item rarity, inventory v2).
local items = ItemCatalog.Build(Combat.Weapons, Combat.RarityOrder)
local random = Random.new()

-- "Epic North Star"; the default-rarity key reads "Rare North Star".
local function itemName(key: string): string
	local entry = items[key]
	local weapon = entry and (Combat.Weapons :: any)[entry.weapon]
	return if weapon then string.format("%s %s", entry.rarity, weapon.label) else key
end

local combat: any = nil
local profiles: any = nil
local round: any = nil
local movement: any = nil
local changed: RemoteEvent? = nil
local notice: RemoteEvent? = nil

local function label(counts: { [string]: number }): string
	local names = {}
	for key, count in counts do
		local name = itemName(key)
		table.insert(names, if count > 1 then string.format("%s ×%d", name, count) else name)
	end
	table.sort(names)
	return if #names > 0 then table.concat(names, ", ") else "nothing"
end

local deploying: { [Player]: number } = {}
local pending: { [Player]: Record } = {} -- starter kit shown until the saved profile loads

-- The player's inventory: the loaded profile's, or a starter record while it loads.
local function recordOf(player: Player): Record?
	local profile = profiles and profiles.Get(player)
	if profile then
		pending[player] = nil
		return profile.inventory
	end
	if player.Parent ~= Players then
		return nil
	end
	local record = pending[player]
	if not record then
		record = Inventory.New(S)
		pending[player] = record
	end
	return record
end

function ExpeditionService.IsDeploying(player: Player): boolean
	return deploying[player] ~= nil
end

local function loaded(player: Player): boolean
	return profiles ~= nil and profiles.CanSave(player)
end

local function save(player: Player, reason: string)
	if profiles then
		profiles.SaveSoon(player, reason)
	end
end

local function push(player: Player)
	local record = recordOf(player)
	if record and changed then
		changed:FireClient(player, Inventory.Snapshot(record))
	end
end

local function say(player: Player, text: string)
	if notice then
		notice:FireClient(player, "expedition", text)
	end
end

-- Keys the player's blasters should be right now (CombatService issues these tools).
function ExpeditionService.Equipment(player: Player): { string }
	local record = recordOf(player)
	return if record then Inventory.Equipment(record, S, items) else { settings.RECOVERY_ITEM }
end

function ExpeditionService.Snapshot(player: Player): { [string]: any }?
	local record = recordOf(player)
	return if record then Inventory.Snapshot(record) else nil
end

local function lose(player: Player, reason: string)
	local record = recordOf(player)
	if not record or not record.expedition.active then
		return
	end
	if deploying[player] == record.expedition.id then
		Inventory.Recall(record, record.expedition.id, S)
		save(player, "cancel deploy")
		return
	end
	local lost = Inventory.Lose(record, record.expedition.id)
	if lost then
		Log.info("ExpeditionService", string.format("%s %d lost %s", reason, player.UserId, label(lost)))
		say(player, "Eliminated. Lost: " .. label(lost) .. ".")
		push(player)
		save(player, "eliminated")
	end
end

-- Field find (a present may also hold a blaster). Unsecured until extraction.
function ExpeditionService.OnPresentCollected(player: Player, typeId: string)
	local record = recordOf(player)
	local find = (settings.PRESENT_FINDS :: any)[typeId]
	if not record or not find or not record.expedition.active or deploying[player] then
		return
	end
	if random:NextNumber() >= find.chance then
		return
	end
	-- The found blaster's rarity is rolled on the server from the present type's weights.
	local rarity = if find.rarity
		then ItemCatalog.Roll(find.rarity, Combat.RarityOrder, random:NextNumber())
		else nil
	local key = ItemCatalog.Key(Combat.Weapons, Combat.RarityOrder, find.item, rarity)
	local before = table.concat(Inventory.Equipment(record, S, items), ",")
	if key and Inventory.Find(record, record.expedition.id, key, items) then
		say(player, string.format("Found a %s! Extract to keep it.", itemName(key)))
		Log.info("ExpeditionService", string.format("find %s by %d", key, player.UserId))
		if combat and table.concat(Inventory.Equipment(record, S, items), ",") ~= before then
			combat.Reissue(player)
		end
		push(player)
	end
end

local function sendHome(player: Player)
	local lobby = Workspace:FindFirstChild("LobbySpawn")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not lobby or not lobby:IsA("BasePart") or not character or not root or not root:IsA("BasePart") then
		return
	end
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local height = lobby.Size.Y / 2 + root.Size.Y / 2 + humanoid.HipHeight + 0.5
	local destination = lobby.CFrame + Vector3.new(0, height, 0)
	if movement then
		movement.Rebase(player, destination.Position)
	end
	character:PivotTo(destination * root.CFrame:ToObjectSpace(character:GetPivot()))
	root.AssemblyLinearVelocity = Vector3.zero
end

-- Randomized deployment into the Northpole Depot: a DeploySpawns marker far from other players and
-- villains, out of other players' sight (SpawnPicker). No-op in places without the depot.
local function deployTo(player: Player): string?
	local folder = Workspace:FindFirstChild("DeploySpawns")
	if
		not (Depot.ENABLED and Depot.RANDOM_DEPLOY and folder and Workspace:FindFirstChild("NorthpoleDepot"))
	then
		return nil
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local spawns: { BasePart } = {}
	for _, marker in (folder :: Instance):GetChildren() do
		if marker:IsA("BasePart") then
			table.insert(spawns, marker)
		end
	end
	table.sort(spawns, function(a, b)
		return a.Name < b.Name
	end)
	if #spawns == 0 then
		return nil
	end
	local function at(v: Vector3)
		return { x = v.X, y = v.Y, z = v.Z }
	end
	local others, eyes, ignore = {}, {}, { character }
	for _, other in Players:GetPlayers() do
		local model = other.Character
		local head = model and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart"))
		local alive = model and model:FindFirstChildOfClass("Humanoid")
		if other ~= player and model and head and head:IsA("BasePart") and alive and alive.Health > 0 then
			table.insert(others, at(head.Position))
			table.insert(eyes, head.Position)
			table.insert(ignore, model)
		end
	end
	local threats = {}
	for _, model in Workspace:GetChildren() do
		local npc = model:IsA("Model") and model:FindFirstChildOfClass("Humanoid")
		local npcRoot = npc and model:FindFirstChild("HumanoidRootPart")
		if npc and npcRoot and npcRoot:IsA("BasePart") and not Players:GetPlayerFromCharacter(model) then
			table.insert(threats, at(npcRoot.Position))
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local candidates = {}
	for _, marker in spawns do
		table.insert(candidates, at(marker.Position))
	end
	local index = SpawnPicker.Pick(
		candidates,
		others,
		threats,
		Depot.DEPLOY_MIN_PLAYER_DISTANCE,
		Depot.DEPLOY_MIN_THREAT_DISTANCE,
		function(candidate: number, other: number): boolean
			local from = spawns[candidate].Position + Vector3.new(0, 2, 0)
			return Workspace:Raycast(from, eyes[other] - from, params) == nil
		end,
		random:NextNumber()
	)
	local marker = if index then spawns[index] else nil
	if not marker then
		return nil
	end
	-- Stand on the floor under the marker, facing the depot centre.
	local floorParams = RaycastParams.new()
	floorParams.FilterType = Enum.RaycastFilterType.Exclude
	floorParams.FilterDescendantsInstances = { character, folder :: Instance }
	local hit = Workspace:Raycast(marker.Position, Vector3.new(0, -12, 0), floorParams)
	local floorY = if hit then hit.Position.Y else marker.Position.Y - 3
	local position =
		Vector3.new(marker.Position.X, floorY + root.Size.Y / 2 + humanoid.HipHeight + 0.2, marker.Position.Z)
	local centre = (Workspace:FindFirstChild("NorthpoleDepot") :: Model):GetPivot().Position
	local facing = CFrame.lookAt(position, Vector3.new(centre.X, position.Y, centre.Z))
	if movement then
		movement.Rebase(player, position)
	end
	character:PivotTo(facing * root.CFrame:ToObjectSpace(character:GetPivot()))
	root.AssemblyLinearVelocity = Vector3.zero
	return marker.Name
end

-- Called by ExtractionService in the same non-yielding path that banks the gifts.
-- Studio QA only (DevHooks): adds one secured item to the stash. Not reachable from clients.
function ExpeditionService.DevGrant(player: Player, key: string): boolean
	local record = recordOf(player)
	if not record or items[key] == nil then
		return false
	end
	record.stash[key] = math.min((record.stash[key] or 0) + 1, settings.MAX_STACK)
	save(player, "dev grant")
	push(player)
	return true
end

function ExpeditionService.OnExtracted(player: Player)
	local record = recordOf(player)
	if not record or not record.expedition.active then
		return
	end
	local secured = Inventory.Extract(record, record.expedition.id, S)
	if secured then
		Log.info("ExpeditionService", string.format("extract %d secured %s", player.UserId, label(secured)))
		say(player, "Santa flew you home. Secured: " .. label(secured) .. ".")
		push(player)
		save(player, "extraction")
		-- Santa's sleigh carries the player back to the Outpost (the expedition is over).
		task.defer(function()
			sendHome(player)
			if combat then
				combat.Reissue(player)
			end
		end)
	end
end

-- Round end: living deployed players get their deployed gear back; unsecured finds are lost.
function ExpeditionService.RecallAll()
	if not settings.RECALL_ON_ROUND_END then
		return
	end
	for _, player in Players:GetPlayers() do
		local record = recordOf(player)
		if record and record.expedition.active then
			local returned, dropped = Inventory.Recall(record, record.expedition.id, S)
			if returned then
				local text = "Round over. Returned to your stash: " .. label(returned) .. "."
				if dropped and next(dropped) then
					text ..= " Unsecured finds lost: " .. label(dropped) .. "."
				end
				say(player, text)
				push(player)
				save(player, "round recall")
				if combat then
					task.defer(combat.Reissue, player)
				end
			end
		end
	end
end

function ExpeditionService.CancelPendingDeployments()
	for player, id in deploying do
		local record = recordOf(player)
		if record then
			Inventory.Recall(record, id, S)
		end
	end
	table.clear(deploying)
end

function ExpeditionService.Init(services: { [string]: any })
	combat = services.CombatService
	profiles = services.ProfileService
	round = services.RoundService
	movement = services.MovementGuard
end

function ExpeditionService.Start()
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	changed = folder:WaitForChild(Remotes.INVENTORY_CHANGED) :: RemoteEvent
	notice = folder:WaitForChild(Remotes.NOTICE) :: RemoteEvent
	local getInventory = folder:WaitForChild(Remotes.GET_INVENTORY) :: RemoteFunction
	local setLoadout = folder:WaitForChild(Remotes.SET_LOADOUT) :: RemoteEvent
	local lastRequest: { [Player]: number } = {}
	local lastSnapshot: { [Player]: number } = {}

	local function watch(player: Player, character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Once(function()
				lose(player, "eliminated")
			end)
		end
	end

	local function join(player: Player)
		recordOf(player)
		player.CharacterAdded:Connect(function(character)
			watch(player, character)
		end)
		if player.Character then
			task.spawn(watch, player, player.Character)
		end
		push(player)
		-- Swap the starter kit for the saved inventory once the profile loads.
		local profile = profiles and profiles.Wait(player)
		if not profile or player.Parent ~= Players then
			return
		end
		local record = profile.inventory
		if record.expedition.active then
			-- The previous session ended while deployed (left or crashed): that gear is forfeit.
			local lost = Inventory.Lose(record, record.expedition.id)
			if lost then
				say(player, "Your last expedition ended while deployed. Lost: " .. label(lost) .. ".")
				save(player, "resolve deployed")
			end
		end
		push(player)
		if combat then
			combat.Reissue(player)
		end
	end

	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		if settings.FORFEIT_ON_LEAVE then
			lose(player, "left while deployed:")
		end
		lastRequest[player] = nil
		lastSnapshot[player] = nil
		pending[player] = nil
		deploying[player] = nil
		if profiles then
			profiles.Release(player)
		end
	end)

	getInventory.OnServerInvoke = function(player: Player, ...: unknown)
		local now = os.clock()
		if now - (lastSnapshot[player] or -math.huge) < 1 / settings.GET_INVENTORY_PER_SECOND then
			return nil
		end
		lastSnapshot[player] = now
		if select("#", ...) ~= 0 then
			return nil
		end
		return ExpeditionService.Snapshot(player)
	end

	setLoadout.OnServerEvent:Connect(function(player: Player, keys: unknown, ...: unknown)
		local now = os.clock()
		if now - (lastRequest[player] or -math.huge) < 1 / settings.SET_LOADOUT_PER_SECOND then
			return
		end
		lastRequest[player] = now
		if select("#", ...) ~= 0 then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			not root
			or not root:IsA("BasePart")
			or not humanoid
			or humanoid.Health <= 0
			or not loaded(player)
			or deploying[player] ~= nil
		then
			return
		end
		local p = root.Position
		if not Zones.IsInSafeZone({ x = p.X, y = p.Y, z = p.Z }) then
			return
		end
		local record = recordOf(player)
		if not record then
			return
		end
		local ok, reason = Inventory.SetLoadout(record, keys, S, items)
		if ok then
			if combat then
				combat.Reissue(player)
			end
			save(player, "loadout")
		else
			say(
				player,
				if reason == "deployed"
					then "Change your loadout at Santa's Outpost."
					else "Loadout not available."
			)
		end
		push(player)
	end)

	-- Deployment: leaving the Outpost safe zone while a round is running.
	local nextCheck = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextCheck then
			return
		end
		nextCheck = now + 0.2
		if round and not round.IsRoundActive() then
			return
		end
		for _, player in Players:GetPlayers() do
			local record = recordOf(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if
				record
				and loaded(player)
				and deploying[player] == nil
				and not record.expedition.active
				and root
				and root:IsA("BasePart")
				and humanoid
				and humanoid.Health > 0
			then
				local p = root.Position
				if not Zones.IsInSafeZone({ x = p.X, y = p.Y, z = p.Z }) then
					local before = table.concat(Inventory.Equipment(record, S, items), ",")
					local id, deployed = Inventory.Deploy(record, S, items)
					if id and deployed then
						deploying[player] = id
						sendHome(player)
						say(player, "Saving your deployment gear.")
						task.spawn(function()
							local persisted = profiles.Save(player, "deploy", false, true)
							if deploying[player] ~= id then
								return
							end
							deploying[player] = nil
							if not record.expedition.active or record.expedition.id ~= id then
								return
							end
							if
								not persisted
								or not round.IsRoundActive()
								or player.Character ~= character
								or humanoid.Health <= 0
							then
								Inventory.Recall(record, id, S)
								save(player, "cancel deploy")
								push(player)
								say(player, "Deployment cancelled. Check your stash before trying again.")
								return
							end
							Log.info(
								"ExpeditionService",
								string.format(
									"deploy %d expedition %d: %s",
									player.UserId,
									id,
									label(deployed)
								)
							)
							local dropped = deployTo(player)
							say(
								player,
								(if dropped then "Deployed to the Northpole Depot: " else "Deployed: ")
									.. label(deployed)
									.. ". Extract to keep your gear."
							)
							if dropped then
								Log.info(
									"ExpeditionService",
									string.format("deploy %d at %s", player.UserId, dropped)
								)
							end
							push(player)
							-- Tools only change when a recovery kit was issued.
							if
								combat
								and table.concat(Inventory.Equipment(record, S, items), ",") ~= before
							then
								combat.Reissue(player)
							end
						end)
					end
				end
			end
		end
	end)
end

return ExpeditionService
