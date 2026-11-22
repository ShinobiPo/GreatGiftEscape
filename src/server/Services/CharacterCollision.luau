--!strict
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local config = require(ReplicatedStorage:WaitForChild("Shared").Config.GameConfig).CharacterCollision
local Binding = require(script.Parent.CharacterCollisionBinding)

return Binding.new(PhysicsService, Players, config.DISABLE_PLAYER_COLLISION)
