---
title: Test Results
status: mixed
last_verified: 2026-11-21
source: CLAUDE-RUN local checks; no Studio tests yet
---

# Test Results

Rules: label each test **CLAUDE-RUN** or **USER-REPORTED**; keep failures, exploit findings, numbers and
reproduction steps; record the git commit tested. Method key: **UI** (real input in a playtest), **Remote**
(direct remote calls), **Server** (server-side checks), **Offline** (pure logic), **Local** (tools on disk).

## M0 — Scaffold checks (CLAUDE-RUN, 2026-11-21, Local)

| # | Check | Method | Result |
|---|---|---|---|
| 1 | `node tools/studio-sync.mjs --check` maps `src/` with Rojo's rules | Local | PASS: 10 scripts, 3 roots (Shared, Server, Client); `.server`→Script, `.client`→LocalScript, others→ModuleScript |
| 2 | Generated `build/sync.luau` (10,386 bytes): each embedded source parsed back with Luau long-string rules and compared to its file | Local | PASS: 10/10 byte-exact, 0 mismatched, 0 missing |
| 3 | Payload guards present: refuses placeId 70715757226964 and any place without `GGE_DevPlace = true` | Local (read) | PASS (present in the first 3 lines); runtime behaviour NOT VERIFIED |
| 4 | `node tools/docs-check.mjs` | Local | PASS after all notes were written (final count in [[Development_Log]]) |

| 5 | First GitHub Actions run (run 44914745656, commit `20f7edc`) | CI | Tool install PASS; **StyLua format check PASS; selene lint PASS** on all `src/`; Rojo parsed the project but **build FAIL**: output folder `build/` missing on a fresh checkout (git-ignored). Fixed by `mkdir -p build`; re-run result in [[Development_Log]] |

**NOT VERIFIED:** Luau running in Studio; the sync payload's guard inside a real GGE place.

## M1-1 — Gray-box village builder, PR #2 @ 5bd7d5d (CLAUDE-RUN, 2026-11-21 09:48–09:55; superseded by 257f00a below)

Scope: `tools/build-village.luau` from PR #2 (branch `codex/1-map-builder`, commit `5bd7d5d`), run verbatim.
Preconditions: Studio local file `places/Place1.rbxl` (fresh Baseplate opened by the owner; PlaceId 0,
not persisted to cloud), Edit mode. Workspace attribute `GGE_DevPlace = true` set by Claude; template
`Baseplate` and `SpawnLocation` removed (owner-authorized). Backup before changes:
`places/backups/GGE_Dev_2026-11-21_pre-PR2.rbxl`. No `src/` scripts synced (not needed for this PR).
Test data: none (no DataStore, no player data).

| # | Test | Method | Result |
|---|---|---|---|
| 1 | First build | Server (Edit) | PASS: Output `[GGE:VillageBuilder] Built village with 40 present markers.`; 5 roots ×1 each; 70 objects |
| 2 | World contract | Server (Edit) | PASS: `PresentSpawn_01`…`_40` all anchored, Transparency 1, CanCollide false; `Sleigh.BankZone` gold Neon Part; `LobbySpawn` SpawnLocation (no child Decal); `VillainSpawn` at (0, 0.5, 24) |
| 3 | Rerun idempotency (PR snapshot snippet, sorted) | Server (Edit) | PASS: 70 rows, byte-identical to run 1; still 5 roots, no duplicates (run twice more via harness: identical) |
| 4 | Unmarked Folder inside `Village` | Server (Edit) | PASS: error `Refusing to remove unowned object Workspace.Village.UnmarkedTestFolder`; same Village instance kept; folder kept; map unchanged |
| 5 | Unmarked duplicate `Workspace.Village` | Server (Edit) | PASS: error `Refusing to replace conflicting Workspace object Village`; both folders kept; map unchanged |
| 6 | Extra: foreign unmarked Part named `LobbySpawn` | Server (Edit) | PASS: refused with conflict error; foreign Part kept; map unchanged |
| 7 | Clean rerun after removing test objects | Server (Edit) | PASS: identical 70-row snapshot |
| 8 | Player spawn | UI (playtest) | PASS: character spawned at (0, 3.5, 108) on the lobby platform |
| 9 | Reachability: lobby → each of 40 markers, VillainSpawn, BankZone | Server (PathfindingService, AgentRadius 2, no jumping) | PASS: 42/42 paths Success |
| 10 | Obstruction: solid parts in a 4×5×4 box above each marker and the villain spawn | Server | PASS: 0 blocked |
| 11 | Walk lobby → south gate → BankZone; → VillainSpawn; → PresentSpawn_01; → PresentSpawn_40 | UI (character navigation, playtest) | PASS: ended on BankZone (0, 3.1, -56.2); 0.7 studs from PresentSpawn_40; health 100 |
| 12 | Enclosure | Server (read) | PASS: walls 10 studs high vs JumpHeight 7.2; perimeter closed except the 20-stud south gate (x −10…10) |

**Failures found and fixed during testing**
- none

**Security findings**
- none (builder uses native Parts only; refuses non-dev places and ASCENSION placeId)

**Output:** game errors 0, warnings 0. Deliberate guard errors from tests 4–6 were captured via pcall
(not printed). Tooling: one Studio MCP disconnect during a screenshot (reconnected, state intact).

**NOT VERIFIED:** selene/StyLua on `tools/build-village.luau` (CI only lints `src/`); running the
builder by literal Command Bar paste (it was run through MCP `execute_luau` with identical source);
multiplayer; real devices.

