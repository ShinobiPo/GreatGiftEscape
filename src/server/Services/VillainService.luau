--!strict
-- VillainService: one placeholder NPC that chases the nearest player carrying presents and steals
-- their unbanked presents on catch (server-side distance check, cooldown per player).
local VillainService = {}

function VillainService.Init(_services: { [string]: any }) end

-- TODO(M1): build a block-part rig, chase with Humanoid:MoveTo (PathfindingService later), steal on catch.
function VillainService.Start() end

return VillainService
