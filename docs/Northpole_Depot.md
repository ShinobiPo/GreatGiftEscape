---
title: Northpole Depot greybox
status: proposed
last_verified: 2026-11-24
source: Founder Northpole Depot Map Design Packet and PR 69 Environment Contract
---

# Northpole Depot

Coordinates are in studs with north at negative Z. Depot-local X and Z are used below. The integration origin is world (0, 0, -394). Ground is Y 0. Bounds are X ±308 and Z ±242, core X ±240 and Z ±180. This puts the depot south edge at world Z -152, just north of the legacy village. The existing Outpost remains the persistent hub. A preview-only north connection leaves legacy presents, districts, and both existing extraction points in service while the gameplay lane evaluates the cutover.

| District | Center X,Z | Size X,Z | Floor plan |
| --- | --- | --- | --- |
| Santa's Workshop | 0,-12 | 136 × 92 (v2; was 112 × 76) | Four 10-wide doors, central conveyor and staggered wrapping bays. Opposite 8-wide stairs meet a U-shaped gallery at Y14. Roof at Y28. |
| Gift Warehouse | -148,117 | 110 × 74 (v2; was 90 × 62) with six 8-tall shelf rows | Four doors, parallel cargo aisles, south dock and paired stairs to Y14 mezzanine. |
| West homes | -160,-62, -199,27 and chalet -140,14 | lodge 64 × 48, cottage 44 × 36, chalet 44 × 40 (v2) | Open-plan lodge with ground partition, opposite stairs and upstairs windows. Cottage with opposing doors and side exits. |
| East homes | 157,-51, 202,41 and chalet 150,14 | lodge 64 × 48, cottage 44 × 36, chalet 44 × 40 (v2) | Same walkable modules, mirrored street relationship. |
| Rail Yard | 18,-151 | 224 × 52 yard | Offset cars, paired silos, and an 18 × 58 loading platform with end ramps. |
| Watchtower | 158,126 | 30 × 30 deck | Y12 observation deck, two straight approaches and west screen to block the southern exfil angle. |
| South pad | 22,164 | 24 × 24 | Approach from west loading road, northern workshop lane and east tower bypass. |
| Northeast pad | 192,-151 | 24 × 24 | Approach from rail frontage and eastern outer lane. |
| West pad | -236,-102 | 24 × 24 | Approach along the forest edge and west homes. |

Outer rotations use X ±247 and Z ±191, turning through offset cover pockets. Mid routes use the east and west house fronts, rail frontage at Z -109, and loading road at Z 69. The inner route crosses the Workshop on both levels and splits toward the south pad or back into either mid lane. Door clear openings are 10 × 10. Story rise is 14 with 1-stud slabs and open ramp bays. Stair rise/run is 1:1.6. Waist-high cover is 3 studs. Tall partitions, cars and buildings break longer sightlines. The roof-access candidates for layout review are the warehouse loading canopy and rail platform. The workshop roof itself stays closed.

The builder is the coordinate manifest of record. It exports every marker with local and world coordinates. Deploy markers use the contract folder and require 40 studs separation from each other and every active or proposed extraction point. LootSpawns uses LootTier and District. PickupKind, patrol, event and proposed extraction metadata are reserved for Claude's integration. In the combined preview, authoring tooling leaves workspace runtime folders and config alone. The independent traversal preview uses its own SpawnLocation and has no gameplay scripts.

## Art and performance gate

Reuse the modular wall, door, roof and floor profiles from Modular Environment Kit v0.1.0, and review Christmas Environment Kit v0.2 for pine, crate, lamp and cabin modules. Workshop needs conveyor, bench and gallery kits. Warehouse needs shelving and dock modules. Rail needs car, silo and platform modules. Residential needs large shell and cottages. Watchtower needs braces and screened deck. Each pad needs flat inlay and non-colliding visual guides. Reserve a small material set for painted timber, red industrial siding, slate, snow and warm glass. Original asset sources and reference art stay in AssetStore.

Greybox target ≤600 anchored parts, zero scripts, zero lights and particles in the depot. Production targets ≤45k visible triangles per route view at mobile LOD, ≤12 dynamic point lights across the depot, zero ambient particles during traversal review, shared 512–1024 texture atlases, and ≤500 simple colliders. These are proposed budgets until device profiling. District geometry is grouped for streaming; moving physics props are excluded. Preserve queryable cover and make decorative meshes non-colliding and non-queryable.

No footprint deviation. The legacy approach seam and reserved three-pad activation are integration staging. Target 3–6 players and 8–12 minutes require an actual expedition playtest. Phase D awaits Command Center approval after layout validation.


## Local reproduction and review

Run `node tools/build-northpole.mjs` from the isolated worktree using Node.js 24 (CI major, verified locally on 24.14.1). No npm packages, Blender, downloads, or Studio session are needed to generate the outputs. It writes `build/northpole/Northpole_Depot_Traversal.rbxlx`, `markers.json`, `geometry-checks.json` and `install.luau`. The traversal file is a standalone XML place. The installer is for the Edit DataModel of a separate copy of the founder preview. It checks the local place ID, GGE mark, expected contract folders and north-wall parts before replacing the two north-wall pieces with a split seam. Recovery is a fresh copy of the byte-verified founder baseline.