**Reproduction notes:** the conflict tests ran the builder source wrapped in a temporary
`ServerStorage.GGE_TestHarness_Builder` ModuleScript (cloned per run, removed afterwards). Local save
wrote `places/Place1.rbxl` (the instance's file); copied to `places/GGE_Dev.rbxl`.

## M1-1 — Retest of PR #2 @ 257f00a (CLAUDE-RUN, 2026-11-21 09:56–10:00)

Scope: Codex's update `257f00a` "Preserve lobby spawn children on village rebuild" over the tested `5bd7d5d`:
reworked preflight (LobbySpawn reused, its children preserved), 7 lobby rails, `Sleigh.PrimaryPart`,
CI lint/format of `tools/build-village.luau`. Every changed behaviour retested; unchanged marker/sleigh/
cabin geometry covered again by the snapshot and pathfinding checks.
Preconditions: same Studio local file (`places/Place1.rbxl`, PlaceId 0, `GGE_DevPlace = true`), Edit mode,
holding the `5bd7d5d` build. Builder source loaded into Studio with a length + checksum assert:
6,479 bytes, byte-exact with `git show 257f00a:tools/build-village.luau`
(SHA-256 `52f15f2763f1e1fc…`). Backup before saving: `places/backups/GGE_Dev_2026-11-21_PR2-5bd7d5d.rbxl`.

| # | Test | Method | Result |
|---|---|---|---|
| 1 | CI on `257f00a` (StyLua + selene now include the builder; Rojo build) | CI (run 44916176798) | PASS |
| 2 | Upgrade: run over the existing `5bd7d5d` build | Server (Edit) | PASS: 77 builder-owned objects, 1 of each root |
| 3 | Fresh build from an empty Workspace (new-LobbySpawn path) | Server (Edit) | PASS: 77 objects, identical to the upgrade result; 40/40 markers correct; 7 rails; `Sleigh.PrimaryPart = Body`; BankZone Neon; LobbySpawn has no children |
| 4 | Rerun idempotency | Server (Edit) | PASS: byte-identical 77-row snapshot; same LobbySpawn instance reused |
| 5 | Unmarked Decal + Folder under LobbySpawn, LobbySpawn colour hand-edited, rerun | Server (Edit) | PASS: same instance, both children kept, colour restored to generated green, generated snapshot identical |
| 6 | Unmarked Folder in `Village` | Server (Edit) | PASS: `Refusing to remove unowned object Workspace.Village.UnmarkedTestFolder`; map unchanged |
| 7 | Unmarked duplicate `Village` | Server (Edit) | PASS: `Refusing to replace conflicting Workspace object Village`; both kept; map unchanged |
| 8 | Unmarked second SpawnLocation named `LobbySpawn` | Server (Edit) | PASS: conflict error; both kept; map unchanged |
| 9 | Unmarked Part inside `Sleigh` (LobbySpawn exemption does not leak to other roots) | Server (Edit) | PASS: `Refusing to remove unowned object Workspace.Sleigh.HandProp`; map unchanged |
| 10 | Clean rerun after removing test objects | Server (Edit) | PASS: identical 77-row snapshot |
| 11 | Rails stop normal walking: 8 pushes (platform E/W/back, walkway E/W, shoulders E/W, diagonal corner) | UI (playtest, Humanoid:MoveTo, no jump) | PASS: all stopped at the rail (e.g. platform east x=16.5, walkway east x=8.5, back z=118.5); 0 falls |
| 12 | Reachability lobby → 40 markers, VillainSpawn, BankZone (rails narrow the walkway to 18 studs) | Server (PathfindingService, AgentRadius 2, no jumping) | PASS: 42/42; 0 obstructed |
| 13 | Spawn on lobby; walk to BankZone | UI (playtest) | PASS: spawn (0, 3.5, 108); ended on BankZone (0, 3.1, −56.3); client sees PrimaryPart Body |

**Failures found and fixed during testing**
- none

**Security findings**
- none

**Output:** game errors 0, warnings 0 (deliberate guard errors captured via pcall).

**NOT VERIFIED:** jumping over the 4-stud rails (JumpHeight 7.2 allows it; a jump-off falls into the void
and respawns, acceptable for a lobby); literal Command Bar paste (run via MCP with byte-exact source);
multiplayer; real devices.

**Reproduction notes:** builder wrapped in temporary `ServerStorage.GGE_TestHarness_Builder` (removed).
Studio saved to `places/Place1.rbxl` (the instance's own file); copied to `places/GGE_Dev.rbxl`
(SHA-256 `51d06a46218295df…`, identical to `Place1.rbxl`). `GGE_Dev.rbxl.rbxl` and both backups kept.

## M1-2 — Player session state, PR #5 @ 6fdfd4b (CLAUDE-RUN, 2026-11-21)

Scope: PR #5 (`codex/3-player-state`, head `6fdfd4b`): `PlayerSessions` + `DataService` in-memory sessions,
`GetPlayerState` validation and per-player rolling rate limit, initial `CoinsChanged`/`CarryChanged`.
Preconditions: GitHub CI on `6fdfd4b` green (run 44917497129; log shows `Player session tests passed`).
Backup `places/backups/GGE_Dev_2026-11-21_pre-PR5.rbxl`. `src/` synced with `tools/studio-sync.mjs`
(first runtime use; the GGE_DevPlace/ASCENSION guard passed): 11 scripts, 11 updated, 0 removed;
each Source verified byte-exact against the PR files (length + checksum, 11/11).
Test data: none (in memory only; no DataStore).

| # | Test | Method | Result |
|---|---|---|---|
| 1 | Initial state 0 coins / 0 carried / capacity 5 | Remote (solo + both 2-player clients) | PASS: `GetPlayerState()` → `{coins=0, carried=0, capacity=5}`, exactly 3 keys (no `upgradeLevel`) |
| 2 | Initial `CoinsChanged` / `CarryChanged` | UI (temporary client capture script) | PASS: each fired exactly once per player, values 0 and 0/5 (solo, Player1, Player2) |
| 3 | Only the caller's own state | Remote | PASS: calls carrying the other player's Player or UserId, explicit nil, a table or own Player → nil; no call can name a target |
| 4 | Rate limit 2 per rolling second | Remote | PASS: 2 bad-argument calls consumed budget (next valid → nil); 3 concurrent → 2 answered; 10 more immediately → 0; valid again after 1.1 s; Player1 saturated for 6 s (55 calls) → 12 answered (= 2/s) |
| 5 | Independent state and budgets, 2-player local server | Remote | PASS: both clients 0/0/5; Player2 got its valid answer and 2 of a 5-call burst while Player1 was saturated |
| 6 | Leave clears only that player | Server (kick Player2) + Remote | PASS: exactly one `[GGE:DataService] cleared state for -2`, none for -1; Player1 still 0/0/5 afterwards. Solo stop also logged one `cleared` line |
| 7 | No DataStore / no new remotes / DATA_VERSION | Server (read) + code review | PASS: remotes unchanged (5 RemoteEvents + `GetPlayerState`); `DATA_VERSION = 1`; no DataStoreService use in `src/` |
| 8 | Output | Server/Client Output | PASS for game code: 0 errors, 0 warnings. Server lines: Bootstrap started, one `created state` per player, one `cleared state` on leave |
| 9 | Village intact | Server (Edit) | PASS: 77-row builder snapshot byte-identical to the verified `257f00a` build |

**Failures found and fixed during testing**
- none

**Security findings**
- none. Note: `DataService.Get` called from a plugin/Command Bar `require` returns nil because that
  context gets a fresh module copy whose `Start()` never ran; the PR's step 5 cannot verify cleanup that
  way. Cleanup was verified through the leave log and the remaining player's remote instead.

**Output (tooling / platform, not game code):** Player1's client showed Roblox CoreGui errors starting at
`PlayerPermissionsModule: Invalid value for enum CreatorType` (PlayerList/TopBar CoreScripts), expected for
an unpublished local file with no creator. Not present on Player2 or the server.

**NOT VERIFIED:** real network latency; more than 2 players; `DataService.Get` directly on the live module.

**Reproduction notes:** temporary `StarterPlayerScripts.GGE_TestCapture` LocalScript (removed before save).
Saved `places/Place1.rbxl` → copied to `places/GGE_Dev.rbxl` (SHA-256 `c34b0e7fab641684…`); the place now
contains PR #5's unmerged scripts.

**Outcome:** PASS. Merged (owner-approved) as `dfe096a`, 2026-11-21 15:19 UTC; issue #3 closed.

**Studio testing notes for future PRs (multiplayer):**
- Studio Test → Local Server with 2 players shows up in Studio MCP as 3 extra instances (one Server, two
  Client); identify each with `get_studio_state` and confirm `GGE_DevPlace` / PlaceId before running code.
- Client-side attributes set by a test LocalScript do not replicate, so read them from that client's own
  instance. Removing a player can be tested with `Player:Kick()` from the server instance.
- **Command Bar / plugin `require()` limitation:** requiring a server ModuleScript from the Command Bar
  or Studio MCP returns a separate module copy that never ran `Start()`, so live-state getters such as
  `DataService.Get` return nil there. Verify live state through remotes, Output log lines or replicated
  attributes instead, and write PR test steps that way.

## M1-3 — Round timer + HUD, PR #7 @ 7ef5aca (CLAUDE-RUN, 2026-11-21)

Scope: PR #7 (`codex/6-round-hud`, issue #6, head `7ef5aca`): pure `Shared/Round/RoundCycle` (phase list +
injected clock, fixed deadlines), `RoundService` adapter (broadcast, late-join sync, `GetState`,
`IsRoundActive`, `PhaseChanged`, Studio-only `GGE_StudioRoundScale`), code-built `GiftEscapeHud`.
Preconditions: CI on `7ef5aca` green (run 44919649774: `Player session tests passed` + round-cycle tests).
Backup `places/backups/GGE_Dev_2026-11-21_pre-PR7.rbxl`. The 5 changed scripts synced; all 12 scripts
verified byte-exact (length + checksum, 12/12, no extras). Temporary client capture connected only after
the HUD existed (RemoteEvent queues go to the first listener). Test data: none.

| # | Test | Method | Result |
|---|---|---|---|
| 1 | Scaled cycles ×0.1 (solo) | UI capture + Output | PASS: 3 full cycles, Intermission 1.50 s / Round 18.00 s / Results 0.80 s; countdown steps all −1, 0 duplicates; zero sent before each transition |
| 2 | Full-length cycle (no scale) | UI capture + Output | PASS: 15.00 / 180.00 / 8.00 s; Round→Round 203.00 s; 251 events, all −1 steps; no scale notice |
| 3 | Transition logging + scale notice | Server Output | PASS: one `STUDIO test durations x0.1`, one `-> <Phase> (<s>s)` per transition |
| 4 | Scale clamp | Server Output | PASS: 0.01 → x0.05 (0.75/9/0.4 s); 2 → x1 |
| 5 | Minimum players | Server Output | PASS: with 0 players Intermission repeated (4×), advanced once players joined; solo works with MIN_PLAYERS 1 |
| 6 | HUD initial values (solo + 4 clients) | UI | PASS: `Coins 0`, `Gifts 0/5`, timer shown ≤ 0.06 s after capture start |
| 7 | Two-player sync (local server ×0.1) | UI capture | PASS: both clients' phase-start times identical in server time (< 0.01 s); screenshots show `RESULTS 0:01` on both |
| 8 | Late join (Test → Add Clients, 2 clients, both mid-Round) | UI capture vs Player1 log | PASS: Player3 first HUD `ROUND 0:12` = Player1 `Round 12`; Player4 `ROUND 0:17` = Player1 `Round 17`; delay ≈ 0.05 s; Player1 log 296 events, 0 resets/non-unit steps |
| 9 | Leave mid-round (kick Player2 at Round 3) | Server + UI capture | PASS: one `cleared state for -2`; loop and other HUDs continued Round→Results→Intermission→Round |
| 10 | HUD desktop layout | UI + layout script | PASS: 1686×975 (top inset 58): panel 384×96 top-centre, all text fits (32/20 px). Client windows 1096×675 also fine |
| 11 | HUD phone landscape (Device Simulator, 750×401, touch) | UI + layout script | PASS: panel 384×82 at top; 0 overlaps with JumpButton / DynamicThumbstick (starts y=114); text fits; 0 issues |
| 12 | HUD survives respawn | UI | PASS: same `GiftEscapeHud` instance after respawn, timer keeps updating |
| 13 | M1-2 regression | Remote | PASS: 0/0/5; argument call rejected; 3 concurrent → 2 answered |
| 14 | No new remotes / DataStore / DATA_VERSION | Code review + Server | PASS: only a name constant added to `Remotes.luau`; remote set unchanged |
| 15 | Output | Server + 3 clients | PASS: 0 errors/warnings from game code (no CoreGui noise in this session) |
| 16 | Village intact | Server (Edit) | PASS: 77-row snapshot identical to `257f00a` |

**Failures found and fixed during testing**
- none

**Security findings**
- none (scale override only when `RunService:IsStudio()`, read from ServerStorage, clamped 0.05–1)

**Tooling notes:** a single MCP call waiting ≥ 60 s times out and drops the Studio connection (use ≤ 25 s
waits). Starting a Local Server from a second window that opened the saved file runs the saved scripts,
not the synced ones — verify the server's script checksums before testing. Per-tick arrival jitter up to
0.69 s during the full-length run (during an MCP stall); phase deadlines unaffected.

**NOT VERIFIED:** real network latency; > 4 players; physical mobile device.

**Reproduction notes:** test kit in `places/test-kit/` (git-ignored). Screenshots in `places/screenshots/`
(`PR7_*`). Saved `places/Place1.rbxl` → `places/GGE_Dev.rbxl` (SHA-256 `2765f64def9455d2…`), containing
PR #7's unmerged scripts.

**Outcome:** PASS. Merged (owner-approved) as `13705ca`, 2026-11-21 16:00 UTC; issue #6 closed.

## M1-4 — Present spawning + pickup, PR #10 @ 5344ee3 (CLAUDE-RUN, 2026-11-21)

Scope: PR #10 (`codex/8-presents`, issue #8, head `5344ee3`): `PresentTypes` weighted catalogue
(`Standard` only, 5 coins), typed inventory in `PlayerSessions` (`carried` derived; `AddPresent`,
`GetCarriedCount`, `GetCarriedValue`, `ClearCarried`), `PresentService` (40 markers, ProximityPrompt
server handler, checks rate → round → taken → alive → distance → capacity, 6 s deadline respawn).
Preconditions: CI on `5344ee3` green (run 44922932636: player-session, round-cycle and
`Present inventory and rarity-readiness tests passed`). Backup `places/backups/GGE_Dev_2026-11-21_pre-PR10.rbxl`.
5 changed scripts synced (partial-sync payload); all 13 scripts byte-exact (13/13, no extras).
Studio scale ×0.5 for solo/2-player runs (respawn is not scaled). Test data: none.

| # | Test | Method | Result |
|---|---|---|---|
| 1 | 40 presents at Round start | Server | PASS: 40 presents, 40 distinct markers, 0 duplicates, 40/40 at exact marker positions, all `Standard` (coinValue 5), `ActiveCount = 40`, prompts 10 studs / hold 0 |
| 2 | Real pickup (walk + **E** keypress) | UI | PASS: `pickup PresentSpawn_36 … carried 1/5`; present removed; `ActiveCount` 39 |
| 3 | HUD updates immediately | UI capture | PASS: `Gifts 1/5` at the same server timestamp as the present's removal (086.05) |
| 4 | Capacity 5 | UI + Output | PASS: 5 pickups → `Gifts 5/5`; 6th → `reject capacity PresentSpawn_21`, present stays |
| 5 | Rate limit (8 presses in ~0.7 s) | UI + Output | PASS: 4 attempts processed (`capacity`), then `reject rate` |
| 6 | Outside a round | UI + Output | PASS: press during Results → `reject round PresentSpawn_21` |
| 7 | Distance exploit (client raises a far prompt's range to 80, disables others, triggers from 28.2 studs) | UI exploit sim | PASS (blocked): client-side Triggered fired, server received nothing (Roblox validates prompt distance server-side); no pickup, no state change |
| 8 | Respawn timing | UI capture (server time) | PASS: 6.00 / 6.01 / 6.02 / 6.02 / 6.01 s for 5 pickups |
| 9 | Respawn due after round end | Server log | PASS: picked at `ROUND 0:03` (481.57); not respawned in Results/Intermission; re-added at next Round start (496.03) |
| 10 | Simultaneous pickup (2-player local server; both clients scheduled to the same server time, fired 0.8 ms apart) | Remote/UI + Output | PASS: exactly one success (`pickup PresentSpawn_28 by -2`), other `reject taken … by -1` |
| 11 | Independent sacks (2 players) | UI | PASS: each player's count/HUD changed only on own pickups |
| 12 | Phone (Device Simulator 750×401, touch) | UI + layout | PASS: prompt billboard ≈ (311,148)–(458,220), no overlap with HUD, JumpButton or thumbstick; touch-path trigger → `Gifts 1/5` |
| 13 | Regression: round timing (×0.5) | UI capture | PASS: 90.00 / 4.00 / 7.50 s, countdown steps −1, 0 duplicates |
| 14 | Regression: player state | Remote | PASS: `GetPlayerState` 0/5/5 with a full sack (carried derived) |
| 15 | No new remotes / DataStore / DATA_VERSION | Code review | PASS |
| 16 | Output | Server + clients | PASS: 0 errors/warnings from game code |
| 17 | Village intact | Server (Edit) | PASS: 77-row snapshot identical to `257f00a`; no `Presents` folder saved in Edit |

**Bugs / findings (non-blocking)**
- **Presents half-buried (cosmetic):** 2-stud presents centred on markers at y = 0.5 span y −0.5…1.5;
  snow top is y = 0. Fix: spawn at `marker.Position + Vector3.yAxis * (size.Y / 2 - marker.Size.Y / 2)`.
- **Server distance check is defence-in-depth only:** Roblox already enforces the server-side prompt
  distance (10 studs), so PresentService's 10 + 2 check cannot be reached by a normal client. Keep it.
- **Expected, not a bug:** carried presents persist across rounds until M1-7 adds round-end clearing.

**Tooling notes:** two MCP calls to different Studio windows run sequentially, so simultaneous actions
must be scheduled in the background to a shared server time. The MCP `character_navigation` tool hides
touch controls; restart play and position the character via CFrame for mobile screenshots. Waiting on
`PlayerModule` without a timeout froze a call and dropped the connection.

**NOT VERIFIED:** physical mobile device; > 2 players; real network latency.

**Reproduction notes:** test kit in `places/test-kit/` (new `make-partial-sync.mjs`). Screenshots
`places/screenshots/PR10_*`. Saved `places/Place1.rbxl` → `places/GGE_Dev.rbxl` (SHA-256
`a48513fd5d702d95…`), containing PR #10's unmerged scripts.

**Outcome:** PASS. Merged (owner-approved) as `c52dc39`, 2026-11-21 16:35 UTC; issue #8 closed. Half-buried present fix tracked in issue #11 (M1-5).

## M1-5 — Sleigh banking + present height fix, PR #13 @ b2df569 (CLAUDE-RUN, 2026-11-21)

Scope: PR #13 (`codex/11-banking`, issue #11, head `b2df569`, `Closes #11`): `PlayerSessions.BankCarried`
(atomic credit + clear of server-owned records), `BankService` (BankZone `BankPrompt` + `RequestBank`
sharing one validated `bank` function: rate → args → round → alive → distance-to-box ≤ 12 + 2 → empty),
present spawn raised by half its height. Preconditions: CI on `b2df569` green (run 44925868991:
player-session, round-cycle, presents and `Banking tests passed`). Backup
`places/backups/GGE_Dev_2026-11-21_pre-PR13.rbxl`. 7 changed scripts synced (small text patches for 5,
full source for `BankService` and `PlayerSessions`); all 14 scripts byte-exact (14/14, no extras).
Studio scale ×0.5. Test data: none.

| # | Test | Method | Result |
|---|---|---|---|
| 1 | Collect 5 (real **E**) and bank at the sleigh prompt (real **E**) | UI + Output | PASS: `bank by … -> 5 gifts, +25 coins (total 25)`; HUD `Coins 25` + `Gifts 0/5` at the same server timestamp; `GetPlayerState` 25/0/5 |
| 2 | Bank via `RequestBank` | Remote | PASS: 3 gifts → `+15 (total 40)`; coins accumulate; `GetPlayerState` 40/0/5 |
| 3 | Empty sack | UI + Output | PASS: `reject empty` (prompt path) |
| 4 | Out of range (`FireServer` 22.1 studs from the zone box) | Remote exploit | PASS: `reject distance`; state unchanged |
| 5 | Invalid arguments (`999`, `{coins = 999}`, a Player, `nil`) in range | Remote exploit | PASS: `reject args` (log throttled); state unchanged |
| 6 | Outside a round (Results) | Remote + Output | PASS: `reject round` |
| 7 | Bank prompt range hack (client sets range 80, triggers from 22 studs) | UI exploit sim | PASS (blocked by Roblox server-side prompt validation); no log, no state change |
| 8 | 10 `RequestBank` fires in one frame (3 gifts) | Remote exploit | PASS: exactly one payout (+15), others `empty` then `rate` |
| 9 | Two players bank independently (2 and 3 gifts) | Remote (2-player local server) | PASS: Player1 +10 (total 45), Player2 +15 (total 15) |
| 10 | Two players bank simultaneously (fired 1 ms apart) | Remote (2-player) | PASS: Player2 +5 (total 20), Player1 +5 (total 50); no cross-credit, no duplicates |
| 11 | Owner hands-on round in Player1's window (USER-REPORTED by the project owner) | Manual + server Output | PASS: real pickups, `reject capacity`, banks +25 and +10 → 35 matching the HUD |
| 12 | Phone (Device Simulator 750×401, touch, local server client) | UI + layout | PASS: bank prompt ≈ (246,203)–(414,275), no overlap with HUD/JumpButton/thumbstick; touch-path bank `+5 (total 5)`; HUD `Coins 5 | Gifts 0/5` |
| 13 | Presents sit on the snow | Server | PASS: 40/40 bottoms at y = 0.000 (snow top 0.000); X/Z still at markers |
| 14 | Regression: round timing (×0.5) | UI capture | PASS: 90.00 / 3.99 / 7.50 s, steps −1, 0 duplicates |
| 15 | Regression: gift collection | UI + Output | PASS: 40 spawns, real-input pickups, capacity rejection, HUD carry updates |
| 16 | Regression: player state + multiplayer | Remote | PASS: `GetPlayerState` matches after every bank; per-player sessions independent |
| 17 | No new remotes / DataStore / DATA_VERSION | Code review | PASS: only the `REQUEST_BANK` name constant; remote set unchanged |
| 18 | Output | Server + clients | PASS: 0 errors/warnings from game code. Player1 client again showed Roblox CoreGui `CreatorType` messages (unpublished local file) — platform noise, recorded separately |
| 19 | Village intact | Server (Edit) | PASS: 77-row snapshot identical to `257f00a`; no runtime `BankPrompt`/`Presents` saved |

**Bugs / findings**
- none blocking. Server distance checks (pickup and bank) remain defence-in-depth behind Roblox's own
  server-side prompt validation; the `RequestBank` remote path is the one they actively guard.

**NOT VERIFIED:** physical mobile device; > 2 players; real network latency; coin persistence (M2).

**Reproduction notes:** screenshots `places/screenshots/PR13_*`. Saved `places/Place1.rbxl` →
`places/GGE_Dev.rbxl` (SHA-256 `1a61bba38a9ed573…`), containing PR #13's unmerged scripts.

**Outcome:** PASS. Merged (owner-approved) as `0dcd2fb`, 2026-11-21 16:56 UTC; issue #11 closed. Next: M1-6 issue #14.

## M1-6 — Gift Snatcher AI, PR #16 @ 44a888c (CLAUDE-RUN, 2026-11-21)

Scope: PR #16 (`codex/14-villain`, issue #14, head `44a888c`, `Closes #14`): `Villain/Policy` (nearest
eligible carrier, catch rule, path budget), `Villain/Navigator` (throttled pathfinding, out-of-bounds paths
rejected), `Villain/Rig` (native-part R6 rig, server network owner, hidden ForceField, auto-heal),
`VillainService` state machine (Idle/Patrol/Chase/Recover), `PlayerSessions.StealCarried`, HUD `Notice`
toast. Preconditions: CI on `44a888c` green (5 unit-test suites incl. `Villain target, catch, steal and
path-budget tests passed`). Backup `places/backups/GGE_Dev_2026-11-21_pre-PR16.rbxl`. 17 scripts
byte-exact (17/17, no extras). Studio scale ×0.5. Studio was reopened mid-test (usage pause); the place
file was unchanged.

| # | Test | Method | Result |
|---|---|---|---|
| 1 | Rig: native parts only, server-owned, speed 14, invulnerable | Server | PASS: 8 Parts + Humanoid/Motor6D/Weld/ForceField, 0 asset refs; 0 non-server-owned parts; WalkSpeed 14; `TakeDamage(1000)` → health 100 |
| 2 | Client teleport exploit | Client `PivotTo` vs server | PASS: server position unaffected; patrol continued |
| 3 | Idle/round integration | Output | PASS: `Idle` in Intermission/Results, `Patrol` at Round start, `Chase -> Idle` at round end |
| 4 | Patrol (no carriers, 20 s) | Server sampling | PASS: 5/5 waypoints, max stall 0.21 s, 0 samples in cabins or outside the village, 0.25 path computes/s |
| 5 | Chase + catch, coins preserved | UI + Output | PASS: target on pickup (0.00 s, 41 studs), caught 2.57 s later; carry 0, coins kept at 5; toast "The Wrapscallion snatched 1 gift!" under the HUD |
| 6 | 3 s per-player cooldown (solo) | UI + Output | PASS: re-picked +0.42 s after catch; next catch +6.02 s after the first; none inside 3 s |
| 7 | Lobby safe zone | UI + attributes | PASS: `Chase/me` → `Patrol/0` within 4 s of entering the lobby; villain max z 31.2 (gate z 72); gift kept |
| 8 | Escape on open ground | UI | PASS: gap 14.0 → 19.8 studs in 4 s running away (~2 studs/s); a wall turn cost ~4.5 studs; survived 7 s |
| 9 | Pathfinding around cabin (36,12) | Server sampling | PASS: caught from 79 studs in 5.70 s, never inside the cabin, max stall 0.07 s |
| 10 | Path budget ≤ 4/s | Attribute `PathComputes` | PASS: chasing a fleeing player [2,3,2,1,0,0,0]/s (peak 3); patrol peak 1/s |
| 11 | Bank vs catch race (villain 6.9 studs away, RequestBank every frame) | Remote + Output | PASS: `bank +5 (total 10)`, `reject empty`, villain `Chase -> Patrol` with no steal — single consumption |
| 12 | Steal fraction 1.0 | Output | PASS: `stole 2 (carried 0)` for a 2-gift sack |
| 13 | 2-player nearest targeting | Server placement + attributes | PASS: nearer carrier targeted; switched to the other within 0.03 s when nearer |
| 14 | Non-carrier ignored + independent cooldowns | Server + Output | PASS: empty Player2 beside the villain ignored; Player1 caught 1.65 s after Player2's catch (inside Player2's 3 s cooldown) |
| 15 | Catch one, other unaffected | Output | PASS: after catching -1 the villain immediately chased -2, who still carried 1 |
| 16 | Phone toast (Device Simulator 750×401, touch, 2-player client) | UI + layout | PASS: toast (183,95)–(567,129) under the panel, text fits, no overlap with JumpButton/thumbstick/HUD rows; auto-hid after 3.00 s |
| 17 | Regressions | UI/Remote/Output | PASS: round phases at ×0.5, real-input pickups and HUD, banking (+5, `reject empty`), village 77 objects, presents on the snow |
| 18 | Output | Server + clients | PASS: 0 errors/warnings from game code; no CoreGui noise this session |

