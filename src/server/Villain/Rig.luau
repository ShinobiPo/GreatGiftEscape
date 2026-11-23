--!strict
local config = require(game:GetService("ReplicatedStorage").Shared.Config.Combat)
local Rig = {}

function Rig.Spawn(
	parent: Instance,
	floorPosition: Vector3,
	displayName: string,
	speed: number,
	collisionGroup: string
): (Model, Humanoid, Part)
	local model = Instance.new("Model")
	model.Name = "Villain"
	model:SetAttribute("GGE_Villain", true)
	model:SetAttribute("DisplayName", displayName)
	model:SetAttribute("State", "Idle")
	model:SetAttribute("TargetUserId", 0)

	local origin = CFrame.new(floorPosition + Vector3.new(0, 3, 0))
	local paper = Color3.fromRGB(200, 153, 104)
	local darkPaper = Color3.fromRGB(103, 74, 61)
	local ribbon = Color3.fromRGB(211, 50, 69)

	local function makePart(name: string, size: Vector3, offset: Vector3, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = origin + offset
		part.Color = color
		part.CanCollide = false
		part.CollisionGroup = collisionGroup
		part.Parent = model
		return part
	end

	local root = makePart("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.zero, paper)
	root.Transparency = 1
	root.RootPriority = 127
	local torso = makePart("Torso", Vector3.new(2, 2, 1), Vector3.zero, paper)
	torso.CanCollide = true
	local function motor(name: string, from: BasePart, to: BasePart)
		local joint = Instance.new("Motor6D")
		joint.Name = name
		joint.Part0 = from
		joint.Part1 = to
		joint.C0 = from.CFrame:ToObjectSpace(to.CFrame)
		joint.Parent = from
	end
	motor("RootJoint", root, torso)
	local head = makePart("Head", Vector3.new(1.5, 1, 1), Vector3.new(0, 1.5, 0), darkPaper)
	motor("Neck", torso, head)
	for _, side in { -1, 1 } do
		local label = if side < 0 then "Left" else "Right"
		motor(
			label .. " Hip",
			torso,
			makePart(label .. " Leg", Vector3.new(1, 2, 1), Vector3.new(side * 0.5, -2, 0), darkPaper)
		)
		motor(
			label .. " Shoulder",
			torso,
			makePart(label .. " Arm", Vector3.new(0.7, 2, 0.8), Vector3.new(side * 1.35, -0.15, 0), paper)
		)
	end
	local bow = makePart("Bow", Vector3.new(1.7, 0.45, 0.65), Vector3.new(0, 2.2, 0), ribbon)
	local bowWeld = Instance.new("WeldConstraint")
	bowWeld.Part0 = head
	bowWeld.Part1 = bow
	bowWeld.Parent = bow

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.DisplayName = displayName
	humanoid.WalkSpeed = speed
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	humanoid.MaxHealth = config.VillainHealth
	humanoid.Health = config.VillainHealth
	humanoid.Parent = model

	local shield = Instance.new("ForceField")
	shield.Visible = false
	shield.Parent = model
	model.PrimaryPart = root
	model.Parent = parent
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and not child.Anchored then
			child:SetNetworkOwner(nil)
		end
	end
	return model, humanoid, root
end

return Rig
