--!strict
-- Client entry point: waits for remotes and starts UI controllers. Display only, sends intents only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Log = require(Shared.Util.Log)

ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)

local HudController = require(script.Parent:WaitForChild("Controllers"):WaitForChild("HudController"))
HudController.Start()
local CombatController = require(script.Parent.Controllers.CombatController)
CombatController.Start()
local WeaponFX = require(script.Parent.Controllers.WeaponFX)
WeaponFX.Start()
require(script.Parent.Controllers.WeaponAnimator).Start()
require(script.Parent.Controllers.Crosshair).Start()
require(script.Parent.Controllers.CombatCamera).Start()
require(script.Parent.Controllers.CombatControls).Start()
require(script.Parent.Controllers.Hud.Elimination).Start()
require(script.Parent.Controllers.SleighFX).Start()

Log.info("Client", "started")
