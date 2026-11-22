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

### Proposed collector progression

**First experiment (after M1).** Award one visible, session-only collector title after a configurable
number of gifts are successfully banked. Use a text title so the experiment needs no new art,
currency spending, or persistent storage. Show progress toward the title and reset it when the
player leaves the server.

**After M2 DataStore validation.** Base collector levels on the lifetime number of successfully
banked gifts. Unlock cosmetic gift bags and visible titles through gameplay at configurable
milestones. Let players spend earned coins on capacity and modest, capped movement upgrades.
Validate persistence before implementing any permanent upgrades. Tune movement upgrades against
the chase so the villain remains a threat.

**After gift rarity ships.** Add occasional server-triggered rare-gift announcements. Use readable
text and an icon alongside rarity color, and rate-limit announcements to keep the HUD clear.

**Shared design.** Count gifts only after the server completes a successful bank. The server
owns progress, unlocks, and coin spending. Configure thresholds, costs, movement caps, and
announcement tiers separately from themed names and art. Use readable titles and touch-friendly
controls that fit the mobile HUD without covering movement controls.

## M3 — Cosmetics and polish
Part-based cosmetics, snow particles, and simple sounds made in-house or from owner-approved free sources.

## M4 — Release prep
Mobile layout pass, multiplayer stress test, publish decision (owner).
