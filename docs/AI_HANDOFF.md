---
title: AI development handoff
status: implemented
last_verified: 2026-11-23
source: active Git checkpoint (PR 66), Figma handoff from PR 62
---

# AI handoff

- Objective - Founder feedback sprint on top of weapon feel: villain attacks and elimination, two-handed blasters, crosshairs, animated Santa sleigh extraction.
- Branch / code checkpoint - `claude/founder-feedback` at `48d870a` (last code commit, tested); draft PR #68 (builds on draft PR #66).
- Completed - Villain catches steal half and hit for 25 through shields (empty-handed players attacked within 18 studs); eliminations forced at 0 HP; 5 s respawn with countdown to Santa's Outpost; carried gifts drop, secured coins kept. Blaster grip fixed (was pointing up); replicated IK rifle hold with left support hand and reload retarget; local aim pitch and idle sway; per-weapon dynamic crosshairs. Sleigh with two reindeer, Santa and an elf animates from beacon attributes (approach, hover, gift run, departure) with chimes and sparkles; banking unchanged. P1 houses: proposal doc only.
- Founder preview - local `places/GGE_FounderPreview_48d870a.rbxl` (SHA-256 D321BD91…), unpublished.
- Remaining - NOT VERIFIED: multiplayer regression (needs Server + 2 Clients from the Studio UI), visuals (3D viewport black), left-hand contact (IK lands 0.7–0.9 studs off), mobile/console layout of new UI.
- Last tests - CI green on PR #68. Studio solo with hostile villains PASS ([[Test_Results]], Founder feedback sprint section).
- Blockers - Mesh/audio uploads (approved upload directory not taking effect); no Blender MCP for Claude; Studio renders HUD only.
- Next - Founder plays the preview on a rendering desktop and starts one Server + 2 Clients session for the multiplayer pass.

## Design references (from PR #62)

- [Figma gameplay UI](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd): [desktop](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-130), [mobile](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-371), Outpost loadout, Shield Supply (04 / Shield Purchase), Winter Wardrobe, and North Pole Pass.
- Components - HUD/Vitals, HUD/Extraction, HUD/Signal Chip, HUD/Loot Counter, HUD/Villain Threat, HUD/Weapon Slot, HUD/Throwable Slot, HUD/Touch Button, UI/Button / Primary, UI/Panel, and Icon/*.
- Tokens - Ink #111C2B, panel #192A3B, snow #F5F7F2, cranberry #F16675, evergreen #4BC89C, gold #FFD27A, cyan #80EBF4. Barlow Condensed display, Inter UI (the Roblox build uses Oswald and Builder Sans), 4–48 px spacing, 12 px panel radius. Code copy: `src/client/Controllers/Hud/Theme.luau`.
- The Figma shield values were illustrative; the approved v1 values live in `src/shared/Config/Shields.luau`. Throwables and the touch Fire button await separate gameplay authorization.

## Installed skills

- `ascension-game-design` v1.0.0: Claude Code router at `.claude/skills/ascension-game-design/SKILL.md` with five references. Canonical package and GGE fun audit: local LABS vault `Knowledge_Library/Game_Design/ASCENSION_GameDesign_Skill_v1/` (LABS commit `db211fe`, local only). Design guidance; not permission to edit or merge.