- IMPLEMENTED locally: 386 layout parts, 362 solid, 52 markers. The legacy bridge is staged in the installer. Source gameplay diff against PR 69 is empty.
- TESTED offline: XML parses with a SpawnLocation, 21 approach segments and 21 inclined runs passed sampled obstruction checks, 40 deploy/loot/PvE points are supported and unblocked, all 18 deployments passed sampled open sky, and three pads passed sampled ground and flight envelope checks. Minimum spawn pair is 70.01 studs and spawn-to-pad minimum is 65.49 studs. The air model follows the numeric SleighFX approach offsets and departure curve. A rendered sleigh run remains pending.
- NOT VERIFIED in Studio: saved combined RBXL, R15 movement, Roblox navmesh or live villain pursuit, legacy/new extraction runs, loadout and loot compatibility at runtime, gameplay Output, multiplayer, mobile landscape, gamepad, streaming behavior and device performance. Studio MCP saw the new process at the start page with no open DataModel. Both existing GGE sessions were left alone. Blender bridge refused localhost:9876.
- Handoff: Claude's next integration review is to agree on district/present cutover, which pads become authoritative, and retrieval duration. Existing rotation and duration stay in service in the combined design. No server code or configuration was edited.
- Base dependency is draft PR #69, `claude/expedition-inventory` at `690b79acf7fc80836fa69e581d61d0c684af4d3f`. The local backup is `places/GGE_NorthpoleDepot_Base_1e1151e.rbxl`, SHA-256 `07FAE9258ED95CAAD1A347F086148719E1A7E2EB61149515CCCE0F49D70B523A`. See [[AI_HANDOFF]] for the code checkpoint.


### Claude's isolated Studio integration

1. In the environment checkout, run the builder and open the traversal RBXLX for the layout pass. Use the original local baseline from the sibling `GreatGiftEscape/places/GGE_FounderPreview_1e1151e.rbxl` or the verified backup above. Compare its SHA-256 before copying it to a new file named `places/GGE_NorthpoleDepot_ClaudePreview.rbxl`.
2. Open that new file in Studio Edit mode. Confirm the active filename, local place ID 0 and `Workspace.GGE_DevPlace = true`. Execute the contents of `build/northpole/install.luau` in the Edit DataModel and save that new file locally. Expected install summary is 386 geometry specs and 52 markers. Keep the two existing live extraction points and original presents for the first regression pass.
3. Run R15 traversal and NPC paths across both approaches per POI and through upper floors. Verify legacy present pickup, the hub gate and deploy boundary, loadout/weapon behavior, successful extraction and hub respawn. Legacy roaming and looting still use their PR #69 locations.
4. In Claude's integration work, wire deployment selection and the three planned pads after confirming district, present and extraction configuration together. Run each pad with actual sleigh, reindeer and elf playback. Complete multiplayer, streaming and device checks before treating the layout as production-ready.


## Layout v2 and gameplay integration (Claude, 2026-11-24, PR #71)

Claude owns the environment lane from CC02. Codex's builder and installer are unchanged in structure.

- **Why v2:**
  - in Studio the v1 greybox read as small POIs in wide, empty snowfields;
  - the largest empty circle in the 480 × 360 core was 51 studs;
  - each side had only two houses;
  - the founder asked for larger playable buildings and meaningful cover.
- **Changes:**
  - Workshop 136 × 92 and Warehouse 110 × 74 (with shelf aisles);
  - lodges 64 × 48, cottages 44 × 36, plus a two-story chalet per house cluster;
  - 21 cover clusters (containers 8 tall, crate stacks, pine groves);
  - 13 more gift markers.
- **Result:**
  - 526 parts (≤ 600 budget) and 78 markers;
  - largest empty circle in the core 35 studs, at the sleigh courtyard edge, which stays open on purpose;
  - all route, stair, marker, pad, sky and new cluster-overlap checks pass.
- **Gameplay** (active only where `Workspace.NorthpoleDepot` exists; the legacy village keeps its rules elsewhere):
  - **Randomized deployment:** leaving the Outpost during a round drops the player at one of the 18 `DeploySpawns`. The spot must be at least 60 studs from other players, at least 45 from villains, and out of their line of sight; otherwise the farthest spot is used.
  - **Extraction:** `ExtractionSpawns` become the authoritative pads (south courtyard, northeast rail, west forest). They rotate every 150 s, never under an active channel.
  - **Contested timing:** 15 s arrival plus 30 s loading. Any validated damage interrupts the channel.
  - **Presents:** spawn at `LootSpawns` with PickupKind Gift, Cookie, Milk or CraftingMaterial, weighted by LootTier, resting on the floor. Weapon markers stay reserved.
  - **Villains:** a Depot district puts two guards around Santa's Workshop.
  - **Round length:** 9 minutes.
- **Install equivalence:** the installer was executed in a compact, equivalent form (the same specs and logic, encoded positionally). The installed geometry matched the builder output exactly in both v1 and v2, and the 78 markers matched their digest as well.
