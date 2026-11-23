--!strict
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Combat)
local Remotes = require(Shared.Remotes)
local CombatController = {}

function CombatController.Start()
	local player = Players.LocalPlayer
	local mouse = player:GetMouse()
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local fire = folder:WaitForChild(Remotes.COMBAT_FIRE) :: RemoteEvent
	local shot = folder:WaitForChild(Remotes.COMBAT_SHOT) :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "GGECombat"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local status = Instance.new("TextLabel")
	status.AnchorPoint = Vector2.new(0.5, 1)
	status.Size = UDim2.fromOffset(210, 32)
	status.Position = UDim2.fromScale(0.5, 0.87)
	status.BackgroundColor3 = Color3.fromRGB(36, 48, 55)
	status.BackgroundTransparency = 0.2
	status.TextColor3 = Color3.fromRGB(255, 245, 237)
	status.Font = Enum.Font.GothamBold
	status.TextSize = 15
	status.Visible = false
	status.Parent = gui

	local equipped: Tool? = nil
	local firing = 0
	local hitUntil = 0

	local function show()
		local tool = equipped
		status.Visible = tool ~= nil
		if tool then
			local ammo = tool:GetAttribute("Ammo")
			local magazine = tool:GetAttribute("Magazine")
			status.Text = if tool:GetAttribute("Reloading")
				then tool.Name .. "  -  Reloading"
				else string.format(
					"%s  -  %d / %d%s",
					tool.Name,
					ammo or 0,
					magazine or 0,
					if os.clock() < hitUntil then "  -  HIT" else ""
				)
		end
	end

	local function bind(tool: Instance)
		if
			not tool:IsA("Tool")
			or tool:GetAttribute("GGEWeapon") == nil
			or tool:GetAttribute("GGEClientBound")
		then
			return
		end
		tool:SetAttribute("GGEClientBound", true)
		local key = tool:GetAttribute("GGEWeapon")
		local weapon = config.Weapons[key]
		if not weapon then
			return
		end
		tool.Equipped:Connect(function()
			equipped = tool
			show()
		end)
		tool.Unequipped:Connect(function()
			firing += 1
			if equipped == tool then
				equipped = nil
			end
			show()
		end)
		tool:GetAttributeChangedSignal("Ammo"):Connect(show)
		tool:GetAttributeChangedSignal("Reloading"):Connect(show)
		tool.Activated:Connect(function()
			if equipped ~= tool then
				return
			end
			firing += 1
			local attempt = firing
			while firing == attempt and equipped == tool do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local camera = Workspace.CurrentCamera
				if root and root:IsA("BasePart") and camera and not tool:GetAttribute("Reloading") then
					local aim = if UserInputService.TouchEnabled and not UserInputService.MouseEnabled
						then camera.CFrame.Position + camera.CFrame.LookVector * weapon.range
						else mouse.Hit.Position
					local direction = aim - (root.Position + Vector3.new(0, 0.5, 0))
					if direction.Magnitude > 0.01 then
						fire:FireServer(direction.Unit)
					end
				end
				task.wait(weapon.interval + 0.02)
			end
		end)
		tool.Deactivated:Connect(function()
			firing += 1
		end)
		if tool.Parent == player.Character then
			equipped = tool
			show()
		end
	end

	local function bindBackpack(backpack: Instance)
		if backpack:IsA("Backpack") then
			backpack.ChildAdded:Connect(bind)
			for _, item in backpack:GetChildren() do
				bind(item)
			end
		end
	end
	player.ChildAdded:Connect(bindBackpack)
	for _, child in player:GetChildren() do
		bindBackpack(child)
	end
	local function onCharacter(character: Model)
		firing += 1
		equipped = nil
		show()
		character.ChildAdded:Connect(bind)
		for _, item in character:GetChildren() do
			bind(item)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end

	shot.OnClientEvent:Connect(
		function(userId: number, visualId: string, origin: Vector3, endpoints: { Vector3 }, hit: boolean)
			local visual = config.Visuals[visualId]
			if not visual then
				return
			end
			local emitter = origin
			local shooter = Players:GetPlayerByUserId(userId)
			local character = shooter and shooter.Character
			local tool = character and character:FindFirstChildOfClass("Tool")
			local handle = tool and tool:FindFirstChild("Handle")
			local muzzle = handle and handle:FindFirstChild("MuzzleFX")
			if character and muzzle and muzzle:IsA("Attachment") then
				local offset = muzzle.WorldPosition - origin
				local ray = RaycastParams.new()
				ray.FilterType = Enum.RaycastFilterType.Exclude
				ray.FilterDescendantsInstances = { character }
				ray.RespectCanCollide = true
				if offset.Magnitude < 4 and not Workspace:Raycast(origin, offset, ray) then
					emitter = muzzle.WorldPosition
				end
			end
			local camera = Workspace.CurrentCamera
			if camera and (camera.CFrame.Position - origin).Magnitude < 150 then
				for _, finish in endpoints do
					local distance = (finish - emitter).Magnitude
					if distance > 0.1 then
						local coal = Instance.new("Part")
						coal.Name = "StockingShot"
						coal.Size = Vector3.new(0.19, 0.19, math.min(distance, 3))
						local flight = CFrame.lookAt(emitter, finish)
						coal.CFrame = flight
						coal.Anchored = true
						coal.CanCollide = false
						coal.CanQuery = false
						coal.CanTouch = false
						coal.CastShadow = false
						coal.Material = Enum.Material.Neon
						coal.Color = if hit
							then Color3.fromRGB(255, 212, 112)
							else Color3.fromRGB(table.unpack(visual.coal))
						coal.Parent = Workspace
						local duration = math.clamp(distance / 850, 0.035, 0.11)
						TweenService:Create(
							coal,
							TweenInfo.new(duration, Enum.EasingStyle.Linear),
							{ CFrame = flight + (finish - emitter) }
						):Play()
						Debris:AddItem(coal, duration + 0.04)
					end
				end
				local sparkle = Instance.new("Part")
				sparkle.Name = "CoalMuzzleGlint"
				sparkle.Shape = Enum.PartType.Ball
				sparkle.Anchored = true
				sparkle.CanCollide = false
				sparkle.CanTouch = false
				sparkle.CanQuery = false
				sparkle.CastShadow = false
				sparkle.Material = Enum.Material.Neon
				sparkle.Size = Vector3.one * 0.23
				sparkle.Color = Color3.fromRGB(table.unpack(visual.glint))
				sparkle.CFrame = CFrame.new(emitter)
				sparkle.Parent = Workspace
				Debris:AddItem(sparkle, 0.07)
			end
			if hit and userId == player.UserId then
				hitUntil = os.clock() + 0.45
				show()
				task.delay(0.45, show)
			end
		end
	)
end

return CombatController
