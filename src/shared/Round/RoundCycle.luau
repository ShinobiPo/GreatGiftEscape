--!strict
-- An ordered schedule. The first phase repeats at its deadline until it can advance.
local RoundCycle = {}

export type Phase = { name: string, seconds: number }
export type Cycle = {
	Get: () -> (string, number, number, number, number),
	Step: (boolean) -> (),
}

function RoundCycle.new(phases: { Phase }, now: () -> number): Cycle
	assert(#phases > 0, "A round cycle needs at least one phase")
	for _, phase in phases do
		assert(phase.seconds > 0 and phase.seconds < math.huge, "Phase duration must be positive and finite")
	end

	local index = 1
	local revision = 1
	local deadline = now() + phases[index].seconds

	local function get(): (string, number, number, number, number)
		local phase = phases[index]
		local secondsLeft = math.clamp(math.ceil(deadline - now()), 0, math.ceil(phase.seconds))
		return phase.name, secondsLeft, deadline, revision, phase.seconds
	end

	local function step(canAdvanceFirstPhase: boolean)
		local timestamp = now()
		while timestamp >= deadline do
			if index ~= 1 or canAdvanceFirstPhase then
				index = index % #phases + 1
			end
			deadline += phases[index].seconds
			revision += 1
		end
	end

	return { Get = get, Step = step }
end

return RoundCycle