**Findings**
- **Process (needs owner decision):** the PR changes `docs/Game_Design.md` and the `GameConfig` comment
  from "working name, owner to approve" to "original character"; the villain name has not been approved.
- **Gameplay tuning (recommended follow-up, config only):** `CHASE_RADIUS = 240` covers the whole map, so a
  carrier is targeted instantly from anywhere. Solo: 8 catches in ~3½ half-length rounds; standing still
  ≥ 3–6 s means a catch; escape margin ≈ 2 studs/s on straights and lost at wall turns. Multi-gift runs
  are nearly impossible solo, flattening the risk/reward of carrying more. Suggest `CHASE_RADIUS` ≈ 50–60,
  a lose-interest timeout (~6–8 s without closing in), and optionally `WALK_SPEED` 13 or scaling by
  player count.

**NOT VERIFIED:** physical mobile device; > 2 players; real network latency; full-length (×1.0) rounds
with the villain.

**Reproduction notes:** screenshots `places/screenshots/PR16_*`. Saved `places/Place1.rbxl` →
`places/GGE_Dev.rbxl` (SHA-256 `2bc12f42aa35c375…`), containing PR #16's unmerged scripts.

**Outcome:** PASS. Merged (owner-approved) as `73d02da`, 2026-11-22 00:55 UTC; issue #14 closed. Owner decisions 2026-11-22: "The Wrapscallion" approved as the official working villain name (resolves the process finding); difficulty balancing tracked in issue #19 (radius 55, lose interest 7 s, speed 12 solo / 14 multiplayer, cooldown 3 s).

## M1-6b — Villain balancing, PR #22 @ 7a11203 (CLAUDE-RUN, 2026-11-22)

Scope: PR #22 (`codex/19-villain-balance`, issue #19, `Closes #19`): `Policy.WalkSpeed` (12 below 2
connected players, else 14), `Policy.NewInterest` (7 s chase limit, 4 s ignore), `CHASE_RADIUS = 55`.
CI green (5 suites). Backup `places/backups/GGE_Dev_2026-11-22_pre-PR22.rbxl`; 3 changed scripts patched,
all 17 byte-exact. Studio scale ×0.5.

| # | Test | Method | Result |
|---|---|---|---|
| 1 | Detection ~55 studs | Server placement + attributes | PASS: no chase at 64–70 studs for 3 s; chase within 0.03 s at 50 |
| 2 | 7 s disengage + 4 s ignore | UI capture (server time) | PASS: chase dropped at 7.00–7.08 s (`lost interest`); re-targeted 4.05 s later while kept within range |
| 3 | Speed 12 solo / 14 multiplayer | Server + Output | PASS: 12 with 1 player; `WalkSpeed 14 (2 connected)` on join; `WalkSpeed 12 (1 connected)` after a leave |
| 4 | 3 s per-player cooldown | 2-player Output | PASS: right after a catch the re-carrying, nearer Player1 was skipped for Player2 (~40 studs); Player1 re-targeted only after the cooldown |
| 5 | Collect and bank 3–5 gifts solo | Scripted walking bot (speed 16, no teleports), 55 s | PARTIAL: one 4-gift trip banked (+20); then 5 catches of 3 gifts (15 lost), all near the sleigh; 2 successful evasions (`lost interest`) earlier |
| 6 | Server ownership | Server | PASS: 0 non-server-owned parts |
| 7 | Multiplayer targeting and catches | Server placement + Output | PASS: switch to nearer carrier in 0.23 s; Player1 caught 1.63 s after Player2 (independent cooldowns) |
| 8 | Phone HUD notice (750×401 touch, 2 clients) | UI + layout | PASS: toast (183,95)–(567,129), text fits, no overlap with controls; screenshot |
| 9 | Regressions + Output | Output | PASS: pickups, banking, round phases; 0 errors/warnings from game code |

**Gameplay assessment:** clearly better than M1-6 (which caught almost every 1-gift trip): detection is
local, chases end, and the solo escape margin is ~4 studs/s, so multi-gift trips are now possible.
**Remaining balance issue:** the patrol route runs along z = −52, 2–8 studs from the BankZone
(z −54…−60), so the villain effectively guards the bank and most catches happen on the way to bank.
Recommend moving the north patrol waypoints to z ≈ −30 and/or a ~15-stud keep-out ring around the
BankZone (config/patrol data only), then an owner hands-on playtest.

**Not verified:** human playtest; full-length rounds; > 2 players; physical device. Bank-vs-catch race and
safe zone unchanged from § M1-6 (code paths untouched).

**Reproduction notes:** screenshot `places/screenshots/PR22_mobile.jpg`. Saved
`places/GGE_Dev.rbxl` (SHA-256 `457d46d1c2fbda83…`) with PR #22's unmerged scripts.

**Outcome:** PASS. Merged (owner-approved) as `d5163e1`, 2026-11-22 01:26 UTC; issue #19 closed. Open: patrol route near the BankZone (owner decision on a follow-up).

## M1-7 — Round reset + results, PR #27 @ 32e2b2e (CLAUDE-RUN, 2026-11-22)

Scope: PR #27 (`codex/20-round-reset-results`, issue #20, `Closes #20`): synchronous `endRound` at
Round → Results (clear carried via `ClearCarried`, "lost" notice, `PresentService.DespawnAll` with
`RespawnTickets.CancelAll`), per-round stats in `PlayerSessions` (`StartRound`/`FinishRound`, updated inside
`BankCarried`), `Shared/Round/Leaderboard` (gifts → coins → earliest last bank → UserId, top 5), new
server→client `RoundResults` remote (late-join resend during Results), client `ResultsPanel`. CI green
(6 suites incl. `Round reset, respawn cancellation, and leaderboard tests passed`). Backup
`places/backups/GGE_Dev_2026-11-22_pre-PR27.rbxl`; 20 scripts byte-exact (3 new files full, 7 patched).
Studio scale ×0.5, solo.

| # | Test | Method | Result |
|---|---|---|---|
| 1 | Unbanked gifts lost at round end | UI + Output | PASS: carried 4 → `reset: cleared 4 carried gifts from 1 players`; HUD `Gifts 0/5` |
| 2 | Banked coins unchanged | UI | PASS: coins 10 before and after both resets |
| 3 | Pending respawn cancelled; 40 fresh next round | UI sampling + Output | PASS: 0 presents throughout Results + Intermission (a pickup at `ROUND 0:05` never respawned, checked +16 s); `despawned 39` / `40`; next Round started with ActiveCount 40 and 40 children |
| 4 | Requests at the boundary | Remote + Output | PASS: `RequestBank` fired when RESULTS appeared → `reject round`; the pickup attempt never reached the server (presents already despawned). Carrying-at-boundary loss covered by #1 |
| 5 | Results, solo | UI | PASS: "#1 ShinobiPo1998 (you) · 2 gifts · 10 coins"; hidden at Intermission; next round "No gifts banked this round" (stats reset); gifts stolen by the villain not counted |
| 6 | Phone layout (Device Simulator 750×401) | Screenshot | PASS: results panel under the HUD/toast, clear of thumbstick and jump |
| 7 | Regressions | Output | PASS: pickups, banking, villain chase/catch, phases |
| 8 | Output | Server + client | PASS: 0 errors/warnings from game code |

**NOT VERIFIED in Studio (owner skipped multiplayer):** ranking order and tie handling with 2+ players,
a leaver still appearing in results, a late joiner receiving results during Results. These are covered
only by CI unit tests (`tests/round-results.luau`) and code review (`syncPlayer` resend; stats kept after
`Leave`). Also not verified: full-length (×1.0) readability, physical device.

**Player-perspective review:** readable — clear title, one line per player (`#rank name · gifts · coins`),
own row marked "(you)" and highlighted. Satisfaction is modest (plain list, no #1 emphasis, no lost-gift
summary). UX gaps (suggestions, not blockers): a player who banked 0 while others banked gets no own row;
4 s Results at ×0.5 is too short to read (8 s at full length should be fine).

**Reproduction notes:** screenshot `places/screenshots/PR27_results_phone_empty.jpg`. Saved
`places/GGE_Dev.rbxl` with PR #27's unmerged scripts.

**Outcome:** Solo PASS; multiplayer results NOT VERIFIED in Studio. Merged (owner-approved, gap accepted) as `7bcd4fc`, 2026-11-22 01:43 UTC; issue #20 closed. Recommended: verify 2-player ranking, tie, leaver and late join during the next multiplayer session.

## M1-6c — Patrol clearance from the BankZone, PR #29 @ 050ca97 (CLAUDE-RUN, 2026-11-22)

Scope: PR #29 (`codex/26-patrol-bank-clearance`, issue #26, `Closes #26`): north patrol waypoints moved
from z = −52 to z = −38, `PATROL_BANK_CLEARANCE = 15`, pure `Policy.SegmentBoxDistance` (unit-tested) and a
startup warn. CI green (all suites incl. villain tests). Backup
`places/backups/GGE_Dev_2026-11-22_pre-PR29.rbxl`; 3 scripts patched, 20/20 byte-exact. Scale ×0.5, solo.

| # | Test | Method | Result |
|---|---|---|---|
| 1 | Segment clearance (data) | Offline calc vs BankZone box | PASS: min **16.0** studs (was 2.0) |
| 2 | Startup clearance check | Output | PASS: no clearance warning |
| 3 | Patrol in Studio, no carriers, 50 s (> 2 loops) | Server sampling | PASS: min distance to BankZone **16.2** studs; 5/5 waypoints; max stall 0.22 s; 0 samples inside cabins; path computes ≤ 1/s |
| 4 | Reachability: § M1-6b walking bot, 55 s | Client bot + Output | IMPROVED: 2 trips banked (4 + 3 = 7 gifts, 35 coins) vs 1 trip before; 3 catches, **0 within 15 studs of the sleigh** (was 5/5) |
| 5 | Legitimate chase near the sleigh | Villain sampling | PASS: 27 `Chase` samples within 15 studs of the BankZone — chasing there still works |
| 6 | 3 scripted approaches (W / E / S) carrying 1 gift | Client bot | INCONCLUSIVE: the straight-line bot hit Cabin (−36,−36); the other two were chases triggered by picking up near the villain (by design, radius 55), and the run overran the round end. No catch occurred at the sleigh |
| 7 | Regressions | Output | PASS: banking, lose interest, catches, round reset (`cleared 1 … despawned 39`), results (`#1 … 7 gifts (35 coins)`) |
| 8 | Output | Server + client | PASS: 0 errors/warnings from game code |

**Assessment:** the bank is no longer guarded by the patrol. Remaining losses come from chases triggered by
picking up gifts near the villain (intended). **Not verified:** a human approach test (owner playtest),
multiplayer, phone (no UI change in this PR). Saved `places/GGE_Dev.rbxl` with PR #29's unmerged scripts.

**Outcome:** PASS (approach test inconclusive; owner playtest to confirm). Merged (owner-approved) as `545b22a`, 2026-11-22 02:01 UTC; issue #26 closed.

## M1-8 — Exploit pass + final M1 regression, main @ b2d08ea (CLAUDE-RUN, 2026-11-22)

Scope: issue #30 test pass on `main` (no code PR). Backup `places/backups/GGE_Dev_2026-11-22_pre-M1-8.rbxl`;
20/20 scripts byte-exact to `main` (scripts = `545b22a`) in Edit and on the multiplayer server before testing.
Part A solo at ×0.5; part B on a Studio local server at full length (×1.0), 3 players, then 5.

