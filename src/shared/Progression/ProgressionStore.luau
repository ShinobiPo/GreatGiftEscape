--!strict

-- Studio uses a ModuleScript. The relative string path is for Luau CLI.
-- selene: allow(incorrect_standard_library_use)
local ProgressionState = if script
	then require(script.Parent.ProgressionState)
	else require("./ProgressionState")

type Record = typeof(ProgressionState.New())

export type ProgressionStore = {
	Load: (userId: number) -> Record,
	Save: (userId: number, record: Record) -> (),
}

local ProgressionStore = {}

local function copyRecord(record: Record): Record
	return {
		version = record.version,
		coins = record.coins,
		ornaments = record.ornaments,
		tree = table.clone(record.tree),
	}
end

-- Each store owns one session's records. Load returns an independent snapshot or new defaults.
function ProgressionStore.NewInMemory(): ProgressionStore
	local records: { [number]: Record } = {}

	return {
		Load = function(userId: number): Record
			local record = records[userId]
			return if record then copyRecord(record) else ProgressionState.New()
		end,
		Save = function(userId: number, record: Record)
			assert(ProgressionState.Validate(record), "Invalid progression record")
			records[userId] = copyRecord(record)
		end,
	}
end

return ProgressionStore
