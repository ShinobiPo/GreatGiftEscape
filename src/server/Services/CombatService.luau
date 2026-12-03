--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Combat)
local Depot = require(Shared.Config.Depot)
local Village = require(Shared.Config.Village)
local Zones = require(Shared.World.Zones)
local Remotes = require(Shared.Remotes)
local StancePolicy = require(Shared.Combat.StancePolicy)
local DamageModel = require(Shared.Combat.DamageModel)
local ItemCatalog = require(Shared.Expedition.ItemCatalog)
local Noise = require(script.Parent.Parent.Villain.Noise)
local WeaponModels = require(script.Parent.WeaponModels)

type DataService = typeof(require(script.Parent.DataService))
type RoundService = typeof(require(script.Parent.RoundService))
type MovementGuard = typeof(require(script.Parent.MovementGuard))
type Weapon = typeof(config.Weapons.StockingSMG)
type WeaponState = {
	tool: Tool,
	weapon: Weapon,
	ammo: number,
	reloadsAt: number,
	rarity: string,
}
type Loadout = {
	character: Model,
	weapons: { [Tool]: WeaponState },
	nextShot: number,
	nextIntent: number,
	nextReloadIntent: number,
	nextStanceIntent: number,
	protectedUntil: number,
}

type ShieldService = typeof(require(script.Parent.ShieldService))
local data: DataService
local round: RoundService
local movement: MovementGuard
-- Equipment ownership (ExpeditionService): which blasters this life carries. Absent → full loadout.
local expedition: any = nil
local reissue: ((player: Player) -> ())? = nil
local shields: ShieldService?
local CombatService = {}

function CombatService.Init(services: { [string]: any })
	shields = services.ShieldService
	data = services.DataService
	round = services.RoundService
	movement = services.MovementGuard
	expedition = services.ExpeditionService
end

local function safe(position: Vector3): boolean
	return Zones.IsInSafeZone({ x = position.X, y = position.Y, z = position.Z })
end

local function inFootprint(position: Vector3, part: Instance?): boolean
	if not part or not part:IsA("BasePart") then
		return false
	end
	local point = part.CFrame:PointToObjectSpace(position)
	return math.abs(point.X) <= part.Size.X / 2 and math.abs(point.Z) <= part.Size.Z / 2
end

local function inArena(position: Vector3): boolean
	if safe(position) then
		return false
	end
	local depot = Depot.ENABLED and Workspace:FindFirstChild("NorthpoleDepot")
	if depot then
		local ground = depot:FindFirstChild("Ground")
		local connection = depot:FindFirstChild("LegacyPreviewConnection")
		if
			inFootprint(position, ground and ground:FindFirstChild("Snowfield"))
			or inFootprint(position, connection and connection:FindFirstChild("Link floor"))
		then
			return true
		end
	end
	local bounds = Village.BOUNDS
	return position.X >= bounds.minX
		and position.X <= bounds.maxX
		and position.Z >= bounds.minZ
		and position.Z <= bounds.maxZ
end

-- A head hit: the Head part itself, or a hat/hair accessory welded to it.
local function isHead(part: BasePart): boolean
	if part.Name == "Head" then
		return true
	end
	local accessory = part.Parent
	if accessory and accessory:IsA("Accessory") then
		local weld = part:FindFirstChildWhichIsA("Weld")
		return weld ~= nil and weld.Part1 ~= nil and weld.Part1.Name == "Head"
	end
	return false
end

local function hitCharacter(instance: Instance): Model?
	local ancestor = instance.Parent
	while ancestor and ancestor ~= Workspace do
		if ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid") then
			return ancestor
		end
		ancestor = ancestor.Parent
	end
	return nil
end

local function rayExcept(excluded: { Instance }): RaycastParams
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = excluded
	return ray
end

