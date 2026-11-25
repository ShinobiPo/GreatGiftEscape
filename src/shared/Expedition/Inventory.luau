--!strict
-- Pure inventory and expedition transactions (no Instances, no yields; unit-tested in tests/inventory.luau).
--
-- A record owns a stash (secured items), a loadout (keys to take out) and the current expedition:
--   home      → Deploy moves one of each loadout item from the stash into escrow (`deployed`).
--   deployed  → Find adds unsecured items; Extract moves deployed + found into the stash;
--               Lose forfeits both; Recall returns deployed and drops found.
-- Every expedition has an id. Server callbacks pass the id they captured, so a late or repeated event
-- (second Died, a Died after extraction, a double extraction) cannot pay out or wipe twice.

export type Counts = { [string]: number }
export type Record = {
	version: number,
	stash: Counts,
	loadout: { string },
	expedition: { id: number, active: boolean, deployed: Counts, found: Counts },
	recoveryKits: number,
}
export type Settings = {
	INVENTORY_VERSION: number,
	LOADOUT_SLOTS: number,
	MAX_STACK: number,
	STARTER_STASH: Counts,
	STARTER_LOADOUT: { string },
	RECOVERY_ITEM: string,
}

local Inventory = {}

local function isCount(value: unknown): boolean
	return type(value) == "number" and value >= 0 and value < math.huge and value % 1 == 0
end

local function copy(counts: Counts): Counts
	local out = {}
	for key, count in counts do
		if count > 0 then
			out[key] = count
		end
	end
	return out
end

local function add(into: Counts, from: Counts, cap: number)
	for key, count in from do
		into[key] = math.min((into[key] or 0) + count, cap)
	end
end

function Inventory.New(settings: Settings): Record
	return {
		version = settings.INVENTORY_VERSION,
		stash = copy(settings.STARTER_STASH),
		loadout = table.clone(settings.STARTER_LOADOUT),
		expedition = { id = 0, active = false, deployed = {}, found = {} },
		recoveryKits = 0,
	}
end

local function validCounts(value: unknown, items: { [string]: any }): boolean
	if type(value) ~= "table" or getmetatable(value :: any) ~= nil then
		return false
	end
	for key, count in value :: { [unknown]: unknown } do
		if type(key) ~= "string" or items[key] == nil or not isCount(count) then
			return false
		end
	end
	return true
end

-- Strict shape check for a stored record; `items` is the catalogue of valid keys.
function Inventory.Validate(record: unknown, settings: Settings, items: { [string]: any }): boolean
	if type(record) ~= "table" then
		return false
	end
	local r = record :: { [string]: any }
	local expedition = r.expedition
	if
		r.version ~= settings.INVENTORY_VERSION
		or not validCounts(r.stash, items)
		or type(r.loadout) ~= "table"
		or #r.loadout > settings.LOADOUT_SLOTS
		or not isCount(r.recoveryKits)
		or type(expedition) ~= "table"
		or not isCount(expedition.id)
		or type(expedition.active) ~= "boolean"
		or not validCounts(expedition.deployed, items)
		or not validCounts(expedition.found, items)
	then
		return false
	end
	for _, key in r.loadout do
		if type(key) ~= "string" or items[key] == nil then
			return false
		end
	end
	return true
end

-- Load path: a valid record is kept; a missing record (new player, or data version 1 which had no
-- inventory) becomes the starter record. Inventory v1 → v2 (per-item rarity): v1 keys are plain weapon
-- keys, which v2 reads as each blaster's default rarity, so only the version changes; the result must
-- still validate. Anything else is rejected so callers never overwrite data.
function Inventory.Migrate(record: unknown, settings: Settings, items: { [string]: any }): Record?
	if record == nil then
		return Inventory.New(settings)
	end
	if Inventory.Validate(record, settings, items) then
		return record :: Record
	end
	if type(record) == "table" and (record :: any).version == 1 and settings.INVENTORY_VERSION == 2 then
		local upgraded = table.clone(record :: any)
		upgraded.version = 2
		if Inventory.Validate(upgraded, settings, items) then
			return upgraded :: Record
		end
	end
	return nil
end

-- Loadout keys: one rarity per weapon, known, at most LOADOUT_SLOTS, owned in the stash. Only while home.
function Inventory.SetLoadout(
	record: Record,
	keys: unknown,
	settings: Settings,
	items: { [string]: any }
): (boolean, string?)
	if record.expedition.active then
		return false, "deployed"
	end
	if type(keys) ~= "table" or getmetatable(keys :: any) ~= nil then
		return false, "shape"
	end
	local list = keys :: { [unknown]: unknown }
	local count = 0
	for _ in list do
		count += 1
	end
	if count > settings.LOADOUT_SLOTS then
		return false, "slots"
	end
	local seen = {}
	local loadout = {}
	for index = 1, count do
		local key = list[index]
		if type(key) ~= "string" or items[key] == nil then
			return false, "item"
		end
		local weapon = items[key].weapon
		if seen[weapon] then
			return false, "duplicate"
		end
		if (record.stash[key] or 0) < 1 then
			return false, "not owned"
		end
		seen[weapon] = true
		loadout[index] = key
	end
	record.loadout = loadout
	return true, nil
