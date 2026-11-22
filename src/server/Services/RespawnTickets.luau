--!strict
local RespawnTickets = {}

export type Ticket = { deadline: number }

function RespawnTickets.new<Marker>()
	local pending: { [Marker]: Ticket } = {}
	local tickets = {}

	function tickets.Schedule(marker: Marker, deadline: number): Ticket
		local ticket = { deadline = deadline }
		pending[marker] = ticket
		return ticket
	end

	function tickets.Take(marker: Marker, ticket: Ticket): boolean
		if pending[marker] ~= ticket then
			return false
		end
		pending[marker] = nil
		return true
	end

	function tickets.Cancel(marker: Marker)
		pending[marker] = nil
	end

	function tickets.CancelAll()
		table.clear(pending)
	end

	return tickets
end

return RespawnTickets
