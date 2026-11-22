--!strict
local MovementBudget = require("../src/server/Services/MovementBudget")
local GameConfig = require("../src/shared/Config/GameConfig")
local config = GameConfig.Movement

local function newBudget()
	return MovementBudget.new(config.MAX_HORIZONTAL_SPEED, config.BURST_STUDS)
end

local function at(x: number, y: number?, z: number?): MovementBudget.Position
	return { x = x, y = y or 0, z = z or 0 }
end

local budget = newBudget()
assert(not budget.Observe("alice", at(0), 0), "movement requires a server baseline")
budget.Reset("alice", at(0), 0)
budget.Reset("bob", at(100, 0, 100), 0)
local accepted, anchor = budget.Observe("alice", at(165), 0.01)
assert(not accepted and anchor and anchor.x == 0, "a request between samples rejects and corrects a teleport")
local lastCorrection = 0.01
for _, wait in { 0.2, 1, 3, 6, 60 } do
	budget.ConfirmCorrection("alice", 0, 0, lastCorrection)
	local time = lastCorrection + wait
	local trusted, rollback = budget.Observe("alice", at(165), time)
	assert(
		not trusted and rollback and rollback.x == 0,
		"the bank position stays outside the cap after any wait"
	)
	lastCorrection = time
end
assert(budget.Observe("bob", at(124, 0, 100), 1.5), "another player's lag has independent credit")
budget.Reset("alice", at(0, 3, 108), 80)
assert(budget.Observe("alice", at(4, 3, 108), 80), "respawning clears the violation and rebases at spawn")
budget.Forget("alice")
assert(not budget.Observe("alice", at(4, 3, 108), 81), "disconnect clears the baseline")
assert(budget.Observe("bob", at(128, 0, 100), 1.75), "disconnect leaves other players' budgets intact")

local sampled = newBudget()
sampled.Reset("runner", at(0), 0)
assert(sampled.Observe("runner", at(24), 1), "periodic sample spends stored credit")
assert(not sampled.Observe("runner", at(32), 1), "an immediate request spends the same budget")
sampled.ConfirmCorrection("runner", 32, 0, 2)
assert(not sampled.Observe("runner", at(32), 60), "failed correction never trusts even a short rejected hop")
assert(not sampled.Observe("runner", at(24), 60), "a replicated sample alone cannot confirm correction")
sampled.ConfirmCorrection("runner", 24, 0, 60)
assert(sampled.Observe("runner", at(28), 60.25), "ordinary running resumes after correction")
assert(not sampled.Observe("runner", at(44), 60.25), "correction does not refill the budget")

for _, speed in { 24, 32, 50 } do
	local movement = newBudget()
	movement.Reset("runner", at(0), 0)
	local correctedAt = nil
	for tick = 1, 60 do
		local now = tick / 4
		local trusted, rollback = movement.Observe("runner", at(speed * now), now)
		if not trusted then
			assert(rollback and rollback.x < speed * now)
			correctedAt = now
			movement.ConfirmCorrection("runner", rollback.x, rollback.z, now)
			assert(
				not movement.Observe("runner", at(speed * now), now),
				"stale position cannot carry through a correction"
			)
			break
		end
	end
	assert(correctedAt, "sustained overspeed exhausts the fixed burst")
end

local normal = newBudget()
normal.Reset("runner", at(0), 0)
for tick = 1, GameConfig.Round.ROUND_SECONDS * 4 do
	local y = if tick % 2 == 0 then 40 else -40
	assert(normal.Observe("runner", at(tick * 4, y), tick / 4), "normal running ignores vertical motion")
end

for _, stall in { 0.5, 1, 1.5, 1.75 } do
	local lag = newBudget()
	lag.Reset("runner", at(0), 0)
	for tick = 1, 80 do
		local now = tick / 4
		local lastReplicatedTime = if now > 5 and now < 5 + stall then 5 else now
		assert(lag.Observe("runner", at(16 * lastReplicatedTime), now), "bounded lag catch-up is accepted")
	end
end

local longStall = newBudget()
longStall.Reset("runner", at(0), 0)
assert(longStall.Observe("runner", at(80), 5) == false, "stationary time cannot exceed the hop cap")
longStall.ConfirmCorrection("runner", 0, 0, 5)
assert(longStall.Observe("runner", at(4), 5.25), "a correction after a long stall recovers automatically")

local invalid = newBudget()
invalid.Reset("runner", at(0, 3), 0)
for _, position in { at(math.huge), at(0, 0 / 0), at(0, 0, 0 / 0) } do
	local trusted, rollback = invalid.Observe("runner", position, 1)
	assert(not trusted and rollback and rollback.y == 3, "invalid coordinates preserve the finite anchor")
	invalid.ConfirmCorrection("runner", 0, 0, 1)
end

print("Movement sanity tests passed")
