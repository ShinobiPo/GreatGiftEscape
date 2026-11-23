---
title: Sprint 2 Plan
status: accepted
last_verified: 2026-11-22
source: owner playtest #2 (Test_Results § Owner playtest #2), owner direction 2026-11-22, code reading of main @ a2b23e9
---

# Sprint 2 Plan: from graybox loop to a playable alpha (APPROVED by Command Center, 2026-11-22)

**Trigger:** owner playtest #2 in [[Test_Results]]. Sprint 1 fixed the exploits (perches, unreachable spots,
movement trust), but the owner still found the game boring, the villain too easy, and the gifts not engaging.
**Owner direction:** no more balance-only revisions. Build the five pillars below on top of the Sprint 1 systems,
which stay in place: MovementGuard, collision groups, goal resolver, scarcity scheduler, server-authoritative remotes.

This plan replaces Phase A4/A5 and part of Phase B of [[Gameplay_Improvement_Plan]]. Phase C's persistence gate still applies.

## 1. Pillars → what changes in the loop
| Pillar | Today (`main` @ `a2b23e9`) | Alpha target |
|---|---|---|
| **1. Pursuit** | 7 s chase timer, then ignore; no memory once the player leaves the 55-stud radius; slower than the player | The villain keeps hunting: it goes to the last-known position, searches nearby hiding spots, and only gives up after a real search. It stays fair through a telegraphed state ("!" / "?"), no wall-hacks (it only re-acquires with sight or noise), and an escape possible with skill |
| **2. Extraction** | Bank any time at the sleigh; 5 coins each; nothing at stake | Gifts are worth nothing until extracted. Extraction takes time at an exposed point, interruptible by the villain. Carrying more raises value and risk (slower, louder). Anything not extracted when the round ends is lost |
| **3. Santa's Outpost** | A lobby with rails | A graybox safe hub: the villain never enters and nothing can be picked up there. Players prepare here (loadout and upgrades placeholder, tree plot, leaderboard) during Intermission, then leave through a gate into the village |
| **4. Rewards and trees** | One gift type; session coins buy nothing | Gift rarity tiers (common, rare, golden). Coins and ornaments earned by extracting. A player-owned Christmas tree in the Outpost that visibly grows and decorates. **Persistent** ownership needs the DataStore gate (owner approval) |
| **5. Escalation** | Flat difficulty all round | A round danger level (Calm → Alert → Hunt) that raises villain speed, sight and search time. The villain service supports more than one villain instance; a second villain is post-alpha |

