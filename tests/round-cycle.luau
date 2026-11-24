local RoundCycle = require("../src/shared/Round/RoundCycle")
local GameConfig = require("../src/shared/Config/GameConfig")
local Zones = require("../src/shared/World/Zones")
local VillainPolicy = require("../src/server/Villain/Policy")

local config = GameConfig.Round
local phases = {
	{ name = "Waiting", seconds = config.INTERMISSION_SECONDS },
	-- Fixed 180 s keeps the cycle arithmetic below readable; the live length is config.ROUND_SECONDS.
	{ name = "Playing", seconds = 180 },
	{ name = "Summary", seconds = config.RESULTS_SECONDS },
}

assert(config.ROUND_SECONDS >= 180 and config.ROUND_SECONDS <= 720, "expedition length 3–12 min")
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

local outpost = GameConfig.Outpost
local bounds = outpost.BOUNDS
local village = GameConfig.Villain.BOUNDS
assert(bounds.minZ > village.maxZ, "Safe zone must start beyond the villain's inclusive bounds")
assert(Zones.IsInSafeZone({ x = 0, y = 3, z = bounds.minZ }), "Walkway entrance must be safe")
assert(
	not Zones.IsInSafeZone({ x = 0, y = 3, z = village.maxZ }),
	"Village approach must stay outside the safe zone"
)
assert(Zones.IsInSafeZone({ x = 0, y = 3, z = outpost.SPAWN_Z }), "LobbySpawn must be inside the safe zone")
assert(
	not VillainPolicy.Inside(0, bounds.minZ, village),
	"Villain waypoint filter must reject the Outpost entrance"
)

local plots = 0
for _, z in outpost.PLOT_ROWS do
	for _, x in outpost.PLOT_COLUMNS do
		plots += 1
		local half = outpost.PLOT_WIDTH / 2
		assert(x - half >= bounds.minX + outpost.WALL_THICKNESS)
		assert(x + half <= bounds.maxX - outpost.WALL_THICKNESS)
		assert(z - half >= outpost.PLATFORM_START_Z)
		assert(z + half <= bounds.maxZ - outpost.WALL_THICKNESS)
	end
end
assert(plots == 8, "Outpost must have eight tree plots")

print("Round cycle tests passed")
