---
title: Data Schema
status: planned
last_verified: 2026-11-21
source: design intent; nothing is persisted in M1
---

# Data Schema (planned for M2)

- DataStore: `GGE_Profiles_DEV_v1`, in the GGE universe only. Key: `Player_<UserId>`.
- Version: `GameConfig.DATA_VERSION = 1`.

```
{ version = 1, coins = 0, capacityLevel = 0,
  cosmetics = { owned = {}, equipped = {} },
  stats = { presentsBanked = 0, roundsPlayed = 0 } }
```

Rules, taken from ASCENSION's lessons but re-implemented here rather than copied:
- Take a session lock before writing.
- Write only with `UpdateAsync`.
- Never overwrite saved data with defaults after a failed load.
- Migrations are keyed by version.
- Studio tests use the DEV store only.

M1 keeps everything in memory.
