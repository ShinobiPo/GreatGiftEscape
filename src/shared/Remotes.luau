--!strict
-- Single list of remote names. The server creates them at startup (Bootstrap); clients wait for them.
-- Clients send INTENTS only; the server validates every argument (type, range, rate, ownership).

local Remotes = {}

Remotes.FOLDER_NAME = "GGERemotes"
Remotes.GET_PLAYER_STATE = "GetPlayerState"

Remotes.Events = {
	"RoundStateChanged", -- server -> client: (state: string, secondsLeft: number)
	"CarryChanged", -- server -> client: (carried: number, capacity: number)
	"CoinsChanged", -- server -> client: (coins: number)
	"Notice", -- server -> client: (kind: string, text: string)
	"RequestBank", -- client -> server: () intent to bank at the sleigh
}

Remotes.Functions = {
	Remotes.GET_PLAYER_STATE, -- client -> server: () -> { coins, carried, capacity }
}

return Remotes
