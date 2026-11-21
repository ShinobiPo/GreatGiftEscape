local RoundCycle = require("../src/shared/Round/RoundCycle")
local GameConfig = require("../src/shared/Config/GameConfig")

local config = GameConfig.Round
local phases = {
	{ name = "Waiting", seconds = config.INTERMISSION_SECONDS },
	{ name = "Playing", seconds = config.ROUND_SECONDS },
	{ name = "Summary", seconds = config.RESULTS_SECONDS },
}

local time = 0
local function now()
	return time
end
local cycle = RoundCycle.new(phases, now)

local function check(phase, seconds, deadline, revision)
	local actualPhase, remaining, endsAt, actualRevision = cycle.Get()
	assert(
		actualPhase == phase and remaining == seconds,
		string.format("Unexpected phase or time at %g", time)
	)
	assert(endsAt == deadline and actualRevision == revision)
end

check("Waiting", 15, 15, 1)
time = 0.05
check("Waiting", 15, 15, 1)
time = 1
check("Waiting", 14, 15, 1)
time = 14.99
check("Waiting", 1, 15, 1)
time = 15
check("Waiting", 0, 15, 1)
cycle.Step(true)
check("Playing", 180, 195, 2)
time = 194.99
cycle.Step(false)
check("Playing", 1, 195, 2)
time = 195.35
cycle.Step(false)
check("Summary", 8, 203, 3)
time = 203.2
cycle.Step(true)
check("Waiting", 15, 218, 4)
time = 218.7
cycle.Step(true)
check("Playing", 180, 398, 5)
time = 406.2
cycle.Step(true)
check("Waiting", 15, 421, 7)

time = 0
cycle = RoundCycle.new(phases, now)
time = 31.4
cycle.Step(false)
check("Waiting", 14, 45, 3)
time = 44.99
cycle.Step(true)
check("Waiting", 1, 45, 3)
time = 45
cycle.Step(true)
check("Playing", 180, 225, 4)

print("Round cycle tests passed")
