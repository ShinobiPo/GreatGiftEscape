--!strict
local Sleigh = {
	BANK_RANGE = 12,
	BANK_TOLERANCE = 2,
	BANK_REQUESTS_PER_SECOND = 4,
	REJECTION_LOG_INTERVAL = 1,
	ESCAPE_REQUIRED = false, -- M1: banking only; escape-before-timer bonus arrives in M1.5
}

return Sleigh