### A. Exploit matrix (solo, ×0.5)
| # | Case | Method | Result |
|---|---|---|---|
| A1 | `RequestBank` from the lobby / 20+ studs | Remote + Output | PASS: `reject distance`, state unchanged |
| A2 | Fake args `999`, `{coins=999}`, a Player, `nil` | Remote + Output | PASS: `reject args` |
| A4 | 10 `RequestBank` fires in one frame | Remote + Output | PASS: one payout (+10), the rest `empty` / `rate` |
| A5 | Pickup over capacity | UI + Output | PASS: `reject capacity` at 5/5 |
| A7 | Prompt spam (8 triggers in 0.4 s) | Client | NOT RE-RUN cleanly (villain interference); covered by § M1-4 (`rate`) |
| A8 | `GetPlayerState` with args; 5 calls in 1 s | Remote | PASS: args → `nil`; burst of 5 → 2 answered (rate-limited); caller's state only |
| A9 | Client `FireServer` ×100 on each of the 5 server→client remotes | Remote + Output | PASS: no state change, no queue warnings or errors in Output → issue #30 Codex item 1 (remote guard) **not needed** |
| A10 | Client `PivotTo` / damage on the Wrapscallion | Client | PASS: no server effect |
| A11 | Client edits HUD Coins / Gifts text | Client + Remote | PASS: server coins unchanged (`GetPlayerState`) |
| A14 | `RequestBank` during Intermission / Results | Remote + Output | PASS: `reject round` |
| A12 | **Client teleport lobby → sleigh, wait 1 s, bank** | Client + Output | **FAIL: bank accepted (+5)**. Distance check trusts the client-owned character position; a 0.15 s wait was rejected (`distance`, replication lag) but 1 s is enough |
| A13 | **Client `WalkSpeed` 50 to outrun the villain** | Client + server sampling | **FAIL: works**; gap grew 30 → 107 studs in 3 s, no server check |
| — | Pickup off-round, prompt range raised, two players on one present | — | Not re-run; covered by § M1-4 / § M1-5 (unchanged code) |

