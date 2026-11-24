---
title: AI development handoff
status: implemented
last_verified: 2026-11-23
source: active Git checkpoint (PR 64), Figma handoff from PR 62
---

# AI handoff

- Objective - Shield Economy v1: session-only shields bought at Santa's Outpost with extracted coins, absorbing damage before health.
- Branch / code checkpoint - `claude/shield-economy` at `7c3aaa5` (last code commit, tested); PR #64.
- Completed - Light 50/40, Medium 100/90, Heavy 150/160 (3 / 6 / 10 % slower). `ShieldService` validates the `PurchaseShield` intent (args, rate, phase, alive, MovementGuard-observed Outpost position, eligibility) and spends and equips without yielding; `CombatService` routes player damage through the shield; `ExtractionService` applies the slow-down. The HUD shows the shield row with hit/break feedback and a Shield Supply panel. Phone landscape HUD fixed (touch scale 0.9, vitals above the thumbstick).
- Remaining - NOT VERIFIED: physical phone, gamepad hotbar, fixed layout from a fresh session start. Persistence, Robux, crafting and permanent ownership are out of scope.
- Last tests - CI green on PR #64. Studio 55/55 byte-exact; solo and 2-player PvP checks PASS ([[Test_Results]], Shield Economy v1 section).
- Blockers - None.
- Next - Command Center reviews PR #64 and approves the merge at its exact head.

## Design references (from PR #62)

- [Figma gameplay UI](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd): [desktop](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-130), [mobile](https://www.figma.com/design/vHpGlYYxeGqWIfccfgECsd?node-id=2-371), Outpost loadout, Shield Supply (04 / Shield Purchase), Winter Wardrobe, and North Pole Pass.
- Components - HUD/Vitals, HUD/Extraction, HUD/Signal Chip, HUD/Loot Counter, HUD/Villain Threat, HUD/Weapon Slot, HUD/Throwable Slot, HUD/Touch Button, UI/Button / Primary, UI/Panel, and Icon/*.
- Tokens - Ink #111C2B, panel #192A3B, snow #F5F7F2, cranberry #F16675, evergreen #4BC89C, gold #FFD27A, cyan #80EBF4. Barlow Condensed display, Inter UI (the Roblox build uses Oswald and Builder Sans), 4–48 px spacing, 12 px panel radius. Code copy: `src/client/Controllers/Hud/Theme.luau`.
- The Figma shield values were illustrative; the approved v1 values live in `src/shared/Config/Shields.luau`. Throwables and the touch Fire button await separate gameplay authorization.

## Installed skills

- `ascension-game-design` v1.0.0: Claude Code router at `.claude/skills/ascension-game-design/SKILL.md` with five references. Canonical package and GGE fun audit: local LABS vault `Knowledge_Library/Game_Design/ASCENSION_GameDesign_Skill_v1/` (LABS commit `db211fe`, local only). Design guidance; not permission to edit or merge.


## PR #67 environment quality gate

- Art checkpoint — `aa863e581d64c7446d4fe1bb9ca659c4b583a6a9` on `codex/christmas-environment-art`; CI #129 passed. PR #66 stays on the weapon lane.
- Decisions — Move the shop frontage clear of the back wall, light it, and turn the central cover blocks into striped market stalls. Keep facade detail and snow outside gameplay collision/queries. Reduce repeated perimeter trees and brighten dusk slightly.
- Assessment — Distinct district palettes and rooflines help orientation. Broad flat surfaces, sparse props, and material depth still trail a premium stylized environment. Lighting and small-scale combat readability need review on a rendering client.
- Verified — All 165 baseline geometry/collision signatures match. Studio found six enterable-building approaches and both extraction paths. Art costs 464 non-colliding parts, ten point lights and 28 emitted particles/second.
- Evidence — `C:\Users\juani\Projects\GGE-Environment-Evidence\QualityGate-Before` and `C:\Users\juani\Projects\GGE-Environment-Evidence\QualityGate-After` contain matched Blender renders from exported Studio geometry. `C:\Users\juani\Projects\GGE-Environment-Evidence\Studio-HUD-only.jpg` records the live capture failure.
- Blocker / next — The connected Play client captures HUD but omits 3D at all four district cameras. The renderer toggle requires RobloxScript capability. Frame pacing in this client is not a device benchmark. Review the same district shots on a rendering Studio client, then profile a low-end device before visual sign-off.


## PR #67 premium facade pilot

- Art code — `857d350847b7cfe1e41218436cc285c503f32b22` on `codex/christmas-environment-art`. CI #131 passed. The weapon lane stays in PR #66.
- Source and evidence — `C:/Users/juani/Projects/GGE-Premium-Environment`. Four editable Blender sources, one-mesh GLBs with 512 px color atlases, and local Studio installers. The local preview uses vertex colors. Textured GLBs are ready for a later approved Roblox import.
- Budget — Per module: ≤1,800 triangles, one mesh, one material, one 512 px atlas. Pilot cap: 18 placements, ≤30,000 facade triangles, ≤10 point lights, ≤30 particles per second. Studio measured 18 meshes / 28,752 triangles, 464 → 414 decorative parts, 10 lights and 28 particles/s. All gameplay signatures, six door approaches and both extraction routes passed.
- Next — Review player-height views on a rendering Studio client and profile a low-end device. The connected client captured HUD only. Keep the saved place intact and extend the kit to snow transitions and curated props after the facade pilot is approved.
