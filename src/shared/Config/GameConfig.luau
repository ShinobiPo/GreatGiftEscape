--!strict
-- The Great Gift Escape: shared, tunable game settings (no secrets, no player data).
-- Server code is authoritative; clients may read these values for display only.

local GameConfig = {}

GameConfig.GAME_NAME = "The Great Gift Escape"

-- DataStore: dev store only. This experience has its own universe, so it never shares
-- DataStores with ASCENSION. Bump DATA_VERSION only with a migration plan (see docs/Data_Schema.md).
GameConfig.DATASTORE_NAME = "GGE_Profiles_DEV_v1"
GameConfig.DATA_VERSION = 3 -- profile { progression v1, inventory v2 (per-item rarity), lock } (docs/Data_Schema.md)

-- Studio resolves ModuleScripts in the Rojo tree. Luau CLI resolves sibling files.
-- Selene 0.27 models Roblox require and rejects the CLI-only string paths.
-- selene: allow(incorrect_standard_library_use)
do
	GameConfig.Round = if script then require(script.Parent.Round) else require("./Round")
	GameConfig.Hud = if script then require(script.Parent.Hud) else require("./Hud")
	GameConfig.Presents = if script then require(script.Parent.Presents) else require("./Presents")
	GameConfig.PlayerState = if script then require(script.Parent.PlayerState) else require("./PlayerState")
	GameConfig.Movement = if script then require(script.Parent.Movement) else require("./Movement")
	GameConfig.Carry = if script then require(script.Parent.Carry) else require("./Carry")
	GameConfig.CharacterCollision = if script
		then require(script.Parent.CharacterCollision)
		else require("./CharacterCollision")
	GameConfig.Villain = if script then require(script.Parent.Villain) else require("./Villain")
	GameConfig.Sleigh = if script then require(script.Parent.Sleigh) else require("./Sleigh")
	GameConfig.Extraction = if script then require(script.Parent.Extraction) else require("./Extraction")
	GameConfig.Outpost = if script then require(script.Parent.Outpost) else require("./Outpost")
	GameConfig.Rewards = if script then require(script.Parent.Rewards) else require("./Rewards")
	GameConfig.Danger = if script then require(script.Parent.Danger) else require("./Danger")
	GameConfig.Catch = if script then require(script.Parent.Catch) else require("./Catch")
end

return GameConfig
