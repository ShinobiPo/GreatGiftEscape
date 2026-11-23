---
title: AI development handoff
status: implemented
last_verified: 2026-11-23
source: GGE Figma gameplay UI and merged combat PRs
---

# AI handoff

- Next developer — Claude Code. Codex has released the writer slot.
- Objective — Carry the GGE gameplay UI design into the next approved implementation pass.
- Branch / code checkpoint — `main` at `348daf6b2429063565240c35cea8e83b4b771f76`. Combat #60 and three weapons #61 are merged.
- Completed — [Figma gameplay UI](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd) includes [desktop](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-130), [mobile](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-371), [Outpost Loadout](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=3-125), [Shield Supply](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=3-166), [Winter Wardrobe](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=3-199), and [North Pole Pass](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=3-222).
- Components — HUD/Vitals, HUD/Extraction, HUD/Signal Chip, HUD/Loot Counter, HUD/Villain Threat, HUD/Weapon Slot, HUD/Throwable Slot, HUD/Touch Button, UI/Button / Primary, UI/Panel, and Icon/*.
- Tokens — Ink #111C2B, panel #192A3B, snow #F5F7F2, cranberry #F16675, evergreen #4BC89C, gold #FFD27A, cyan #80EBF4. Barlow Condensed display, Inter UI, 4–48 px spacing, 12 px panel radius.
- Last tests — Three-player PvP at the tested #61 tree passed. CI #101 passed on the unchanged updated #61 tree. Desktop, mobile and Shield Supply canvases were reviewed in Figma.
- Remaining / blockers — Shield capacity and price values in the mockup are illustrative. Await separate gameplay authorization.
- Local assets — `C:\Users\juani\Projects\GGE-Coal-Blasters` holds all three Blender sources, GLBs, textures, five sheets per weapon, and Studio preview installers. EditableMesh templates are loaded in the unsaved Studio session only; rerun the installers if needed. The saved dev place is untouched.
- Local-only work — `codex/village-v2-visual-plan` at `f7de26a86429964d64ededb008989946ed31dfe5` is separate and unpublished. The inspected GGE Git worktrees were clean.
- Next — Claude starts an isolated branch from `main` and implements the Figma-inspired desktop and mobile landscape gameplay HUD using existing combat, carry, coin, round, and extraction events. Shield purchases and progression remain concepts pending separate approval.
