---
title: AI development handoff
status: implemented
last_verified: 2026-11-23
source: active Git checkpoint (PR 66), Figma handoff from PR 62
---

# AI handoff

- Objective - Christmas Coal Blasters: visible R15 blasters and responsive, distinct weapon feel (presentation only; balance and server authority unchanged).
- Branch / code checkpoint - `claude/weapon-feel` at `a0c06d4` (last code commit, tested); draft PR #66.
- Completed - Proxy blasters from the GGE-Coal-Blasters kit data (EditableMesh templates are empty in Play); per-weapon muzzle, tracer, impact, shield hit/break, hit marker, built-in audio, drift-free kick, recoil, reload/equip motion, walk bob; client-predicted muzzle/sound/kick/recoil for instant fire feedback.
- Founder preview - local `places/GGE_FounderPreview_a0c06d4.rbxl` (SHA-256 5AD64FD1…). Saved baseline `places/Place1.rbxl` preserved at FDF1B1E6…. Not published.
- Remaining - NOT VERIFIED: multiplayer, screenshots (Studio 3D viewport renders black), mobile frame rate.
- Last tests - CI green on PR #66. Studio scripts byte-exact; prediction timing and solo gameplay regression PASS ([[Test_Results]], Christmas Coal Blasters sections).
- Blockers - (1) GLB upload refused: GGE-Coal-Blasters is not yet an approved upload directory for the Studio MCP. (2) No Blender MCP server registered for Claude. (3) Studio 3D viewport black in this desktop session.
- Next - Founder plays the preview file on an interactive desktop; fix the MCP upload-directory approval, then upload the three LOD0 GLBs and swap the proxies for mesh templates.

## Design references (from PR #62)

- [Figma gameplay UI](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd): [desktop](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-130), [mobile](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-371), Outpost loadout, Shield Supply (04 / Shield Purchase), Winter Wardrobe, and North Pole Pass.
- Components - HUD/Vitals, HUD/Extraction, HUD/Signal Chip, HUD/Loot Counter, HUD/Villain Threat, HUD/Weapon Slot, HUD/Throwable Slot, HUD/Touch Button, UI/Button / Primary, UI/Panel, and Icon/*.
- Tokens - Ink #111C2B, panel #192A3B, snow #F5F7F2, cranberry #F16675, evergreen #4BC89C, gold #FFD27A, cyan #80EBF4. Barlow Condensed display, Inter UI (the Roblox build uses Oswald and Builder Sans), 4–48 px spacing, 12 px panel radius. Code copy: `src/client/Controllers/Hud/Theme.luau`.
- The Figma shield values were illustrative; the approved v1 values live in `src/shared/Config/Shields.luau`. Throwables and the touch Fire button await separate gameplay authorization.

## Installed skills

- `ascension-game-design` v1.0.0: Claude Code router at `.claude/skills/ascension-game-design/SKILL.md` with five references. Canonical package and GGE fun audit: local LABS vault `Knowledge_Library/Game_Design/ASCENSION_GameDesign_Skill_v1/` (LABS commit `db211fe`, local only). Design guidance; not permission to edit or merge.
