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

- Owner - Claude Code (CC02 transfer from Codex, 2026-11-24). Worktree `GGE_wt_depot`, branch `claude/northpole-depot`, draft PR #71 stacked on #70 (`278c271`).
- Code checkpoint - `edea60f` (CI green).
- Completed - Layout v2 (larger buildings, house clusters, cover clusters, more gift markers). Randomized deployment over 18 spawns, authoritative 3-pad rotating extraction with 45 s contested timing and damage interruption, depot presents, depot villain district, 9-minute rounds. Evidence: [[Test_Results]] (Northpole Depot integration), [[Northpole_Depot]].
- Preview - `places/GGE_NorthpoleDepot_ClaudePreview.rbxl` (unpublished).
- Remaining - NOT VERIFIED: live damage interrupt, multiplayer, west forest live sleigh run, mobile/gamepad/streaming, production visuals, live DataStore. Next art pass only after a founder layout review.
- Codex - Builder and contract still apply ([[Environment_Contract]]). Codex released the writer slot.

### Codex transfer record (CC02, 2026-11-24, historical)
- GitHub code checkpoint - `58818960e69c19c855c7f2b8a9273631821233ba`. The relay-generated local checkpoint below has the same Git tree. GitHub connector transport was used because shell Git cannot reach GitHub.
- Base - #69, `claude/expedition-inventory` at `690b79acf7fc80836fa69e581d61d0c684af4d3f`.
- Ownership - Claude Code receives the environment writer slot at handoff. Use a separate worktree or take over the released local worktree.
- Objective - Transfer Northpole Depot to Claude on the PR #69 expedition baseline.
- Branch / code checkpoint - `codex/northpole-depot-greybox` at `301d6ece9dca5cec734c0cc3aba4401fe284cd94`.
- Completed - 386 anchored geometry specs, 52 markers, standalone preview generator, floor plans, asset budget, guarded installer and CI geometry check. Gameplay source matches PR #69.
- Remaining - NOT VERIFIED: R15 traversal, building access, AI navigation, randomized deploys, three-pad rotation and sleigh/elf playback, inventory/combat/expedition regression, multiplayer, streaming and device performance.
- Last tests - Node 24.14.1 geometry checks, byte-identical regeneration, studio-sync build, docs check and git diff check passed locally.
- Blockers - Studio did not open the isolated copy. The standalone preview and installer can be rebuilt from a fresh checkout.
- Next - In the environment worktree, run node tools/build-northpole.mjs with Node 24 and follow the isolated Studio steps in [[Northpole_Depot]].

## CC02 interrupted multiplayer recovery (2026-11-24)

