---
title: Roblox Studio Integration Plan
status: planned
last_verified: 2026-11-21
source: local tools + Roblox docs; no GGE Studio place exists yet
---

# Roblox Studio Integration Plan

## Phase A — no installs (available now)
1. **Owner:** in Studio choose File → New → Baseplate, then **File → Save As** a local file
   `C:\Users\juani\Projects\GreatGiftEscape\places\GGE_Dev.rbxl` (git-ignored, nothing uploaded).
2. **Claude:** confirms the new instance through `list_roblox_studios` (name `GGE_Dev.rbxl`,
   `persistedToCloud: false`) and sets the Workspace attribute `GGE_DevPlace = true` there.
3. **Claude:** runs `node tools/studio-sync.mjs` and applies `build/sync.luau` with `execute_luau`
   (Edit mode). The payload refuses to run unless `GGE_DevPlace` is set and the place is not ASCENSION.
4. Playtests use `start_stop_play`. Saving the local file (Ctrl+S) is local only.

Limits: no DataStores in an unpublished local file (M1 does not need them); the world is built by a
builder script rather than tracked as files.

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
