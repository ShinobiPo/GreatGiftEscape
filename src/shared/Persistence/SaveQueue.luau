--!strict
-- Pure single-writer state machine. Mutations are synchronous; only the service's store call yields.
local SaveQueue = {}

export type State = {
	running: boolean,
	pending: boolean,
	closing: boolean,
	closed: boolean,
	result: boolean,
}

function SaveQueue.New(): State
	return { running = false, pending = false, closing = false, closed = false, result = false }
end

-- True means the caller owns the drain loop; false means queued or already closed.
function SaveQueue.Request(state: State, release: boolean): boolean
	if state.closed then
		return false
	end
	if release then
		if not state.closing then
			state.pending = true
			state.closing = true
		end
	elseif not state.closing then
		state.pending = true
	end
	if state.running or not state.pending then
		return false
	end
	state.running = true
	return true
end

-- Called only by the drain owner. A final release supersedes pending ordinary writes.
function SaveQueue.Take(state: State): boolean?
	if not state.running or not state.pending or state.closed then
		return nil
	end
	state.pending = false
	return state.closing
end

function SaveQueue.Finish(state: State, release: boolean, success: boolean, terminal: boolean)
	state.result = success
	if release or terminal then
		state.closed = true
		state.pending = false
	end
	if not state.pending then
		state.running = false
	end
end

return SaveQueue
