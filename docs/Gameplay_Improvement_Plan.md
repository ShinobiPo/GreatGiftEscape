---
title: Gameplay Improvement Plan
status: accepted
last_verified: 2026-11-22
source: owner playtest #1 (Test_Results § M1 owner playtest), code inspection of main @ 394e569, LihFolk V2 references
---

# Gameplay Improvement Plan (Sprint 1 approved by the owner, 2026-11-22)

**Trigger:** owner playtest #1 in [[Test_Results]]: *boring, villain too easy, would not play again*.
The core systems work and are tested (M1-1 … M1-8b). This plan changes **difficulty, scarcity, space and goals**
in small PRs on top of them. No big map rebuild, no publishing, no DataStore until approved.

## 1. What the code does today (main @ 394e569)
| Area | Current behaviour | Why it feels weak |
|---|---|---|
| Village (`tools/build-village.luau`) | 176 × 144 studs, 6 flat-roofed 12 × 10 cabins, open streets, 40 markers on an 8 × 5 grid | Open sight lines; nothing to route around; flat roofs as safe perches (owner-reported) |
| Villain (`VillainService`, `Villain/Policy`, `Villain/Navigator`) | Chases carriers only, radius 55, speed 12 / 14 vs players 16, drops a chase after 7 s, path `AgentCanJump = false`; a failed path → Patrol | Always slower than the player; an unreachable target just ends the chase |
| Presents (`PresentService`, `RespawnTickets`, `PresentTypes`) | 40 at once, the same marker respawns after 6 s, one type ("Standard", 5 coins) | Never scarce, no discovery, no risk/reward choice |
| Rounds (`RoundService`, `RoundCycle`, `Leaderboard`) | 15 / 180 / 8 s loop, results top 5 | No events, no escape moment, no goals |
| Economy (`GameConfig`, `PlayerSessions`) | 5 coins per gift, capacity 5; coins live only for the session (no DataStore) | Coins buy nothing; nothing carries over |

Measured in the owner session: 7 full sacks banked and 1 catch in under 3 minutes. The villain gave up 5 times.

## 2. Extend, don't rebuild
| Existing system | Extension |
|---|---|
| `Villain/Policy` (pure, unit-tested) | Sprint bursts, late-round enrage, target-reachability rules: all pure functions with tests |
| `Villain/Navigator` | A goal resolver (project the target down to the floor, last grounded position, ring samples) and an explicit "unreachable" result. No `failed` → Patrol shortcut |
| `PresentService` + `RespawnTickets` | Longer, jittered respawn; spawn at a **random empty marker** instead of the same one; a cap on active presents below the marker count |
| `PresentTypes` catalogue (already weighted) | Add rare types (e.g. Golden, 25 coins, ~5 %) with a server announcement via the existing `Notice` remote |
| `RoundService.PhaseChanged` | A round-event hook (one event per round, chosen by the server) and the M1.5 escape window |
| `PlayerSessions` round stats + `Leaderboard` | Per-round goals and session achievements computed from the stats that already exist |
| `GameConfig.Carry.UPGRADES` (defined, unused) | A capacity shop, once coins persist (M2, DataStore approval) |
| `MovementGuard` | Stays as is. Any change that raises player speed above 16 must stay under its 20 studs/s budget, or the guard config moves with it in the same PR |
| `tools/build-village.luau` | Pitched roofs and a small set of obstacles inside the current bounds. The builder already replaces only its own tagged objects |

## 3. Phases and milestones (one small Codex PR each)

### Phase A — Threat and scarcity (Sprints 1–2): fixes the four priority complaints
| # | Milestone | Main files | Acceptance (Claude, Studio) |
|---|---|---|---|
| A0 | **Reproduce rooftop access** (Claude only, no code) | `places/test-kit` | Document every route onto a cabin roof (jump, villain, player, edge) with positions |
| A1 | **No rooftop safe spots**: pitched (wedge) roofs on all 6 cabins + caps that can't be stood on; nothing else in the map gets taller | `tools/build-village.luau` | 0 standable surfaces above 6 studs on cabins, by every A0 route; the villain reaches all 40 markers; the M1-1 path check still passes |
| A2 | **Unreachable-target fallback**: goal resolver + "wait at the nearest reachable point, then switch target" instead of an instant Patrol | `Villain/Navigator`, `Villain/Policy`, `VillainService`, tests | A player on any unreachable spot is never safe for > 5 s while carrying (the villain waits below and resumes); 0 path-compute spin (≤ 4 computes/s kept) |
| A3 | **Gift scarcity**: respawn 6 → ~25 s ± jitter, a random empty marker, max active ~24 of 40 | `PresentService`, `RespawnTickets`, `GameConfig`, tests | Active presents stay ≤ cap; no marker respawns twice in a row; the bot measures gifts/min down ~50 % vs baseline |
| A4 | **Stronger pursuit**: telegraphed sprint (e.g. 18 studs/s for 1.5 s, 6 s cooldown, after 2 s of locked chase); last-45-s enrage (+2 speed, +15 radius); lose interest 7 → 10 s; a heavier sack slows the carrier (16 → min 13 at 5 gifts, server-set) | `Villain/Policy`, `VillainService`, `GameConfig`, tests | Solo bot: catches/round 2–5 (was ~1 for a human); banks/round ~3–4 (was 7); the owner can still escape with skill; the movement guard shows 0 false denials |
| A5 | **Light obstacles**: 10–14 fences, hedges, crates and snowdrifts forming alleys and chokepoints; low (≤ 3 studs, jumpable) or tall with sloped tops | `tools/build-village.luau` | No new perches; villain paths to all markers; no stall > 2 s; part count + ≤ 150; server heartbeat 60 Hz |

