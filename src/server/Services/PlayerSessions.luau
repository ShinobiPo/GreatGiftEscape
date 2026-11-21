--!strict
-- Session storage and request policy. DataService connects them to Roblox.
local PlayerSessions = {}

export type PlayerState = { coins: number, carried: number, capacity: number, upgradeLevel: number }
export type StateSnapshot = { coins: number, carried: number, capacity: number }

export type CarriedPresent = { typeId: string, coinValue: number }
type State = { coins: number, capacity: number, upgradeLevel: number }
type Session = { state: State, requestTimes: { number }, presents: { CarriedPresent } }

local function snapshot(session: Session): PlayerState
	local state = session.state
	return {
		coins = state.coins,
		carried = #session.presents,
		capacity = state.capacity,
		upgradeLevel = state.upgradeLevel,
	}
end

function PlayerSessions.new(
	baseCapacity: number,
	requestsPerSecond: number,
	now: () -> number,
	getCoinValue: (string) -> number?
)
	local sessions: { [Player]: Session } = {}
	local store = {}

	function store.Join(player: Player): PlayerState?
		if sessions[player] then
			return nil
		end
		local session: Session = {
			state = { coins = 0, capacity = baseCapacity, upgradeLevel = 0 },
			requestTimes = {},
			presents = {},
		}
		sessions[player] = session
		return snapshot(session)
	end

	function store.Leave(player: Player): boolean
		local hadSession = sessions[player] ~= nil
		sessions[player] = nil
		return hadSession
	end

	function store.Get(player: Player): PlayerState?
		local session = sessions[player]
		return if session then snapshot(session) else nil
	end

	function store.AddPresent(player: Player, typeId: string): boolean
		local session = sessions[player]
		local coinValue = getCoinValue(typeId)
		if not session or coinValue == nil or #session.presents >= session.state.capacity then
			return false
		end
		table.insert(session.presents, { typeId = typeId, coinValue = coinValue })
		return true
	end

	function store.GetCarriedCount(player: Player): number
		local session = sessions[player]
		return if session then #session.presents else 0
	end

	function store.GetCarriedValue(player: Player): number
		local value = 0
		local session = sessions[player]
		if session then
			for _, present in session.presents do
				value += present.coinValue
			end
		end
		return value
	end

	function store.ClearCarried(player: Player): { CarriedPresent }
		local session = sessions[player]
		if not session then
			return {}
		end
		local presents = session.presents
		session.presents = {}
		return presents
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
		return { coins = state.coins, carried = #session.presents, capacity = state.capacity }
	end

	return store
end

return PlayerSessions
