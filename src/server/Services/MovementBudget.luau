--!strict
local MovementBudget = {}

type Sample = {
	x: number,
	z: number,
	time: number,
	allowance: number,
	rejected: boolean,
}

function MovementBudget.new<Key>(speed: number, burstStuds: number, recoveryRadius: number)
	local samples: { [Key]: Sample } = {}
	local budget = {}

	function budget.Reset(key: Key, x: number, z: number, now: number)
		samples[key] = { x = x, z = z, time = now, allowance = burstStuds, rejected = false }
	end

	function budget.Forget(key: Key)
		samples[key] = nil
	end

	function budget.Observe(key: Key, x: number, z: number, now: number): boolean
		local sample = samples[key]
		if not sample then
			return false
		end

		local dx, dz = x - sample.x, z - sample.z
		local distance = math.sqrt(dx * dx + dz * dz)
		local elapsed = math.max(now - sample.time, 0)
		sample.time = now

		-- A violation freezes the anchor and discards all movement credit.
		-- Recovery requires returning to the anchor, even after a long gap.
		if sample.rejected then
			if distance <= recoveryRadius then
				sample.rejected = false
				sample.allowance = distance
			end
			return false
		end

		local allowance = math.min(burstStuds, sample.allowance + speed * elapsed)
		if not (distance <= allowance) then
			sample.rejected = true
			sample.allowance = 0
			return false
		end

		sample.x, sample.z = x, z
		sample.allowance = allowance - distance
		return true
	end

	return budget
end

return MovementBudget
