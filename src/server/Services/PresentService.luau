--!strict
-- PresentService: spawns placeholder present parts at Workspace.PresentSpawns markers, handles
-- server-validated pickup (distance, capacity, round active) and respawn.
local PresentService = {}

function PresentService.Init(_services: { [string]: any }) end

-- TODO(M1): spawn up to GameConfig.Presents.MAX_ACTIVE; pickup via ProximityPrompt (server-side handler).
function PresentService.Start() end

return PresentService
