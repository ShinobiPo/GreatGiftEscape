--!strict
-- Single list of remote names. The server creates them at startup (Bootstrap); clients wait for them.
-- Clients send INTENTS only; the server validates every argument (type, range, rate, ownership).

local Remotes = {}

Remotes.FOLDER_NAME = "GGERemotes"
Remotes.ROUND_STATE_CHANGED = "RoundStateChanged"
Remotes.ROUND_RESULTS = "RoundResults"
Remotes.GET_PLAYER_STATE = "GetPlayerState"
Remotes.CARRY_CHANGED = "CarryChanged"
Remotes.COINS_CHANGED = "CoinsChanged"
Remotes.NOTICE = "Notice"
Remotes.REQUEST_BANK = "RequestBank"

Remotes.Events = {
	Remotes.ROUND_STATE_CHANGED, -- server -> client: (state: string, secondsLeft: number)
	Remotes.ROUND_RESULTS, -- server -> client: (top: { Entry }?, own: Entry?)
	Remotes.CARRY_CHANGED, -- server -> client: (carried: number, capacity: number)
	Remotes.COINS_CHANGED, -- server -> client: (coins: number)
	Remotes.NOTICE, -- server -> client: (kind: string, text: string)
	Remotes.REQUEST_BANK, -- client -> server: () intent to bank at the sleigh
}

Remotes.Functions = {
	Remotes.GET_PLAYER_STATE, -- client -> server: () -> { coins, carried, capacity }
}

return Remotes
