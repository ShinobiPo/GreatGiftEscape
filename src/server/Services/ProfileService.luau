--!strict
-- Saved player profiles (E2, owner-approved for the DEV store "GGE_Profiles_DEV_v1" only).
--
-- Load: UpdateAsync + Profile.Acquire takes a session lock (a fresh lock held by another server is
-- respected; an abandoned one older than LOCK_TTL is taken over). Data that cannot be read is never
-- overwritten: the player gets a temporary profile that is not saved.
-- Save: UpdateAsync + Profile.Commit writes only while this server holds the lock (on demand, every
-- AUTOSAVE_SECONDS, on leave with release, and at shutdown).
-- Where DataStores are unavailable (an unpublished Studio file), the same transforms run against an
-- in-memory store so the flow stays identical; the log says so and nothing persists.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Combat = require(Shared.Config.Combat)
local ItemCatalog = require(Shared.Expedition.ItemCatalog)
local Expedition = require(Shared.Config.Expedition)
local config = require(Shared.Config.Persistence)
local Profile = require(Shared.Persistence.Profile)
local SaveQueue = require(Shared.Persistence.SaveQueue)
local Remotes = require(Shared.Remotes)
local Log = require(Shared.Util.Log)

local ProfileService = {}

type Profile = Profile.Profile
type Backend = {
	name: string,
	update: (key: string, transform: (unknown) -> unknown?) -> (boolean, string?),
}
type Session = {
	profile: Profile,
	saveable: boolean,
	loaded: boolean,
	queue: SaveQueue.State,
	coins: boolean,
	owner: string,
}

local S = Expedition :: any
-- Valid inventory keys: every blaster at every rarity (per-item rarity, inventory v2).
local items = ItemCatalog.Build(Combat.Weapons, Combat.RarityOrder)
local job = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false)
local sessions: { [Player]: Session } = {}
local waiters: { [Player]: { thread } } = {}
local backend: Backend
local shuttingDown = false
local loading: { [Player]: boolean } = {}
local data: any = nil
local expedition: any = nil
local coinsChanged: RemoteEvent? = nil

local function copy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value :: any do
		out[k] = copy(v)
	end
	return out :: any
end

-- In-memory stand-in with UpdateAsync semantics (values are copied, as a DataStore serializes them).
local function memoryBackend(): Backend
	local values: { [string]: unknown } = {}
	return {
		name = "memory",
		update = function(key: string, transform: (unknown) -> unknown?): (boolean, string?)
			local result = transform(copy(values[key]))
			if result ~= nil then
				values[key] = copy(result)
			end
			return true, nil
		end,
	}
end

local function dataStoreBackend(store: DataStore): Backend
	return {
		name = "datastore",
		update = function(key: string, transform: (unknown) -> unknown?): (boolean, string?)
			local ok, err = pcall(function()
				store:UpdateAsync(key, function(stored: unknown)
					return transform(stored)
				end)
			end)
			return ok, if ok then nil else tostring(err)
		end,
	}
end

local function chooseBackend(): Backend
	if table.find(config.FORBIDDEN_PLACE_IDS, game.PlaceId) then
		error("ProfileService: refusing to run in a forbidden place")
	end
	assert(GameConfig.DATASTORE_NAME == "GGE_Profiles_DEV_v1", "E2 is approved for the DEV store only")
	if not config.ENABLED then
		return memoryBackend()
	end
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(GameConfig.DATASTORE_NAME)
	end)
	if ok and store then
		-- Probe once: unpublished Studio files and disabled API access fail here.
		local probe = pcall(function()
			store:GetAsync("__probe")
		end)
		if probe then
			return dataStoreBackend(store)
		end
	end
	if game.PlaceId == 0 then
		Log.info("ProfileService", "Using the in-memory store for an unpublished Studio place")
		return memoryBackend()
	end
	return {
		name = "unavailable",
		update = function()
			return false, "DataStore unavailable"
		end,
	}
end

local function keyOf(player: Player): string
	return config.KEY_PREFIX .. player.UserId
end

local function wake(player: Player)
	local list = waiters[player]
	waiters[player] = nil
	if list then
		for _, thread in list do
			task.spawn(thread)
		end
	end
end

