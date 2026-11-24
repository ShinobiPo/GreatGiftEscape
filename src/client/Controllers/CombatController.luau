--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local config = require(Shared.Config.Combat)
local Remotes = require(Shared.Remotes)
local WeaponFX = require(script.Parent.WeaponFX)
local Crosshair = require(script.Parent.Crosshair)
local CombatController = {}

function CombatController.Start()
	local player = Players.LocalPlayer
	local mouse = player:GetMouse()
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local fire = folder:WaitForChild(Remotes.COMBAT_FIRE) :: RemoteEvent
	local shot = folder:WaitForChild(Remotes.COMBAT_SHOT) :: RemoteEvent

	-- Weapon name, ammo, reload and hit feedback are shown by the HUD hotbar (HudController);
	-- combat presentation is in WeaponFX.
	local equipped: Tool? = nil
	local firing = 0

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
		end)
		tool.Unequipped:Connect(function()
			firing += 1
			if equipped == tool then
				equipped = nil
			end
		end)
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
						-- Instant local muzzle/sound/kick; tracers and hits still wait for the server.
						WeaponFX.Predict(tool, character :: Model, root.Position)
						Crosshair.Bloom(tool)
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
		character.ChildAdded:Connect(bind)
		for _, item in character:GetChildren() do
			bind(item)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end

	-- Muzzle flash, tracers, impacts, shield hits, sounds and recoil live in WeaponFX.
	shot.OnClientEvent:Connect(WeaponFX.Shot)
end

return CombatController
