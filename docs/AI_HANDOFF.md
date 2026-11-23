---
title: AI development handoff
status: implemented
last_verified: 2026-11-23
source: active Git checkpoint (PR 63), Figma handoff from PR 62
---

# AI handoff

- Objective - Ship the GGE gameplay HUD from the Figma design; next, the approved gameplay pass after the HUD.
- Branch / code checkpoint - `claude/gge-hud` at `8555851` (last code commit, tested); PR #63.
- Completed - Risk-zone chip, round/extraction panel with Santa arrival countdown, loot counter, villain threat, health vitals and a three-slot weapon hotbar (1-3 keys, L1/R1, tap) replacing the default backpack and the old combat ammo label. Shields and throwables stay hidden until implemented (`Config/Hud.SHOW_UNAVAILABLE`).
- Remaining - NOT VERIFIED: phone landscape (Device Simulator skipped by owner, 2026-11-23), gamepad hotbar cycle, multiplayer HUD, and the search / nearby threat states in play.
- Last tests - CI green on PR #63. Studio 51/51 byte-exact to `8555851`; solo UI checks PASS ([[Test_Results]], Gameplay HUD section).
- Blockers - None.
- Next - Command Center picks the next gameplay task. Run the phone landscape check in the Device Simulator with the next Studio session. Keep shield purchases and progression as concepts until approved.

## Design references (from PR #62)

- [Figma gameplay UI](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd): [desktop](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-130), [mobile](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-371), Outpost loadout, Shield Supply, Winter Wardrobe, and North Pole Pass.
- Components - HUD/Vitals, HUD/Extraction, HUD/Signal Chip, HUD/Loot Counter, HUD/Villain Threat, HUD/Weapon Slot, HUD/Throwable Slot, HUD/Touch Button, UI/Button / Primary, UI/Panel, and Icon/*.
- Tokens - Ink #111C2B, panel #192A3B, snow #F5F7F2, cranberry #F16675, evergreen #4BC89C, gold #FFD27A, cyan #80EBF4. Barlow Condensed display, Inter UI (the Roblox build uses Oswald and Builder Sans), 4–48 px spacing, 12 px panel radius. Code copy: `src/client/Controllers/Hud/Theme.luau`.
- Shield capacity and price values in the mockup are illustrative; shields, throwables and the touch Fire button await separate gameplay authorization.

## Installed skills

- `ascension-game-design` v1.0.0 (ASCENSION LABS Game Design Skill v1, 2026-11-23): router at `.claude/skills/ascension-game-design/SKILL.md` with 5 references. Canonical package, GGE fun audit and source ledger: LABS vault `Knowledge_Library/Game_Design/ASCENSION_GameDesign_Skill_v1/`. Design guidance only, not permission to edit or merge.
