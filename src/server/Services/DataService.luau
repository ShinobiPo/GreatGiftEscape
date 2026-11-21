--!strict
-- DataService: per-player session state (coins, carried, capacity) and, from M2, DataStore persistence.
-- M1 contract: in-memory only. Nothing is saved. Never touches any ASCENSION DataStore.
local DataService = {}

export type PlayerState = { coins: number, carried: number, capacity: number, upgradeLevel: number }

function DataService.Init(_services: { [string]: any }) end

function DataService.Start() end

-- TODO(M1): create state on PlayerAdded, clear on PlayerRemoving.
function DataService.Get(_player: Player): PlayerState?
	return nil
end

return DataService
