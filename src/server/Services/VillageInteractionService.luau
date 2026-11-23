--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Village).INTERACTIONS
local Noise = require(script.Parent.Parent.Villain.Noise)

type RoundService = typeof(require(script.Parent.RoundService))
type MovementGuard = typeof(require(script.Parent.MovementGuard))
local round: RoundService
local movement: MovementGuard
local VillageInteractionService = {}

function VillageInteractionService.Init(services: { [string]: any })
	round = services.RoundService
	movement = services.MovementGuard
end

function VillageInteractionService.Start()
	local village = Workspace:WaitForChild("Village")
	local gate = village:FindFirstChild("CandyCaneBarrier")
	local ice = village:FindFirstChild("IcePatch")
	if not gate or not gate:IsA("BasePart") or not ice or not ice:IsA("BasePart") then
		return
	end
	ice.CustomPhysicalProperties = PhysicalProperties.new(1, 0.02, 0, 100, 0)
	local stopped: { () -> () } = {}
	local refresh: { () -> () } = {}

	local function bind(
		name: string,
		label: string,
		duration: number,
		activate: () -> boolean,
		deactivate: () -> ()
	)
		local station = village:FindFirstChild(name)
		assert(station and station:IsA("BasePart"), "Missing interaction station: " .. name)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Activate"
		prompt.ObjectText = label
		prompt.MaxActivationDistance = config.Range
		prompt.Parent = station
		local generation = 0
		local nextUse = 0

		local function update()
			prompt.Enabled = round.IsRoundActive() and os.clock() >= nextUse
		end
		table.insert(refresh, update)
		table.insert(stopped, function()
			generation += 1
			nextUse = 0
			deactivate()
			station.Material = Enum.Material.Plastic
			update()
		end)
		update()

		prompt.Triggered:Connect(function(player)
			if player.Parent ~= Players or not round.IsRoundActive() or os.clock() < nextUse then
				return
			end
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if
				not character
				or not root
				or not root:IsA("BasePart")
				or not humanoid
				or humanoid.Health <= 0
			then
				return
			end
			local delta = station.Position - root.Position
			if delta.Magnitude > config.Range or not movement.Observe(player, character, root) then
				return
			end
			local ray = RaycastParams.new()
			ray.FilterType = Enum.RaycastFilterType.Exclude
			ray.FilterDescendantsInstances = { character, station }
			ray.RespectCanCollide = true
			if Workspace:Raycast(root.Position, delta, ray) or not activate() then
				return
			end

			generation += 1
			local token = generation
			nextUse = os.clock() + config.Cooldown
			station.Material = Enum.Material.Neon
			update()
			task.delay(duration, function()
				if generation == token then
					deactivate()
					station.Material = Enum.Material.Plastic
				end
			end)
			task.delay(config.Cooldown, function()
				if generation == token then
					update()
				end
			end)
		end)
	end

	bind("CandyCaneSwitch", "Candy Cane Gate", config.GateSeconds, function()
		for _, part in Workspace:GetPartBoundsInBox(gate.CFrame, gate.Size + Vector3.new(1, 0, 2)) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then
				return false
			end
		end
		gate.Transparency = 0.18
		gate.CanCollide = true
		gate.CanQuery = true
		return true
	end, function()
		gate.CanCollide = false
		gate.CanQuery = false
		gate.Transparency = 1
	end)

	bind("IcePatchSwitch", "Slippery Ice Patch", config.IceSeconds, function()
		ice.Transparency = 0.2
		ice.CanCollide = true
		ice:SetAttribute("Active", true)
		return true
	end, function()
		ice.CanCollide = false
		ice.CanQuery = false
		ice.Transparency = 1
		ice:SetAttribute("Active", false)
	end)

	bind("NoiseDecoySwitch", "Noise Decoy", config.DecoySeconds, function()
		local station = village:FindFirstChild("NoiseDecoySwitch") :: BasePart
		Noise.Emit(station.Position, nil, config.DecoySeconds)
		return true
	end, function() end)

	round.PhaseChanged:Connect(function()
		local callbacks = if round.IsRoundActive() then refresh else stopped
		for _, callback in callbacks do
			callback()
		end
	end)
end

return VillageInteractionService
