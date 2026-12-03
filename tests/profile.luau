--!strict

local Combat = require("../src/shared/Config/Combat")
local Settings = require("../src/shared/Config/Expedition")
local Persistence = require("../src/shared/Config/Persistence")
local GameConfig = require("../src/shared/Config/GameConfig")
local Inventory = require("../src/shared/Expedition/Inventory")
local ItemCatalog = require("../src/shared/Expedition/ItemCatalog")
local Profile = require("../src/shared/Persistence/Profile")
local SaveQueue = require("../src/shared/Persistence/SaveQueue")
local items = ItemCatalog.Build(Combat.Weapons, Combat.RarityOrder)
local S = Settings :: any
local TTL = Persistence.LOCK_TTL_SECONDS

assert(GameConfig.DATASTORE_NAME == "GGE_Profiles_DEV_v1", "E2 approved for the DEV store only")
assert(GameConfig.DATA_VERSION == Profile.VERSION, "data version matches the profile schema")
assert(table.find(Persistence.FORBIDDEN_PLACE_IDS, 70715757226964), "ASCENSION place is forbidden")

-- A store with UpdateAsync semantics: values are copied in and out, as a DataStore serializes them.
local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = copy(v)
	end
	return out
end
local store: { [string]: any } = {}
local function update(key: string, transform: (any) -> any): ()
	local result = transform(copy(store[key]))
	if result ~= nil then
		store[key] = copy(result)
	end
end
local function acquire(key: string, job: string, now: number): (string, Profile.Profile?)
	local status, owned = "?", nil
	update(key, function(stored)
		local value, result, profile = Profile.Acquire(stored, job, now, TTL, S, items)
		status, owned = result, profile
		return value
	end)
	return status, if owned then copy(owned) else nil
end
local function commit(
	key: string,
	profile: Profile.Profile,
	job: string,
	now: number,
	release: boolean
): string
	local status = "?"
	update(key, function(stored)
		local value, result = Profile.Commit(stored, copy(profile), job, now, release, S, items)
		status = result
		return value
	end)
	return status
end

-- New player: a fresh profile, locked by this server.
local status, a = acquire("Player_1", "A", 1000)
assert(status == "ok" and a, "new profile acquired")
assert(store.Player_1.lock.job == "A" and store.Player_1.version == Profile.VERSION)
assert(Profile.Validate(store.Player_1, S, items))

-- Another server is refused while the lock is fresh, and can take over an abandoned one.
local refused = acquire("Player_1", "B", 1000 + TTL - 1)
assert(refused == "locked", "fresh lock respected")
assert(store.Player_1.lock.job == "A", "refusal writes nothing")

-- The owner saves gameplay changes: coins, a deployed expedition (escrow persists).
local profile = assert(a)
profile.progression.coins = 42
local id = assert(Inventory.Deploy(profile.inventory, S, items))
assert(commit("Player_1", profile, "A", 1010, false) == "ok")
assert(store.Player_1.progression.coins == 42 and store.Player_1.inventory.expedition.active)
assert(store.Player_1.lock.job == "A" and store.Player_1.lock.at == 1010, "autosave refreshes the lock")

-- After a crash (no release), another server takes over once the lock is stale.
local takeover, b = acquire("Player_1", "B", 1010 + TTL)
assert(takeover == "ok" and b and b.inventory.expedition.active, "stale lock taken over, escrow loaded")
-- The loader resolves the interrupted expedition as lost (FORFEIT_ON_LEAVE).
local lost = assert(Inventory.Lose(b.inventory, b.inventory.expedition.id))
assert(next(lost) ~= nil and not b.inventory.expedition.active)
assert(b.progression.coins == 42, "secured coins survive")

-- The old server can no longer write (no duplicate restore of the lost escrow).
local stale = copy(profile)
assert(Inventory.Extract(stale.inventory, id, S), "old server thinks it extracted")
assert(commit("Player_1", stale, "A", 1020 + TTL, false) == "lost lock", "stale server cannot write")
assert(store.Player_1.inventory.expedition.active, "store unchanged by the stale write")

-- The new owner saves and releases on leave; anyone may then acquire.
assert(commit("Player_1", assert(b), "B", 1030 + TTL, true) == "ok")
assert(store.Player_1.lock.job == "", "released")
assert(not store.Player_1.inventory.expedition.active, "resolution persisted")
assert(acquire("Player_1", "C", 1031 + TTL) == "ok", "released profile acquired immediately")

-- The same server re-acquiring its own lock (rejoin) is allowed.
assert(acquire("Player_1", "C", 1032 + TTL) == "ok")

-- Data version 1 (progression only) migrates: coins kept, starter inventory added.
store.Player_2 = { version = 1, coins = 7, ornaments = 2, tree = { stage = 1, ornamentsPlaced = 2 } }
local migrated, m = acquire("Player_2", "A", 2000)
assert(migrated == "ok" and m and m.progression.coins == 7 and m.progression.ornaments == 2)
assert(Inventory.Validate(m.inventory, S, items) and store.Player_2.version == Profile.VERSION)

