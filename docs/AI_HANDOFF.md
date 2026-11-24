---
title: AI development handoff
status: implemented
last_verified: 2026-11-23
source: active Git checkpoint (PR 66), Figma handoff from PR 62
---

# AI handoff

- Objective - Christmas Coal Blasters: visible, R15-fitted blaster models and distinct weapon feel (presentation only; balance and server authority unchanged).
- Branch / code checkpoint - `claude/weapon-feel` at `62bc60f` (last code commit, tested); draft PR #66.
- Completed - `WeaponModels` builds the blasters as proxies from the GGE-Coal-Blasters kit data (`Shared/Combat/WeaponShapes`), because the kit's EditableMesh templates are empty in Play; an uploaded-mesh template is used automatically when present. Scales 0.62 / 0.74 / 0.82 for R15. Client `WeaponFX`: per-weapon muzzle, tracers, impacts, shield hit/break effects, hit marker, built-in engine sounds, drift-free camera kick, recoil, reload/equip motion, walk bob. `CombatShot` also carries `hitKind`.
- Remaining - NOT VERIFIED: multiplayer smoke test (owner skipped), screenshots (Studio 3D viewport rendered black), mobile frame rate.
- Last tests - CI green on PR #66. Studio 58/58 byte-exact; solo R15 fit, no clipping, firing, audio, recoil and camera-drift checks PASS ([[Test_Results]], Christmas Coal Blasters section).
- Blockers - Real meshes need the three LOD0 GLBs (GGE-Coal-Blasters/*/Exports) uploaded as Roblox mesh assets, and original audio needs uploading. Both are owner-approved uploads.
- Next - Owner approves the GLB uploads (Studio 3D Importer into `ServerStorage.GGEWeaponTemplates/<visualId>`); then run one 2-player check with screenshots and take PR #66 out of draft.

## Design references (from PR #62)

- [Figma gameplay UI](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd): [desktop](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-130), [mobile](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-371), Outpost loadout, Shield Supply (04 / Shield Purchase), Winter Wardrobe, and North Pole Pass.
- Components - HUD/Vitals, HUD/Extraction, HUD/Signal Chip, HUD/Loot Counter, HUD/Villain Threat, HUD/Weapon Slot, HUD/Throwable Slot, HUD/Touch Button, UI/Button / Primary, UI/Panel, and Icon/*.
- Tokens - Ink #111C2B, panel #192A3B, snow #F5F7F2, cranberry #F16675, evergreen #4BC89C, gold #FFD27A, cyan #80EBF4. Barlow Condensed display, Inter UI (the Roblox build uses Oswald and Builder Sans), 4–48 px spacing, 12 px panel radius. Code copy: `src/client/Controllers/Hud/Theme.luau`.
- The Figma shield values were illustrative; the approved v1 values live in `src/shared/Config/Shields.luau`. Throwables and the touch Fire button await separate gameplay authorization.

## Installed skills

- `ascension-game-design` v1.0.0: Claude Code router at `.claude/skills/ascension-game-design/SKILL.md` with five references. Canonical package and GGE fun audit: local LABS vault `Knowledge_Library/Game_Design/ASCENSION_GameDesign_Skill_v1/` (LABS commit `db211fe`, local only). Design guidance; not permission to edit or merge.
