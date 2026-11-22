--!strict
local MovementBudget = require("../src/server/Services/MovementBudget")
local config = require("../src/shared/Config/GameConfig").Movement

local function newBudget()
	return MovementBudget.new(config.MAX_HORIZONTAL_SPEED, config.BURST_STUDS, config.RECOVERY_RADIUS)
end

local budget = newBudget()
assert(not budget.Observe("alice", 0, 0, 0), "movement requires a server baseline")
budget.Reset("alice", 0, 0, 0)
budget.Reset("bob", 100, 100, 0)
assert(not budget.Observe("alice", 165, 0, 0.01), "request between heartbeats rejects teleport")
for _, time in { 0.2, 0.25, 1, 3, 6, 60 } do
	assert(not budget.Observe("alice", 165, 0, time), "waiting never trusts the rejected position")
end
assert(budget.Observe("bob", 108, 100, 0.5), "one player's violation leaves another's budget intact")
assert(not budget.Observe("alice", 13, 0, 61), "a rejected path cannot recover near the original burst limit")
assert(not budget.Observe("alice", 1, 0, 62), "returning to the anchor rearms the guard")
assert(budget.Observe("alice", 5, 0, 62.25), "legitimate movement resumes after returning")
budget.Reset("alice", 0, 108, 63)
assert(budget.Observe("alice", 4, 108, 63.25), "respawning rebases to the server spawn")
assert(not budget.Observe("alice", 165, 0, 64), "an invalid position still fails")
budget.Reset("alice", 0, 108, 64.1)
assert(budget.Observe("alice", 0, 108, 64.1), "respawning clears a violation")
budget.Forget("alice")
assert(not budget.Observe("alice", 0, 108, 65), "disconnect clears the baseline")
assert(budget.Observe("bob", 108, 108, 65), "disconnect preserves other players' baselines")

for _, speed in { 24, 32, 50 } do
	local movement = newBudget()
	movement.Reset("runner", 0, 0, 0)
	for tick = 1, 12 do
		movement.Observe("runner", speed * tick / 4, 0, tick / 4)
	end
	assert(
		not movement.Observe("runner", speed * 3, 0, 9),
		"sustained overspeed remains rejected after stopping"
	)
end

local normal = newBudget()
normal.Reset("runner", 0, 0, 0)
for tick = 1, 80 do
	assert(normal.Observe("runner", 0, tick * 4, tick / 4), "default speed stays within budget")
end
assert(normal.Observe("runner", 0, 320, 20.25), "vertical-only jumps or falls have zero horizontal cost")
assert(normal.Observe("runner", 0, 332, 20.75), "a delayed replication update can spend stored credit")
assert(not normal.Observe("runner", 0, 345, 120), "credit stays capped after a long gap")

local shared = newBudget()
shared.Reset("runner", 0, 0, 0)
assert(shared.Observe("runner", 8, 0, 1), "periodic sample spends stored credit")
assert(not shared.Observe("runner", 13, 0, 1), "an immediate interaction cannot spend the same credit again")

local invalid = newBudget()
invalid.Reset("runner", 0, 0, 0)
assert(not invalid.Observe("runner", math.huge, 0, 1), "nonfinite coordinates cannot advance trust")
assert(not invalid.Observe("runner", 0, 0, 2))
assert(invalid.Observe("runner", 0, 0, 2.25), "the original finite anchor remains usable")

print("Movement sanity tests passed")