### Phase B — Suspense and discovery (Sprints 3–4)
| # | Milestone | Acceptance |
|---|---|---|
| B1 | Rare presents (Golden 25 coins, ~5 %) + a server announcement + a villain interest bonus toward a Golden carrier | Spawn rate within ±2 % over 1,000 rolls (unit test); announcement readable on phone |
| B2 | **Escape window** (existing M1.5 design): last 30 s the sleigh boards; boarding bonus; carried gifts lost at 0 | Bonus only when on board at 0; boundary tests like § M1-7 |
| B3 | Villain telegraphs: a placeholder bow glow / "!" billboard when it locks on, plus a sprint warning | Telegraph visible ≥ 0.5 s before a sprint; readable on phone |
| B4 | **Round events** (one per round, server-chosen): Golden Rush, Blizzard (shorter sight, slower players), Double Trouble (2nd villain at ≥ 3 players) | Each event unit-tested for selection; perf with 2 villains ≤ 4 path computes/s each; Output clean |

### Phase C — Goals and progression (Sprint 5+, persistence gated)
| # | Milestone | Gate |
|---|---|---|
| C1 | Per-round goals ("Bank 10 gifts", "Escape 3 chases") shown at Intermission; rewarded with coins (session) | None |
| C2 | Session achievements and titles (first step of #17) | None |
| C3 | Persistent coins + capacity shop (`GameConfig.Carry.UPGRADES`) | **Owner approval**: a saved Roblox experience for DataStore (DEV store only), Data_Schema bump + migration |
| C4 | Lifetime achievements, cosmetics (M3) | C3 |

### Phase D — Bigger world (after A–C prove fun)
District expansion within a new builder section. Only after the owner says the core loop is fun in a small map.

## 4. First recommended sprint (Sprint 1, about 1 week)
**A0 → A1 → A2 → A3**, then a full regression and an owner playtest #2.
- A0 (Claude) first, because A1's fix depends on how players actually climb.
- A1 and A3 touch different files and can be two parallel Codex PRs. A2 follows A1 (same goal: no safe spots).
- A4 tuning goes into Sprint 2 with A5, so difficulty is tuned against the final layout.

**Sprint 1 status (2026-11-22):** approved by the owner.
- **A0 done** (Claude, Studio, `main` @ 394e569). Two confirmed perches:
  1. Standing on the Wrapscallion's collidable torso (top 4) and jumping onto a cabin roof.
  2. Solo, with no villain: sleigh body → backrest (top 6.5) → north wall (top 10), whose connected walls form a walkway.

  Jumping from the ground reaches about 5 studs only. The default `MaxSlopeAngle` of 89° means pitched roofs alone don't help.
- **Codex issues:** #36 (A1 perches, `tools/` only), #37 (A3 scarcity, presents only), #38 (A2 villain not standable + unreachable fallback, after A1).

**Sprint 1 exit:** no rooftop safe spots; gifts are visibly scarce; the villain never gives up on a reachable
carrier because of a path failure; § M1-8 exploit regression still PASS; owner playtest #2 recorded (USER-REPORTED).

**After owner playtest #2 (2026-11-22):** Sprint 1 exit met technically, but the owner still found the game boring. A4/A5 and parts of Phase B are superseded by [[Sprint2_Plan]] (approved 2026-11-22).

## 5. Testing plan (every milestone)
1. **CI unit tests** for each pure rule (Policy, scarcity scheduler, event picker).
2. **Claude Studio pass** (byte-exact sync, backup first): the milestone's acceptance table, the § M1-8 exploit
   regression, multiplayer (3 clients), phone layout for any UI, Output clean.
3. **Metrics bot** (git-ignored test kit): the same walking bot each time; report gifts/min, banks/round,
   catches/round, chases dropped, unreachable-target time, path computes/s, against the owner baseline above.
4. **Owner playtest** after Sprint 1 and Sprint 2, with the same questions (fun, villain, replay), recorded as USER-REPORTED.

## 6. Technical risks
| Risk | Mitigation |
|---|---|
| Rooftop access route unknown until reproduced | A0 before any code |
| Obstacles break navmesh / create stalls | A5 keeps heights simple; path check over all markers; stuck detection already exists |
| Difficulty overshoot (frustrating, esp. on phone) | All numbers in `GameConfig`; bot metrics + owner playtest; tune in small steps |
| Speed changes vs the movement guard | Carrier slow-down only lowers speed; any boost above 20 studs/s must update the guard config in the same PR |
| Two villains / events cost | Path budget per villain; heartbeat and computes/s measured |
| Persistence needs a saved experience | C3 explicitly gated on owner approval; until then progression is session-only |
| Scope creep | One milestone per PR; Phase D only after the owner says it's fun |

## 7. Ownership (no overlapping files)
| Who | Owns |
|---|---|
| **Codex** | All code: `src/**`, `tools/**`, `tests/**`, CI. One PR per milestone, branch `codex/<issue>-<slug>` |
| **Claude (Gift Main 1, this session)** | A0 reproduction, Studio validation, metrics bot (`places/test-kit`, git-ignored), reviews, and docs: `docs/Test_Results.md`, `docs/Current_Sprint.md`, this plan |
| **Owner** | Approvals, playtests, the persistence gate, and the open docs PRs #18 / #24 (both edit `docs/Milestones.md`; fold this plan into Milestones only after those are merged or closed) |
| ASCENSION sessions | Separate repo; no shared files |

Two Codex PRs may run in parallel only when their file lists don't overlap: A1 (`tools/`) and A3 (`PresentService`, `RespawnTickets`) do not.