## 2. Dependency-ordered breakdown (one Codex PR each)
| # | Milestone | Depends on | Main files (owned by this PR) | Acceptance (Claude, Studio) |
|---|---|---|---|---|
| **S2-0** | **Shared scaffolding (small, first).** Split `GameConfig` into sections (`Config/Villain`, `Config/Extraction`, `Config/Outpost`, `Config/Rewards`, `Config/Danger`; `GameConfig` re-exports, values unchanged). Pre-register the Sprint 2 remotes in `Remotes.luau`. Add a pure `shared/World/Zones.luau` (Outpost bounds, extraction point list, `IsInSafeZone(pos)`) | — | `src/shared/Config/**`, `src/shared/Remotes.luau`, `src/shared/World/Zones.luau`, tests | Byte-for-byte same gameplay as `main` (full § Sprint 1 combined retest still PASS); CI green. It removes the two files every lane would otherwise edit |
| **S2-1** | **Persistent pursuit.** Replace the 7 s timer with a perception model: *Chase* (sight) → *Investigate* (walk to the last-known position, 8–12 s) → *Search* (check the 2–3 nearest cover points or markers around it) → *Patrol*. It re-acquires only with sight or noise, never through walls. Telegraph state via an attribute. Interest ends only after the search fails or the target enters the Outpost | S2-0 | `src/server/Villain/**`, `VillainService.luau`, `Config/Villain`, `tests/villain.luau` | Hiding behind a cabin no longer resets the villain: it reaches the last-known position in ≥ 90 % of trials. A skilled escape is still possible (bot metric: escape rate 30–60 %). 0 catches through walls. ≤ 4 path computes/s. M1-8 exploits still PASS |
| **S2-2** | **Extraction.** Turn `BankService` into extraction: a hold-to-extract channel (e.g. 3 s, +0.5 s per gift carried) at 1–2 exposed points. Taking damage or a catch cancels it. Unextracted gifts are lost at round end. Carry weight slows the player (server-set, guard-safe) | S2-0 | `BankService.luau` → `ExtractionService.luau`, `Config/Extraction`, `tests/banking.luau` | Server-authoritative channel: distance, state and round checks; no double payout (burst test like § M1-5); a catch during the channel cancels it; carried gifts are lost at 0; the movement guard shows 0 false denials when the player is slowed |
| **S2-3** | **Santa's Outpost (graybox).** Builder section for the hub: gate, plot pads, board. Uses `Zones.IsInSafeZone` for: no catch, the villain's path excluded, no pickups. Round flow: Intermission happens in the Outpost and the gate opens at round start | S2-0 | `tools/build-village.luau` (new tagged section), `RoundService.luau` (spawn and gate only), `Config/Outpost` | The villain never paths into the Outpost (path check); 0 catches inside; carrying gifts into the Outpost doesn't bank them (no exploit); builder idempotent; § M1-1 path checks still PASS |
| **S2-4** | **Gift rarity + reward currency.** Common, Rare and Golden tiers through `PresentTypes` (weights in config). A server announcement for Golden. Extraction pays coins and ornaments by tier (session only) | S2-0, merges after S2-2 | `src/shared/Presents/**`, `PresentService.luau`, `Config/Rewards`, `tests/presents.luau` | Tier rates within ±2 % over 1,000 rolls (unit test); Golden announced; payouts match the tier table |
| **S2-5** | **Danger escalation + multi-villain readiness.** A pure `Danger` policy (time and extraction events → level); the villain reads level multipliers. Refactor `VillainService` so each villain is an instance (no module-level state), spawning 1 | S2-1 | `src/server/Villain/Danger.luau`, `VillainService.luau`, `Config/Danger`, tests | Level changes are visible in the HUD; the villain's speed and sight scale with level; with a Studio-only config of 2 villains, both run without errors at ≤ 4 path computes/s each |
| **S2-6** | **HUD for the new loop (functional, not visual).** Villain state indicator, extraction progress bar, danger level, tier toasts, "lost N gifts" at round end | S2-1, S2-2 (and S2-4, S2-5 to show their data) | `src/client/Controllers/**` | Readable on desktop and Device Simulator phone layout; no new client authority |
| **S2-7** | **Christmas tree (session).** A tree on the player's Outpost pad gains ornaments as they extract; a visible tier per milestone | S2-3, S2-4 | new `TreeService.luau`, Outpost pad hook, `Config/Rewards` (tree section) | Tree state per player and isolated; it resets on leave (session only); 3-player check |
| **S2-8** | **Persistence (GATED).** Save coins, ornaments and the tree in `GGE_Profiles_DEV_v1` with a schema bump and migration | Owner approval: a saved Roblox experience; DEV DataStore only | `DataService.luau`, `docs/Data_Schema.md` | Covered by its own test plan once approved. **Not in the alpha unless approved** |

