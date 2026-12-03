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

## Future proposal — Training Camp and Santa's Supply Shack

**Proposed after the core game.** Finish and validate the M1 round loop, multiplayer banking,
villain behavior, round cleanup, and the exploit pass first. Keep development at $0 with native
Roblox Parts, built-in prompts and UI, and the existing toolchain.

| Feature | Dependencies | Estimated complexity | Smallest playable version |
|---|---|---|---|
| Obstacles and shortcuts | Validated village routes and villain pathfinding | Low to medium. Geometry is simple; path and mobile retesting take most of the effort. | Add one low snowbank and one wide side route with an unobstructed main route. Keep both out of the lobby entrance and sleigh approach. Verify the villain can navigate around them within its existing path budget. |
| Snowball Trap | Round cleanup, villain state and server-owned item use | Medium. Requires validation, timed recovery and multiplayer abuse tests. | One fixed placement point and one temporary item that briefly pauses only the Wrapscallion. Use a touch-friendly prompt with text for availability and cooldown. |
| Santa's Supply Shack | Server-owned earned coins, trap inventory and round lifecycle | Medium. Purchase and item grant must be atomic, with clear HUD feedback. | One lobby kiosk and one listing for the trap. Buy during intermission for the upcoming round. Show the price, owned state and expiry. |
| Optional lobby running challenge | A safe route separate from spawn and the gate, plus server checkpoint timing | Low for practice. Higher if completion grants persistent upgrades. | One short marked route with a start prompt, ordered checkpoints and a session-only best time. Keep it optional and award no gameplay advantage in the first version. |

**Trap rules.** The server verifies active round, living player, available charge, proximity to the
fixed placement point, and the permitted village zone. Requests are rate-limited. Start with one
charge per player per round and one armed trap server-wide. Only the villain can trigger it. The
server consumes a charge on successful placement, prevents overlapping stuns, and gives the villain
a shared immunity window longer than the stun. Traps have no player damage, collision, or movement
effects and cannot be placed at the lobby, gate, or sleigh. Unused charges and armed traps expire
when the intended round ends.

**Temporary items and permanent progression.** The Shack uses earned session coins. The server
checks price, purchase location, phase, and ownership, then deducts coins and grants the item in
one operation. Clients send purchase or use intents. Prices, timing, limits, map markers, and
theme labels are configurable. Consider a modest capped speed improvement from training only
after M2 DataStore validation and chase-balance tests. The persistent unlock depends on
server-verified checkpoint completion and belongs to permanent progression.

**Pilot order.** Test the route change first. Then test the one-item Shack and trap together
in solo and multiplayer. Add optional training practice as a separate follow-up. Verify the
touch prompts, clear status labels, and course readability in phone landscape without covering
the main HUD or movement controls.
