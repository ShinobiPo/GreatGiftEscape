--!strict
-- Profile v3: the saved shape and its pure transforms (no Instances, no yields; tests/profile.luau).
--
--   { version = 3, progression = <ProgressionState v1>, inventory = <Inventory v2>,
--     lock = { job = string, at = number } }        -- job "" = unlocked
--
-- Every DataStore write goes through UpdateAsync with one of these transforms, so the decision is made
-- against the latest stored value: Acquire refuses a fresh lock held by another server and never
-- replaces data it cannot read; Commit refuses to write unless this server still holds the lock.

-- Studio uses ModuleScripts; the relative string paths are for the Luau CLI.
-- selene: allow(incorrect_standard_library_use)
local ProgressionState = if script
	then require(script.Parent.Parent.Progression.ProgressionState)
	else require("../Progression/ProgressionState")
-- selene: allow(incorrect_standard_library_use)
local Inventory = if script
	then require(script.Parent.Parent.Expedition.Inventory)
	else require("../Expedition/Inventory")

export type Lock = { job: string, at: number }
export type Profile = {
	version: number,
	progression: ProgressionState.Record,
	inventory: Inventory.Record,
	lock: Lock,
}

local VERSION = 3
local Profile = {}
Profile.VERSION = VERSION

function Profile.New(settings: Inventory.Settings): Profile
	return {
		version = VERSION,
		progression = ProgressionState.New(),
		inventory = Inventory.New(settings),
		lock = { job = "", at = 0 },
	}
end

local function validLock(lock: unknown): boolean
	if type(lock) ~= "table" then
		return false
	end
	local l = lock :: { [string]: unknown }
	return type(l.job) == "string" and type(l.at) == "number" and l.at == l.at
end

function Profile.Validate(value: unknown, settings: Inventory.Settings, items: { [string]: any }): boolean
	if type(value) ~= "table" then
		return false
	end
	local v = value :: { [string]: unknown }
	return v.version == VERSION
		and ProgressionState.Validate(v.progression)
		and Inventory.Validate(v.inventory, settings, items)
		and validLock(v.lock)
end

-- nil (new player) → new profile; a data version 1 progression record → wrapped with a starter
-- inventory; a v2 profile → v3 with its inventory migrated (v1 → v2, per-item rarity) and its lock kept;
-- a valid v3 profile → itself. Anything else → nil: callers must not overwrite it.
function Profile.Migrate(value: unknown, settings: Inventory.Settings, items: { [string]: any }): Profile?
	if value == nil then
		return Profile.New(settings)
	end
	if Profile.Validate(value, settings, items) then
		return value :: Profile
	end
	if type(value) == "table" and (value :: any).version == 2 then
		local v = value :: { [string]: any }
		local inventory = Inventory.Migrate(v.inventory, settings, items)
		if inventory and ProgressionState.Validate(v.progression) and validLock(v.lock) then
			return { version = VERSION, progression = v.progression, inventory = inventory, lock = v.lock }
		end
		return nil
	end
	local progression = ProgressionState.Migrate(value)
	if progression then
		local profile = Profile.New(settings)
		profile.progression = progression
		return profile
	end
	return nil
end

export type AcquireStatus = "ok" | "locked" | "unreadable"

-- UpdateAsync transform for loading. Returns the value to write (or nil to abort), a status, and the
-- profile this server now owns.
function Profile.Acquire(
	stored: unknown,
	job: string,
	now: number,
	ttl: number,
	settings: Inventory.Settings,
	items: { [string]: any }
): (Profile?, AcquireStatus, Profile?)
	local profile = Profile.Migrate(stored, settings, items)
	if not profile then
		return nil, "unreadable", nil
	end
	local lock = profile.lock
	if lock.job ~= "" and lock.job ~= job and now - lock.at < ttl then
		return nil, "locked", nil
	end
	profile.lock = { job = job, at = now }
	return profile, "ok", profile
end

export type CommitStatus = "ok" | "lost lock" | "unreadable"

-- UpdateAsync transform for saving: writes `profile`'s data only while `job` still holds the lock;
-- `release` unlocks (leaving the server or shutting down).
function Profile.Commit(
	stored: unknown,
	profile: Profile,
	job: string,
	now: number,
	release: boolean,
	settings: Inventory.Settings,
	items: { [string]: any }
): (Profile?, CommitStatus)
	if not Profile.Validate(stored, settings, items) then
		return nil, "unreadable"
	end
	local current = stored :: Profile
	if current.lock.job ~= job then
		return nil, "lost lock"
	end
	if not Profile.Validate(profile, settings, items) then
		return nil, "unreadable"
	end
	return {
		version = VERSION,
		progression = profile.progression,
		inventory = profile.inventory,
		lock = { job = if release then "" else job, at = now },
	},
		"ok"
end

return Profile