**Recommended order:** S2-0 → (S2-1 ∥ S2-2 ∥ S2-3) → (S2-4 ∥ S2-5) → S2-6 → S2-7, then the alpha playtest (#3). S2-8 runs only after the gate is approved.

## 3. Parallel lanes for browser Codex
"Gift Main 1" is this Claude session. It owns `docs/Test_Results.md`, `docs/Current_Sprint.md`, the plan docs,
`places/**` and the git-ignored test kit. Codex PRs must not edit those files. Claude records the evidence.

| Lane | PRs | Files only this lane touches | Can run alongside |
|---|---|---|---|
| **A: Villain** | S2-1 → S2-5 | `src/server/Villain/**`, `VillainService.luau`, `Config/Villain`, `Config/Danger`, `tests/villain.luau` | B, C, D |
| **B: Extraction** | S2-2 | `BankService` → `ExtractionService`, `Config/Extraction`, `tests/banking.luau` | A, C, D |
| **C: World / Outpost** | S2-3 → S2-7 | `tools/build-village.luau`, `RoundService.luau` (spawn and gate), `Config/Outpost`, `TreeService.luau` | A, B, D |
| **D: Rewards** | S2-4 | `src/shared/Presents/**`, `PresentService.luau`, `RespawnTickets.luau`, `Config/Rewards` | A, B, C |
| **E: Client HUD** | S2-6 | `src/client/**` | after A and B land |

Rules:
- **S2-0 merges first.** Without it, `GameConfig.luau` and `Remotes.luau` would conflict in every lane.
- One open PR per lane at a time.
- Two lanes never edit the same file. If a PR needs another lane's file, it waits or goes through an S2-0-style scaffold PR.
- `Bootstrap.server.luau` (service wiring) is touched only by S2-0, plus a one-line add per new service, merged in order.
- Sprint 1 and security protections are non-negotiable in every lane:
  - all remotes validated (type, range, rate, distance, round state);
  - movement changes stay inside the MovementGuard budget, or the guard config changes in the same PR;
  - no client authority over payouts, catches or zones.
- Claude validates each PR at its exact head, solo and with 3 players, plus the § M1-8 exploit regression, before the owner merges.

## 4. Minimal playable alpha vs later
| Minimal playable alpha (must have) | Later (not in the alpha) |
|---|---|
| S2-0 to S2-7: persistent pursuit with Investigate/Search, extraction with risk, the graybox Outpost hub, gift tiers + session rewards, danger escalation with one villain, functional HUD, session-only tree | **Visual polish:** Figma UI design, then the UI build; models, materials, lighting, VFX and audio for the villain, gifts, Outpost and trees |
| Graybox parts, placeholder billboards | **Additional villains** (a second spawned villain, then new villain types), Double Trouble events |
| Studio validation + owner playtest #3 | **Persistence** (S2-8, gated), shop and upgrades, lifetime progression, cosmetics |
| | Round events (Blizzard, Golden Rush), bigger districts (Phase D), console and mobile hardware validation (#30) |

**Alpha exit (owner playtest #3):**
- The owner answers "Fun: yes or mostly", "Villain: threatening but fair" and "Would play again".
- Hiding is no longer a guaranteed safe spot.
- At least one meaningful risk decision per run (extract now or push for more).

## 5. Carried-over items from Sprint 1 (fold in, don't do separately)
| Item | Where it goes |
|---|---|
| Sleigh rear edge slow to catch | Superseded if extraction moves off the sleigh deck (S2-2/S2-3). Otherwise it's an S2-1 acceptance case |
| Scarcity still slightly generous | S2-4 config (lower `MAX_ACTIVE` about 16–18 alongside the tiers), measured with the bot. Not a separate balance PR |
| Outward fall over the 4-stud lobby rails | S2-3 (the Outpost replaces the lobby) |
| #36 / #37 / #38 | Ready to close as done (Sprint 1 merged); owner approval needed |
| #30 Controller Emulator checks | Stays open; run during S2-6 HUD validation |

## 6. Command Center decisions (2026-11-22)
1. **Scope:** S2-0 to S2-7 approved as the first playable extraction alpha.
2. **Lanes:** A–E approved with strict file ownership, one open PR per lane. S2-0 merges first.
3. **Extraction:**
   - two separate exposed extraction points inside the dangerous village;
   - only one active at a time, clearly communicated;
   - the channel is server-authoritative and interruptible;
   - entering Santa's Outpost never banks automatically.
4. **Catch penalty:**
   - lose 50 % of carried gifts, rounded up;
   - extracted rewards are never removed;
   - unextracted gifts are lost at round end;
   - the penalty stays configurable for future difficulties.
5. **Persistence:**
   - S2-8 stays gated until after owner alpha playtest #3;
   - session-only progression is acceptable for the first alpha;
   - reward and tree state are built so a DataStore can be added later without a rewrite.
6. **Issues:** #36 / #37 / #38 closed with evidence (the unmet gifts-per-minute metric is noted on #37). #30 stays open.
7. **Villains:** multi-villain architecture is prepared in S2-5; one active villain for the alpha. Frostbite and Toy Taker are future tasks.
8. **Art:** no production art, lighting, animation or VFX in these gameplay PRs. The ASCENSION LABS asset pipeline runs separately.

**S2-0 issue:** #46, PR #48 merged as `a1bcc5d` (2026-11-22). **Lane issues (browser Codex, parallel):** S2-1 #49 (Lane A), S2-2 #50 (Lane B), S2-3 #51 (Lane C).
