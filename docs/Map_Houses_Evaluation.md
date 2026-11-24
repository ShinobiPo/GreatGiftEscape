---
title: Larger playable houses — evaluation
status: proposed
last_verified: 2026-11-24
source: founder feedback sprint (P1), current builder and Config/Village, environment lane state (PR #67)
---

# Larger playable houses (P1) — evaluation, no map changes

**Founder ask:** larger, Fortnite-inspired playable houses with accessible interiors, multiple rooms, proper ceiling heights and real combat spaces, in original Christmas architecture at Roblox avatar proportions.

## Current truth
- The village already has three enterable buildings (BuildingService: doors, window vaults, guard door rules) inside the Neighborhood, Toy Factory and Gift Vault districts (`Config/Village.DISTRICTS`).
- The environment lane (Codex, draft PR #67) owns visual dressing. The Outpost V2 pilot is the only authorized hero build. Command Center rejected V1 hero art for final use; other heroes are paused.
- The collision, navigation and extraction layout is preserved by decision, and passed gameplay signature checks.

## Proposal (for Command Center; not implemented)
| Item | Recommendation |
|---|---|
| Scale | R15 eye height ≈ 4.7 studs. Rooms 12–16 studs wide, ceilings 12–14 studs (doors 8 × 5, windows sill 3.5), stairs 1 stud rise per 1.5 run. Avoids the cramped 10 × 12 cabins that block blaster sightlines |
| Layout | Two-room ground floor plus one loft per house: a front room (gift spawn + cover), a back room (second exit), a loft (sightline over one street). Every room has two exits so villains' Investigate/Search and PvP never trap a player |
| Combat | Interior cover at waist height (≤ 3 studs) so Gingerbread Breaker owns rooms, North Star owns streets, and Jingle Blitz bridges both |
| Villains | Generate a navmesh check for each new interior (the existing all-marker path check), plus door widths ≥ 5 studs for the 2-stud agent radius |
| Art | Collision as builder-owned primitives (gameplay lane), visuals as the environment lane's meshes layered on top. Same split as PR #67 |
| First step | One pilot house in the Neighborhood district, built in `tools/build-village.luau` behind a flag, with the existing guard/door/vault rules, then a founder playtest before any other house |

**Owner and coordination:** the gameplay shell (collision, doors, nav) belongs to this lane, and the art pass to the environment lane. Needs Command Center assignment before any map edits.

## Coordination request to the environment lane (2026-11-24)
Gameplay can deliver the pilot house shell (collision, doors, window vaults, nav check, gift spawns) behind a builder flag. We need three things from the environment lane:
1. confirmation that the Neighborhood pilot slot does not overlap PR #67 dressing;
2. the target footprint and roof style for the art pass;
3. who sequences the merge after #67.

No map files change until Command Center assigns the pilot.
