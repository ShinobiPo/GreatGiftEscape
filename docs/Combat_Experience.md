---
title: Combat Experience
status: mixed
last_verified: 2026-11-24
source: founder map approval and combat feedback; CC02 source inspection of PR 71 and isolated candidate
---

# Combat Experience — CC02

## Scope and ownership

Project: GGE only. Preserve the founder-approved Northpole Depot footprint, current inventory and equipment-loss contracts, three-pad extraction, safe Outpost, and server-owned combat. No new release features outside the frozen [[Game_Design]]. This is a proposed presentation and controls sprint, not an approved balance change or production release. CC02 owns the isolated foundation branch until the writer slot is explicitly transferred.

Baseline: draft PR #71, exact head `271337ef414fdae542d89699491d8cbd80993297`. Live two-client evidence in [[Test_Results]] establishes the regression baseline. Local preview is `places/GGE_NorthpoleDepot_ClaudePreview.rbxl`; never edit it in place. The current sprint and roadmap are [[Current_Sprint]] and [[Milestones]].

## Source audit

| Finding | Evidence | Decision |
|---|---|---|
| Inconsistent aim input | CombatController used mouse.Hit on desktop; Crosshair used desktop mouse position unless TouchEnabled; WeaponFX chose MouseEnabled even on hybrids | One viewport-coordinate contract; touch and gamepad use center, mouse uses pointer until the camera lane is approved |
| Centered aim parallax | CombatController previously aimed touch at a fixed far point on the camera ray | Raycast to the visible target, then derive a unit direction from the same root origin as the server; server re-casts and retains authority |
| Reticle bloom can exceed configured max | Crosshair previously added base, movement and bloom after clamping only the bloom accumulator | Clamp the final gap to maxGap |
| Camera and aiming modes absent | CombatController has no aim state; WeaponFX owns an existing additive camera recoil hook | Extend the default camera in one lifecycle-managed controller, not a second competing camera |
| Reload is automatic at zero ammo | CombatService decrements server-owned magazine and schedules refill only at empty | Manual reload is a separate server-validated slice, reuse existing reload attributes and timeline |
| All weapons currently repeat when held | Tool.Activated loops at configured interval for every weapon | Consider distinct press/hold behavior; validate with the founder; do not silently change balance |
| Reticle motion is cosmetic | Single-projectile blasters currently have zero spread; scatter uses server-defined cone | Do not imply a precise relationship between reticle gap and gameplay accuracy until separately calibrated |
| Existing animation work is valuable | WeaponAnimator already has analytic two-arm poses, equip, walk, reload and recoil, with test coverage | Extend rather than replace; validate with R15 scales and other clients |
| HUD and feedback exist | HudController shows ammo/reload/shields; WeaponFX predicts local effects and confirms hits from server | Keep immediate feedback, avoid duplicate effects, use a single reticle reference |

## Foundation candidate — implementation

- `Shared/Combat/AimMode`: pure input mode policy. Mouse/keyboard pointer mode; touch or gamepad center even with mouse attached; LockCenter always uses center.
- `Client/Controllers/AimPoint`: one viewport point and direction helper. Client camera ray selects a visible point, ignoring the local character and existing gift containers; root-relative direction only is sent. Reject degenerate/backward aim.
- CombatController, Crosshair and WeaponFX use the helper. Crosshair clamps gap. No changes to server services, damage, ammo, range, cadence, loot or persistence.
- `tests/aim-mode.luau` checks eight input scenarios; CI includes it and formatting. Pure tests cannot verify Roblox camera projection, UI inset or controller activation.
- This is NOT the full shoulder camera, ADS, sniper scope, manual reload or hit-location system. Studio integration and actual-device input remain NOT VERIFIED.

## Status (2026-11-24, PR #72 @ `736cbe9`)

C1, C2 (manual reload, fire modes) and C3 (North Star scope) are IMPLEMENTED and TESTED solo in Studio with desktop input; see [[Test_Results]]. Reference pass (`27181bc`): the founder sheet items for framing, crosshair, scope, hit feedback, shields, reload, mobile layout and sprint/crouch are IMPLEMENTED and TESTED solo. The CombatShot remote is now v2: an appended per-target `hits` list that older clients ignore. Reserve ammo is deferred by the founder. Open: reduced-motion options, real devices, multiplayer regression and C4 founder approval.

## Next implementation slices (order matters)

### C1 — Camera and input

