---
title: Roblox Studio Integration Plan
status: planned
last_verified: 2026-11-21
source: local tools + Roblox docs; no GGE Studio place exists yet
---

# Roblox Studio Integration Plan

## Phase A — no installs (available now)
1. **Owner:** in Studio choose File → New → Baseplate, then **File → Save As** a local file
   `%USERPROFILE%\Projects\GreatGiftEscape\places\GGE_Dev.rbxl` (git-ignored, nothing uploaded).
2. **Claude:** confirms the new instance through `list_roblox_studios` (name `GGE_Dev.rbxl`,
   `persistedToCloud: false`) and sets the Workspace attribute `GGE_DevPlace = true` there.
3. **Claude:** runs `node tools/studio-sync.mjs` and applies `build/sync.luau` with `execute_luau`
   (Edit mode). The payload refuses to run unless `GGE_DevPlace` is set and the place is not ASCENSION.
4. Playtests use `start_stop_play`. Saving the local file (Ctrl+S) is local only.

Limits: no DataStores in an unpublished local file (M1 does not need them); the world is built by a
builder script rather than tracked as files.

### Generate the gray-box village

1. Confirm the active Studio window is the local `GGE_Dev.rbxl` with `Workspace.GGE_DevPlace = true`,
   then stop any running playtest.
2. If starting from the Baseplate template, remove the template Baseplate and default SpawnLocation
   from this local copy so the generated floor and lobby spawn are used.
3. In Edit mode, paste all of `tools/build-village.luau` into the Studio Command Bar and run it.
   Output should show `[GGE:VillageBuilder] Built village with 40 present markers.`.
4. Rerun in Edit mode to regenerate the same layout. The builder replaces its marked objects and
   reuses the marked `LobbySpawn`, preserving its children. It refuses to run if a required root
   name is occupied by an unrelated object or a root it would replace contains unmarked content.
   Keep hand-authored props outside the roots that the builder replaces.

## Phase B — Rojo (needs approval: free download from GitHub)
- Install Rokit, then `rokit install` (pins in `rokit.toml`: rojo, selene, stylua).
- Install the Rojo Studio plugin (`rojo plugin install`).
- `rojo serve`, then Connect in the plugin: live one-way sync from files into Studio.

## Phase C — Roblox experience (needs approval)
Use **File → Save to Roblox As** to create a new private experience. This gives a new universe, so its
DataStores are separate from ASCENSION by design. It is needed for DataStores (M2), Team Test and real
devices. Enable "Studio Access to API Services" only in this new experience. Publishing stays a separate
owner decision.

## Instance isolation
Several Studio windows are often open (ASCENSION, the ASCENSION weapon test file, version copies). Claude
selects the GGE instance by name and attribute before every call. ASCENSION's instance is never targeted
from this project.


## Christmas environment art pass

Build the map after syncing the matching source. `tools/build-village.luau` calls
`Shared.World.VillageArt` in Edit mode. The module is the editable source for the
roof, lantern, sign, tree, gift crate, snowbank, and ground modules. It uses Roblox
materials and a restrained winter grade. The resulting parts are anchored and excluded
from collisions, spatial queries, and touch. The builder retains the established
walkable ground and does not resculpt gameplay elevation.

Keep the existing Blender kits in the local ASCENSION LABS AssetStore. They are
separate editable references with GLB exports. This pass requires no uploaded meshes,
custom texture maps, or binary assets in Git. Low-end device frame-time measurements
remain outstanding.
