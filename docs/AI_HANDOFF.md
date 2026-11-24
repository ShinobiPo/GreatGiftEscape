---
title: AI development handoff
status: implemented
last_verified: 2026-11-23
source: active Git checkpoint (PR 66), Figma handoff from PR 62
---

# AI handoff

- Objective - Founder direction v2: a Christmas PvPvE extraction shooter. Vision, frozen scope and dependency order are in [[Game_Design]] and [[Milestones]] (E1–E10).
- Branch / code checkpoint - `claude/expedition-inventory` at `1e1151e` (tested, CI green), draft PR #69, stacked on #68 (`2cf257a`) and #66. #67 is untouched.
- Completed - E2 profile persistence (DEV store, session lock, v1→v2 migration, coins + inventory, a mid-expedition load resolved as lost). E1 expedition slice: inventory record and pure transactions (`Shared/Expedition/Inventory`), `ExpeditionService` (deploy on leaving the Outpost, loss on elimination or leave, extraction secures and flies home, round recall, recovery kit, Rare/Golden finds), a 2-slot loadout instead of all three blasters, and the Outpost Loadout panel.
- Founder preview - local `places/GGE_FounderPreview_1e1151e.rbxl`, unpublished. Studio working copy: `places/GGE_ExpeditionPreview_wip.rbxl`.
- Remaining - NOT VERIFIED: live field find, leave-while-deployed, multiplayer, live DataStore round trip, mobile layout. Next slices E3–E10 in [[Milestones]]. Codex contract: [[Environment_Contract]].
- Last tests - CI green on PR #69; Studio solo with live villains PASS ([[Test_Results]], Expedition slice 1 section).
- Blockers - A live DataStore check needs the place published to the GGE universe with Studio API access (owner action); mesh and audio uploads still blocked by the approval directory; no Blender MCP for Claude.
- Next - Founder plays the preview; publish to the GGE dev universe for a live DataStore check; Codex reviews the environment contract; then E3 world pickups or E4 contested extraction.

## Design references (from PR #62)

- [Figma gameplay UI](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd): [desktop](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-130), [mobile](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-371), Outpost loadout, Shield Supply (04 / Shield Purchase), Winter Wardrobe, and North Pole Pass.
- Components - HUD/Vitals, HUD/Extraction, HUD/Signal Chip, HUD/Loot Counter, HUD/Villain Threat, HUD/Weapon Slot, HUD/Throwable Slot, HUD/Touch Button, UI/Button / Primary, UI/Panel, and Icon/*.
- Tokens - Ink #111C2B, panel #192A3B, snow #F5F7F2, cranberry #F16675, evergreen #4BC89C, gold #FFD27A, cyan #80EBF4. Barlow Condensed display, Inter UI (the Roblox build uses Oswald and Builder Sans), 4–48 px spacing, 12 px panel radius. Code copy: `src/client/Controllers/Hud/Theme.luau`.
- The Figma shield values were illustrative; the approved v1 values live in `src/shared/Config/Shields.luau`. Throwables and the touch Fire button await separate gameplay authorization.

## Installed skills

- `ascension-game-design` v1.0.0: Claude Code router at `.claude/skills/ascension-game-design/SKILL.md` with five references. Canonical package and GGE fun audit: local LABS vault `Knowledge_Library/Game_Design/ASCENSION_GameDesign_Skill_v1/` (LABS commit `db211fe`, local only). Design guidance; not permission to edit or merge.

## Northpole Depot environment lane

- Local environment checkpoint and review evidence in [[Northpole_Depot]].
