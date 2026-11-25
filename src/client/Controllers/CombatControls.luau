--!strict
-- Sprint, crouch and the landscape touch combat controls (client input and presentation only).
--
-- Desktop: hold LeftShift to sprint, C toggles crouch. Gamepad: L3 toggles sprint, ButtonB toggles
-- crouch. Touch: a large FIRE button plus AIM, RELOAD, SPRINT and CROUCH arranged beside the jump
-- button (movement keeps Roblox's left thumbstick). The client only requests a stance; the server
-- (CombatService) validates it and stores it on the character, ExtractionService applies the speed
-- and CombatService the crouch spread. Every client poses crouched characters from that attribute.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local StancePolicy = require(Shared.Combat.StancePolicy)
local CombatCamera = require(script.Parent.CombatCamera)

local CombatControls = {}

local INK = Color3.fromHex("111C2B")
local SNOW = Color3.fromHex("F5F7F2")
local GOLD = Color3.fromHex("FFD27A")
local CRANBERRY = Color3.fromHex("C8323F")

local firedAt = -math.huge
-- Called by CombatController on every fire intent: firing ends a sprint.
function CombatControls.NotifyFire()
	firedAt = os.clock()
end

-- Crouch pose (all characters): lowered hips with bent knees, written after the Animator each frame.
local poses: { [Model]: number } = {}
local function poseCrouch(character: Model, dt: number)
	local wanted = if character:GetAttribute("GGEStance") == "crouch" then 1 else 0
	local blend = poses[character] or 0
	blend += (wanted - blend) * (1 - math.exp(-dt * 14))
	if wanted == 0 and blend < 0.01 then
		poses[character] = nil
		return
	end
	poses[character] = blend
	-- Rigs use Motor6D or AnimationConstraint joints; both expose Transform.
	local function joint(partName: string, jointName: string): (Motor6D | AnimationConstraint)?
		local part = character:FindFirstChild(partName)
		local found = part and part:FindFirstChild(jointName)
		return if found and (found:IsA("Motor6D") or found:IsA("AnimationConstraint")) then found else nil
	end
	local root = joint("LowerTorso", "Root")
	if root then
		root.Transform = CFrame.new(0, -0.85 * blend, 0)
			* CFrame.Angles(math.rad(-8 * blend), 0, 0)
			* root.Transform
	end
	for _, side in { "Left", "Right" } do
		local hip = joint(side .. "UpperLeg", side .. "Hip")
		local knee = joint(side .. "LowerLeg", side .. "Knee")
		if hip then
			hip.Transform = CFrame.Angles(math.rad(58 * blend), 0, 0) * hip.Transform
		end
		if knee then
			knee.Transform = CFrame.Angles(math.rad(-92 * blend), 0, 0) * knee.Transform
		end
	end
end

type Button = { frame: TextButton, stroke: UIStroke }
local function button(
	parent: Instance,
	name: string,
	text: string,
	size: number,
	x: number,
	y: number
): Button
	local frame = Instance.new("TextButton")
	frame.Name = name
	frame.AutoButtonColor = false
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(1, x, 1, y)
	frame.Size = UDim2.fromOffset(size, size)
	frame.BackgroundColor3 = INK
	frame.BackgroundTransparency = 0.35
	frame.Font = Enum.Font.FredokaOne
	frame.Text = text
	frame.TextColor3 = SNOW
	frame.TextSize = if size > 80 then 22 else 13
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = SNOW
	stroke.Thickness = 2
	stroke.Transparency = 0.25
	stroke.Parent = frame
	frame.Parent = parent
	return { frame = frame, stroke = stroke }
end

local function onPress(target: Button, began: () -> (), ended: (() -> ())?)
	target.frame.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			began()
		end
	end)
	if ended then
		target.frame.InputEnded:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			then
				ended()
			end
		end)
	end
end

