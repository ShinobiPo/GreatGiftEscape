--!strict
-- Server entry point: creates remotes, then initialises and starts every service in order.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Log = require(Shared.Util.Log)

local folder = Instance.new("Folder")
folder.Name = Remotes.FOLDER_NAME
for _, name in Remotes.Events do
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = folder
end
for _, name in Remotes.Functions do
	local f = Instance.new("RemoteFunction")
	f.Name = name
	f.Parent = folder
end
folder.Parent = ReplicatedStorage

local Services = script.Parent:WaitForChild("Services")
local ORDER = {
	"DataService",
	"ProfileService",
	"MovementGuard",
	"ShieldService",
	"CharacterCollision",
	"PresentService",
	"ExtractionService",
	"VillainService",
	"VillageInteractionService",
	"BuildingService",
	"ExpeditionService",
	"CombatService",
	"RoundService",
	"DevHooks", -- Studio-only QA hook; inert outside Studio dev places
}

local loaded = {}
for _, name in ORDER do
	loaded[name] = require(Services:WaitForChild(name)) :: any
end
for _, name in ORDER do
	loaded[name].Init(loaded)
end
for _, name in ORDER do
	task.spawn(loaded[name].Start)
end

Log.info("Bootstrap", "server started:", table.concat(ORDER, ", "))
