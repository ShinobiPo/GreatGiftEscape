--!strict

export type Record = {
	version: number,
	coins: number,
	ornaments: number,
	tree: {
		stage: number,
		ornamentsPlaced: number,
	},
}

local VERSION = 1
local ProgressionState = {}

function ProgressionState.New(): Record
	return {
		version = VERSION,
		coins = 0,
		ornaments = 0,
		tree = { stage = 0, ornamentsPlaced = 0 },
	}
end

local function isCounter(value: unknown): boolean
	return type(value) == "number" and value >= 0 and value < math.huge and value % 1 == 0
end

local function hasFields(value: { [string]: unknown }, count: number): boolean
	if getmetatable(value) ~= nil then
		return false
	end
	for _ in value do
		count -= 1
	end
	return count == 0
end

function ProgressionState.Validate(record: unknown): boolean
	if type(record) ~= "table" then
		return false
	end

	local fields = record :: { [string]: unknown }
	if not hasFields(fields, 4) or fields.version ~= VERSION then
		return false
	end

	local tree = fields.tree
	if type(tree) ~= "table" then
		return false
	end

	local treeFields = tree :: { [string]: unknown }
	return hasFields(treeFields, 2)
		and isCounter(treeFields.stage)
		and isCounter(treeFields.ornamentsPlaced)
		and isCounter(fields.coins)
		and isCounter(fields.ornaments)
end

-- A later schema can migrate earlier versions here before validating the result.
function ProgressionState.Migrate(record: unknown): Record?
	if ProgressionState.Validate(record) then
		return record :: Record
	end
	return nil
end

return ProgressionState
