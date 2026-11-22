--!strict
local RespawnTickets = {}

export type Ticket = { deadline: number }

function RespawnTickets.ChooseMarker<Marker>(
	markers: { Marker },
	isAvailable: (Marker) -> boolean,
	activeCount: number,
	maxActive: number,
	nextIndex: (number) -> number,
	previous: Marker?
): Marker?
	if activeCount >= maxActive then
		return nil
	end

	local candidates: { Marker } = {}
	local fallback: Marker? = nil
	for _, marker in markers do
		if isAvailable(marker) then
			if marker == previous then
				fallback = marker
			else
				table.insert(candidates, marker)
			end
		end
	end
	if #candidates == 0 then
		return fallback
	end
	return candidates[nextIndex(#candidates)]
end

function RespawnTickets.new(now: () -> number, nextUnit: () -> number)
	local pending: { [Ticket]: boolean } = {}
	local tickets = {}

	function tickets.Schedule(seconds: number, jitter: number): Ticket
		local ticket = { deadline = now() + seconds + (2 * nextUnit() - 1) * jitter }
		pending[ticket] = true
		return ticket
	end

	function tickets.Take(ticket: Ticket): boolean
		if not pending[ticket] then
			return false
		end
		pending[ticket] = nil
		return true
	end

	function tickets.CancelAll()
		table.clear(pending)
	end

	return tickets
end

return RespawnTickets
