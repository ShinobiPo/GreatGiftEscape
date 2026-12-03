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
Remotes.COMBAT_FIRE = "CombatFire"
Remotes.REQUEST_RELOAD = "RequestReload"
Remotes.REQUEST_STANCE = "RequestStance"
Remotes.COMBAT_SHOT = "CombatShot"
Remotes.REQUEST_BANK = "RequestBank"
Remotes.REQUEST_EXTRACT = "RequestExtract"
Remotes.PURCHASE_SHIELD = "PurchaseShield"
Remotes.SHIELD_CHANGED = "ShieldChanged"

Remotes.EXTRACTION_CHANGED = "ExtractionChanged"
Remotes.DANGER_CHANGED = "DangerChanged"
Remotes.REWARD_GRANTED = "RewardGranted"
Remotes.TREE_CHANGED = "TreeChanged"
Remotes.INVENTORY_CHANGED = "InventoryChanged"
Remotes.SET_LOADOUT = "SetLoadout"
Remotes.GET_INVENTORY = "GetInventory"

Remotes.Events = {
	Remotes.COMBAT_FIRE, -- client -> server: (unit direction: Vector3)
	Remotes.REQUEST_RELOAD, -- client -> server: () manual reload of the equipped blaster
	Remotes.REQUEST_STANCE, -- client -> server: ("none" | "sprint" | "crouch")
	Remotes.COMBAT_SHOT, -- server -> client: shooter, visual profile, origin, endpoints, confirmed hit, hitKind?,
	-- hits? (v2, appended: { { target: Model, damage: number, kind: "health" | "shield" | "break" } })
	Remotes.ROUND_STATE_CHANGED, -- server -> client: (state: string, secondsLeft: number)
	Remotes.ROUND_RESULTS, -- server -> client: (top: { Entry }?, own: Entry?)
	Remotes.CARRY_CHANGED, -- server -> client: (carried: number, capacity: number)
	Remotes.COINS_CHANGED, -- server -> client: (coins: number)
	Remotes.NOTICE, -- server -> client: (kind: string, text: string)
	Remotes.REQUEST_BANK, -- client -> server: () intent to bank at the sleigh
	Remotes.REQUEST_EXTRACT, -- client -> server: () intent to start extraction
	Remotes.PURCHASE_SHIELD, -- client -> server: (tierId: string) intent to buy a shield at the Outpost
	Remotes.SHIELD_CHANGED, -- server -> client: (tierId: string?, capacity: number, max: number, event: string)
	Remotes.EXTRACTION_CHANGED, -- server -> client: (activePointId: string?, state: string, progress: number?)
	Remotes.DANGER_CHANGED, -- server -> client: (level: string)
	Remotes.REWARD_GRANTED, -- server -> client: (tier: string, coins: number, ornaments: number)
	Remotes.TREE_CHANGED, -- server -> client: (ownerUserId: number, stage: number)
	Remotes.INVENTORY_CHANGED, -- server -> client: (snapshot: { stash, loadout, active, deployed, found })
	Remotes.SET_LOADOUT, -- client -> server: (keys: { string }) intent, validated against owned items
}

Remotes.Functions = {
	Remotes.GET_PLAYER_STATE, -- client -> server: () -> { coins, carried, capacity }
	Remotes.GET_INVENTORY, -- client -> server: () -> inventory snapshot
}

return Remotes
