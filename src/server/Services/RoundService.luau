--!strict
-- RoundService: Intermission -> Round -> Results loop, round timer, banking at the sleigh, reset.
local RoundService = {}

export type RoundState = "Intermission" | "Round" | "Results"

function RoundService.Init(_services: { [string]: any }) end

-- TODO(M1): run the state loop with GameConfig.Round timings; fire RoundStateChanged each second.
function RoundService.Start() end

return RoundService