-- The live profile once loaded (temporary and unsaved if the stored data could not be read).
function ProfileService.Get(player: Player): Profile?
	local session = sessions[player]
	return if session and session.loaded then session.profile else nil
end

-- Yields until the player's profile is loaded (or the player leaves).
function ProfileService.Wait(player: Player): Profile?
	local session = sessions[player]
	if session and session.loaded then
		return session.profile
	end
	if player.Parent ~= Players then
		return nil
	end
	waiters[player] = waiters[player] or {}
	table.insert(waiters[player], coroutine.running())
	coroutine.yield()
	return ProfileService.Get(player)
end

local function capture(player: Player, session: Session)
	-- Secured coins live in the session state; copy them into the profile before writing.
	-- Only after the saved balance was restored into the session, so a save can never write 0 over it.
	local state = data and data.Get(player)
	if state and session.coins then
		session.profile.progression.coins = state.coins
	end
end

-- Called by DataService just before it drops the player's session (coins are still readable).
function ProfileService.Capture(player: Player)
	local session = sessions[player]
	if session and session.loaded then
		capture(player, session)
	end
end

-- One drain owner per loaded session. A save requested during a write queues a fresh snapshot;
-- release waits for the drain and is the final write. Never overlap same-session UpdateAsync calls.
function ProfileService.Save(player: Player, reason: string, release: boolean?, awaitWrite: boolean?): boolean
	local session = sessions[player]
	if not session or not session.saveable or (not release and (not session.loaded or shuttingDown)) then
		return false
	end
	local queue = session.queue
	if not SaveQueue.Request(queue, release == true) then
		if release or awaitWrite then
			while queue.running do
				task.wait()
			end
			return queue.result and (if release then queue.closed else not queue.closing)
		end
		return false -- queued, not yet persisted
	end

	local nextRelease = SaveQueue.Take(queue)
	while nextRelease ~= nil do
		local final = nextRelease
		capture(player, session)
		local snapshot = copy(session.profile)
		local status = "?"
		local err: string? = nil
		local success, terminal = false, false
		for attempt = 1, config.SAVE_ATTEMPTS do
			status = "?"
			local ok, failure = backend.update(keyOf(player), function(stored: unknown)
				local value, result =
					Profile.Commit(stored, snapshot, session.owner, os.time(), final, S, items)
				status = result
				return value
			end)
			err = failure
			success = ok and status == "ok"
			terminal = ok and (status == "lost lock" or status == "unreadable")
			if success or terminal then
				break
			end
			if attempt < config.SAVE_ATTEMPTS then
				task.wait(config.SAVE_RETRY_SECONDS * 2 ^ (attempt - 1))
			end
		end
		if not success then
			Log.info(
				"ProfileService",
				string.format("save %s for %d failed: %s", reason, player.UserId, err or status)
			)
		else
			Log.info(
				"ProfileService",
				string.format("saved %d (%s)%s", player.UserId, reason, if final then ", released" else "")
			)
		end
		if final or terminal then
			session.saveable = false
		end
		if not final and player.Parent == Players then
			player:SetAttribute(
				"GGEProfileStatus",
				if terminal then "temporary" elseif success then backend.name else "retrying"
			)
		end
		SaveQueue.Finish(queue, final, success, terminal)
		nextRelease = SaveQueue.Take(queue)
	end
	return queue.result and (release == true or not queue.closing)
end

-- Fire-and-forget save for gameplay events (extraction, deploy, elimination, loadout).
function ProfileService.SaveSoon(player: Player, reason: string)
	task.spawn(ProfileService.Save, player, reason, false)
end

