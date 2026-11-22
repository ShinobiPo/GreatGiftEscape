--!strict
local MovementBudget = {}

export type Position = { x: number, y: number, z: number }

type Sample = {
	anchor: Position,
	time: number,
	allowance: number,
	correctionPending: boolean,
}

function MovementBudget.IsFinite(value: number): boolean
	return math.abs(value) < math.huge
end

function MovementBudget.new<Key>(speed: number, burstStuds: number)
	local samples: { [Key]: Sample } = {}
	local budget = {}

	function budget.Reset(key: Key, spawn: Position, now: number)
		samples[key] = { anchor = spawn, time = now, allowance = burstStuds, correctionPending = false }
	end

	function budget.Forget(key: Key)
		samples[key] = nil
	end

	-- Only the server correction may clear this state. A replicated sample,
	-- even at the anchor, cannot acknowledge the correction.
	function budget.ConfirmCorrection(key: Key, x: number, z: number, now: number)
		local sample = samples[key]
		if sample and sample.correctionPending and x == sample.anchor.x and z == sample.anchor.z then
			sample.correctionPending = false
			sample.time = now
		end
	end

	function budget.Observe(key: Key, position: Position, now: number): (boolean, Position?)
		local sample = samples[key]
		if not sample then
			return false, nil
		end
		if sample.correctionPending then
			return false, sample.anchor
		end

		local dx, dz = position.x - sample.anchor.x, position.z - sample.anchor.z
		local distance = math.sqrt(dx * dx + dz * dz)
		local elapsed = math.max(now - sample.time, 0)
		local allowance = math.min(burstStuds, sample.allowance + speed * elapsed)
		if not (distance <= allowance and MovementBudget.IsFinite(position.y)) then
			sample.correctionPending = true
			sample.allowance = 0
			return false, sample.anchor
		end

		sample.anchor = position
		sample.time = now
		sample.allowance = allowance - distance
		return true, nil
	end

	return budget
end

return MovementBudget
