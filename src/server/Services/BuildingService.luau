--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Village).BUILDINGS
type RoundService = typeof(require(script.Parent.RoundService))
type MovementGuard = typeof(require(script.Parent.MovementGuard))
local round: RoundService
local movement: MovementGuard
local BuildingService = {}

function BuildingService.Init(services: { [string]: any })
	round = services.RoundService
	movement = services.MovementGuard
end

local function actor(player: Player, target: BasePart, range: number): (Model?, BasePart?)
	if player.Parent ~= Players or not round.IsRoundActive() then
		return nil, nil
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
		or (root.Position - target.Position).Magnitude > range
		or not movement.Observe(player, character, root)
	then
		return nil, nil
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { character, target }
	ray.RespectCanCollide = true
	if Workspace:Raycast(root.Position, target.Position - root.Position, ray) then
		return nil, nil
	end
	return character, root
end

local function makePrompt(parent: BasePart, name: string, action: string, range: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = name
	prompt.ActionText = action
	prompt.MaxActivationDistance = range
	prompt.Parent = parent
	return prompt
end

type Door = {
	part: BasePart,
	prompt: ProximityPrompt,
	closesAt: number,
	nextToggle: number,
}

local function setDoor(door: Door, open: boolean)
	door.part.CanCollide = not open
	door.part.CanQuery = not open
	door.part.Transparency = if open then 0.85 else 0
	door.prompt.ActionText = if open then "Close door" else "Open door"
	door.closesAt = if open then os.clock() + config.DoorOpenTime else 0
end

local function doorwayClear(part: BasePart): boolean
	local size = part.Size + Vector3.new(0.6, 0, 1.6)
	for _, hit in Workspace:GetPartBoundsInBox(part.CFrame, size) do
		local character = hit:FindFirstAncestorOfClass("Model")
		if character and character:FindFirstChildOfClass("Humanoid") then
			return false
		end
	end
	return true
end

local function bindWindow(
	building: Instance,
	from: BasePart,
	to: BasePart,
	panel: BasePart,
	vaults: { [Player]: number }
)
	local prompt = makePrompt(from, building.Name, "Vault window", config.WindowRange)
	prompt.Triggered:Connect(function(player)
		if os.clock() < (vaults[player] or 0) then
			return
		end
		local character, root = actor(player, from, config.WindowRange)
		if not character or not root then
			return
		end

		local destination = Vector3.new(to.Position.X, root.Position.Y, to.Position.Z)
		local clearance = Vector3.new(3.8, 4.5, 3.8)
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Exclude
		overlap.FilterDescendantsInstances = { character }
		overlap.RespectCanCollide = true
		local ray = RaycastParams.new()
		ray.FilterType = Enum.RaycastFilterType.Exclude
		ray.FilterDescendantsInstances = { character, panel }
		ray.RespectCanCollide = true
		local transitStart = Vector3.new(from.Position.X, panel.Position.Y, from.Position.Z)
		local transitEnd = Vector3.new(to.Position.X, panel.Position.Y, to.Position.Z)
		if
			math.abs(root.Position.Y - from.Position.Y) > config.WindowHeightTolerance
			or #Workspace:GetPartBoundsInBox(CFrame.new(destination), clearance, overlap) > 0
			or Workspace:Blockcast(CFrame.new(transitStart), clearance, transitEnd - transitStart, ray)
			or not Workspace:Raycast(destination, Vector3.new(0, -5, 0), ray)
		then
			return
		end

		vaults[player] = os.clock() + config.WindowCooldown
		movement.Rebase(player, destination)
		character:PivotTo(character:GetPivot() + (destination - root.Position))
		root.AssemblyLinearVelocity = Vector3.zero
	end)
end

function BuildingService.Start()
	local village = Workspace:WaitForChild("Village")
	local structures = village:FindFirstChild("EnterableBuildings")
	if not structures then
		return
	end
	local doors: { Door } = {}
	local vaults: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(player)
		vaults[player] = nil
	end)

	for _, building in structures:GetChildren() do
		for _, item in building:GetChildren() do
			if item:IsA("BasePart") and item:GetAttribute("GGEDoor") then
				local prompt = makePrompt(item, building.Name, "Open door", config.DoorRange)
				local door: Door = { part = item, prompt = prompt, closesAt = 0, nextToggle = 0 }
				table.insert(doors, door)
				prompt.Triggered:Connect(function(player)
					local now = os.clock()
					if now < door.nextToggle or not actor(player, item, config.DoorRange) then
						return
					end
					if not item.CanCollide and not doorwayClear(item) then
						return
					end
					door.nextToggle = now + config.DoorCooldown
					setDoor(door, item.CanCollide)
				end)
			end
		end
		local inside = building:FindFirstChild("WindowInside")
		local outside = building:FindFirstChild("WindowOutside")
		local panel = building:FindFirstChild("WindowGuard")
		assert(
			inside
				and inside:IsA("BasePart")
				and outside
				and outside:IsA("BasePart")
				and panel
				and panel:IsA("BasePart"),
			"Missing window geometry in " .. building.Name
		)
		bindWindow(building, inside, outside, panel, vaults)
		bindWindow(building, outside, inside, panel, vaults)
	end

	while true do
		local now = os.clock()
		local running = round.IsRoundActive()
		local guards = {}
		if running then
			for _, model in Workspace:GetChildren() do
				if model:IsA("Model") and model:GetAttribute("GGE_Villain") then
					table.insert(guards, model:GetPivot().Position)
				end
			end
		end
		for _, door in doors do
			local guardNear = false
			for _, position in guards do
				if (position - door.part.Position).Magnitude <= config.GuardDoorRange then
					guardNear = true
					break
				end
			end
			if guardNear then
				setDoor(door, true)
			elseif not door.part.CanCollide and now >= door.closesAt and doorwayClear(door.part) then
				setDoor(door, false)
			end
			door.prompt.Enabled = running
		end
		task.wait(config.DoorPollSeconds)
	end
end

return BuildingService