-- A v2 profile retains its owned equipment, deployed escrow, progression and lock.
local legacy = Profile.New(S)
legacy.version = 2
legacy.inventory.version = 1
legacy.progression.coins = 23
legacy.lock = { job = "legacy-owner", at = 3000 }
local legacyExpedition = assert(Inventory.Deploy(legacy.inventory, S, items))
store.Player_legacy = legacy
assert(acquire("Player_legacy", "new-owner", 3001) == "locked", "migration preserves a fresh lock")
assert(store.Player_legacy.version == 2, "lock refusal leaves the saved version alone")
local upgradedStatus, upgraded = acquire("Player_legacy", "new-owner", 3000 + TTL)
assert(upgradedStatus == "ok" and upgraded)
assert(upgraded.version == Profile.VERSION and upgraded.inventory.version == Settings.INVENTORY_VERSION)
assert(
	upgraded.inventory.expedition.id == legacyExpedition
		and upgraded.inventory.expedition.deployed.NorthStar == 1
)
assert(upgraded.progression.coins == 23 and upgraded.inventory.stash.GingerbreadBreaker == 1)

-- Unreadable data is never overwritten.
store.Player_3 = { version = 9, junk = true }
local unreadable = acquire("Player_3", "A", 3000)
assert(unreadable == "unreadable" and store.Player_3.version == 9 and store.Player_3.junk == true)
assert(commit("Player_3", Profile.New(S), "A", 3001, false) == "unreadable", "no blind save over junk")
assert(store.Player_3.version == 9)

-- An invalid in-memory profile is never written.
local _, d = acquire("Player_4", "A", 4000)
local broken = copy(assert(d))
broken.inventory.stash.Fake = 1
assert(commit("Player_4", broken, "A", 4001, false) == "unreadable")
assert(store.Player_4.inventory.stash.Fake == nil)

-- Distinct owners on a same-server reconnect: an old callback cannot save or release the new lock.
local _, first = acquire("Player_5", "server:session1", 5000)
assert(first)
assert(acquire("Player_5", "server:session2", 5001) == "locked")
assert(commit("Player_5", first, "server:session1", 5002, true) == "ok")
local _, second = acquire("Player_5", "server:session2", 5003)
assert(second)
second.progression.coins = 17
assert(commit("Player_5", second, "server:session2", 5004, false) == "ok")
assert(commit("Player_5", first, "server:session1", 5005, true) == "lost lock")
assert(store.Player_5.progression.coins == 17 and store.Player_5.lock.job == "server:session2")

-- A malformed v2 record must remain byte-for-byte equivalent after a refused load.
local malformed = copy(legacy)
malformed.inventory.stash.Fake = 1
store.Player_bad_legacy = malformed
assert(acquire("Player_bad_legacy", "upgrade", 6000) == "unreadable")
assert(store.Player_bad_legacy == malformed, "refused migration never commits a replacement")

-- Non-default keys survive a release and a same-server reconnect in both stash and escrow.
local _, rarityProfile = acquire("Player_rarity", "server:before", 7000)
local rarity = assert(rarityProfile)
rarity.inventory.stash["NorthStar@Epic"] = 1
rarity.inventory.stash["NorthStar@Legendary"] = 1
assert(Inventory.SetLoadout(rarity.inventory, { "NorthStar@Epic" }, S, items))
local rarityId = assert(Inventory.Deploy(rarity.inventory, S, items))
assert(commit("Player_rarity", rarity, "server:before", 7001, true) == "ok")
local _, rarityReload = acquire("Player_rarity", "server:after", 7002)
local reloaded = assert(rarityReload)
assert(reloaded.inventory.stash["NorthStar@Legendary"] == 1)
assert(reloaded.inventory.expedition.deployed["NorthStar@Epic"] == 1)
assert(Inventory.Equipment(reloaded.inventory, S, items)[1] == "NorthStar@Epic")
assert(commit("Player_rarity", rarity, "server:before", 7003, true) == "lost lock")
assert(Inventory.Recall(reloaded.inventory, rarityId, S))
assert(commit("Player_rarity", reloaded, "server:after", 7004, true) == "ok")
assert(store.Player_rarity.inventory.stash["NorthStar@Epic"] == 1)
assert(store.Player_rarity.inventory.stash["NorthStar@Legendary"] == 1)

-- A slow deploy save must finish before the final release writes extracted loot.
local key = "Player_delayed_save"
local owner = "server:old-session"
local successor = "server:new-session"
local _, loaded = acquire(key, owner, 8000)
local active = assert(loaded)
local expeditionId = assert(Inventory.Deploy(active.inventory, S, items))
local staged = copy(active)
local queue = SaveQueue.New()
assert(SaveQueue.Request(queue, false) and SaveQueue.Take(queue) == false)
assert(Inventory.Find(active.inventory, expeditionId, "NorthStar@Legendary", items))
assert(Inventory.Extract(active.inventory, expeditionId, S))
assert(not Inventory.Extract(active.inventory, expeditionId, S), "duplicate extraction is rejected")
assert(not SaveQueue.Request(queue, false), "extraction queues behind the deployment write")
assert(not SaveQueue.Request(queue, true), "disconnect queues a final release")
assert(acquire(key, successor, 8001) == "locked")
assert(commit(key, staged, owner, 8002, false) == "ok")
SaveQueue.Finish(queue, false, true, false)
assert(store[key].inventory.expedition.active and store[key].inventory.stash["NorthStar@Legendary"] == nil)
assert(SaveQueue.Take(queue) == true, "final release supersedes the queued extraction save")
assert(commit(key, active, owner, 8003, true) == "ok")
SaveQueue.Finish(queue, true, true, false)
assert(SaveQueue.Take(queue) == nil and queue.closed and queue.result)
local rejoined, after = acquire(key, successor, 8004)
assert(rejoined == "ok" and after and not after.inventory.expedition.active)
assert(after.inventory.stash["NorthStar@Legendary"] == 1)
assert(commit(key, staged, owner, 8005, true) == "lost lock")
assert(store[key].inventory.stash["NorthStar@Legendary"] == 1 and store[key].lock.job == successor)

print("profile tests passed")
