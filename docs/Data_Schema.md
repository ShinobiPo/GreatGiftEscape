---
title: Data Schema
status: implemented
last_verified: 2026-11-24
source: src/shared/Persistence/Profile.luau, src/server/Services/ProfileService.luau, tests/profile.luau (E2, owner-approved for the DEV store)
---

# Data Schema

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

## Inventory v1 (implemented in memory, 2026-11-24)
Pure transactions live in `src/shared/Expedition/Inventory.luau`; tunables are in `src/shared/Config/Expedition.luau`; tests are in `tests/inventory.luau`.

```
{ version = 1,
  stash = { [weaponKey] = count },          -- secured, capped at MAX_STACK
  loadout = { weaponKey, ... },             -- unique, owned, <= LOADOUT_SLOTS
  expedition = { id, active, deployed = { [key] = count }, found = { [key] = count } },
  recoveryKits = count }
```

- **Duplication guard:**
  - every expedition has an increasing `id`;
  - Extract, Lose, Recall and Find require the current id and `active = true`, and each flips `active` in the same non-yielding call;
  - so a second Died, a Died after extraction or a double extraction is a no-op.
- **Conservation (tested):** stash + deployed + found changes only through Deploy (zero-sum), Find (+1), Extract (cap), Lose and Recall (drops finds).
- **Loading:**
  - a missing record (new player, or data version 1, which had no inventory) becomes the starter record;
  - an unreadable record is kept aside, never overwritten, and the session uses a temporary starter record.

## Profile v2 (E2, IMPLEMENTED 2026-11-24, owner-approved for the DEV store only)
1. `GameConfig.DATA_VERSION = 2`: profile `{ version = 2, progression = <v1 record>, inventory = <inventory v1> }`, key `Player_<UserId>` in `GGE_Profiles_DEV_v1` only.
2. Migration v1 → v2 wraps the v1 progression fields and adds `Inventory.New`. It is idempotent and covered by tests before enabling.
3. Session lock (`lockedBy`, `lockedAt`) via `UpdateAsync`. Save on extraction, on round end, on leave, and every 60 s.
4. **Leaving while deployed forfeits the escrow** (`FORFEIT_ON_LEAVE`). That stops combat-logging, so a persisted `expedition.active` is resolved as lost on the next load.
5. The production store is a separate, explicit owner decision.

**As built:**
- **Transforms:** `Profile.Acquire` and `Profile.Commit` run inside `UpdateAsync`.
- **Locks:** a lock is `{ job, at }` with a TTL of 180 s; autosave every 60 s refreshes it.
- **Coins:** restored additively after the gameplay session exists, and written only once the restore has succeeded.
- **Fallbacks:** a profile that is locked elsewhere, unreadable or unavailable gives a temporary profile that is never saved.
- **Store guard:** the store name is asserted to be `GGE_Profiles_DEV_v1`, and the ASCENSION place id is refused.
- **Unpublished Studio files** have no DataStore access, so the same transforms run against an in-memory store and the log says so.

## Profile v3 and inventory v2 (CC02)

- The profile v2 migration upgrades the embedded inventory version and preserves progression, stash, loadout, expedition escrow and the session lock.
- A plain weapon key keeps its configured default rarity. Other rarities use the canonical `<weapon>@<Rarity>` stack key. Existing keys keep their meaning.
- The server rolls provisional world-drop odds and rarity weights. Finds remain unsecured until extraction.
- The profile store name stays `GGE_Profiles_DEV_v1`.
- Loadouts and automatic deployment select one stack per blaster type. A find matching a deployed blaster stays unsecured until extraction, when its exact rarity can be selected from the stash.
