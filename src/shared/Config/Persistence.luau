--!strict
-- Profile persistence (E2). Owner-approved for the DEV DataStore only (GameConfig.DATASTORE_NAME,
-- "GGE_Profiles_DEV_v1"). A production store is a separate owner decision.
local Persistence = {
	ENABLED = true,
	KEY_PREFIX = "Player_",
	AUTOSAVE_SECONDS = 60,
	-- A session lock older than this is treated as abandoned (crashed server) and may be taken over.
	LOCK_TTL_SECONDS = 180,
	LOAD_ATTEMPTS = 3,
	LOAD_RETRY_SECONDS = 2,
	SAVE_ATTEMPTS = 3,
	SAVE_RETRY_SECONDS = 1,
	SHUTDOWN_SECONDS = 20,
	-- Places that must never touch this store (ASCENSION).
	FORBIDDEN_PLACE_IDS = { 70715757226964 },
}

return Persistence
