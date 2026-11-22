local PlayerSessions = require("../src/server/Services/PlayerSessions")
local Leaderboard = require("../src/shared/Round/Leaderboard")
local RespawnTickets = require("../src/server/Services/RespawnTickets")
local GameConfig = require("../src/shared/Config/GameConfig")

local topLimit = GameConfig.Round.RESULTS_TOP_N
local time = 0
local store = PlayerSessions.new(5, 2, function()
	return time
end, function(typeId)
	return if typeId == "Standard" then 5 else nil
end)

local alice = { UserId = 1, Name = "Alice" } :: any
local bob = { UserId = 2, Name = "Bob" } :: any
local carol = { UserId = 3, Name = "Carol" } :: any
assert(store.Join(alice) and store.Join(bob))
store.StartRound()
time = 1
assert(store.AddPresent(alice, "Standard"))
assert(store.BankCarried(alice) == 1)
time = 2
assert(store.AddPresent(alice, "Standard"))
assert(store.BankCarried(alice) == 1)
assert(store.BankCarried(alice) == 0)
assert(store.AddPresent(alice, "Standard"))
assert(store.Leave(alice), "A departing player's round stats survive session removal")
assert(store.Join(carol))
assert(store.AddPresent(carol, "Standard"))
assert(store.BankCarried(carol) == 1)
assert(store.AddPresent(carol, "Standard"))
assert(store.AddPresent(bob, "Standard"))

local finished = store.FinishRound()
assert(finished[1].giftsBanked == 2 and finished[1].coinsBanked == 10 and finished[1].lastBankTime == 2)
assert(finished[2].giftsBanked == 0 and finished[3].giftsBanked == 1)
assert(#store.ClearCarried(bob) == 1 and #store.ClearCarried(carol) == 1)
assert(assert(store.Get(carol)).coins == 5 and assert(store.Get(carol)).carried == 0)
assert(#store.ClearCarried(carol) == 0, "The same records cannot be lost twice")

store.StartRound()
assert(store.AddPresent(carol, "Standard"))
assert(store.BankCarried(carol) == 1)
local nextRound = store.FinishRound()
assert(nextRound[1] == nil and nextRound[2].giftsBanked == 0)
assert(nextRound[3].giftsBanked == 1 and nextRound[3].coinsBanked == 5)
assert(assert(store.Get(carol)).coins == 10)
assert(finished[3].giftsBanked == 1, "Published results remain independent of later rounds")

local function entry(userId, gifts, coins, lastBankTime)
	return {
		userId = userId,
		name = "Player" .. userId,
		giftsBanked = gifts,
		coinsBanked = coins,
		lastBankTime = lastBankTime,
	}
end
local standings = Leaderboard.Build({
	entry(1, 0, 0, 0),
	entry(2, 5, 20, 5),
	entry(3, 5, 10, 1),
	entry(4, 5, 20, 3),
	entry(5, 5, 20, 3),
	entry(6, 6, 6, 9),
	entry(7, 1, 100, 0),
}, topLimit)
assert(#standings.top == 5)
for rank, expected in { 6, 4, 5, 2, 3 } do
	assert(standings.top[rank] == standings.byUserId[expected] and standings.top[rank].rank == rank)
end
assert(standings.byUserId[7].rank == 6 and standings.byUserId[1] == nil)
local empty = Leaderboard.Build({ entry(1, 0, 0, 0) }, topLimit)
assert(#empty.top == 0 and next(empty.byUserId) == nil)

local pending = RespawnTickets.new()
local old = pending.Schedule("marker A", 9)
local oldB = pending.Schedule("marker B", 10)
pending.CancelAll()
local fresh = pending.Schedule("marker A", 9)
assert(not pending.Take("marker A", old) and not pending.Take("marker B", oldB))
assert(pending.Take("marker A", fresh) and not pending.Take("marker A", fresh))
local canceled = pending.Schedule("marker B", 11)
pending.Cancel("marker B")
assert(not pending.Take("marker B", canceled))

print("Round reset, respawn cancellation, and leaderboard tests passed")
