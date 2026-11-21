--!strict
-- Tiny tagged logger so Studio Output is easy to filter during tests.

local Log = {}

function Log.info(tag: string, ...: any)
	print(("[GGE:%s]"):format(tag), ...)
end

function Log.warn(tag: string, ...: any)
	warn(("[GGE:%s]"):format(tag), ...)
end

return Log
