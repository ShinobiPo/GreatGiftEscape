---
title: Environment lane technical contract
status: proposed
last_verified: 2026-11-24
source: gameplay code at PR #69 (claude/expedition-inventory); founder direction v2 pillar 7
---

# Environment lane ↔ gameplay contract (for Codex)

The world expansion (pillar 7 in [[Game_Design]]) is owned by the environment lane. Gameplay reads the world only through the names below. Keep them, or agree a change here first, and the validated loop keeps working while the map grows.

## Names gameplay depends on today (do not rename or remove)
| Instance / config | Used by | Rule |
|---|---|---|
| `Workspace.LobbySpawn` (SpawnLocation) | CombatService, MovementGuard, RoundService, ExpeditionService | The Santa's Village / Outpost spawn. Respawn and "Santa flew you home" land here |
| `Workspace.Outpost.Gate` (BasePart) | RoundService | Opens during rounds. Must stay a single part |
| `Config/Outpost.BOUNDS` (x −18…18, z 73…120) | `World/Zones.IsInSafeZone` | **Leaving these bounds deploys a player's gear.** If the hub moves or grows, update this config in the same PR |
| `Workspace.PresentSpawns/*` (marker parts) | PresentService | Gift spawn markers. Each must be reachable on the navmesh and outside the safe zone |
| `Config/Extraction.POINTS` (west −18,3,−13; east 18,3,53; r 8) | ExtractionService, SleighFX | Need 8 studs of open ground plus clear sky above for the sleigh (hover 13 studs, approach from the west/north-west) |
| `Config/Village.DISTRICTS` | HUD risk chip, villains | District bounds and risk labels |
| `Workspace.ExtractionBeacons`, `GGESleighFX`, `Presents`, dropped bundles | Gameplay-created at runtime | Never author these in the place file |

## What the next gameplay steps need from the map
- **World pickups (E3):** a `Workspace.LootSpawns` folder of anchored, invisible, non-colliding marker parts. Attribute `LootTier` is `"common"`, `"uncommon"` or `"rare"`; optional `District`. Indoors is encouraged (rooms, lofts, warehouses).
- **Random deploy points (E5):** a `Workspace.DeploySpawns` folder of marker parts.
  - At least 12 points, at least 40 studs from each other and from extraction points, with open sky.
  - Gameplay picks one per deploy and checks it is clear of players.
- **Interiors** (scale proposal in [[Map_Houses_Evaluation]]):
  - doors at least 5 studs wide and ceilings at least 12 studs (villain agent radius 2);
  - stairs at most 1 stud rise per 1.5 studs of run;
  - every room has two exits;
  - cover at or below 3 studs.
- **Collision vs art:**
  - collision and navigation stay simple anchored primitives, or meshes with `CollisionFidelity` Box/Hull;
  - decorative meshes use `CanCollide = false` and `CanQuery = false` unless they are cover;
  - blaster raycasts respect `CanQuery`.
- **Performance:**
  - mobile is a first-class target: stream-friendly models with LODs;
  - lights only where they tell a story;
  - no unanchored props.

## Validation before handing back
- `selene`, `stylua --check` and Rojo build in CI. The place must still boot with no errors in Output.
- Studio play: present pickup, deploy (leave the Outpost), extraction at both points with the sleigh visible, villain pursuit across districts, respawn at `LobbySpawn`.
- The existing all-marker navmesh path check passes for presents, loot and deploy markers.
- Codex does not edit `src/server` or `src/shared/Config` except the hub bounds, extraction points and districts, and only together with gameplay in the same PR. Gameplay does not edit environment art (PR #67 and its successors).

## Northpole Depot status (2026-11-24, PR #71)
- **Used by gameplay:**
  - `DeploySpawns`: randomized deployment;
  - `ExtractionSpawns`: authoritative pads; marker name maps to a player-facing id in `Config/Depot`;
  - `LootSpawns` with PickupKind Gift, Cookie, Milk or CraftingMaterial: present hosts.
- **Reserved:**
  - Weapon loot markers;
  - `PvESpawns`, except that the depot guards spawn at the WorkshopWest and WorkshopEast positions in `Config/Village.DISTRICTS.Depot`;
  - `DynamicEventSpawns`.
- **Ownership:** the environment lane moved to Claude in CC02. `tools/build-northpole.mjs` stays the coordinate manifest of record. Marker names and folders must not change without updating `Config/Depot`.