A12 and A13 are the **Movement trust** case in issue #30. **Owner decision 2026-11-22: fix in M1** with a
server-side speed sanity check (Codex; spec in the #30 comment), then Claude retests.

### B. Multiplayer Results (Studio local server, full length 15 / 180 / 8 s)
| # | Test | Method | Result |
|---|---|---|---|
| B1 | Ranking with different totals, same on every client | Client UI rows + Output | PASS: round 1 `#1 Player2 · 2 gifts · 10 coins`, `#2 Player3 · 1 gifts · 5 coins` on both remaining clients; round 2 identical 4 rows on all 5 clients; server `results: #1 Player2 2 gifts (10 coins)` / `#1 Player4 …` |
| B2 | "(you)" on own row | Client UI | PASS: each banked player's own row marked, on every client (P1, P2, P4, P5) |
| B3 | Tie (equal gifts and coins) | Client UI | PASS: P1, P2, P5 each 1 gift / 5 coins, banked in that order → ranked #2, #3, #4 on all 5 clients |
| B4 | Leaver | Server `Kick` + client UI | PASS: P3 banked 1 then was kicked mid-round (`cleared state for -3`); still listed #2 in that round's results |
| B5 | Zero-banked player | Client UI | Recorded: no own row, top list only (P1 in round 1, P6 in round 2). UX follow-up, not a blocker |
| B6 | Late join mid-round | 3 clients added at `ROUND 1:12` | PASS: correct timer, empty HUD, no stale results; full HUD and results at round end |
| B7 | Late join **during Results** | — | **NOT VERIFIED** (owner skipped; a client takes ~10–13 s to join, Results is 8 s). Unit-tested resend (`tests/round-results.luau`) only |
| B8 | Late join during Intermission | — | NOT VERIFIED separately (B6 is the equivalent mid-round case) |
| B9 | Own row outside the top 5 | — | NOT VERIFIED (needs 6 bankers; max 5 present). Unit tests only |

### C. Full gameplay
| # | Test | Result |
|---|---|---|
| C1 | Full length ×1.0 | PASS (multiplayer): 2 complete rounds, Intermission 15 → Round 180 → Results 8, 40 presents despawned at each reset, coins kept. Solo full-length rounds not run (solo covered at ×0.5) |
| C2 | Villain in multiplayer | PASS: speed 14 with 2+ players, patrol → chase → catch (`caught -1 -> stole 1`), recover; caught player's later bank rejected `empty` |
| C3 | Bank vs catch, multiplayer same moment | NOT VERIFIED (solo single-consumption covered by § M1-6) |
| C4 | Patrol clearance | Covered by § M1-6c (unchanged code) |

### D / G. Mobile, controller, console
| Case | Label | Result |
|---|---|---|
| Phone HUD, toasts, results, touch prompts | Device Simulator | NOT VERIFIED in this pass (§ M1-3 – § M1-7 phone checks PASS; no UI change since) |
| Prompts declare gamepad + keyboard keys | Studio inspection | PASS: `GamepadKeyCode ButtonX`, `KeyboardKeyCode E` |
| Injected ButtonX | Keyboard-input tool | INCONCLUSIVE: pickup triggered, but `LastInputType` stayed Keyboard — not a real gamepad simulation |
| SIM-CONTROLLER (Controller Emulator: icons, thumbstick, prompts) | SIM-CONTROLLER | NOT VERIFIED (owner-operated emulator not run) |
| SIM-CONSOLE-DISPLAY (TV-size layout) | SIM-CONSOLE-DISPLAY | NOT VERIFIED |
| PC-GAMEPAD | PC-GAMEPAD | NOT VERIFIED (no physical controller) |
| XBOX / PLAYSTATION | XBOX / PLAYSTATION | NOT VERIFIED — blocked until publishing is approved |

### E / F. Regressions, performance, Output
| # | Test | Result |
|---|---|---|
| E1 | Sessions, phases, pickups, capacity, banking, villain rules, reset, results | PASS via Output across the runs above (no code change since the per-task passes) |
| F1 | Output, server + 5 clients, 2 full rounds + joins + kick | PASS: 0 errors and 0 warnings from game code (clients: `[GGE:Client] started` only) |
| P1 | Server performance (solo ×0.5) | PASS: 60 Hz heartbeat, worst frame 19 ms, physics 60, 140 parts, ~0.5 KB/s send |
| P2 | Client FPS | NOT VERIFIED: 15 FPS / worst 70 ms in a background Studio window (throttled); memory 1,768 MB is the whole Studio process. Needs a real device |

**Launch blockers / open items:**
1. **Movement trust (A12, A13):** teleport-bank and speed hack work. Owner decision: Codex sanity check in M1, or accepted limitation.
2. **Owner playtest** (USER-REPORTED) still required for M1 exit.
3. **Controller:** SIM-CONTROLLER / SIM-CONSOLE-DISPLAY need the owner-run Controller Emulator; real Xbox / PlayStation blocked until publishing.
4. **Real-device client performance** and a phone pass on a physical device not verified.
5. Not blocking: B7 late join during Results, B9 own row outside top 5, C3 multiplayer bank-vs-catch (unit/earlier coverage); UX: zero-banked players get no own row; "1 gifts" pluralisation.

**Reproduction notes:** multiplayer bots teleported each character next to the nearest present, triggered the
prompt (`InputHoldBegin`/`InputHoldEnd`), returned to the lobby, then teleported to the sleigh and fired
`RequestBank` after 1 s (itself the A12 exploit, used only to make timing deterministic). Leaver via server
`Player:Kick`. Temporary marker script and test attributes removed; `places/GGE_Dev.rbxl` = `Place1.rbxl`, 20/20 = `main`.

**Outcome:** NOT PASS yet — exploit matrix has 2 FAILs (movement trust, owner decision pending); multiplayer
Results PASS except late join during Results (NOT VERIFIED); Output clean. M1 exit still needs the movement
decision (and fix or acceptance), controller emulator checks, and the owner playtest.

## M1-8b — Movement guard, PR #34 @ 794ccab (CLAUDE-RUN, 2026-11-22)

Scope: PR #34 (`codex/30-movement-sanity`, `Refs #30`), head `794ccabbf6764be804e70103e0f0e3e790edd5e0`, revised after
the NEEDS CHANGES review of `b8a9e02` (a lag stall locked out legit players). The guard samples horizontal root
position every 0.25 s and at pickup / bank; budget 20 studs/s, 28-stud burst. On a violation the server snaps the
root back to the last trusted position, confirms it, and shows "Movement interrupted. Try again." (existing
`Notice` remote, at most once per 3 s). CI green (7 Luau suites incl. movement). No DataStore, `DATA_VERSION` or
remote changes. Backup `places/backups/GGE_Dev_2026-11-22_pre-PR34.rbxl`; 6 scripts synced, 22/22 byte-exact in
Edit and on the multiplayer server.

**Code review + model check (Offline):** a line-for-line Node port of `MovementBudget` at a legit 16 studs/s:
- stalls up to 1.75 s are never flagged;
- 2–3 s stalls cause one snap-back, then play continues;
- with 0.3–1 s latency a snap-back repeats 2–4 times, then settles (no loop);
- a 165-stud teleport is never trusted after any wait.

### Solo (×0.5)
| # | Test | Method | Result |
|---|---|---|---|
| S1 | Teleport to the sleigh carrying 3, bank after 0.2 s | Client + Output | PASS: `reject speed`; snapped back; notice; coins 0, gifts kept |
| S2 | Same, bank after 1 / 3 / 6 s | Client + Output | PASS: already snapped back → `reject distance`; no payout (the 6 s case was repeated after a round boundary) |
| S3 | WalkSpeed 24 / 32 / 50 toward the sleigh for 5 s | Client | PASS: less progress than a legit walk; never reached the sleigh; banks `distance` |
| S4 | Teleport next to a present 60 studs away, prompt after 0.1 / 1 s | Client | No pickup. Not a server-path test: the log shows no request, so the prompt likely never fired |
| S5 | Recovery without reset: legit pickup, 30-stud vertical drop, walk to the sleigh, bank | Client + Output | PASS: +5 coins, 0 notices |
| S6 | Reset character, then immediate pickup | Client + Output | PASS: accepted, 0 notices |

### Multiplayer (local server, 3 players, full length)
| # | Test | Method | Result |
|---|---|---|---|
| M1 | Legit play, 2 full rounds (P1 + P2 walking bots) | Client bots + Output | PASS: 146 pickups and 8 banks accepted; **0 `reject speed`**, **0 movement notices** |
| M2 | Isolation: P3 moves 50 studs/s (root steps) while P1 + P2 play | Client + server sampling | PASS: P3 snapped back 21× in 12 s and held at its trusted position; P1 / P2 unaffected |
| M3 | Lag: `IncomingReplicationLag` 0.5 s (measured 0.55 s delay), then 0 → 1.5 → 0 → 2.5 → 0 while P3 moves at 16 studs/s | Server setting + client | PASS (no false positives): 0 snap-backs, 0 notices. The 28-stud threshold under a real stall was **not reproduced** in Studio (back-and-forth path, gradual delivery); covered by the model check |
| M4 | Correction toast | Client HUD | PASS: "Movement interrupted. Try again." shown (384×40 px at 1096×672) |
| M5 | Output | Server + clients | PASS: 0 errors / warnings from game code (P3 shows Roblox CoreGui errors from the unpublished local file only) |

**Test harness notes:**
- The Wrapscallion was anchored aside by a server command during the solo exploit tests and the last ~80 s of round 2, so carried gifts could be tested. This is not game behaviour.
- WalkSpeed in background client windows is throttled, so M2 / M3 used deterministic root steps.
- 2 pickups were refused as `distance` during the high-lag window. That's the existing range check under lag, not the guard.

**NOT VERIFIED:**
- phone layout of the toast (same toast as the verified catch notice, similar length);
- a late joiner (spawn rebase is covered by S6 and the session start);
- a real network or physical device;
- console and controller.

**Limitations (documented in the PR):**
- The guard protects pickups and payouts. Short hops within the 28-stud credit and vertical-only moves are possible; the long-run limit is 20 vs 16 studs/s legit.
- Corrections are not logged on the server; only interaction rejections are (`reject speed`).

**Outcome:** PASS at `794ccab`. Merged (owner-approved) as `9b3556b` (parents 817db17 + 794ccab; tree identical to 794ccab), 2026-11-22; issue #30 stays open (M1-8 exit items remain). Saved `places/Place1.rbxl` with PR #34's scripts and, after the merge, copied it to `places/GGE_Dev.rbxl` (= main @ 9b3556b; backup pre-PR34 kept).

## M1 — Owner playtest #1 (2026-11-22)

### USER-REPORTED (owner's own words, summarised; not Claude's assessment)
Solo, keyboard and mouse, Studio Play on `main` @ 394e569, full-length timing.

| Question | Owner verdict |
|---|---|
| Fun | **Boring** |
| Villain | **Too easy** |
| Replay | **Would not play again** |

Specific findings:
- The village is too small and lacks obstacles.
- Players can jump onto the red / green buildings, where the Wrapscallion can't follow.
- Presents respawn too quickly, so there's no scarcity.
- The villain lacks threatening pursuit and movement.
- There are no meaningful achievements, upgrades or between-round goals.
- The game needs suspense, discovery and replayability.

### CLAUDE-RUN (server Output from the same session; automated, separate from the owner's verdict)
| Metric | Value |
|---|---|
| Rounds completed | 0 of 3 planned (stopped partway through round 1, no Results shown) |
| Pickups / banks | 41 pickups; 7 banks of 5 gifts (35 gifts, 175 coins) |
| Catches / lost interest | 1 catch (5 gifts); 5 × "lost interest" |
| Capacity refusals | 7 (the sack was full most of the time) |
| `reject speed` / movement notices | 0 (no false positives from the movement guard in human play) |
| Game-code errors / warnings | 0 |
| Notable | every successful bank was followed by `reject empty`: a likely double-trigger on the bank prompt. Harmless, but logged as a follow-up |

**A0 reproduction (Claude, Studio, 2026-11-22):** cabin roofs are reachable by standing on the Wrapscallion's collidable torso (top 4) and jumping (root Y 20.3 peak, then standing at Y 13.1). The north wall is reachable solo via the sleigh body → backrest (top 6.5) (standing at Y 13.1). A wall-jump from the ground reaches feet ≈ 5 only. Fix issues: #36, #38.

**Outcome:** M1's mechanics are TESTED, but the owner playtest **does not pass** the design goal ("one full round is
fun to play"). Gameplay changes are planned in [[Gameplay_Improvement_Plan]] (Sprint 1 approved 2026-11-22).
Controller Emulator checks (#30 § G) are still to do.

## Sprint 1 A2 — Villain not standable + unreachable-target fallback, PR #42 (CLAUDE-RUN, 2026-11-22)

Scope: PR #42 (`codex/38-villain-unreachable`, `Refs #38`). Three review rounds:
- `9a75ba6`: NEEDS CHANGES;
- `fcdd6c7`: NEEDS CHANGES;
- `7d518de`: **PASS**, merged (owner-approved) as `d14904c`.

Every Studio candidate was **isolated**: `main`'s original map (walls/caps 10) plus only PR #42's scripts, with nothing from PR #40 or #41, byte-exact (23–24 scripts). Backups:
- `places/backups/GGE_Dev_2026-11-22_pre-PR42.rbxl`;
- `Place1_2026-11-22_PR40-candidate.rbxl`;
- `Place1_…_PR42-9a75ba6-candidate.rbxl`;
- `Place1_…_PR42-fcdd6c7-candidate.rbxl`.

### Round 1 — `9a75ba6` (solo ×0.5): NEEDS CHANGES
- **PASS:**
  - collision groups (villain and players don't collide);
  - the A0 villain-to-roof route fails;
  - airborne carrier caught in 1.5 s;
  - the first unreachable search approaches and waits 5 s;
  - ≤ 4 path computes/s;
  - Output clean.
- **FAIL:**
  - repeat searches (3 episodes) stood still about 23 studs away for 7–11 s;
  - a carrier on the sleigh body (top 3.5) was not caught in 20 s.

### Round 2 — `fcdd6c7` (solo ×0.5 + 3-player full length): NEEDS CHANGES
**PASS:**
- 5 search episodes all approach from 30–54 studs, arrive about 9 studs from the perch, and wait 5.0–5.1 s;
- stepping down during the wait → chase → caught in 2.1 s;
- sleigh-body carrier caught in 8.7 s;
- catch bounds, with the villain held still and temporary parts (test harness): no catch through a thin wall on flat ground, through a wall to a 3-stud platform, on a 5-stud platform, or on the lobby walkway 3.3 studs from the gate. The positive control (the same platform without the wall) was caught;
- collision groups survive respawn and late-added parts;
- both `DISABLE_PLAYER_COLLISION` settings are wired (Studio-only config edit, restored byte-exact). In 3 players with the default setting, players pass through each other (drop onto a head lands on the ground; walk-through gets to 0.3 studs);
- one perched carrier plus one reachable: the reachable carrier is caught 3.5 s after the alternate step.

**FAIL:** with **two** perched carriers and one reachable, the villain ping-pongs between the perched pair. The reachable carrier is chosen as the alternate but dropped after about 0.1 s, and was never caught (5 cycles in 28 s; 8 selections in the server log).

### Round 3 — `7d518de` (3-player full length): PASS
| Case | Result |
|---|---|
| P1 + P3 perched; P2 picks up during the villain's Wait beside P3, then stands on open ground 50 studs away | PASS: alternate → **continuous chase of P2 for 3.4 s** → caught; then the villain reacquires perched P1 |
| Release: P2 enters the lobby | PASS: dropped about 0.4 s after crossing, then chases P1 (this chase began directly, not through the alternate step; same eligibility rule) |
| Release: P2 climbs onto an unreachable roof during the committed chase | PASS: released within 0.4 s; then searches P1 normally |
| Release: catch | PASS: then re-targets P1 |
| Reacquire a perched carrier after it steps down | PASS: caught 0.8 s later |
| Path budget | PASS: ≤ 4 computes in any second |
| Isolation / Output | PASS: 0 game-code errors or warnings on the server and 3 clients (the only error lines came from Claude's harness script) |

**NOT VERIFIED in Studio:**
- release on bank or respawn (same eligibility rule: carried 0, or spawn outside bounds; code review only);
- physical player contact with `DISABLE_PLAYER_COLLISION = false` (physics settings verified, not two bodies colliding);
- real network latency, physical devices;
- the combination with A1 map changes (PR #40, still NEEDS CHANGES).

**Harness notes:**
- players were moved with in-budget root hops (≤ 18 studs/s), so the movement guard didn't intervene;
- the villain was held still only for the catch-bounds tests;
- prompts in background clients needed a scripted camera.

**Outcome:** PASS at `7d518de`. Merged (owner-approved) as `d14904c`, 2026-11-22. `places/GGE_Dev.rbxl` = `main` @ `d14904c` (original map). Issue #38 stays open until A1 lands and the combination is retested.

## Sprint 1 A1 — Remove unreachable map perches, PR #40 (CLAUDE-RUN, 2026-11-22)

Scope: PR #40 (`codex/36-unreachable-perches`, `Refs #36`), `tools/build-village.luau` only. Each candidate was this PR's map plus `main`'s scripts at the time (including the merged PR #42 villain from `5308eac` on), with nothing from PR #41. The builder was run twice in Edit mode (whitespace-compacted pastes of the exact file). Backups: `places/backups/GGE_Dev_2026-11-22_pre-PR40*.rbxl`.

| Round | Verdict | Key evidence |
|---|---|---|
| `b891e69` (walls / cabins 14, backrest non-collidable) | NEEDS CHANGES | Cabins held 6/6 from a 4-stud step. **Walls climbable**: the humanoid steps up about 3 studs onto a ledge with no overhang. **Solo route: lobby walkway rail (top 4) → SouthWestWall top**, walked 30 studs along it. A 2-stud sleigh / north-wall pocket the villain can't path into |
| `5308eac` (walls 18 + 2-stud overhang caps, cabins 17, rails set back 2, sleigh infill) | NEEDS CHANGES | All 11 targets held from 4- and 5.6-stud steps; rail route blocked; pocket sealed; 83 objects idempotent; paths 40/40. **New fall hazard**: the setback left a 2-stud unguarded walkway edge at the gate (walked west from (−7, 3, 73) → fell off the map) |
| `e3e989b` (full-length rails restored) | NEEDS CHANGES | Gate edge fixed both sides; rails → wall ends peak about 16 vs 18. **Rear sleigh deck safe spot**: the infill made the 3.5-stud deck 8 studs deep. A carrier at (0 / 4, 6.6, −69) was never caught over 2 rounds; at (0, 6.6, −64) it was caught |
| `22ab898` (deck 4 deep, pocket filled with an 18-stud wall block, deck-depth assert) | **PASS** | Deck probes caught: (0, −64) 2.3 s, (0, −65.9) 15.2 s, (±7.5, −65.9) 8.4 / 13.0 s. Old spots are inside solid geometry. Rear corners: no climb (peak 12.0) and caught 7.6 / 5.0 s. Bank +5. 83 objects ×2, 40 markers; paths 40/40 + BankZone + sleigh sides; patrol ≥ 16.3; Output clean. Merged (owner-approved) as `7370273` |

**Pre-existing, not from this PR:** jumping *outward* over the 4-stud lobby walkway rails drops a player off the map. The rails are unchanged from `main`; the M1 handoff listed this as NOT VERIFIED. It needs a follow-up.

## Sprint 1 A3 — Gift scarcity, PR #41 (CLAUDE-RUN, 2026-11-22)

Scope: PR #41 (`codex/37-gift-scarcity`, `Refs #37`):
- `PresentService`, `RespawnTickets`, `GameConfig.Presents` (`MAX_ACTIVE` 24, `RESPAWN_SECONDS` 25, `RESPAWN_JITTER_SECONDS` 5);
- tests.

Tested as the **merge with current `main`** (tree `3a80952` = `main` @ `7370273` + `83e76d3`). The later branch commit `40527c2` (merge of `main`) has identical `src` / `tools` / `tests`, with CI green. Backup `GGE_Dev_2026-11-22_pre-PR41.rbxl`.

| Test | Result |
|---|---|
| Round start | 24 presents on 40 markers. The next round was also 24, no duplicates, a different random set (15 / 24 overlap) |
| Cap | Never more than 24 present |
| Respawn | 3 isolated pickups replaced after 22.5 / 29.3 / 28.9 s, each on a different marker (`_38` → `_08`, `_39` → `_40`, `_40` → `_04`) |
| Pending respawn at round end | Reset despawned 23; 0 presents through Results and Intermission (no leftover refill); next round exactly 24 |
| Full sack | 6th pickup `reject capacity`; bank +25; 10-fire burst pays once (`empty`, `rate`) |
| Output | No game-code errors or warnings |

**Outcome:** PASS (functional). Merged (owner-approved) as `a2b23e9`. The gifts-per-minute target is measured in the combined retest below.

## Sprint 1 combined retest, `main` @ `a2b23e9` (CLAUDE-RUN, 2026-11-22)

Studio Edit and the 3-player server were both 24/24 byte-exact to `main`, with 83 generated objects, 18-stud walls and the 4-stud sleigh deck. Rounds were full length.

| Area | Result |
|---|---|
| Teleport-bank (lobby → sleigh) | PASS: no payout, snapped back |
| WalkSpeed 50 for 5 s | PASS: reached z 60 only, bank `distance` |
| Pursuit / catch | PASS: caught in 4.3 s solo; many catches in multiplayer |
| Target switching (3 players) | PASS: caught P1, then chased and caught P2 |
| Scarcity | PASS: 24 at round start, cap held, presents thinned to 12–16 under collection |
| Banking / Results | PASS: banks credited; Results `#1 Player1 (you) · 3 gifts · 15 coins` |
| Isolation | PASS: separate per-player state; 0 movement-guard notices |
| Path budget | PASS: ≤ 3 computes per second |
| Output | PASS: no game-code errors or warnings (server + clients) |

**Findings (for Sprint 2):**
1. **Sleigh deck rear edge is slow to catch.** A carrier at (0, 6.6, −65.9) was caught after about 50 s this run (15.2 s in the PR #40 run). The villain's Searching wait point is about 7 studs out, beyond the 5.5-stud low-platform catch range. Options: a closer fallback in front of the deck, low catch range about 6.5, or a deck about 3 deep.
2. **Scarcity doesn't reduce solo collection.** The same bot over 60 s from round start, villain held aside:

   | Config | Pickups per minute | Fewest presents in world |
   |---|---|---|
   | New: 24 / 25 ± 5 s | 20.0 | 14 |
   | Old: 40 / 6 s (Studio-only config edit, restored byte-exact) | 19.0 | 36 |

   The "about 50 % fewer" target is **not met solo**. Effect with several competing players: NOT VERIFIED.
3. **Villain vs a non-evading collector:** one bot made 18 pickups, 1 bank and was caught 10 times in 90 s (3-player session). Useful balance data for owner playtest #2.

**NOT VERIFIED:**
- multi-player present competition (bots in background Studio windows barely act);
- phone, physical devices, real network.

**Test harness notes:**
- player movement used in-budget hops (≤ 18 studs/s) with a stuck fallback;
- the villain was held still for exploit checks and measurements;
- prompts in background clients needed a scripted camera.

**Outcome:** core mechanics PASS on `main` @ `a2b23e9`. Owner playtest #2 next.

## Owner playtest #2, `main` @ `a2b23e9` (2026-11-22)

### USER-REPORTED (owner's own words, lightly cleaned up; not Claude's assessment)
Solo, keyboard and mouse, Studio Play, full-length timing, after all of Sprint 1 (A1 map, A2 villain, A3 scarcity).

| Question | Owner verdict |
|---|---|
| Fun | **Boring** |
| Villain | **Too easy; not aggressive enough** hunting the player down. It would walk away when the player was out of sight behind a building |
| Replayability | **No**: gifts are boring and not engaging |
| Gift scarcity | Okay, but still slightly too many; should be a bit scarcer |
| Safe spots | Anywhere out of sight |
| Frustrations | None |

**Owner direction (2026-11-22):**
- Stop making minor balance-only revisions to the graybox loop.
- Plan the next sprint around:
  1. persistent, fair pursuit;
  2. an extraction mechanic with risk/reward;
  3. Santa's Outpost as a safe hub;
  4. valuable rewards, progression and player-owned Christmas trees;
  5. escalating danger, with future support for multiple villains.

The plan is in [[Sprint2_Plan]].

### CLAUDE-RUN (server Output from the same session; automated, separate from the owner's verdict)
| Metric | Round 1 | Round 2 |
|---|---|---|
| Gifts banked | 20 (4 banks of 5, 100 coins) | 10 (2 banks of 5, 50 coins); Results `#1 … 10 gifts (50 coins)` |
| Catches | 0 | 0 |
| Chases dropped | 2 × `Chase -> Patrol` without a catch | 3 × `lost interest` |
| Other server rejections | — | 1 `reject distance`, 1 `reject capacity` (normal play) |
| Game-code errors / warnings | 0 | 0 |

Compared with playtest #1 (1 catch, 7 banks in under 3 minutes), Sprint 1 made the villain **no more threatening** to a human player: 0 catches in 2 rounds.

### Root cause of "walks away when out of sight" (Claude, code reading of `main` @ `a2b23e9`)
The villain does not track sight when deciding to give up. It drops a chase for three other reasons, and in play these look like losing sight:

1. **Time limit.** `Policy.NewInterest` gives each target a fixed 7 s chase window (`LOSE_INTEREST_SECONDS`). When it expires, the villain logs `lost interest` and ignores that player for 4 s, whether or not it can see them.
2. **No memory.** Target selection (`interest.Select`) only considers carriers inside `CHASE_RADIUS` 55 right now. Once a player leaves that radius, the villain has no last-known position, no investigation and no search: it switches straight to Patrol.
3. **Slower than the player.** The villain moves at 12 studs/s solo (14 in multiplayer) and the player at 16. Breaking sight behind a cabin adds path detours, so the gap grows until 1 or 2 ends the chase.

Line of sight is only used for direct steering and catching (`DIRECT_RANGE` 18).

## Sprint 2 S2-0 — Shared scaffolding, PR #48 @ `b404af4` (CLAUDE-RUN, 2026-11-22)

Exact head: `b404af4869fe5d4ac754b628f4b93e99b1e99f8f` (CI green). Issue #46.

**Code review: PASS.**
- **Scope matches #46:**
  - config split into `src/shared/Config/*` with `GameConfig` re-exporting every section;
  - 4 new server → client remotes;
  - `World/Zones` and `Progression/ProgressionState` + `ProgressionStore` (in-memory);
  - `tests/zones.luau` and `tests/progression.luau`;
  - CI steps.
- **Nothing else changed:**
  - no `src/server`, `src/client` or `tools/` changes;
  - no DataStore code;
  - no client → server remote.
- **Input checking:** `ProgressionState.Validate` rejects negative, fractional, infinite and NaN values, extra or missing fields, metatables and unknown versions.

**Studio (dev place, `GGE_DevPlace = true`, PlaceId 0):**
- Backups before sync: `places/backups/GGE_Dev_2026-11-22_pre-PR48.rbxl` and `Place1_2026-11-22_pre-PR48.rbxl`.
- Baseline 24/24 byte-exact to `main` @ `6d23151`.
- The 19 changed files were synced, giving **41/41 byte-exact** to `b404af4`.

| Check | Method | Result |
|---|---|---|
| Config equivalence | Server: deep, sorted serialization of the old `GameConfig` (captured before the sync) vs the new one, restricted to the 12 pre-existing top-level keys | PASS: identical, 2,495 / 2,495 characters |
| Startup | Server | PASS: all 7 services started; Output clean |
| Remotes | Server | PASS: exactly 11 (10 RemoteEvents + `GetPlayerState`). New: `ExtractionChanged`, `DangerChanged`, `RewardGranted`, `TreeChanged`. No new client → server remote |
| New modules in Roblox runtime | Server: `Zones`, `ProgressionState`, in-memory store | PASS: Outpost in and out, 2 extraction points, radius hit, per-user isolation, negative coins rejected |
| Scarcity | Server | PASS: 24 presents at round start |
| Pursuit / catch | UI (real pickup prompt) | PASS: caught 3.5 s after pickup (`stole 1`) |
| A12 teleport-bank | Remote (client teleport + `RequestBank`) | PASS: coins 0 → 0, snapped back, `reject distance` |
| A13 speed hack, WalkSpeed 50 for 5 s | UI | PASS: about 26 studs moved (unguarded about 250); 1 movement notice; bank refused |
| Normal banking | UI (walk to the sleigh) | PASS: +5 coins |
| Round end | Server log | PASS: reset despawned 24 presents; `results: #1 ShinobiPo1998 1 gifts (5 coins)` |
| Output | Server + client | PASS: no game-code errors or warnings |

**NOT VERIFIED:**
- **3-player isolation and villain target switching:** the owner skipped the 3-player session (2026-11-22). The PR changes no server or client logic, and these were PASS in the § Sprint 1 combined retest.
- **Path computes per second:** not re-measured. Villain code is byte-identical and its config equal.

**Risks for later lanes (not blocking):**
- `Zones.IsInExtractionRadius` uses a 3D sphere (radius 6 around y = 3), so jumping can leave the radius. S2-2 should decide whether to use a horizontal check.
- `Config/Outpost` bounds cover only the lobby platform (z 96–120), not the walkway (z 72–96). S2-3 owns the real footprint.

**Outcome: PASS** (solo + direct server tests) at `b404af4`, with the 3-player gap noted.
MERGED (Command Center approved, exact head reconfirmed, CI green) as **`a1bcc5d`**, 2026-11-22.

**Outstanding validation (carry into the first Sprint 2 lane PR session):**
1. **3-player regression on `main` @ `a1bcc5d`:**
   - per-player state isolation;
   - villain target switching;
   - 11 remotes visible on every client;
   - Results ranking;
   - Output clean.
2. **Path computes per second re-measured** (≤ 4/s budget) with the villain chasing, solo and with 3 players.

## Gameplay HUD from the Figma design, PR #63 @ `8555851` (CLAUDE-RUN, 2026-11-23)

Design: [Figma gameplay UI](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd) (desktop `2-130`, mobile `2-371`).

- **Base:** `main` @ `348daf6` (combat #60 and #61 merged).
- **CI:** green at `8555851`: `tests/hud.luau`, StyLua, selene, Rojo build and docs.
- **Studio dev place** (`GGE_DevPlace = true`):
  - backup `places/backups/Place1_2026-11-23_pre-HUD.rbxl`;
  - baseline 49/49 byte-exact to `main`;
  - after sync, **51/51 byte-exact** to `8555851`.

| Check | Method | Result |
|---|---|---|
| HUD builds, no errors | UI (Play, solo, 1879 × 1002 viewport) | PASS: Output clean (server + client) |
| Risk-zone chip | UI | PASS: "SAFE ZONE / Santa's Outpost" in the Outpost; "MEDIUM RISK / Toy Factory" at (40, 3, 40) |
| Round / extraction panel | UI | PASS: "INTERMISSION 00:07 · Gear up in Santa's Outpost"; "EXTRACTION OPEN 02:58 · Landing zone: East side"; follows the server rotation to West |
| Santa countdown | UI (real pickup, `RequestExtract` at the active point, guards held still) | PASS: SANTA ARRIVAL 00:08 … 00:04 → LOADING THE SLEIGH 00:03 … 00:01 → EXTRACTION OPEN; SECURED 0 → 5, GIFTS 1/5 → 0/5 |
| Loot counter | UI | PASS: GIFTS updated on pickup and on catch; SECURED on extraction |
| Villain threat | UI (real chase by FactoryGuard2) | PASS: hidden on Patrol; "VILLAIN THREAT · Hunting you" on Chase targeting the player |
| Catch notice | UI | PASS: "The Wrapscallion snatched 1 gift!" toast with a cranberry border |
| Health | UI | PASS: 100 / 100 from the replicated Humanoid |
| Hotbar | UI (key `2`, server-issued tools) | PASS: equips North Star; gold border; default backpack bar hidden; ammo 04/04 → 03/04 after one shot outside the Outpost |
| Long weapon name | UI | PASS: "Gingerbread Breaker" fits (TextScaled, 9–13 px) |

**Hidden on purpose (not implemented gameplay):** the shield bar and the throwable slot. `Hud.SHOW_UNAVAILABLE` shows labelled placeholders for design review.

**NOT VERIFIED** (Device Simulator check skipped by the owner, 2026-11-23):
- the mobile / landscape layout in the Device Simulator or on a phone (the layout maths at a scale of 0.8 on 844 × 390 has no overlaps);
- the gamepad L1/R1 hotbar cycle;
- multiplayer;
- the "Searching for you" / "Hunting nearby" threat states in play (they're unit-tested only).

**Notes:**
- Firing is blocked inside the Outpost by `CombatService` (expected).
- The guards were anchored for the extraction check and released afterwards.

## Shield Economy v1 + phone landscape HUD, PR #64 @ `7c3aaa5` (CLAUDE-RUN, 2026-11-23)

- **Base:** `main` @ `b6c60c6`.
- **CI:** green, including `tests/shields.luau` (tiers, eligibility, absorb/break, all-or-nothing `SpendCoins`).
- **Studio dev place:**
  - backup `places/backups/Place1_2026-11-23_pre-shields.rbxl`;
  - **55/55 byte-exact** to `e12c877`, then the two layout files byte-exact to `7c3aaa5`.
- **Coins:** earned through real pickups and extractions, with guards anchored on the server for the test and released after.

| Check | Method | Result |
|---|---|---|
| Startup | Server | PASS: `ShieldService` started; 16 remotes (+`PurchaseShield`, +`ShieldChanged`); Output clean |
| Rejections | Remote | PASS: `coins` (0 coins), `tier` ("Mythic"), `args` (42 / extra arg), `round` (Results phase), `location` (village at z = 60), `owned` (Light while Medium is equipped). None equipped a shield or moved coins |
| Duplicate purchase | Remote (two `PurchaseShield("Medium")` in one frame) | PASS: charged once (144 → 54), second one `rate` |
| Purchase | UI + Remote | PASS: Medium equipped; HUD "MEDIUM SHIELD 100 / 100"; SECURED 54; shop button opens the panel (click); cards show EQUIPPED / OWNED / 160 COINS (unaffordable) |
| Mobility | Server-set WalkSpeed | PASS: Light 15.52, Medium 15.04 (16 × multiplier); back to 16 when the shield is gone. Lower only, so the MovementGuard budget is unchanged |
| PvP damage (2 players) | Real `CombatFire` from Player2 (Jingle Blitz, 20 per hit) at Player1 with a Light shield | PASS: health 100, 100, 90, 70. ShieldChanged events: equipped 50/50 → hit 30/50 → hit 10/50 → broken. "Your shield broke!" notice; the shield row hides |
| Death | Server (Health = 0) | PASS: `cleared` event; secured coins kept (54) |
| Phone landscape (Device emulator, 750 × 381, touch) | UI | **FAIL → fixed:** the thumbstick covered the vitals and the smallest text was 7 px (the emulator also reports a keyboard, so the touch scale never applied). Fix in `7c3aaa5`: touch scale ≥ 0.9 and vitals lifted 110 px. Re-measured with the same values applied to the live HUD: 0 overlaps, nothing off-screen, smallest text 9 px, weapon slots 86 × 57 px |

**NOT VERIFIED:**
- the fixed layout from a fresh session start (it was checked by applying the same values to the running HUD);
- a physical phone;
- the gamepad hotbar;
- "Gingerbread Breaker" truncates at the phone scale (cosmetic).

## Christmas Coal Blasters: models + weapon feel, PR #66 @ `62bc60f` (CLAUDE-RUN, 2026-11-23)

- **Base:** `main` @ `87a853b` (#64 and #65 merged).
- **CI:** green, including the new `tests/weapon-shapes.luau` (R15 length budget, grip inside the body, muzzle at the front, ≤ 30 parts and ≤ 8 neon parts per blaster, built-in audio only).
- **Studio dev place:**
  - backup `places/backups/Place1_2026-11-23_pre-weapon-feel.rbxl`;
  - **58/58 byte-exact** to `35a4514`, then `WeaponFX` byte-exact to `62bc60f`.

| Check | Method | Result |
|---|---|---|
| Kit previews in Play | Server/client inspection | **FAIL (defect found):** the GGE-Coal-Blasters EditableMesh templates have `MeshContent = None` in Play, so the tools were invisible. Fixed: `WeaponModels` uses an uploaded-mesh template when one exists, else a proxy built from the kit's component bounds, palette and manifest attachments |
| Blasters equip on R15 | Client, Play | PASS: Jingle Blitz 20 parts, North Star 26, Gingerbread 25 (all proxy); handle 0.19 studs from RightHand; muzzle 1.5–1.9 studs in front of the root at shoulder height |
| Clipping | `GetPartsInPart` vs UpperTorso, LowerTorso, Head, left arm | PASS: 0 overlapping pieces for all three |
| Firing (server unchanged) | Real `CombatFire` | PASS: ammo 12 → 9, 4 → 3, 5 → 4; Output clean |
| Effects | Client | PASS: peak effect parts 7 (Jingle), 11 (North Star), 30 (Gingerbread; crumbs then cut to 2 per pellet) |
| Audio | Client, `Sound.TimeLength` | PASS: all built-in engine sounds load (0.57–2.59 s) |
| Recoil | Client, muzzle position in root space during a real shot | PASS: muzzle moves 0.22 studs back toward the hand, then settles |
| Camera kick | Client, camera pitch | **FAIL → fixed:** an 8-shot burst left the aim +3.99° (the default camera keeps the applied rotation). Fixed in `62bc60f`: drift 0.000° (8 Jingle Blitz shots, 3 North Star shots); peak kick 0.11° / 0.42° |

**NOT VERIFIED:**
- **Screenshots:** Studio's 3D viewport rendered black in this session (Play and Edit; GUI only), so there is no image evidence of the blasters.
- **Multiplayer:** the smoke test was skipped by the owner (2026-11-23). Shield-hit and break effects, the other player's view, and hit markers on a real hit are untested. The server `hitKind` path mirrors the PvP shield test in PR #64.
- **Mobile:** no frame-rate measurement and no physical device.

### Resumption: instant fire feedback + founder preview, PR #66 @ `a0c06d4` (CLAUDE-RUN, 2026-11-23)

- **Saved place on resume:** `Place1.rbxl` SHA-256 `FDF1B1E6…` (saved 22:16 by the environment lane). It held PR #66 `62bc60f` scripts exactly, plus PR #67's `VillageArt` and Codex's `GGECoalAssetPreview` rigs. Backed up as `places/backups/Place1_2026-11-23_2216_FDF1B1E6_pre-resume.rbxl` and restored byte-for-byte afterwards.
- **Change:** client-predicted muzzle flash, sound, camera kick and recoil at fire time. Tracers, impacts and hit markers stay server-confirmed. No prediction when out of ammo, reloading, inside the Outpost or under spawn protection.
- **CI:** green at `a0c06d4`. Studio: both changed files byte-exact; the other 56 scripts unchanged.

| Check | Result |
|---|---|
| Outpost shot (server rejects) | PASS: no predicted flash, ammo 4 → 4 |
| North Star in the village | PASS: flash 0.033 s after `Activate` (one frame), 1 flash (no duplicate when the server shot arrives), ammo 4 → 3 |
| Gingerbread Breaker | PASS: 4 port flashes + light at 0.002 s (predicted), server tracers at 0.051 s, crumbs at 0.10 s |
| Solo gameplay regression (guards anchored for the scripted run, then released) | PASS: 4 pickups → extraction +28 coins (SECURED 28); Jingle 12 → 11, North Star 4 → 3, Gingerbread 5 → 4; Light shield refused at 28 coins (`reject coins`); Output clean; 16 remotes |

**Founder preview (local, unpublished):** `places/GGE_FounderPreview_a0c06d4.rbxl` (SHA-256 `5AD64FD1…`, 211,506 bytes).
- **Scripts:** PR #66 `a0c06d4`, plus PR #67's `VillageArt` module as saved by the environment lane.
- **World:** as saved at 22:16 (environment pilot meshes included).
- **Codex's preview rigs:** moved to ServerStorage in this copy only.

**NOT VERIFIED:**
- multiplayer;
- screenshots (Studio 3D viewport black);
- real GLB meshes (upload refused: "not inside a directory approved for uploads");
- Blender MCP (no server registered for this Claude session).

## Founder feedback sprint, PR #68 @ `48d870a` (CLAUDE-RUN, 2026-11-24)

- **Base:** PR #66 head `472bd13`.
- **CI:** green at `48d870a`, including new villain hostile/attack tests and weapon `ReloadIK` checks.
- **Studio:** run in the founder preview copy (isolated). Changed scripts byte-exact to `48d870a`; the other scripts verified unchanged. Villains **not** anchored in any test below.

| Check | Method | Result |
|---|---|---|
| Blaster orientation (defect) | Client, muzzle direction in UpperTorso space | **FAIL → fixed:** the kit installer's grip pointed every blaster at the sky in the real R15 hold pose (dir (0, 0.99, 0.16)). Now dir (0, 0.11–0.19, -0.98…-0.99), up (0, 1, 0), 0 head clipping for all three |
| Two-handed hold | Client, IK gaps | Right hand at the chest hold point (position IK); **left hand within 0.73–0.94 studs of LeftHandIK (approximate; IKControl does not fully converge here)**. ReloadIK retarget is wired to the server Reloading attribute |
| Villain attack, empty-handed | Real pursuit within HOSTILE_RADIUS 18 | PASS: "The Wrapscallion hit you!", 25 damage per catch (75 → 58 → 42 → 21 → 0 with natural regen) |
| Elimination at exactly 0 (defect) | Server log | **FAIL → fixed:** health 0 was regenerated (0 → 1 → 3) before death. Now forced dead; verified Died fires at 0 |
| Catch while carrying | Real pursuit | PASS: stole 2 of 3 (ceil 50 %), then 1 of 1, each with 25 damage |
| Elimination drop + secured coins | Client + server | PASS: died, a `DroppedGiftBundle` with "1 dropped gifts"; secured coins 18 → 18 after respawn |
| Respawn penalty | Client | PASS: ELIMINATED screen with "Respawning at Santa's Outpost in 4"; respawn 5.35 s after death at (0, 4, 108) in the Outpost |
| Santa sleigh | Client, real extraction of 3 gifts | PASS: sleigh body Y 33 → 13 over 5 s with "SANTA ARRIVING 5…1"; hover with the elf lowering to Y ≈ 2 and back ("LOADING THE SLEIGH"); departs upward after banking; +18 coins once |
| Crosshair | Client | PASS: visible with a blaster, system cursor hidden; style per weapon from config |
| Prediction under latency | Network simulator 4G preset (45/55 ms, jitter 20/30, loss 0.4/0.5 %), **measured NetworkPing 124 ms** | PASS: predicted flash 2 ms after fire vs server tracer 166–184 ms (3 North Star shots). Network knobs restored to the recorded starting values (all 0) |
| Output | Server + client | No game-code errors |

**Founder preview:** `places/GGE_FounderPreview_48d870a.rbxl` (SHA-256 `D321BD91…`, unpublished). The previous preview `GGE_FounderPreview_a0c06d4.rbxl` is restored unchanged.

**NOT VERIFIED:**
- multiplayer (PvP, shields, simultaneous pickups, cross-client sleigh/IK) — needs a Server + 2 Clients session from the Studio UI;
- visuals (3D viewport black);
- left-hand contact quality;
- mobile/console layouts for the new UI.

**P1 houses:** proposal only (`docs/Map_Houses_Evaluation.md`).

## Combat animation and presentation sprint, PR #68 @ `2cf257a` (CLAUDE-RUN, 2026-11-24)

- **CI:** green at `2cf257a`, including the new `tests/weapon-pose.luau` timeline tests.
- **Studio:** the founder preview copy has the 9 changed scripts byte-exact to `2cf257a` (fingerprints).
- **Rendering:** Studio rendered both Edit and Play this session, so the checks below include screenshots.

| Check | Method | Result |
|---|---|---|
| Hold approach | Edit-mode R15 rigs posed by the solver, screenshots from 4 angles | Replaced the server IKControls, which had a 0.7–0.9 stud residual, with an analytic two-bone solve. The kit's long stocks (North Star 2.4 studs behind the grip) cannot shoulder on a standard avatar, so the hold tucks them under the right arm |
| Hold in play (defect) | Client, real avatar | **FAIL → fixed:** upgraded avatars use AnimationConstraint arm joints, not Motor6D, so the first build did not pose them. Now both kinds are supported |
| Hold in play | Client, all three blasters | PASS: right and left hand errors 0.00 studs; muzzle direction (−0.06…−0.04, ≈0, −1.00) in torso space |
| Hold after respawn | Server kill → client re-equip | PASS: respawn after 5.77 s at the Outpost (11, 3.8, 108); all three blasters hold with 0.00 hand error on the new character |
| Real fire + recoil | Real mouse clicks outside the safe zone, North Star | PASS: 4 shots, auto reload, ammo restored to 4; recoil drew the blaster back 0.22 studs; the HUD slot showed RELOADING with the cyan bar refilling |
| Reload sequence | Server Reloading attribute for 2.3 s (Gingerbread Breaker), sampled every 0.15 s | PASS: rolls to 33° and back to −1° by the end; left hand moves from the support point (0.10) to the gift cell (0.10–0.17) and back, within the reload window |
| Sleigh presentation | Server beacon attributes, Play screenshot | PASS (visual, not founder-approved): scroll-front sleigh, Santa, two galloping reindeer (lead nose glowing), hoof sparkles, the elf on its rope carrying the gift at the beacon |
| HUD | Play screenshots | PASS: the equipped slot is larger with a gold frame; ammo bars drain and turn red at ≤25 %; the bar refills cyan during reload; crosshair visible |
| Output | Server + client | No game-code errors |

**Founder preview:** `places/GGE_FounderPreview_2cf257a.rbxl` (SHA-256 `5D5AEFF8…`, unpublished). The earlier previews are unchanged.

**Not re-run this pass:**
- villain attacks, elimination by villains, extraction banking (that code is unchanged since `48d870a`, where it was verified);
- latency;
- multiplayer (needs a Server + 2 Clients session from the Studio UI).

**NOT VERIFIED:**
- founder visual approval of the poses, sleigh and HUD;
- other clients' view of the animation (each client poses every armed character locally);
- mobile and console layouts.

## Expedition slice 1, PR #69 @ `3618663` (CLAUDE-RUN, 2026-11-24)

- **CI:** green at `3618663`. New `tests/inventory.luau` covers:
  - starter and migration;
  - loadout validation (duplicates, slots, unknown keys, ownership, while deployed);
  - deploy escrow conservation;
  - stale-id finds;
  - single-shot extract, lose and recall;
  - a Died after extraction;
  - the recovery kit;
  - stack cap;
  - snapshot isolation.
- **Studio:** run in an isolated working copy of the founder preview. All 18 changed scripts were byte-exact to the branch (fingerprints) before play. Villains were live.

| Check | Method | Result |
|---|---|---|
| No automatic three-blaster kit | Client join | PASS: tools Jingle Blitz + North Star; stash 1 of each; loadout of 2 |
| Loadout intent validation | Client fires `SetLoadout` with `{"Fake"}`, a duplicate, and 3 slots | PASS: all rejected, loadout unchanged; a valid `{GB, NS}` reissues tools |
| Deploy | Walked out of the Outpost during a round | PASS: escrow `StockingSMG = 1`; stash GB 1, NS 1; server log "deploy … expedition 1" |
| Loadout locked while deployed | `SetLoadout` after deploying | PASS: rejected, loadout unchanged |
| Elimination loss | Server kill while deployed | PASS: Jingle Blitz lost, stash unchanged; respawn ~5.3 s at the Outpost with a recovery Jingle Blitz |
| Real expedition + extraction | Pathfinding bot, client intents only: deploy NS + GB, pick 3 real presents (a villain caught the player and stole 2), extract at the live east point | PASS: +8 coins; "Secured: Gingerbread Breaker, North Star"; flown home to (0, 4, 108) inside the safe zone; tools reissued; not deployed afterwards |
| Round-end recall | Deployed, waited for the round to end | PASS: "Returned to your stash: Gingerbread Breaker, North Star"; stash restored |
| Loadout UI | Play screenshot, real click | PASS (visual, not founder-approved): LOADOUT button in the Outpost; panel shows stash counts, EQUIPPED/EQUIP and the rules |
| Output | Server + client | No game-code errors |
| Notice order (defect) | Observed in the extraction run | **FAIL → fixed (`f440d0f`):** "Get to cover!" arrived after "Santa flew you home". Now the extraction notice comes first and the cover line is dropped when the expedition ends |

**Founder preview:** `places/GGE_FounderPreview_3618663.rbxl` (SHA-256 `B0CD3987…`, unpublished), built from the 2cf257a preview plus this slice.

**NOT VERIFIED:**
- live field find from a Rare or Golden present (chance-based; logic unit-tested);
- leaving the server while deployed (logic unit-tested via Lose);
- multiplayer;
- DataStore persistence (not enabled);
- mobile layout of the Loadout panel.

## E2 profile persistence, PR #69 @ `1e1151e` (CLAUDE-RUN, 2026-11-24)

- **CI:** green, including the new `tests/profile.luau`. It runs against a mock store with UpdateAsync semantics and covers:
  - a new player locks the profile;
  - a fresh lock from another server is refused and nothing is written;
  - a stale lock is taken over after a crash;
  - the escrow persists and the loader resolves it as lost;
  - a stale server's write is refused ("lost lock"), so lost gear can't be restored twice;
  - release on leave;
  - the same-server rejoin;
  - v1 → v2 migration keeps coins and ornaments;
  - unreadable data is never overwritten (neither acquire nor a blind save);
  - an invalid in-memory profile is never written;
  - DEV store name and ASCENSION refusal asserted.
- **Studio:** run in the working copy, with all changed scripts byte-exact to the branch.

| Check | Result |
|---|---|
| Backend | Unpublished file: "DataStore unavailable; using the in-memory store (nothing persists)". The profile flow runs the same transforms |
| Load + coin restore | "loaded … from memory" before DataService's session existed; the restore waited correctly. No errors |
| Saves | "saved (deploy)" on leaving the Outpost; "saved (eliminated)" on elimination |
| Lost-loadout fallback (defect) | **FAIL → fixed (`1e1151e`):** after losing both loadout blasters, the player got a recovery Jingle Blitz although the stash still held a Gingerbread Breaker. Now the owned Gingerbread Breaker is issued (re-tested in play) |

**Founder preview:** `places/GGE_FounderPreview_1e1151e.rbxl` (unpublished).

**NOT VERIFIED:**
- a real DataStore round trip across sessions and servers. It needs the place published to the GGE universe with Studio API access enabled, which is an owner action; I did not publish.


## Northpole Depot greybox (2026-11-24)

- Offline geometry and contract evidence is recorded in [[Northpole_Depot]]. Engine navigation, visual, gameplay, multiplayer and device outcomes are NOT VERIFIED.

## Northpole Depot integration, PR #71 @ `edea60f` (CLAUDE-RUN, 2026-11-24)

- **Base:** PR #70 `278c271` (Codex greybox), in isolated worktree `GGE_wt_depot` on branch `claude/northpole-depot`.
- **CI:** green. New `tests/spawn-picker.luau` plus Zones override tests. Extraction channel tests now pin their own timings.
- **Builder:** `node tools/build-northpole.mjs` on Node 24.14.1. v1 reproduced Codex's numbers (386 parts, 52 markers, all checks pass). v2: 526 parts, 78 markers, all checks pass, largest open circle 51 → 35 studs.
- **Studio:** isolated preview `places/GGE_NorthpoleDepot_ClaudePreview.rbxl`, made from a fresh copy of the byte-verified `GGE_FounderPreview_1e1151e.rbxl` (SHA-256 `07FAE925…`).
  - **Install:** geometry and marker digests matched the builder exactly, for v1 and for v2.
  - **Scripts:** all 13 changed scripts byte-exact to the branch.
  - **Rendering:** Studio renders only while its window is in the foreground. That was the cause of the earlier black viewports.

| Check | Method | Result |
|---|---|---|
| Visual layout | Edit-mode screenshots vs concept | v1: sparse snowfields, small houses (fixed in v2). v2: denser greybox with larger buildings and house clusters. **Not production visual quality** |
| Roblox navmesh | Server PathfindingService (agent radius 2, height 5) from the hub to 17 targets: every building floor and upper gallery, chalet uppers, tower deck, rail platform, 3 pads; and all 18 deploy spawns to the Workshop | PASS: 17/17 reachable, upper floors end at y 14 (via stairs); 18/18 deploy spawns reach the Workshop. Hub → POI walks are 378–771 studs (randomized deployment needed) |
| Randomized deploy | Walk out of the Outpost during a round | PASS: dropped at D06, then at D02 on a second deploy; standing on the floor; notice "Deployed to the Northpole Depot" |
| Depot presents | Server log | PASS: 27 depot present markers; pickups in the Workshop, the houses and the cottages |
| Field find | Rare present pickup | PASS: "find GingerbreadBreaker" (live; earlier only unit-tested) |
| Depot villains | Live pursuit in the Workshop | PASS: guard chased, "stole 2 … damage 25" |
| Contested extraction | Real channel at the live northeast rail pad | PASS: completed 45.1 s after the request; +36 coins; secured Gingerbread Breaker, Jingle Blitz, North Star; flown home to (0, 4, 108) |
| Pad rotation | Observed | PASS: rotation held during the channel, then switched to the south courtyard right after completion |
| R15 upper floor | Real walk with re-planned pathfinding from D02 into the Workshop and up the stair | PASS: reached the gallery (standing y 17.8) in 24 s |
| Sleigh at depot pad | Beacon attributes at the south courtyard, Play screenshot | PASS (visual): sleigh, reindeer and elf hover clear of the warehouse and courtyard cover |
| Elimination in depot | Server kill while deployed | PASS: lost Jingle Blitz and North Star; respawn at the Outpost (11, 3.8, 108) after the 5 s penalty; owned Gingerbread Breaker issued next; profile saved |
| Output | Server + client | No game-code errors |

**NOT VERIFIED:**
- damage interrupting a live channel (needs a second player or a villain on the pad; the logic is wired to `ShieldService.Damaged`);
- multiplayer (3–6 players, spawn line-of-sight against real players);
- the north pad (west forest) live sleigh run;
- mobile, gamepad and streaming performance;
- production visuals;
- live DataStore.

Codex's greybox reference place and the earlier previews are unchanged.

## CC02 interrupted multiplayer recovery (2026-11-24)

Baseline: draft PR #71 at `72c6424824a5c14718d6e33b336daf82fe0c7ea2`, gameplay at `edea60f`, stacked on #70 at `278c271d396e714263ae4b26ca4daa09d98f01db`. The saved preview and Claude transcript are preserved in the local CC02 recovery directory.

| Check | Evidence and result |
| --- | --- |
| Three-client deployment | Claude's server probe placed Player1 at D01, Player2 at D07 and Player3 at D11 after separating them. Player3 later reached the south courtyard with a gift using an assisted prompt. |
| PvP fire | **FAIL on the saved preview.** Player1 equipped North Star and sent two fire intents. Its listener received no shot event and Player3 remained at 100 health. The legacy server arena excludes the south pad at (22, 3, -230) and the surrounding 35-stud firing area before raycast or damage. |
| Arena patch | **PASS in Studio Edit.** Ran the exact working-tree bounds functions against the real preview. Nine cases covered the south pad, firing approach, far deployment, legacy area, seam, outside-map positions, the Outpost safe zone and the disabled-Depot fallback. The patch still needs a synced two-client run. |
| Contested interruption | **NOT VERIFIED live.** Extraction listens to the shield service damage event. Verify that an accepted hit during the channel cancels it, retains the carry and pays zero coins. |
| Sleigh and elf | **PASS for sleigh presence on both observer clients.** Player1 and Player2 saw its body over the south pad. Player2 was 455 studs away at the pad-distance sample. Cross-client elf animation and a complete interrupted departure remain open. |
| Outpost collision | Claude observed a character overlapping collidable `ShoulderEastWall`. Edit inspection measured center (13, 9, 97), size (10, 18, 2). A natural movement repro through the intended gate is pending. |
| Performance | One Studio client reported 15 FPS and no movement in that sample. The server later drove Player3 to the pickup and pad. This is a client-side observation from the multi-client host. Server frame timing and matched focused/unfocused and standalone client samples are missing. |

## CC02 live multiplayer combat validation (2026-11-24)

Studio Server + 2 Clients ran the unpublished Depot preview with in-memory profiles. The patched CombatService matched repository source byte-for-byte in Edit and on the live server (16,444 bytes, SHA-256 `B552BA066E3F0A8A0C91DF2B223734422F1CF41DFB669CBCE8F122A15007C493`). The isolated server fixture positioned both players through MovementGuard and seeded one Special gift via DataService. Both combat and extraction went through the actual client remotes and server handlers.

| Check | Live result |
| --- | --- |
| Outpost | Player1 equipped North Star and fired from inside the safe zone at Player2 in the Outpost. No CombatShot event and Player2 remained at 100 health. |
| Depot PvP | At northeast rail, a North Star shot across 17 studs registered as a health hit, reducing Player2 from 100 to 45. |
| Contested channel | Player2 received channeling, then cancelled and the damage-interrupted notice. Player2 still had one carried gift and zero coins in both client and server reads. |
| Successful retry | Same gift banked for +8 coins, carry fell to zero, and the active expedition ended with deployed gear secured and Player2 returned to the Outpost. Player1 remained at zero coins. |
| Cross-client sleigh and elf | Both clients sampled the local animation driven by the replicated beacon. Sleigh descended from Y 36.6 / 40.7 to about 13, the elf cycled down to Y 1.7 / 1.2, and both clients observed ascent and cleanup after payout. |

Hosted CI required a whitespace-only StyLua adjustment after the live run. The formatted CombatService matched Studio Edit byte-for-byte (16,447 bytes, SHA-256 `E35B634B44E112891D235D97D11AA0CABDBBD46EFDDB25EF0A14A4963F84A69E`). The temporary fixture was removed before the final preview save. The previous preview and evidence remain in the CC02 recovery directory. Outpost wall traversal and matched client/server performance sampling remain open from the earlier recovery.

## CC02 combat experience C1–C3, PR #72 @ 736cbe9 (CLAUDE-RUN, 2026-11-24)

Isolated preview `GreatGiftEscape/places/GGE_CombatPreview_736cbe9.rbxl` (SHA-256 `EDB065252FDE7EE2E0EFDBE5B8ADAE826AA5FDC33272C20D7D88A18903904B47`), copied from the validated Depot preview (`B5240D56…3CEB`, hash re-checked before copy). All changed scripts were synced and matched the branch by length + rolling hash. The CombatCamera StyLua re-wrap was re-synced (10,788 bytes, hash 1650472325) before save. Solo Play, one client, desktop mouse/keyboard.

| Check | Method | Result |
|---|---|---|
| Outpost, armed | UI | Mode `off`, cursor Default: no combat camera in the safe zone |
| Deployed hip | UI | Mode `hip`, shoulder offset applied, LockCenter, CameraRelative, camera distance 10.4 studs (fixed framing) |
| ADS | UI (right-mouse hold) | FOV 55, reticle gap scaled by 0.55; release returns to hip |
| North Star scope | UI | FOV 22, festive scope overlay on, crosshair hidden, local character hidden; exit restores FOV 70 and removes overlay |
| Semi-auto | UI | North Star 2.2 s hold fired 1 shot (4 → 3) |
| Auto | UI | Jingle Blitz (StockingSMG) 1.0 s hold fired 7 shots (12 → 5) |
| Manual reload | UI (R) | Reloading set, finished after 1.72 s, magazine full |
| Reload at full | UI (R) | Rejected (no reload) |
| Reload with arguments | Remote | `RequestReload("hack")` rejected |
| Reload burst | Remote | 5 valid intents: one reload started, no error |
| Death/respawn | Server kill + Client read | After respawn in the Outpost: mode off, MouseBehavior Default, RotationType MovementRelative, FOV 70, zoom range 0.5–128, CameraOffset 0 |

Pure tests: `tests/camera-policy.luau` (modes, Blend bounds, config sanity) runs in CI alongside `tests/aim-mode.luau`.

NOT VERIFIED: weapon switch while scoped or reloading; touch AIM/R buttons and gamepad L2/X on real devices; multiplayer combat regression (hit, safe zone, extraction interrupt) with the new camera; HUD panels showing through the scope lens; performance; founder feel approval. The interrupted 3-client session confirmed spaced deploy spawns and cross-client extraction notices but not the damage interrupt (P1 shots did not register; cause not investigated).

## CC02 combat reference pass, PR #72 @ 27181bc (CLAUDE-RUN, 2026-11-24)

Scope: founder reference sheet ([[Combat_Experience]]). Isolated preview `GreatGiftEscape/places/GGE_CombatPreview_27181bc.rbxl`, SHA-256 `72D85639857FE11E08D92DB9E04E8E2742AC9805256F3CAEB06B65FD834DD88F`. It was saved from the same isolated copy, with the test dummy removed before save. All 14 changed scripts matched the branch by length and rolling hash. CI green at `27181bc`, including the new `tests/stance-policy.luau` and the updated `tests/weapon-pose.luau`. The test used solo Play with one client on desktop. The R15 dummy was server-spawned and marked as a villain.

| Check | Method | Result |
|---|---|---|
| Hip framing | UI + screenshot | Camera 8.5 studs with offset (2.5, 1.1, 0). Character on the left and larger, comparable to the reference. Founder feel NOT VERIFIED |
| Scope | UI (RMB, North Star) + screenshot | Clean hairline reticle, dark edge and surround, HUD screens hidden, `4 / 4` ammo readout |
| Switch while scoped | UI (key 1 with RMB held) | Mode ADS, scope off, HUD restored, character visible |
| Reload cancel on swap | UI (R then key 2) | Reloading false, ammo kept at 8; no refill 2 s later (stale timer guarded) |
| Empty blaster on draw | Remote + UI | Empty → stow cancels reload → redraw starts reload → full after 1.8 s |
| Reload progress | Screenshot | Gold bar under the reticle, dimmed reticle, reload tilt pose |
| Damage numbers | UI + client read | Dummy 1000 → 920 for 4 hits. Four `GGEDamageNumber` billboards created, text `20`, plus `GGETargetBar`. Visual NOT VERIFIED: the Studio capture tool rendered no BillboardGui, including a plain red probe |
| Sprint | UI (Shift+W) | Server stance `sprint`, WalkSpeed 19.0 (cap 20 − 1), FOV 76 |
| Fire cancels sprint | UI (hold LMB with Shift held) | Stance cleared, WalkSpeed 16 |
| Crouch | UI (C) + screenshot | Stance `crouch`, WalkSpeed 8.8, bent-knee pose on the AnimationConstraint rig after fix `27181bc`, lowered view |
| Stance exploits | Remote | `"fly"`, extra argument and number rejected; a client-set attribute leaves the server at WalkSpeed 16 |
| Touch layout | UI (forced flag) + screenshot | FIRE (104 px), AIM, RELOAD, SPRINT and CROUCH arc on the right; active stance outlined gold. Real touch input NOT VERIFIED |

Fixed during the run: billboards are now parented to PlayerGui, and the crouch pose accepts AnimationConstraint joints.

NOT VERIFIED:
- Multiplayer: shield break, PvP damage numbers, target flash seen by observers, safe zone, extraction interrupt and the PR #71 Depot boundary fix under the new code.
- Real mobile and gamepad devices.
- Damage-number visuals.
- Performance.
- Founder feel approval.

### Multiplayer regression, Server + 2 Clients @ 27181bc (CLAUDE-RUN, 2026-11-24)

The founder started the session from the combat preview. The server ran on the in-memory profile store: "DataStore unavailable … nothing persists", so no live data was used. Players were moved by client-side steps under the movement cap; server-side teleports were reverted by MovementGuard.

| Check | Method | Result |
|---|---|---|
| Outpost blocks fire | Remote (P1 → P2, both inside the Outpost) | Ammo stayed 12/12; P2 at 100 HP; P1 camera mode `off` |
| Deploy | Server | P1 at D13, P2 at D08 (`deploy … at` log lines) |
| PvP hit inside the Depot | Remote, 33 studs apart in the South Courtyard | 2 accepted shots (rate limit applied to the third): P2 100 → 61 (2 × 20, then regen) |
| Shooter damage numbers | Client read (P1) | Two `GGEDamageNumber` labels `20` and a `GGETargetBar` were created |
| Observer feedback | Client read (P2) | 2 CombatShot v2 events with a 1-entry `hits` list, 2 target flashes, 0 damage numbers (shooter only) |
| Crouch replication | UI (P2 presses C) + client read (P1) | P1 sees P2 stance `crouch`; P2's knee transform −31° → −125° on P1's screen |
| Elimination | Remote | P2 reached 0 HP; log "eliminated -2 lost Jingle Blitz, North Star" |
| Respawn cleanup | Client read (P2) | Outpost spawn (0, 4, 108); aim off, stance cleared, MouseBehavior Default, FOV 70, offset 0, scope off |
| Server output | Console | No errors |

The PR #71 Depot boundary fix (`inArena` in CombatService) is unchanged in the diff. Fire from the Outpost stayed blocked, and shots inside the Depot still registered.

The shield break and extraction interrupt were not covered in this session; the follow-up run below covers them. Visual capture of observer effects remains NOT VERIFIED.

### Shield break and contested extraction, Server + 2 Clients @ 75ea7a2 (CLAUDE-RUN, 2026-11-24)

New: `Server/Services/DevHooks`, a ServerStorage BindableFunction. It is created only when `RunService:IsStudio()`, the place is marked `GGE_DevPlace` and the place is not ASCENSION. There is no remote. It grants coins (max 1000) or Standard gifts (max 5) for QA. A bad player argument returned `bad player`.

The founder restarted the session. In-memory store; preview `GreatGiftEscape/places/GGE_CombatPreview_75ea7a2.rbxl`, SHA-256 `F1C95E73A20552B0D8C9AEB89348619B8030468D347470EFE35E0580E947192C`, Studio sources byte-matched to the branch. CI green at `75ea7a2`.

| Check | Result |
|---|---|
| Shield purchase | Hook +100 coins; P2 bought a Light Shield through the shop remote (equipped 50/50; 60 coins left) |
| Shield absorb | A villain catch absorbed 25 into the shield (log "damage 0, health 100"); P1 shot 1 took the shield 25 → 5 (`hit`) |
| Shield break | P1 shot 2: `broken` event, P2 HUD shield row hidden, "Your shield broke!" notice, P2 edge flash at break thickness 34 |
| Shooter feedback | Kinds shield → break → health; numbers 20 (cyan), 20 (cyan), 20 (yellow); `ShieldBroken` pop created |
| Contested extraction | P2 carried 1 gift at the South Courtyard pad, channeling; a P1 hit at ~24% → `cancelled` and "Extraction interrupted: you took damage!" Gift kept (1/5), coins unchanged (60) |
| Uncontested retry | Completed after 47 s; "Extracted 1 gifts. +5 coins." (60 → 65); flown home to (0, 4, 108); gear secured |

NOT VERIFIED: visual capture of observer effects, real devices, founder feel.

## CC02 reference sheet 2 gaps, PR #72 @ ebbb526 (CLAUDE-RUN, 2026-11-24)

Preview `GreatGiftEscape/places/GGE_CombatPreview_ebbb526.rbxl`, SHA-256 `456C4657F6EA306A147921B5C8BE6B3F88379C344A9BE03ACD39910909A796EB`. The test dummy was removed before save. HudController, Crosshair, WeaponFX and CombatCamera byte-matched to the branch. CI green at `ebbb526`. Solo Play on desktop.

| Gap | Change | Evidence |
|---|---|---|
| ADS crosshair chevrons | Diagonal ticks stay in ADS around the centre dot. Cross arms now start at the gap, so there is clear space around the dot in hip and ADS | Element read in hip: 11 px arms centred at ±11, 3 px dot. In ADS: 7 px arms at ±7, four diagonal ticks at ±6, dot. Screenshots of both |
| Weapon name under ammo | `AmmoReadout` panel left of the hotbar: magazine in large type with the weapon name underneath (reserve ammo deferred) | Screenshot shows "12 / 12" / "JINGLE BLITZ", then "9 / 12" after firing |
| Target bar inside the scope | Damage numbers and the target bar moved from BillboardGuis to a screen-space overlay (`GGEDamage`, DisplayOrder 7, above the scope), projected each frame | Hip screenshot: yellow "20" and red bar above the dummy. Scope screenshot: "55" and red bar above the head inside the lens. This replaces the earlier billboard NOT VERIFIED |

NOT VERIFIED: real devices and founder feel.

## CC02 blaster damage, headshots and rarity, PR #72 @ 8c3c451 (CLAUDE-RUN, 2026-11-24)

Founder direction:
- North Star deals far more damage than the other blasters.
- A North Star headshot is an instant elimination.
- Other blasters' damage depends on blaster type and rarity.

Implementation:
- `Shared/Combat/DamageModel` (pure): damage = base × rarity multiplier, then a headshot multiplier, or the lethal amount for headshot-lethal blasters.
- Head hits are the Head part or a hat/hair accessory welded to it.
- Rarity tiers: Common ×1, Uncommon ×1.1, Rare ×1.2, Epic ×1.3, Legendary ×1.45.
- Blasters carry a server-set `Rarity` tool attribute. Defaults: Jingle Blitz Common, Gingerbread Breaker Uncommon, North Star Rare.
- Per-item rarity from world pickups is E3: it needs an inventory schema change, which was not made.
- North Star base damage 55 → 90. `LethalHeadshotDamage` 1000 exceeds Heavy Shield 150 plus 100 health.
- CombatShot `hits` entries add `headshot`; headshot numbers are larger and orange.

Preview `GreatGiftEscape/places/GGE_CombatPreview_8c3c451.rbxl`, SHA-256 `F9CB4B1CECC370FE32F9DD9D0B9B0EB24AFC2F7A93E45117B8E18EF39BF04AE9`. The four changed scripts byte-matched the branch. CI green at `8c3c451` with `tests/damage-model.luau`, which checks the tier order, North Star ≥ 3× any other projectile, a Common North Star above a Legendary of any other type, a lethal headshot through the Heavy Shield, and a non-lethal SMG headshot.

| Shot (solo Play, villain dummies at 1000 HP) | Server result |
|---|---|
| Jingle Blitz (Common) body | 1000 → 980 (20) |
| Jingle Blitz head | 980 → 950 (30, headshot) |
| North Star (Rare) body | 1000 → 892 (108) |
| North Star head | 1000 → 0 (instant elimination, headshot); orange "1000" in the scope screenshot |

NOT VERIFIED:
- A North Star headshot against a shielded player in live multiplayer; the unit test covers the arithmetic.
- Gingerbread Breaker pellets in Studio: it is not in the default deploy loadout.
- Balance feel.

## CC02 recovery and North Star balance (2026-11-24)

- Code checkpoint `211cfb9142d65dbccfa271ed97575016098e7dd3`. [CI #191 passed](https://github.com/ShinobiPo/GreatGiftEscape/actions/runs/45537844455), including all Luau tests, StyLua, Selene, Rojo, the sync payload build, Northpole geometry and docs checks.
- The North Star uses a provisional base headshot value of 130. Common through Legendary produce 130, 143, 156, 169 and 189 incoming damage. Automated tests use the production shield-state model and verify one hit at 100 health without shields, survival after one hit with 150 shields, and elimination on the second hit at each rarity.
- Inventory tests cover canonical rarity keys and weighted roll boundaries. Profile tests cover v2 migration with a fresh lock, a subsequent lock takeover, and preservation of coins, stash and deployed escrow.
- The local sync payload maps 81 scripts across three roots. The isolated RBXL is still the copied baseline. Studio failed to open the isolated file from the shell, so source synchronization in Studio and live multiplayer results are pending. The existing combat preview session was preserved.

## CC02 combined gameplay regression (2026-12-03)

- Combat source checkpoint `69b4f0a` is on [PR #72](https://github.com/ShinobiPo/GreatGiftEscape/pull/72) at `f34060553f94077e2bf4d753d787d379af46a31b`. All 20 repository suites passed in Studio's Luau engine.
- Persistence checkpoint `db66063` is on [PR #74](https://github.com/ShinobiPo/GreatGiftEscape/pull/74) at `68824ab3daf199b1d2c81a926399980af61b9f4c`. The isolated rarity integration checkpoint `93211b4` passed all 21 suites, including the mock delayed-save, final-release, reconnect and duplicate-extraction scenario.
- The disposable combined worktree applied combat `69b4f0a` over integration `93211b4`. All 21 suites passed together. Sync generated 82 scripts, documentation checks passed, and Depot geometry reported 21 approaches, 25 stair runs and 53 markers with zero failures.
- The unpublished `GGE_CC02_Combined_MemoryPreview.rbxl` was assembled from the verified stabilization baseline. SHA-256 `0985b02994a53b6bf3415cb420806ab9e2a1f0ad52ef558db00808063fe4d2ff`. Offline extraction verified all 82 managed sources, including the preview-only in-memory persistence override. Tests used mock data and made no DataStore calls.
- Still open: loading the new preview in Studio, actual two-client hip-fire/ADS/scope, shield feedback, villain shot awareness and retaliation, and contested extraction followed by a successful retry. Real UpdateAsync timing and server shutdown are unverified. Do not use real player data for validation.