function CombatService.Start()
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local shoot = folder:WaitForChild(Remotes.COMBAT_FIRE) :: RemoteEvent
	local reloadIntent = folder:WaitForChild(Remotes.REQUEST_RELOAD) :: RemoteEvent
	local stanceIntent = folder:WaitForChild(Remotes.REQUEST_STANCE) :: RemoteEvent
	local shot = folder:WaitForChild(Remotes.COMBAT_SHOT) :: RemoteEvent
	local carryChanged = folder:WaitForChild(Remotes.CARRY_CHANGED) :: RemoteEvent
	local drops = Instance.new("Folder")
	drops.Name = "DroppedGifts"
	drops.Parent = Workspace
	local presentFolder = Workspace:WaitForChild("Presents")
	local lobby = Workspace:WaitForChild("LobbySpawn")
	assert(lobby:IsA("SpawnLocation"), "Combat requires the Outpost spawn")

	local loadouts: { [Player]: Loadout } = {}
	local nextPickup: { [Player]: number } = {}
	local random = Random.new()

	local function updateAmmo(state: WeaponState)
		state.tool:SetAttribute("Ammo", state.ammo)
		state.tool:SetAttribute("Reloading", state.reloadsAt > 0)
	end

	local function reset(state: WeaponState)
		state.ammo = state.weapon.magazine
		state.reloadsAt = 0
		updateAmmo(state)
	end

	-- Starts the server reload timer; a later reload or respawn invalidates this callback via the deadline.
	local function startReload(player: Player, state: Loadout, selected: WeaponState, now: number)
		local deadline = now + selected.weapon.reload
		selected.reloadsAt = deadline
		task.delay(selected.weapon.reload, function()
			if loadouts[player] == state and selected.reloadsAt == deadline then
				reset(selected)
			end
		end)
	end

	local function dropGifts(player: Player, position: Vector3)
		local carried = data.ClearCarried(player)
		if #carried == 0 then
			return
		end
		local state = data.Get(player)
		if state then
			carryChanged:FireClient(player, 0, state.capacity)
		end
		if not round.IsRoundActive() or not inArena(position) then
			return
		end
		local character = player.Character
		local groundRay = rayExcept(if character then { character, drops } else { drops })
		groundRay.RespectCanCollide = true
		local ground = Workspace:Raycast(position, Vector3.new(0, -18, 0), groundRay)
		if not ground or not inArena(ground.Position) then
			return
		end

		local bundle = Instance.new("Part")
		bundle.Name = "DroppedGiftBundle"
		bundle.Size = Vector3.new(2.5, 1.8, 2)
		bundle.Position = ground.Position + Vector3.new(0, 0.9, 0)
		bundle.Color = Color3.fromRGB(232, 56, 77)
		bundle.Anchored = true
		bundle.CanCollide = false
		bundle.CanTouch = false
		bundle.CanQuery = false
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Recover gifts"
		prompt.ObjectText = string.format("%d dropped gifts", #carried)
		prompt.MaxActivationDistance = config.DropRange
		prompt.Parent = bundle
		prompt.Triggered:Connect(function(picker)
			local now = os.clock()
			if
				picker.Parent ~= Players
				or bundle.Parent ~= drops
				or not round.IsRoundActive()
				or now < (nextPickup[picker] or 0)
			then
				return
			end
			nextPickup[picker] = now + config.DropCooldown
			local recipient = picker.Character
			local humanoid = recipient and recipient:FindFirstChildOfClass("Humanoid")
			local root = recipient and recipient:FindFirstChild("HumanoidRootPart")
			if
				not recipient
				or not humanoid
				or humanoid.Health <= 0
				or not root
				or not root:IsA("BasePart")
				or not inArena(root.Position)
				or (root.Position - bundle.Position).Magnitude > config.DropRange
				or not movement.Observe(picker, recipient, root)
			then
				return
			end
			local ray = rayExcept({ recipient, drops, presentFolder })
			ray.RespectCanCollide = true
			if Workspace:Raycast(root.Position, bundle.Position - root.Position, ray) then
				return
			end
			while carried[1] and data.AddPresent(picker, carried[1].typeId) do
				table.remove(carried, 1)
			end
			local inventory = data.Get(picker)
			if inventory then
				carryChanged:FireClient(picker, inventory.carried, inventory.capacity)
			end
			if #carried == 0 then
				bundle:Destroy()
			else
				prompt.ObjectText = string.format("%d dropped gifts", #carried)
			end
		end)
		bundle.Parent = drops
		task.delay(config.DropLifetime, function()
			if bundle.Parent then
				bundle:Destroy()
			end
		end)
	end

	local function equipmentFor(player: Player): { string }
		return if expedition then expedition.Equipment(player) else config.Loadout
	end

	-- Builds the blaster tools for the given keys into the backpack (server-owned tools; clients send intents).
	-- keys are inventory stack keys (weapon at a rarity); one tool per blaster type.
	local function issue(state: Loadout, backpack: Instance, keys: { string })
		local issued = {}
		for _, stackKey in keys do
			local weaponKey, stackRarity = ItemCatalog.Parse(config.Weapons, config.RarityOrder, stackKey)
			local weapon = weaponKey and (config.Weapons :: any)[weaponKey]
			if not weaponKey or not weapon or issued[weaponKey] then
				continue
			end
			issued[weaponKey] = true
			-- Uploaded mesh template if present, else the Christmas blaster proxy (WeaponModels).
			local tool = WeaponModels.Create(weapon.visualId)
			tool.Name = weapon.label
			tool.RequiresHandle = true
			tool.CanBeDropped = false
			tool:SetAttribute("GGEWeapon", weaponKey)
			tool:SetAttribute("Magazine", weapon.magazine)
			if not tool:FindFirstChild("Handle") then
				local handle = Instance.new("Part")
				handle.Name = "Handle"
				handle.Size = Vector3.new(0.45, 0.48, 1.5)
				handle.Color = Color3.fromRGB(176, 38, 65)
				handle.Parent = tool
			end
			for _, part in tool:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = false
					part.CanCollide = false
					part.CanQuery = false
					part.CanTouch = false
					part.Massless = true
				end
			end
			-- Rarity is server-owned and comes from the inventory stack (per-item rarity).
			local rarity = stackRarity or "Common"
			tool:SetAttribute("Rarity", rarity)
			local weaponState: WeaponState =
				{ tool = tool, weapon = weapon, ammo = weapon.magazine, reloadsAt = 0, rarity = rarity }
			state.weapons[tool] = weaponState
			updateAmmo(weaponState)
			tool.Parent = backpack
		end
	end

	-- Replaces a living player's blasters after a loadout change or a field find (ExpeditionService).
	reissue = function(player: Player)
		local state = loadouts[player]
		local backpack = player:FindFirstChildOfClass("Backpack")
		if not state or not backpack or player.Character ~= state.character then
			return
		end
		local humanoid = state.character:FindFirstChildOfClass("Humanoid")
		local held = state.character:FindFirstChildOfClass("Tool")
		local heldKey = held and held:GetAttribute("GGEWeapon")
		for tool in state.weapons do
			tool:Destroy()
		end
		state.weapons = {}
		issue(state, backpack, equipmentFor(player))
		if humanoid and heldKey then
			for tool in state.weapons do
				if tool:GetAttribute("GGEWeapon") == heldKey then
					humanoid:EquipTool(tool)
				end
			end
		end
	end

	local function prepare(player: Player, character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		local humanoid = character:WaitForChild("Humanoid", 10)
		local backpack = player:WaitForChild("Backpack", 10)
		if
			not root
			or not root:IsA("BasePart")
			or not humanoid
			or not humanoid:IsA("Humanoid")
			or not backpack
			or player.Character ~= character
			or player.Parent ~= Players
			or humanoid.Health <= 0
			or (loadouts[player] and loadouts[player].character == character)
		then
			return
		end
		local prior = loadouts[player]
		if prior then
			for tool in prior.weapons do
				tool:Destroy()
			end
		end
		local y = lobby.Position.Y + root.Size.Y / 2 + humanoid.HipHeight
		local destination = Vector3.new(lobby.Position.X, y, lobby.Position.Z)
		local first = random:NextInteger(1, #config.SpawnOffsets)
		for index = 0, #config.SpawnOffsets - 1 do
			local offset = config.SpawnOffsets[(first + index - 1) % #config.SpawnOffsets + 1]
			local candidate = destination + Vector3.new(offset, 0, 0)
			local available = safe(candidate)
			for _, other in Players:GetPlayers() do
				local otherCharacter = other.Character
				local otherRoot = otherCharacter and otherCharacter:FindFirstChild("HumanoidRootPart")
				if
					other ~= player
					and otherRoot
					and otherRoot:IsA("BasePart")
					and (otherRoot.Position - candidate).Magnitude < config.SpawnSeparation
				then
					available = false
				end
			end
			if available then
				destination = candidate
				break
			end
		end
		movement.Rebase(player, destination)
		character:PivotTo(
			CFrame.lookAt(destination, destination - Vector3.zAxis)
				* root.CFrame:ToObjectSpace(character:GetPivot())
		)
		root.AssemblyLinearVelocity = Vector3.zero

		local state: Loadout = {
			character = character,
			weapons = {},
			nextShot = 0,
			nextIntent = 0,
			nextReloadIntent = 0,
			nextStanceIntent = 0,
			protectedUntil = os.clock() + config.SpawnProtection,
		}
		loadouts[player] = state
		issue(state, backpack, equipmentFor(player))

		-- Switching away cancels a reload in progress (the deadline guard drops its timer); drawing an
		-- empty blaster starts its reload, so a cancelled reload never leaves a blaster stuck empty.
		character.ChildRemoved:Connect(function(child)
			local selected = loadouts[player] == state and child:IsA("Tool") and state.weapons[child]
			if selected and selected.reloadsAt > 0 then
				selected.reloadsAt = 0
				updateAmmo(selected)
			end
		end)
		character.ChildAdded:Connect(function(child)
			local selected = loadouts[player] == state and child:IsA("Tool") and state.weapons[child]
			if selected and selected.reloadsAt == 0 and selected.ammo <= 0 then
				startReload(player, state, selected, os.clock())
				updateAmmo(selected)
			end
		end)

		local shield = Instance.new("ForceField")
		shield.Name = "GGESpawnProtection"
		shield.Parent = character
		task.delay(config.SpawnProtection, function()
			shield:Destroy()
		end)
		humanoid.Died:Once(function()
			if loadouts[player] == state then
				loadouts[player] = nil
				for tool in state.weapons do
					tool:Destroy()
				end
				dropGifts(player, root.Position)
			end
		end)
	end

	local function bind(player: Player)
		player.CharacterAdded:Connect(function(character)
			prepare(player, character)
		end)
		if player.Character then
			task.spawn(prepare, player, player.Character)
		end
	end

	-- Elimination penalty before the character returns to Santa's Outpost (prepare() places it there).
	Players.RespawnTime = config.RespawnSeconds
	Players.PlayerAdded:Connect(bind)
	Players.PlayerRemoving:Connect(function(player)
		loadouts[player] = nil
		nextPickup[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		bind(player)
	end
	round.PhaseChanged:Connect(function()
		if not round.IsRoundActive() then
			drops:ClearAllChildren()
			for _, state in loadouts do
				for _, weaponState in state.weapons do
					reset(weaponState)
				end
			end
		end
	end)

	-- Manual reload intent (R / ButtonX / touch): zero arguments, rate-limited, only for the equipped,
	-- owned blaster of a living current character that is not already full or reloading. It reuses the
	-- same server timer as the empty-magazine reload, so stale callbacks stay guarded by the deadline.
	reloadIntent.OnServerEvent:Connect(function(player: Player, ...: unknown)
		local state = loadouts[player]
		local now = os.clock()
		if not state or select("#", ...) ~= 0 or now < state.nextReloadIntent then
			return
		end
		state.nextReloadIntent = now + config.ReloadIntentInterval
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or state.character ~= character or not humanoid or humanoid.Health <= 0 then
			return
		end
		local equipped = character:FindFirstChildOfClass("Tool")
		local selected = equipped and state.weapons[equipped]
		if not selected or selected.reloadsAt > 0 or selected.ammo >= selected.weapon.magazine then
			return
		end
		startReload(player, state, selected, now)
		updateAmmo(selected)
	end)

	-- Stance intent (sprint / crouch / none): one validated string, rate-limited, for the living current
	-- character. The server stores it on the character; ExtractionService applies the speed and this
	-- service the crouch spread, so the client never sets its own speed.
	stanceIntent.OnServerEvent:Connect(function(player: Player, stance: unknown, ...: unknown)
		local state = loadouts[player]
		local now = os.clock()
		if
			not state
			or select("#", ...) ~= 0
			or not StancePolicy.Valid(stance)
			or now < state.nextStanceIntent
		then
			return
		end
		state.nextStanceIntent = now + config.Stance.INTENT_INTERVAL
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or state.character ~= character or not humanoid or humanoid.Health <= 0 then
			return
		end
		character:SetAttribute("GGEStance", if stance == "none" then nil else stance)
	end)

	shoot.OnServerEvent:Connect(function(player: Player, direction: unknown, ...: unknown)
		local state = loadouts[player]
		local now = os.clock()
		if not state or now < state.nextIntent then
			return
		end
		state.nextIntent = now + config.IntentInterval
		if select("#", ...) ~= 0 or typeof(direction) ~= "Vector3" then
			return
		end
		local length = direction.Magnitude
		if not (length >= 0.99 and length <= 1.01) then
			return
		end
		local character = player.Character
		if
			not character
			or state.character ~= character
			or not round.IsRoundActive()
			or (expedition and expedition.IsDeploying(player))
			or now < state.protectedUntil
			or now < state.nextShot
		then
			return
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if
			not root
			or not root:IsA("BasePart")
			or not humanoid
			or humanoid.Health <= 0
			or not inArena(root.Position)
			or not movement.Observe(player, character, root)
		then
			return
		end

		local equipped = character:FindFirstChildOfClass("Tool")
		local selected = equipped and state.weapons[equipped]
		if selected and selected.reloadsAt == 0 and selected.ammo <= 0 then
			startReload(player, state, selected, now)
			updateAmmo(selected)
			return
		end
		if not selected or selected.reloadsAt > 0 or selected.ammo <= 0 then
			return
		end
		local weapon = selected.weapon
		-- Firing ends a sprint; crouching tightens pellet spread.
		local stance = StancePolicy.Read(character:GetAttribute("GGEStance"))
		if stance == "sprint" then
			character:SetAttribute("GGEStance", nil)
		end
		state.nextShot = now + weapon.interval
		selected.ammo -= 1
		if selected.ammo == 0 then
			startReload(player, state, selected, now)
		end
		updateAmmo(selected)

		local origin = root.Position + Vector3.new(0, 0.5, 0)
		local up = if math.abs(direction.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis
		local aim = CFrame.lookAt(Vector3.zero, direction.Unit, up)
		local rotation = random:NextNumber(0, 2 * math.pi)
		local spread = math.tan(math.rad(StancePolicy.Spread(weapon.spreadDegrees, stance, config.Stance)))
		local ray = rayExcept({ character, drops, presentFolder })
		local endpoints: { Vector3 } = {}
		local impacts: { { normal: Vector3, kind: string } } = {}
		local damaged = false
		-- Presentation only: "break" > "shield" > "health", so clients can show shield hits distinctly.
		local hitKind: string? = nil
		-- Server-confirmed damage per target (shield absorbed + health lost), for damage numbers.
		local dealt: { [Model]: { damage: number, kind: string, headshot: boolean } } = {}
		for index = 1, weapon.projectiles do
			local heading = aim.LookVector
			if index > 1 then
				local angle = rotation + 2 * math.pi * (index - 2) / (weapon.projectiles - 1)
				heading = (heading + spread * (aim.RightVector * math.cos(angle) + aim.UpVector * math.sin(
					angle
				))).Unit
			end
			local cast = heading * weapon.range
			local hit = Workspace:Raycast(origin, cast, ray)
			endpoints[index] = if hit then hit.Position else origin + cast
			local impact = { normal = if hit then hit.Normal else Vector3.zero, kind = "surface" }
			impacts[index] = impact
			local model = hit and hitCharacter(hit.Instance)
			local target = model and model:FindFirstChildOfClass("Humanoid")
			local targetRoot = model and model:FindFirstChild("HumanoidRootPart")
			if
				model
				and target
				and target.Health > 0
				and targetRoot
				and targetRoot:IsA("BasePart")
				and inArena(targetRoot.Position)
			then
				local targetPlayer = Players:GetPlayerFromCharacter(model)
				local targetState = targetPlayer and loadouts[targetPlayer]
				local eligible = if targetPlayer
					then targetPlayer ~= player
						and targetState ~= nil
						and targetState.character == model
						and now >= targetState.protectedUntil
					else model.Parent == Workspace and model:GetAttribute("GGE_Villain") == true
				if eligible then
					-- Player shields absorb damage before health.
					local headshot = isHead(hit.Instance :: BasePart)
					local amount = DamageModel.Hit(weapon :: any, config.Rarity, selected.rarity, headshot)
					local absorbed, broken = 0, false
					if targetPlayer and shields then
						amount, absorbed, broken = shields.Absorb(targetPlayer, amount)
					end
					local before = target.Health
					if amount > 0 then
						target:TakeDamage(amount)
						-- Health can land on exactly 0 and regenerate before death is processed; finish it.
						if target.Health <= 0 then
							target.Health = 0
							target:ChangeState(Enum.HumanoidStateType.Dead)
						end
					end
					damaged = absorbed > 0 or target.Health < before or damaged
					local lost = absorbed + math.max(0, before - target.Health)
					if lost > 0 then
						local entry = dealt[model] or { damage = 0, kind = "health", headshot = false }
						entry.damage += lost
						entry.headshot = entry.headshot or headshot
						if broken then
							entry.kind = "break"
						elseif absorbed > 0 and entry.kind ~= "break" then
							entry.kind = "shield"
						end
						dealt[model] = entry
					end
					if lost > 0 then
						impact.kind = if broken then "break" elseif absorbed > 0 then "shield" else "health"
					end
					if broken then
						hitKind = "break"
					elseif absorbed > 0 and hitKind ~= "break" then
						hitKind = "shield"
					elseif target.Health < before and hitKind == nil then
						hitKind = "health"
					end
				end
			end
		end
		Noise.Emit(origin, player, 1)
		local hits = {}
		for model, entry in dealt do
			if model:GetAttribute("GGE_Villain") == true then
				Noise.Emit(origin, player, nil, model)
			end
			table.insert(hits, {
				target = model,
				damage = math.floor(entry.damage + 0.5),
				kind = entry.kind,
				headshot = entry.headshot,
			})
		end
		shot:FireAllClients(
			player.UserId,
			weapon.visualId,
			origin,
			endpoints,
			damaged,
			hitKind,
			hits,
			impacts
		)
	end)
end

function CombatService.Reissue(player: Player)
	if reissue then
		reissue(player)
	end
end

return CombatService