end

-- Add one carried or owned stack per hotbar weapon. Honor existing picks first, then
-- use stable stack order for fallback items and finds.
local function appendEquipment(
	out: { string },
	seen: { [string]: boolean },
	counts: Counts,
	preferred: { string },
	items: { [string]: any }
)
	local remaining = {}
	for key, count in counts do
		if count > 0 then
			table.insert(remaining, key)
		end
	end
	table.sort(remaining)
	for _, keys in { preferred, remaining } do
		for _, key in keys do
			local entry = items[key]
			if entry and (counts[key] or 0) > 0 and not seen[entry.weapon] then
				seen[entry.weapon] = true
				table.insert(out, key)
			end
		end
	end
end

local function usable(record: Record, settings: Settings, items: { [string]: any }): { string }
	local out, seen = {}, {}
	for _, key in record.loadout do
		local entry = items[key]
		if entry and (record.stash[key] or 0) > 0 and not seen[entry.weapon] then
			seen[entry.weapon] = true
			table.insert(out, key)
		end
	end
	if #out == 0 then
		appendEquipment(out, seen, record.stash, {}, items)
	end
	while #out > settings.LOADOUT_SLOTS do
		table.remove(out)
	end
	return out
end

-- A field find of a type already in hand stays in escrow and can be equipped after extraction.
function Inventory.Equipment(record: Record, settings: Settings, items: { [string]: any }): { string }
	if record.expedition.active then
		local out, seen = {}, {}
		appendEquipment(out, seen, record.expedition.deployed, record.loadout, items)
		appendEquipment(out, seen, record.expedition.found, {}, items)
		return out
	end
	local out = usable(record, settings, items)
	if #out == 0 then
		table.insert(out, settings.RECOVERY_ITEM) -- issued by Deploy as a recovery kit if still empty
	end
	return out
end

-- Starts an expedition: escrows one of each usable loadout item. A player who owns no blaster at all
-- receives a recovery kit first. Returns the expedition id, or nil if already deployed.
function Inventory.Deploy(record: Record, settings: Settings, items: { [string]: any }): (number?, Counts?)
	if record.expedition.active then
		return nil, nil
	end
	local deployed: Counts = {}
	for _, key in usable(record, settings, items) do
		record.stash[key] -= 1
		deployed[key] = 1
	end
	if next(deployed) == nil then
		deployed[settings.RECOVERY_ITEM] = 1
		record.recoveryKits += 1
		if
			not table.find(record.loadout, settings.RECOVERY_ITEM)
			and #record.loadout < settings.LOADOUT_SLOTS
		then
			table.insert(record.loadout, settings.RECOVERY_ITEM)
		end
	end
	for key, count in record.stash do
		if count <= 0 then
			record.stash[key] = nil
		end
	end
	local id = record.expedition.id + 1
	record.expedition = { id = id, active = true, deployed = deployed, found = {} }
	return id, table.clone(deployed)
end

function Inventory.Find(record: Record, id: number, key: string, items: { [string]: any }): boolean
	local expedition = record.expedition
	if not expedition.active or expedition.id ~= id or items[key] == nil then
		return false
	end
	expedition.found[key] = (expedition.found[key] or 0) + 1
	return true
end

-- Successful server-validated extraction: everything carried is secured.
function Inventory.Extract(record: Record, id: number, settings: Settings): Counts?
	local expedition = record.expedition
	if not expedition.active or expedition.id ~= id then
		return nil
	end
	local secured = copy(expedition.deployed)
	add(secured, expedition.found, math.huge)
	add(record.stash, secured, settings.MAX_STACK)
	record.expedition = { id = id, active = false, deployed = {}, found = {} }
	return secured
end

-- Elimination (or leaving while deployed): deployed and found equipment is gone.
function Inventory.Lose(record: Record, id: number): Counts?
	local expedition = record.expedition
	if not expedition.active or expedition.id ~= id then
		return nil
	end
	local lost = copy(expedition.deployed)
	add(lost, expedition.found, math.huge)
	record.expedition = { id = id, active = false, deployed = {}, found = {} }
	return lost
end

-- Round end while alive: deployed equipment returns; unsecured finds are dropped.
function Inventory.Recall(record: Record, id: number, settings: Settings): (Counts?, Counts?)
	local expedition = record.expedition
	if not expedition.active or expedition.id ~= id then
		return nil, nil
	end
	local returned = copy(expedition.deployed)
	local dropped = copy(expedition.found)
	add(record.stash, returned, settings.MAX_STACK)
	record.expedition = { id = id, active = false, deployed = {}, found = {} }
	return returned, dropped
end

-- Total owned anywhere (stash + escrow + found); used by conservation tests and audits.
function Inventory.Total(record: Record, key: string): number
	local e = record.expedition
	return (record.stash[key] or 0) + (e.deployed[key] or 0) + (e.found[key] or 0)
end

-- Plain snapshot for the client (never a live reference).
function Inventory.Snapshot(record: Record): { [string]: any }
	return {
		stash = copy(record.stash),
		loadout = table.clone(record.loadout),
		active = record.expedition.active,
		deployed = copy(record.expedition.deployed),
		found = copy(record.expedition.found),
	}
end

return Inventory
