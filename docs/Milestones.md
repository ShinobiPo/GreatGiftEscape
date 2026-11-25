---
title: Milestones
status: planned
last_verified: 2026-11-21
source: owner kickoff brief 2026-11-21
---

# Milestones

## M0 — Scaffold (this session): IMPLEMENTED locally
Rojo layout, stubs, config, docs, tools, CI file and local Git. Not on GitHub; no Studio place yet.

## M1 — First playable: gray-box round loop
Goal: one full round is fun to play in Studio with placeholder parts, both single-player and in a 2-player
local test.

| # | Task (one Codex PR each) | Acceptance (Claude tests in Studio) |
|---|---|---|
| 1 | Map builder script (`tools/`) + world contract | Village, 40 spawns, sleigh, villain spawn and lobby exist; Output clean |
| 2 | DataService session state | State created on join and cleared on leave; `GetPlayerState` returns the caller's own state |
| 3 | RoundService loop + HUD timer | Intermission 15 → Round 180 → Results 8 → repeat; HUD shows state and seconds |
| 4 | PresentService spawn + pickup | 40 presents; pickup adds 1 carried; blocked at capacity 5 and outside a round; respawn after 6 s |
| 5 | Banking at the sleigh | In range: carried → 0 and coins += 5 × n; out of range rejected; spam rate-limited |
| 6 | VillainService chase + steal | Chases the nearest carrier; a catch sets carried to 0 and shows a notice; 3 s cooldown |
| 7 | Round reset + results | Round end clears carried, despawns presents and shows the top banked |
| 8 | Exploit pass | Far bank, spam, over-capacity and off-round pickup are all rejected on the server |

Exit criteria: all 8 PASS in [[Test_Results]], Output free of errors, and an owner playtest (USER-REPORTED).

## M1.5 — Escape moment
Sleigh boarding in the last 30 s, a bonus for boarding, and lost presents at 0.

## M2 — Progression
DataStore (DEV) coins and a capacity-upgrade shop. Needs a saved Roblox experience (owner approval).

## M3 — Cosmetics and polish
Part-based cosmetics, snow particles, and simple sounds made in-house or from owner-approved free sources.

## M4 — Release prep
Mobile layout pass, multiplayer stress test, publish decision (owner).

## Extraction roadmap (dependency order, founder direction v2, 2026-11-24)
Each step ships as a playable, tested slice; the loop stays fun at every step. Scope frozen ([[Game_Design]]).

| Step | Slice | Depends on | Status |
|---|---|---|---|
| E1 | Inventory record, equipment ownership, loadout selection, deploy escrow, loss on elimination, extraction reconciliation, round recall, recovery kit | — | IMPLEMENTED + TESTED (PR #69) |
| E2 | DataStore persistence for inventory v1 (session lock, UpdateAsync, migration) | E1, owner approval (given 2026-11-24, DEV store) | IMPLEMENTED + unit-tested; live DataStore NOT VERIFIED (needs a published place) |
| E3 | World blaster and material pickups (Codex-placed markers), rarity tiers in config | E1, [[Environment_Contract]] markers | PLANNED |
| E4 | Contested extraction: ~45 s, visible and audible to rivals, interruptible; keep the sleigh show | E1 | IMPLEMENTED + TESTED solo (PR #71); damage interrupt NOT VERIFIED live |
| E5 | Randomized safe deploy points + Village hub split from the expedition map | Northpole Depot | IMPLEMENTED + TESTED solo (PR #71, 18 Depot spawns) |
| E6 | Consumables (cookies, milk) with interruptible server-validated use | E1 | PLANNED |
| E7 | North Star scope, hit-location damage, crit balance vs shields and rarity | E3 | PARTIAL: scope, headshots and rarity damage tiers IMPLEMENTED on PR #72; per-item rarity waits for E3 |
| E8 | Villain archetypes and district spawn policies | Codex districts | PLANNED |
| E9 | Crafting, merchants, storage, personal trees and ornaments | E2, E3 | PLANNED |
| E10 | Santa's Wish Drop (earnable first; paid only after the compliance gate) | E2, E9 | PLANNED |