local function load(player: Player)
	if loading[player] or sessions[player] or shuttingDown then
		return
	end
	loading[player] = true
	player:SetAttribute("GGEProfileStatus", "loading")
	local key = keyOf(player)
	-- A rejoin on the same server is a different lock owner; stale callbacks cannot write for it.
	local owner = job .. ":" .. HttpService:GenerateGUID(false)
	local profile: Profile? = nil
	local status = "?"
	for attempt = 1, config.LOAD_ATTEMPTS do
		status = "?"
		local ok, err = backend.update(key, function(stored: unknown)
			local value, result, owned =
				Profile.Acquire(stored, owner, os.time(), config.LOCK_TTL_SECONDS, S, items)
			status, profile = result, owned
			return value
		end)
		if ok and status == "ok" then
			break
		end
		Log.info(
			"ProfileService",
			string.format(
				"load %d attempt %d: %s",
				player.UserId,
				attempt,
				if ok then status else tostring(err)
			)
		)
		profile = nil
		if status == "unreadable" or player.Parent ~= Players or shuttingDown then
			break
		end
		if attempt < config.LOAD_ATTEMPTS then
			task.wait(config.LOAD_RETRY_SECONDS)
		end
	end
	if player.Parent ~= Players or shuttingDown then
		-- A player can leave while UpdateAsync yields. Release only this load's acquired lock.
		for attempt = 1, config.SAVE_ATTEMPTS do
			local ok = backend.update(key, function(stored: unknown)
				if not Profile.Validate(stored, S, items) then
					return nil
				end
				local current = stored :: Profile
				if current.lock.job ~= owner then
					return nil
				end
				local value = Profile.Commit(current, current, owner, os.time(), true, S, items)
				return value
			end)
			if ok then
				break
			end
			if attempt < config.SAVE_ATTEMPTS then
				task.wait(config.SAVE_RETRY_SECONDS * 2 ^ (attempt - 1))
			end
		end
		loading[player] = nil
		wake(player)
		return
	end
	local session: Session
	if profile then
		session = {
			profile = copy(profile),
			saveable = true,
			loaded = false,
			queue = SaveQueue.New(),
			coins = false,
			owner = owner,
		}
		Log.info("ProfileService", string.format("loaded %d from %s", player.UserId, backend.name))
	else
		-- Locked elsewhere, unreadable or unavailable: play on a temporary profile that is never saved.
		session = {
			profile = Profile.New(S),
			saveable = false,
			loaded = false,
			queue = SaveQueue.New(),
			coins = false,
			owner = owner,
		}
		Log.info(
			"ProfileService",
			string.format("temporary profile for %d (%s); not saved", player.UserId, status)
		)
	end
	sessions[player] = session
	-- Restore secured coins into the gameplay session (added, so coins banked meanwhile are kept).
	if data then
		local deadline = os.clock() + 10
		while not data.Get(player) and player.Parent == Players and os.clock() < deadline do
			task.wait(0.1)
		end
		local balance = if session.saveable
				and player.Parent == Players
				and not shuttingDown
			then data.AddCoins(player, session.profile.progression.coins)
			else nil
		session.coins = balance ~= nil
		if balance and coinsChanged and player.Parent == Players then
			coinsChanged:FireClient(player, balance)
		end
	end
	if sessions[player] == session and player.Parent == Players and not shuttingDown then
		session.loaded = true
		player:SetAttribute("GGEProfileStatus", if session.saveable then backend.name else "temporary")
	end
	loading[player] = nil
	wake(player)
end

function ProfileService.CanSave(player: Player): boolean
	local session = sessions[player]
	return not shuttingDown
		and session ~= nil
		and session.loaded
		and session.saveable
		and not session.queue.closing
end

-- Final save with lock release; the caller (ExpeditionService) resolves the expedition first.
function ProfileService.Release(player: Player)
	ProfileService.Save(player, "leave", true)
	sessions[player] = nil
	wake(player)
end

function ProfileService.Init(services: { [string]: any })
	data = services.DataService
	expedition = services.ExpeditionService
	backend = chooseBackend()
end

function ProfileService.Start()
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME)
	coinsChanged = folder:WaitForChild(Remotes.COINS_CHANGED) :: RemoteEvent
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	task.spawn(function()
		while true do
			task.wait(config.AUTOSAVE_SECONDS)
			for player in sessions do
				task.spawn(ProfileService.Save, player, "autosave", false)
			end
		end
	end)
	game:BindToClose(function()
		shuttingDown = true
		if expedition then
			expedition.CancelPendingDeployments()
		end
		local pending = 0
		for player in sessions do
			pending += 1
			task.spawn(function()
				ProfileService.Save(player, "shutdown", true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + config.SHUTDOWN_SECONDS
		while (pending > 0 or next(loading) ~= nil) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return ProfileService
