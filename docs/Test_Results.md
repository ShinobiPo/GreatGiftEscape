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
