---
title: Technical Design
status: planned
last_verified: 2026-11-21
source: local scaffold (src/ IMPLEMENTED as stubs only) + design intent
---

# Technical Design

## Architecture
Server-authoritative services, started by `src/server/Bootstrap.server.luau`. It creates
`ReplicatedStorage.GGERemotes` from `Shared/Remotes.luau`, then calls `Init(services)` and `Start()` on each
service in order: DataService → PresentService → BankService → VillainService → RoundService.

| Module | Side | Responsibility | Status |
|---|---|---|---|
| `Shared/Config/GameConfig` | shared | All tunables, DataStore name and version | IMPLEMENTED (values) |
| `Shared/Remotes` | shared | Single list of remote names | IMPLEMENTED |
| `Shared/Util/Log` | shared | Tagged Output logging (`[GGE:Tag]`) | IMPLEMENTED |
| `DataService` | server | Session state (coins, carried, capacity); DataStore from M2 | implemented (in memory) |
| `PresentService` | server | Spawn at `Workspace.PresentSpawns`, validated pickup, respawn | implemented |
| `BankService` | server | Sleigh prompt, validated bank intent and coin rewards | implemented |
| `VillainService` | server | NPC patrol, chase, catch, steal | implemented |
| `RoundService` | server | Intermission/Round/Results loop, cleanup, and leaderboard | implemented |
| `Client/Bootstrap` + `HudController` | client | HUD: timer, carry, coins, notices, results | implemented |

RoundService uses an injected-clock phase cycle with absolute deadlines. It broadcasts the current
phase and whole seconds remaining, and sends a snapshot to clients on join. Other server services
can use `GetState()`, `IsRoundActive()`, or subscribe to `PhaseChanged` (new phase name). If too few
players are connected at the Intermission deadline, Intermission restarts on schedule.

For local Studio tests, set the number attribute `GGE_StudioRoundScale` on ServerStorage before
starting Play. The server clamps it to 0.05–1 in Studio and uses full durations outside Studio.

## World contract
Built from parts in the dev place by a builder script (M1 task 1, kept in `tools/` so the map is
reproducible):
- `Workspace.Village`: gray-box parts
- `Workspace.PresentSpawns`: at least 40 anchored, invisible marker parts
- `Workspace.Sleigh`: a model with a `BankZone` part
- `Workspace.VillainSpawn`: a part
- `Workspace.LobbySpawn`: a SpawnLocation

## Remotes and validation
| Remote | Direction | Validation |
|---|---|---|
| `RequestBank` | client → server | zero client arguments; active round; living player; nearest distance to the `BankZone` box within configured range and tolerance; nonempty sack; at most 4 attempts per rolling second |
| `GetPlayerState` | client → server | takes zero arguments; at most 2 per rolling second per caller; returns only the caller's own state, or nil if rejected |
| `RoundResults` | server → client | top five, caller’s ranked entry when applicable, and a clear signal when Results ends |
| `RoundStateChanged`, `CarryChanged`, `CoinsChanged`, `Notice` | server → client | server-only |

When a session is created, DataService sends the initial `CoinsChanged` and `CarryChanged` values once
to that player. DataService logs creation and removal with the player's UserId.

PresentService fills empty markers during Round and publishes the number of live presents as
`Workspace.Presents.ActiveCount`. Pickup uses server-side `ProximityPrompt.Triggered` with round,
life, distance, availability, rate, and capacity checks. A taken marker has a six-second deadline.
At round end, RoundService cancels pending respawns, removes the world presents and clears
unbanked gifts. Fresh presents spawn at the next Round start.

DataService stores carried presents as individual type and coin-value records. Client snapshots
and CarryChanged derive the count from those records. Server services can add, count, value,
or clear the carried presents through DataService. The weighted catalogue ships with Standard only.

The sleigh prompt and RequestBank remote share server validation and a per-player rate limit.
DataService atomically credits the sum of the stored pickup values and consumes the carried
records. It also records that round's gift count, coin value and latest bank time as part of the
same operation. The bank sends CoinsChanged and CarryChanged only to the player who banked.

RoundService finalizes results before announcing the phase transition. Rankings use gifts,
coins, earliest final bank time, then UserId. Players who left during the round can remain
ranked. Late joiners in Results receive the finalized snapshot. Players with no banked
gifts are unranked; the HUD shows an empty-state message when nobody banked.

VillainService creates a server-owned native rig at VillainSpawn. It tracks the nearest eligible
carrier inside the configured village bounds and patrols between configured street waypoints
when no eligible carrier is available. South of the gate is outside the bounds. Paths are
computed asynchronously with a rolling budget of four starts per second; direct movement
is used at short range with a clear line of sight. The rig exposes State, TargetUserId and
PathComputes as attributes for testing.

A catch consumes only unbanked records in the same non-yielding session store as banking.
It updates CarryChanged, sends a caught Notice and starts a per-player cooldown.

## Security
No number from the client is trusted. Coins change only on the server. Exploit cases to test: banking from
far away, spamming bank, picking up beyond capacity, picking up during intermission, and picking up a
present another player already took.

## Performance budget (M1)
At most 40 presents and 1 villain; villain path updates at most 4 per second; no per-frame server loops over
all parts.
