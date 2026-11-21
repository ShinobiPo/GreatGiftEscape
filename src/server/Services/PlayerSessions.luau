--!strict
-- Session storage and request policy. DataService connects them to Roblox.
local PlayerSessions = {}

export type PlayerState = { coins: number, carried: number, capacity: number, upgradeLevel: number }
export type StateSnapshot = { coins: number, carried: number, capacity: number }

type Session = { state: PlayerState, requestTimes: { number } }

function PlayerSessions.new(baseCapacity: number, requestsPerSecond: number, now: () -> number)
	local sessions: { [Player]: Session } = {}
	local store = {}

	function store.Join(player: Player): PlayerState?
		if sessions[player] then
			return nil
		end
		local state = { coins = 0, carried = 0, capacity = baseCapacity, upgradeLevel = 0 }
		sessions[player] = { state = state, requestTimes = {} }
		return table.clone(state)
	end

	function store.Leave(player: Player): boolean
		local hadSession = sessions[player] ~= nil
		sessions[player] = nil
		return hadSession
	end

	function store.Get(player: Player): PlayerState?
		local session = sessions[player]
		return if session then table.clone(session.state) else nil
	end

	function store.Request(player: Player, ...: unknown): StateSnapshot?
		local session = sessions[player]
		if not session then
			return nil
		end

		local timestamp = now()
		local times = session.requestTimes
		while times[1] and timestamp - times[1] >= 1 do
			table.remove(times, 1)
		end
		if #times >= requestsPerSecond then
			return nil
		end
		table.insert(times, timestamp)

		-- A malformed invocation still consumes budget. Roblox supplies the caller.
		if select("#", ...) ~= 0 then
			return nil
		end
		local state = session.state
		return { coins = state.coins, carried = state.carried, capacity = state.capacity }
	end

	return store
end

return PlayerSessions