function CombatControls.Start()
	local player = Players.LocalPlayer
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	local stanceIntent = folder:WaitForChild(Remotes.REQUEST_STANCE) :: RemoteEvent

	local sprintKey = false -- desktop hold
	local sprintToggle = false -- gamepad / touch toggle
	local crouch = false
	local stance: StancePolicy.Stance = "none"
	local sent: StancePolicy.Stance = "none"
	local sentAt = -math.huge

	local function onSprint(
		_: string,
		state: Enum.UserInputState,
		input: InputObject
	): Enum.ContextActionResult
		if input.KeyCode == Enum.KeyCode.LeftShift then
			sprintKey = state == Enum.UserInputState.Begin
		elseif state == Enum.UserInputState.Begin then
			sprintToggle = not sprintToggle
		end
		return Enum.ContextActionResult.Sink
	end
	local function onCrouch(_: string, state: Enum.UserInputState): Enum.ContextActionResult
		if state == Enum.UserInputState.Begin then
			crouch = not crouch
		end
		return Enum.ContextActionResult.Sink
	end
	-- High priority so LeftShift sprints instead of toggling shift-lock.
	ContextActionService:BindActionAtPriority(
		"GGESprint",
		onSprint,
		false,
		Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.LeftShift,
		Enum.KeyCode.ButtonL3
	)
	ContextActionService:BindAction("GGECrouch", onCrouch, false, Enum.KeyCode.C, Enum.KeyCode.ButtonB)

	-- Touch layout (landscape): FIRE left of the jump button, AIM / RELOAD / SPRINT / CROUCH in an arc above.
	local gui = Instance.new("ScreenGui")
	gui.Name = "GGECombatControls"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 7
	gui.Enabled = false
	local fire = button(gui, "Fire", "FIRE", 104, -265, -105)
	fire.frame.BackgroundColor3 = CRANBERRY
	local aim = button(gui, "Aim", "AIM", 62, -350, -205)
	local reload = button(gui, "Reload", "RELOAD", 62, -285, -270)
	local sprint = button(gui, "Sprint", "SPRINT", 62, -200, -290)
	local crouchButton = button(gui, "Crouch", "CROUCH", 62, -115, -255)
	gui.Parent = player:WaitForChild("PlayerGui")

	local function equipped(): Tool?
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		return if tool and tool:GetAttribute("GGEWeapon") ~= nil then tool else nil
	end
	onPress(fire, function()
		local tool = equipped()
		if tool then
			tool:Activate()
		end
	end, function()
		local tool = equipped()
		if tool then
			tool:Deactivate()
		end
	end)
	local aimLatched = false
	onPress(aim, function()
		aimLatched = not aimLatched -- touch AIM toggles, so the thumb is free for FIRE
		CombatCamera.SetAimHeld(aimLatched)
	end)
	onPress(reload, CombatCamera.Reload)
	onPress(sprint, function()
		sprintToggle = not sprintToggle
	end)
	onPress(crouchButton, function()
		crouch = not crouch
	end)

	player.CharacterAdded:Connect(function()
		sprintKey, sprintToggle, crouch, aimLatched = false, false, false, false
		stance, sent, sentAt = "none", "none", -math.huge
	end)

	RunService.Stepped:Connect(function(_, dt: number)
		for _, other in Players:GetPlayers() do
			local character = other.Character
			if character then
				poseCrouch(character, dt)
			end
		end
		for model in poses do
			if not model.Parent then
				poses[model] = nil
			end
		end
	end)

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local alive = humanoid ~= nil and humanoid.Health > 0
		local mode = player:GetAttribute("GGEAim")
		local aiming = mode == "ads" or mode == "scope"
		local now = os.clock()
		local base: StancePolicy.Stance = if crouch then "crouch" else "none"
		local wanted = StancePolicy.Desired(if stance == "sprint" then "sprint" else base, {
			sprintHeld = sprintKey or sprintToggle,
			aiming = aiming,
			firing = now - firedAt < 0.25,
			moving = humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0.1,
			alive = alive,
		})
		if wanted == "sprint" then
			crouch = false
		elseif stance == "sprint" then
			sprintToggle = false -- a toggled sprint ends when it stops
		end
		if not alive then
			crouch = false
		end
		stance = wanted
		-- Send on change, and re-send when the server's copy disagrees (a rate-limited intent was dropped).
		local server = StancePolicy.Read(character and character:GetAttribute("GGEStance"))
		if alive and (stance ~= sent or (server ~= stance and now - sentAt > 0.35)) then
			sent, sentAt = stance, now
			stanceIntent:FireServer(stance)
		end

		-- Touch controls: shown on touch devices (or when forced for Studio checks) while alive.
		local touch = UserInputService.TouchEnabled or player:GetAttribute("GGEForceTouchControls") == true
		gui.Enabled = touch and alive
		local combat = mode ~= nil and mode ~= "off"
		fire.frame.Visible, aim.frame.Visible, reload.frame.Visible = combat, combat, combat
		if not combat then
			aimLatched = false
		end
		aim.stroke.Color = if aimLatched then GOLD else SNOW
		sprint.stroke.Color = if stance == "sprint" then GOLD else SNOW
		crouchButton.stroke.Color = if stance == "crouch" then GOLD else SNOW
	end)
end

return CombatControls
