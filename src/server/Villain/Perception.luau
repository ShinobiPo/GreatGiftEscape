--!strict
local Perception = {}

type Position = { x: number, y: number, z: number }
export type Memory = { goal: Position?, center: Position }
export type State = "Patrol" | "Chase" | "Investigate" | "Search"

function Perception.new(
	now: () -> number,
	chaseSeconds: number,
	ignoreSeconds: number,
	investigateSeconds: number,
	searchSeconds: number,
	telegraphSeconds: number
)
	local state: State = "Patrol"
	local target: number? = nil
	local lastKnown: Memory? = nil
	local stateSince = now()
	local chaseUntil = 0
	local ignoreUntil: { [number]: number } = {}
	local pursuit = {}

	local function enter(nextState: State, timestamp: number)
		state, stateSince = nextState, timestamp
	end

	function pursuit.Snapshot(): (State, number?, Memory?)
		return state, target, lastKnown
	end

	function pursuit.Release()
		target, lastKnown = nil, nil
		enter("Patrol", now())
	end

	function pursuit.Reset()
		pursuit.Release()
		table.clear(ignoreUntil)
	end

	function pursuit.Ignore(id: number)
		ignoreUntil[id] = now() + ignoreSeconds
		if target == id then
			pursuit.Release()
		end
	end

	function pursuit.Forget(id: number)
		ignoreUntil[id] = nil
		if target == id then
			pursuit.Release()
		end
	end

	function pursuit.IsIgnored(id: number): boolean
		local deadline = ignoreUntil[id]
		if deadline and now() < deadline then
			return true
		end
		ignoreUntil[id] = nil
		return false
	end

	function pursuit.Expire(): boolean
		if target and now() >= chaseUntil then
			pursuit.Ignore(target)
			return true
		end
		return false
	end

	function pursuit.Observe(id: number, point: Memory, sight: boolean, noise: boolean): boolean
		pursuit.Expire()
		if (not sight and not noise) or pursuit.IsIgnored(id) then
			return false
		end
		local timestamp = now()
		if target ~= id then
			target, chaseUntil = id, timestamp + chaseSeconds
			enter("Chase", timestamp)
		elseif state ~= "Chase" then
			enter("Chase", timestamp)
		end
		lastKnown = point
		return true
	end

	function pursuit.Update(targetEligible: boolean, searchExhausted: boolean)
		local timestamp = now()
		if not target or pursuit.Expire() then
			return
		elseif not targetEligible then
			pursuit.Release()
		elseif state == "Chase" then
			enter("Investigate", timestamp)
		elseif state == "Investigate" and timestamp - stateSince >= investigateSeconds then
			enter("Search", timestamp)
		elseif state == "Search" and (searchExhausted or timestamp - stateSince >= searchSeconds) then
			pursuit.Ignore(target)
		end
	end

	function pursuit.CanAccelerate(): boolean
		return state == "Chase" and now() - stateSince >= telegraphSeconds
	end

	return pursuit
end

return Perception