- Command Center transferred the Northpole Depot writer slot to Codex. Claude's matching session reported idle after its usage limit. The recovered Studio preview was in Edit mode.
- Verified GitHub checkpoint is [draft PR #71](https://github.com/ShinobiPo/GreatGiftEscape/pull/71) at `72c6424824a5c14718d6e33b336daf82fe0c7ea2`, stacked on [draft PR #70](https://github.com/ShinobiPo/GreatGiftEscape/pull/70) at `278c271d396e714263ae4b26ca4daa09d98f01db`. Worktree `GGE_wt_depot`, branch `claude/northpole-depot`, was clean at transfer. Recovery changes are local.
- The unpublished preview is `GreatGiftEscape/places/GGE_NorthpoleDepot_ClaudePreview.rbxl`, SHA-256 `DFAFB53F742C98625B24DEF3D71F4827A3533EFAA9162A47CD3F0B406AC30314`. The verified Git bundle, preview copy and test evidence are under `ASCENSION_LABS_Checkpoints/CC02_2026-11-24_Depot_Recovery`.
- Depot PvP was gated by the legacy arena. The working-tree patch includes the actual Depot floor and connector footprints and retains Outpost protection. Edit-mode bounds probes passed. The saved preview still runs the baseline.
- Next validation is a synced Server + 2 Clients round on a disposable preview copy, testing accepted shots, shield and health damage, extraction interruption without payout, both observers' sleigh and elf playback, Outpost gate traversal, and matched client/server frame timings. See [[Test_Results]].
- Founder approved the current map size. The next dedicated combat-polish sprint should address Fortnite-inspired third-person camera and aiming, dynamic crosshairs, and responsive blaster mechanics. This recovery is scoped to the PvP bounds bug.

## CC02 multiplayer validation handoff (2026-11-24)

- The assigned branch is `claude/northpole-depot` on draft PR #71. The recovery baseline was `72c6424824a5c14718d6e33b336daf82fe0c7ea2`.
- The arena patch passed a live Studio Server + 2 Clients session. Depot shots registered, the Outpost blocked firing, a hit cancelled extraction without consuming the one gift or paying coins, and an uncontested retry paid +8 coins and sent the extractor home. Both clients observed sleigh and elf movement. See [[Test_Results]].
- Updated unpublished founder preview: `GreatGiftEscape/places/GGE_NorthpoleDepot_ClaudePreview.rbxl`, SHA-256 `B5240D561EA1F594BE97D8C283CEF900423FBC0220F5214616E7C497F47C3CEB`. CombatService source was verified in Edit and on the live server. The temporary fixture was removed before save.
- Outpost traversal and representative performance measurements remain open. The founder-approved map size and next dedicated combat-polish priorities are recorded in [[Current_Sprint]].

## CC02 combat experience foundation (2026-11-24)

- Owner: ChatGPT Command Center, isolated branch `cc02/combat-experience-foundation` based on PR #71 at `271337ef414fdae542d89699491d8cbd80993297`. No changes to existing agent branches. See [[Combat_Experience]] for source audit, implementation scope, next slices and acceptance matrix.
- Candidate code checkpoint: `292b994e25f8f7ee8f85a96cfd90a935f5499dd5`. Unified aim coordinate policy and camera target helper, reticle and confirmed hit feedback, capped reticle gap, eight pure input assertions wired to CI. No server damage/ammo or persistence changes.
- Evidence: source inspection and committed candidate; CI pending at note creation, Roblox runtime NOT VERIFIED. Existing validated Depot preview unchanged. Read draft PR check results before claiming CI success.
- Next: verify exact branch head and CI, take released writer slot, sync into a new copy of the validated Depot preview, test pointer/center projection and run the C1 regression gate. Continue camera/ADS only after baseline candidate passes. Skills: combat-engineer and qa-engineer. No local vault write by CC02; reconcile through existing knowledge workflow.
- Claude Main 1 update (2026-11-24, head `736cbe9`): C1–C3 implemented on PR #72 — `Shared/Combat/CameraPolicy`, `Client/Controllers/CombatCamera` (shoulder camera, fixed hip/ADS zoom, hold-to-aim, North Star scope, R/ButtonX/touch reload), server `RequestReload` intent in CombatService (zero args, rate-limited, equipped owned weapon, alive, not full/reloading; shared deadline-guarded timer), semi/auto fire modes. Solo Studio evidence in [[Test_Results]]; preview `GGE_CombatPreview_736cbe9.rbxl`. Open: weapon switch during scope/reload, devices, multiplayer regression, HUD-under-scope, founder feel (C4).
- Claude Main 1 reference pass (2026-11-24, code `27181bc`, CI green): founder reference sheet applied. Changes:
  - closer hip/ADS framing;
  - crosshair with centre dot, movement ticks and reload bar;
  - clean scope that hides the HUD;
  - CombatShot v2 with server-confirmed per-target damage (numbers, target flash, health bar, shield-break shards and pop);
  - shield row above health with an edge flash;
  - four-step reload;
  - reload cancel on swap, with an empty blaster reloading on draw or fire;
  - server-validated sprint/crouch (`RequestStance`, `StancePolicy`);
  - landscape touch controls.

  Preview `GGE_CombatPreview_27181bc.rbxl`. Open: multiplayer regression (needs a Server + 2 Clients session), damage-number visuals, devices, founder feel, and the second reference image. The reference is registered in the vault as `Games/GGE_Combat_Feel_Reference.md`.
- Multiplayer follow-up (`75ea7a2`): the Studio-only `DevHooks` (ServerStorage.GGEDevHook) grants QA coins and gifts. Shield break, shooter and victim feedback, contested extraction interrupt and the paid retry all passed in Server + 2 Clients; see [[Test_Results]]. Remaining: damage-number visuals, real devices, founder feel, and the second reference image.
- Damage pass (`8c3c451`, founder direction): `DamageModel` adds rarity tiers and headshots.
  - North Star: 90 base (Rare default), headshot is an instant elimination.
  - Jingle Blitz: Common, headshot ×1.5.
  - Gingerbread Breaker: Uncommon, headshot ×1.25 per pellet.
  - Per-item rarity waits for E3 world pickups, because the inventory schema would need a version bump.
  - Evidence in [[Test_Results]].

## CC02 Codex PowerShell recovery (2026-11-24)

- Codex PowerShell took the writer slot for [PR #72](https://github.com/ShinobiPo/GreatGiftEscape/pull/72) after the matching Claude session reported idle, no other Codex task was active on this lane, and the clean local worktree and GitHub matched `c2c4abaae21e43edc8ba2747ca0da812bb6e703f`.
- Code checkpoint `211cfb9142d65dbccfa271ed97575016098e7dd3` on `cc02/combat-experience-foundation`. [CI #191 passed](https://github.com/ShinobiPo/GreatGiftEscape/actions/runs/45537844455). See [[Test_Results]] for the North Star and migration regressions and [[Data_Schema]] for the recovered schema.
- The isolated local copy and generated sync payload are in `ASCENSION_LABS_Checkpoints/CC02_Combat_Recovery`. The copy retains baseline SHA-256 `F9CB4B1CECC370FE32F9DD9D0B9B0EB24AFC2F7A93E45117B8E18EF39BF04AE9`. The copied place failed to open as a new Studio session.
- Phase C source audit found that accepted blaster fire uses `Noise.Emit(origin, nil, 1)`. Guards can investigate that anonymous position when no higher-priority pursuit branch takes over. The event supplies no shooter to track, and player observations filter out empty-handed players outside close hostile range. Direct hit damage currently supplies no separate attacker signal to the struck guard. Intermittent hit registration still needs reproduction.
- Open the isolated copy in Edit mode, apply the generated payload, and verify it in Server + 2 Clients. Check both North Star shield cases, equipment and extraction regressions, then reproduce intermittent hit registration and implement the villain changes against the existing pursuit policy.

## CC02 persistence reliability candidate (2026-11-24)

- Owner: ChatGPT Command Center. Isolated branch `cc02/profile-write-ordering` from PR #71 at `271337ef414fdae542d89699491d8cbd80993297`; independent of combat PR #72. Issue #73 tracks the broader E2 release gate.
- Code checkpoint `5632e3343d0dfd79edb192e5886576fd93759768`: pure SaveQueue and a single drain owner per profile, coalesced follow-up writes, serialized final release, unique per-load lock owner, cleanup when a player leaves during a successful load, caller-only inventory snapshot rate/argument guard and living loaded hub-only loadout edits.
- Tests: save queue state-machine and mock-store reconnect ownership assertions, wired into CI. Studio, actual UpdateAsync scheduling, reconnect and live DEV persistence NOT VERIFIED. No schema, store name or game balance changes.
- Remaining: durable deploy acknowledgement/crash windows, retry/backoff policy and player-visible temporary profile state; no production monetization until resolved. Failed release may leave the lock to expire. Queue coalesces but does not promise every intermediate state is durable.
- Next: inspect CI, validate the candidate in a fresh isolated Depot preview using delayed/failing mock store scenarios and normal loadout/expedition flow; test final release and shutdown; real DEV store only with separately authorized isolated universe. Do not combine parallel writer branches until the Command Center assigns integration. Use security-engineer + qa-engineer. Local Obsidian synchronization remains pending.

## CC02 rarity and persistence integration (2026-12-03)

- The isolated integration branch starts from PR #72 at 5403914 and incorporates the PR #74 persistence lane through db66063. Profile v3, inventory v2, the rarity catalog, and the existing DEV store name are retained.
- Use an isolated DEV environment for UpdateAsync and reconnect validation. A v2-only server cannot read a profile once migrated to v3. Rollback must use a v3-capable build or an isolated pre-migration store snapshot.