Use a single client camera/input owner. Start with existing Roblox camera behavior; add a smooth shoulder offset, centered locked reticle while combat is active, and hold-to-aim with a tunable FOV transition. Restore the exact prior camera offset, cursor, zoom and rotation ownership on unarmed state, hub/menu focus, death, respawn, focus loss, tool change and camera replacement. Prefer keeping Roblox camera collision behavior. Avoid multiple render callbacks fighting WeaponFX's Camera+1 recoil. Do not hijack chat, escape menu, inventory or loadout UI. Bind desktop, mobile landscape and controller separately; device switching must not break cursor state. Existing AimPoint is the shared projection contract.

### C2 — Fictional blaster interaction

Make each toy blaster visually distinct while preserving current server cadence and damage until playtested. Define hold/press behavior, equip cancellation, reload start/cancel rules and feedback. If manual reload needs a new remote, register it in Shared/Remotes, validate zero arguments or the narrow defined intent, enforce authoritative equipped weapon, alive player, arena/round state, ammo/magazine state and rate. Reuse existing server reload state/timer and client animation; test simultaneous intents, swapping, death and stale timer callbacks. Do not introduce reserve ammo or crafting dependencies without the inventory design.

### C3 — Scope and feedback

North Star gets an original festive scope treatment, centered projection, explicit enter/exit lifecycle and touch/controller access. Scope must not leave the screen obscured on weapon switch, death or hub return. Use actual zoom/FOV and one authoritative hit result. Add clean hit marker and shield-break cues, readability at small screens, reload progress and accessible reduced-motion options. No fabricated hit numbers: if damage feedback expands, use server-confirmed results, version the remote contract and test old/new observers. Hit-location and rarity balance remain E7 after E3, not part of this camera foundation.

### C4 — Founder feel and regression gate

Test on an isolated copy of the latest validated Depot preview. Record exact remote head, local tree, Studio source fingerprint, fixture cleanup and preview hash. Do not claim visual quality from a black viewport.

| Check | Acceptance |
|---|---|
| Aim contract | Mouse, touch and controller show the reticle at the point used for aim; no GUI inset mismatch at 16:9 and narrow landscape |
| Near/far target | Camera-centered target selection aligns with the server's unobstructed ray; close cover still blocks a shot; no backwards shot when camera is obstructed |
| Controls | Aim/unaim, equip/unequip, switching, firing, reload and menu interactions behave consistently; no stuck cursor or camera |
| Respawn | Restore camera/input state and clear stale actions after death, extraction, recall and reissue |
| Server authority | Client sends intent only; invalid vectors, firing outside arena, rate abuse, empty/reloading magazine and spawn protection remain rejected |
| Multiplayer | Repeat the PR #71 hit, safe-zone, extraction interrupt, zero premature reward and successful retry checks; verify observer pose and sleigh/elf |
| Performance | Compare client/server frame timings in same scene with same number of clients; avoid confusing background Studio throttling with game cost |
| Devices | Real desktop, mobile landscape and gamepad tests separated from emulation and offline tests |
| Founder approval | Actual playtest of responsive camera and readable reticle; approval of proposed feel and balance separately |

## Parallel backlog — not authorized for simultaneous writers

World designer/asset engineer: retain the approved 616 × 484 stud footprint. Convert one representative POI and modular cover kit into a vertical art slice before dressing the entire map. Preserve builder ownership, markers, stairs, openings, streaming, sleigh clearance and hub separation. Review the founder reference and existing [[Northpole_Depot]] rather than redesigning the layout. No asset upload without separate approval.

UI/UX director: use the existing Figma references and HUD theme from [[AI_HANDOFF]]. Prioritize reticle visibility, uncluttered HUD, controller/touch focus and extraction readability; defer inventory/crafting redesign until those contracts are stable.

Security/QA: E2 live DEV DataStore round-trip, stale-session writes, leave while deployed, field loot, Outpost traversal, three-pad and 3–6 player regression. Do not publish or enable live data access as part of combat polish.

## Handoff

When Claude is available, use combat-engineer first and qa-engineer for verification. Read this note and the changed files, not the entire vault. Validate the foundation before adding C1. Use separate worktrees and existing relay procedure. Preserve PR #71 and all stacked dependencies; no merging, publishing, uploads or spending. The studio vault remains local; knowledge-manager may mirror the final checkpoint after checking its uncommitted changes.
