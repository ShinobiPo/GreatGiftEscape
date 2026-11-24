---
title: AI development handoff
status: implemented
last_verified: 2026-11-23
source: active Git checkpoint (PR 66), Figma handoff from PR 62
---

# AI handoff

- Objective - Combat animation and presentation sprint on top of the founder feedback sprint: two-handed weapon animation framework, sleigh/elf presentation, HUD readability.
- Branch / code checkpoint - `claude/founder-feedback` at `2cf257a` (tested, CI green); draft PR #68 (builds on draft PR #66).
- Completed - `Client/Controllers/WeaponAnimator` poses every armed character with an analytic two-bone arm solve (Motor6D and AnimationConstraint rigs), using equip, idle, low-ready, walk, recoil and reload curves from `Shared/Combat/WeaponPose`. The server IKControls are removed. Sleigh: new silhouette, galloping reindeer, hoof sparkles, the elf carries a gift up, snow puff. HUD: emphasised active slot, ammo and reload bar, low-ammo warning.
- Founder preview - local `places/GGE_FounderPreview_2cf257a.rbxl` (SHA-256 5D5AEFF8…), unpublished.
- Rendering - Studio rendered Edit and Play this session with project settings unchanged (graphics Automatic). The earlier black viewport was environmental (desktop or window state), not project configuration.
- Remaining - NOT VERIFIED: founder visual approval, cross-client view (needs Server + 2 Clients), mobile and console layout. Long kit stocks still extend behind the avatar (art scale vs R15; needs an art decision).
- Last tests - CI green on PR #68; Studio play PASS ([[Test_Results]], Combat animation sprint section).
- Blockers - Mesh and audio uploads (approved upload directory not taking effect); no Blender MCP for Claude.
- Next - Founder reviews the preview; environment lane answers the houses coordination request ([[Map_Houses_Evaluation]]).

## Design references (from PR #62)

- [Figma gameplay UI](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd): [desktop](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-130), [mobile](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-371), Outpost loadout, Shield Supply (04 / Shield Purchase), Winter Wardrobe, and North Pole Pass.
- Components - HUD/Vitals, HUD/Extraction, HUD/Signal Chip, HUD/Loot Counter, HUD/Villain Threat, HUD/Weapon Slot, HUD/Throwable Slot, HUD/Touch Button, UI/Button / Primary, UI/Panel, and Icon/*.
- Tokens - Ink #111C2B, panel #192A3B, snow #F5F7F2, cranberry #F16675, evergreen #4BC89C, gold #FFD27A, cyan #80EBF4. Barlow Condensed display, Inter UI (the Roblox build uses Oswald and Builder Sans), 4–48 px spacing, 12 px panel radius. Code copy: `src/client/Controllers/Hud/Theme.luau`.
- The Figma shield values were illustrative; the approved v1 values live in `src/shared/Config/Shields.luau`. Throwables and the touch Fire button await separate gameplay authorization.

## Installed skills

- `ascension-game-design` v1.0.0: Claude Code router at `.claude/skills/ascension-game-design/SKILL.md` with five references. Canonical package and GGE fun audit: local LABS vault `Knowledge_Library/Game_Design/ASCENSION_GameDesign_Skill_v1/` (LABS commit `db211fe`, local only). Design guidance; not permission to edit or merge.
