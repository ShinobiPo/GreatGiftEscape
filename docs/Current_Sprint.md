---
title: Current Sprint
status: planned
last_verified: 2026-11-21
source: session state + local checks
---

# Current Sprint

## Status
- **M0 scaffold:** IMPLEMENTED, local checks PASS ([[Test_Results]] § M0). Initial commit pushed to the private
  GitHub repository `ShinobiPo/GreatGiftEscape` (owner-approved 2026-11-21).
- **M1 first playable:** IN PROGRESS ([[Milestones]]). M1-1 village builder (PR #2, Codex) IMPLEMENTED and
  TESTED in Studio by Claude at head `257f00a`: PASS ([[Test_Results]] § M1-1 retest). MERGED into `main`
  (owner-approved) as merge commit `e0b3fd8`, 2026-11-21 15:01 UTC; issue #1 closed.
- **M1-2 DataService session state:** issue #3; PR #5 (Codex, head `6fdfd4b`) IMPLEMENTED and TESTED in
  Studio by Claude (solo + 2-player local server): PASS ([[Test_Results]] § M1-2). MERGED into `main`
  (owner-approved) as merge commit `dfe096a`, 2026-11-21 15:19 UTC; issue #3 closed.
- **M1-3 RoundService loop + HUD timer:** issue #6; PR #7 (Codex, head `7ef5aca`) IMPLEMENTED and TESTED in
  Studio by Claude (solo scaled + full-length, 2-player, late join, leave, desktop + phone layout): PASS
  ([[Test_Results]] § M1-3). MERGED into `main` (owner-approved) as merge commit `13705ca`,
  2026-11-21 16:00 UTC; issue #6 closed.
- **M1-4 Present spawning + pickup:** issue #8; PR #10 (Codex, head `5344ee3`) IMPLEMENTED and TESTED in
  Studio by Claude (solo, exploit simulation, 2-player simultaneous pickup, phone): PASS
  ([[Test_Results]] § M1-4). MERGED into `main` (owner-approved) as merge commit `c52dc39`,
  2026-11-21 16:35 UTC; issue #8 closed. Non-blocking finding: presents half-buried (fix in M1-5).
- **M1-5 Sleigh banking + rewards:** issue #11; PR #13 (Codex, head `b2df569`) IMPLEMENTED and TESTED in
  Studio by Claude (solo real input, RequestBank + prompt, exploits, 2-player independent and simultaneous
  banking, phone, present height): PASS ([[Test_Results]] § M1-5). MERGED into `main` (owner-approved)
  as merge commit `0dcd2fb`, 2026-11-21 16:56 UTC; issue #11 closed.
- **M1-6 Gift Snatcher AI:** issue #14; PR #16 (Codex, head `44a888c`) IMPLEMENTED and TESTED in Studio by
  Claude (solo, exploit, pathfinding, bank race, 2-player targeting/cooldowns, phone toast): PASS
  ([[Test_Results]] § M1-6). MERGED into `main` (owner-approved) as merge commit `73d02da`,
  2026-11-22 00:55 UTC; issue #14 closed. **Owner decision 2026-11-22:** "The Wrapscallion" is the official
  working villain name.
- **M1-6b Villain balancing:** issue #19; PR #22 (Codex, head `7a11203`) IMPLEMENTED and TESTED in Studio by
  Claude: radius 55, 7 s disengage + 4 s ignore, speed 12/14 switching, per-player cooldown, phone toast all
  PASS ([[Test_Results]] § M1-6b). MERGED (owner-approved) as `d5163e1`, 2026-11-22 01:26 UTC; issue #19 closed. Remaining balance issue: patrol
  route passes 2–8 studs from the BankZone (villain guards the bank).
- **M1-6c Patrol clearance:** issue #26; PR #29 (Codex, head `050ca97`) IMPLEMENTED and TESTED solo in Studio by
  Claude: patrol min 16.2 studs from the BankZone, 0 catches near the sleigh in the bot run (was 5/5), legit
  chases near the sleigh still work ([[Test_Results]] § M1-6c). MERGED (owner-approved) as `545b22a`, 2026-11-22 02:01 UTC; issue #26 closed.
- **M1-8 Exploit pass + regression:** issue #30. TESTED by Claude on `main` @ b2d08ea ([[Test_Results]] § M1-8):
  exploit matrix PASS except **movement trust FAIL** (client teleport-bank, raised WalkSpeed; owner decision
  → owner decided 2026-11-22: fix in M1, Codex spec on #30); multiplayer Results PASS at full length (ranking, tie, "(you)", leaver, mid-round late join);
  late join during Results, controller emulator and console NOT VERIFIED; Output clean.
  Movement guard PR #34 (Codex, head `794ccab`, after one NEEDS CHANGES round) TESTED in Studio by Claude:
  teleport-bank and speed hacks pay nothing, 0 false denials in 2 full 3-player rounds, Output clean
  ([[Test_Results]] § M1-8b). MERGED (owner-approved) as `9b3556b`, 2026-11-22. M1 exit still needs the
  controller emulator checks.
- **Owner playtest #1 (USER-REPORTED, 2026-11-22):** boring, villain too easy, would not play again
  ([[Test_Results]] § M1 owner playtest). Mechanics pass; the fun goal does not. Proposed response:
  [[Gameplay_Improvement_Plan]] (Sprint 1 = rooftop reproduction, pitched roofs, unreachable-target fallback,
  gift scarcity). **Sprint 1 approved (owner, 2026-11-22).**
  - A0 reproduction done: perches via the villain's torso → cabin roof, and sleigh backrest → north wall (solo).
  - Codex issues: #36 (A1), #37 (A3), #38 (A2).
  - **A2 (#38):** PR #42 — `9a75ba6` and `fcdd6c7` NEEDS CHANGES, `7d518de` PASS ([[Test_Results]] § Sprint 1 A2).
    MERGED (owner-approved) as `d14904c`, 2026-11-22. #38 open until it is retested together with A1.
  - **A1 (#36):** PR #40 — `b891e69`, `5308eac`, `e3e989b` NEEDS CHANGES; `22ab898` PASS
    ([[Test_Results]] § Sprint 1 A1). MERGED (owner-approved) as `7370273`, 2026-11-22.
  - **A3 (#37):** PR #41 @ `83e76d3` PASS (functional), tested merged with `main`. MERGED (owner-approved) as
    `a2b23e9` via branch head `40527c2` (identical code), 2026-11-22 ([[Test_Results]] § Sprint 1 A3).
  - **Combined retest** on `main` @ `a2b23e9`: core mechanics PASS ([[Test_Results]] § Sprint 1 combined retest).
    Findings: the sleigh deck rear edge is slow to catch (15–50 s); scarcity doesn't reduce solo gifts/min
    (20.0 vs 19.0); multi-player present competition NOT VERIFIED. #36 / #37 / #38 still open.
  - Issue #30 stays open (Controller Emulator checks outstanding).
  - **Owner playtest #2** (2026-11-22, `main` @ `a2b23e9`): does not pass (boring, villain too easy, no replay
    desire); 0 catches in 2 rounds ([[Test_Results]] § Owner playtest #2). **Sprint 2:** [[Sprint2_Plan]] APPROVED
    (Command Center, 2026-11-22); #36/#37/#38 closed; S2-0 filed as #46.
  - **S2-0 (#46):** PR #48 @ `b404af4` IMPLEMENTED and TESTED in Studio by Claude: PASS solo + server tests
    (3-player skipped by owner, NOT VERIFIED) ([[Test_Results]] § Sprint 2 S2-0). MERGED (Command Center
    approved) as `a1bcc5d`, 2026-11-22. Owed: 3-player regression + path-compute re-measure.
- **M1-7 Round reset + results:** issue #20; PR #27 (Codex, head `32e2b2e`) IMPLEMENTED and TESTED solo in Studio
  by Claude: reset, coins kept, respawns cancelled, 40 fresh presents, boundary rejection, results panel,
  phone layout PASS ([[Test_Results]] § M1-7). Multiplayer ranking/tie/leaver/late-join NOT VERIFIED in Studio
  (owner skipped; unit-tested). MERGED (owner-approved, multiplayer gap accepted) as `7bcd4fc`,
  2026-11-22 01:43 UTC; issue #20 closed.

## Session handoff (2026-11-21, M1-5 merged, M1-6 issue filed)

> Authoritative handoff — the only one. Replace it each session using the session handoff template in
> `docs/Templates/`; do not copy it into [[Development_Log]].

```
Phase done: PR #2 tested twice in the local GGE dev place: 5bd7d5d (superseded), then head 257f00a
            (lobby rails, LobbySpawn child preservation, PrimaryPart, CI lint of the builder).
            257f00a: build/upgrade/rerun 77 objects identical, 4 guard tests, rails stop walking (8/8),
            42/42 paths, BankZone reached, Output clean, CI green. PASS. Merged (owner-approved) as
            e0b3fd8 (parents b7b47d3 + 257f00a; tree identical to 257f00a).
            M1-2: issue #3 filed by owner (Claude added testing notes); PR #5 @ 6fdfd4b synced byte-exact
            and tested: initial state/events, caller-only, 2/s rolling limit, 2-player isolation, leave
            cleanup, no new remotes/DataStore, Output clean for game code, village intact. PASS.
            Merged (owner-approved) as dfe096a (parents e0b3fd8 + 6fdfd4b; tree identical to 6fdfd4b).
            M1-3: issue #6 filed by Claude (owner-approved); PR #7 @ 7ef5aca synced byte-exact and tested:
            exact 1.5/18/0.8 s scaled and 15/180/8 s full cycles (203.00 s), clamp, min players, HUD
            values, 2-player sync, 2 late joins, leave, desktop + phone (750×401) layout, M1-2
            regression, Output clean, village intact. PASS. Merged (owner-approved) as 13705ca
            (parents b9f1756 + 7ef5aca; tree identical to 7ef5aca).
            M1-4: issue #8 filed by Claude (owner-approved); PR #10 @ 5344ee3 synced byte-exact and
            tested: 40 spawns at markers, real E pickup, instant HUD, capacity 5, rate, round, distance
            exploit blocked, 6.00–6.02 s respawn, post-round respawn deferral, simultaneous 2-player
            pickup (one winner), phone prompt layout, round/state regressions, Output clean. PASS.
            Merged (owner-approved) as c52dc39 (parents 7110dcc + 5344ee3; tree identical to 5344ee3).
            M1-5: issue #11 filed by Claude (owner-approved); PR #13 @ b2df569 synced byte-exact and
            tested: 5-gift bank +25 with instant HUD, RequestBank path, empty/distance/args/round
            rejections, prompt range hack blocked, 10-fire burst = one payout, 2-player independent and
            1 ms-simultaneous banking, phone prompt, presents at y = 0.000, regressions, Output clean. PASS.
            Merged (owner-approved) as 0dcd2fb (parents a1ba2e1 + b2df569; tree identical to b2df569).
            M1-6: issue #14 filed by Claude (owner-approved); PR #16 @ 44a888c synced byte-exact and
            tested: native server-owned invulnerable rig, patrol 5/5, instant chase, catch 2.57 s from
            41 studs with coins kept, 3 s cooldown, lobby safe zone, escape ~2 studs/s, cabin routing,
            ≤ 3 path computes/s, bank-vs-catch single consumption, 2-player nearest/switch/per-player
            cooldown, phone toast 3.00 s, regressions, Output clean. PASS.
            Merged (owner-approved) as 73d02da (parents a066cc4 + 44a888c; tree identical to 44a888c).
            Owner decisions (2026-11-22): villain name approved as official working name; balancing
            issue #19 and M1-7 issue #20 filed.
            M1-6b: PR #22 @ 7a11203 tested (radius, disengage/ignore, speed switching, cooldown,
            multiplayer, phone): PASS; bot run banked a 4-gift trip but most catches were at the sleigh.
            Merged (owner-approved) as d5163e1 (parents 34126b9 + 7a11203; tree identical to 7a11203).
            M1-6b docs merged (PR #25, 9b1f084); patrol follow-up filed as #26.
            M1-7: PR #27 @ 32e2b2e synced byte-exact; solo tests PASS; multiplayer skipped by owner.
            Merged (owner-approved) as 7bcd4fc (parents 9b1f084 + 32e2b2e; tree identical to 32e2b2e).
            M1-6c: PR #29 tested and merged (545b22a); docs PR #32 merged (b2d08ea).
            M1-8 (#30) on main @ b2d08ea: exploit matrix (A12 teleport-bank and A13 speed hack FAIL),
            multiplayer Results at full length with 3 then 5 players PASS, Output clean. Late join during
            Results skipped by owner (NOT VERIFIED); controller emulator / console NOT VERIFIED.
            Owner decision (2026-11-22): fix movement trust in M1; Codex spec posted on #30
            (server-side speed sanity check, reject reason `speed`).
            PR #34 movement guard: b8a9e02 NEEDS CHANGES (lag-stall lockout); 794ccab PASS in Studio;
            merged as 9b3556b (owner-approved).
            Sprint 1: A0 done; A2 PR #42 merged as d14904c (3 rounds); A1 PR #40 merged as 7370273
            (4 rounds); A3 PR #41 merged as a2b23e9; combined retest core PASS with 3 findings.
            Owner playtest #2 on main @ a2b23e9: boring, villain too easy (gives up out of sight), gifts not
            engaging; 0 catches in 2 rounds (Test_Results § Owner playtest #2). Owner direction: no more
            balance-only passes; Sprint 2 = pursuit, extraction, Santa's Outpost, rewards/trees, escalation.
            Sprint2_Plan approved by Command Center (2026-11-22); #36/#37/#38 closed with evidence;
            S2-0 shared scaffolding filed as #46 for browser Codex.
            S2-0 PR #48 @ b404af4: synced 41/41 byte-exact, config identical, 11 remotes, solo Sprint 1
            regression PASS; 3-player skipped by owner (NOT VERIFIED). Verdict PASS (Test_Results § S2-0).
            Merged (Command Center approved) as a1bcc5d. Lane issues posted: S2-1 #49, S2-2 #50, S2-3 #51.
Exact next action: browser Codex implements S2-1 / S2-2 / S2-3 in parallel (one PR per lane); Claude reviews
                   and validates each at its exact head. Owed: 3-player regression + path-compute
                   re-measure on main @ a1bcc5d (Test_Results § S2-0, outstanding validation).
Approval needed: each lane PR merge (no auto-merge). No DataStore (S2-8 gated), no publishing.

Test kit: places/test-kit/ (git-ignored): PROCEDURE-M1-3.md, make-checks.mjs, capture.client.luau,
          analyze-round-log.client.luau, hud-layout.client.luau, make-partial-sync.mjs. Multiplayer: owner starts
          Test → Start Test Session → Server and Clients (F7) from the GGE window; late join via
          Test → Add Clients; phone layout via Test → Device Simulator.

In-progress operations: none (sessions stopped; capture script and scale attribute removed before save)
Unresolved work: Studio instance's own file is places/Place1.rbxl; owner can File → Save As
                 places/GGE_Dev.rbxl so future saves go there directly. Old .rbxl files kept on request.

Studio: places/GGE_Dev.rbxl (authoritative, = Place1.rbxl, SHA-256 ad1790a4…; PlaceId 0,
        GGE_DevPlace = true, village = A1 builder @ 22ab898) · 24 scripts = main @ a2b23e9 ·
        6 remotes created at runtime · cloud save none ·
        published no · ASCENSION untouched
Data: none (no DataStore in a local file; no production data accessed) · test items present no
Git: main = origin/main = a2b23e9 (merge of PR #41) · Sprint 1 evidence on branch claude/sprint1-a1-a3-results ·
     open: Codex docs drafts #18 and #24 (roadmap proposals, docs/Milestones.md only)
Snapshot: places/backups/GGE_Dev_2026-11-21_pre-PR2.rbxl (empty baseplate),
          places/backups/GGE_Dev_2026-11-21_PR2-5bd7d5d.rbxl (first village build),
          places/backups/GGE_Dev_2026-11-21_pre-PR5.rbxl (village @ 257f00a, no scripts),
          places/backups/GGE_Dev_2026-11-21_pre-PR7.rbxl (M1-2 scripts = main @ dfe096a),
          places/backups/GGE_Dev_2026-11-21_pre-PR10.rbxl (M1-3 scripts = main @ 13705ca),
          places/backups/GGE_Dev_2026-11-21_pre-PR13.rbxl (M1-4 scripts = main @ c52dc39),
          places/backups/GGE_Dev_2026-11-21_pre-PR16.rbxl (M1-5 scripts = main @ 0dcd2fb),
          places/backups/GGE_Dev_2026-11-22_pre-PR22.rbxl (M1-6 scripts = main @ 73d02da),
          places/backups/GGE_Dev_2026-11-22_pre-PR27.rbxl (M1-6b scripts = main @ d5163e1),
          places/backups/GGE_Dev_2026-11-22_pre-PR29.rbxl (M1-7 scripts = main @ 7bcd4fc),
          places/backups/GGE_Dev_2026-11-22_pre-M1-8.rbxl (scripts = main @ 545b22a),
          places/backups/GGE_Dev_2026-11-22_pre-PR34.rbxl (scripts = main @ 817db17),
          places/backups/GGE_Dev_2026-11-22_pre-PR40.rbxl and _pre-PR42.rbxl (scripts = main @ d60d066),
          places/backups/Place1_2026-11-22_PR40-candidate.rbxl, _PR42-9a75ba6-candidate, _PR42-fcdd6c7-candidate,
          places/backups/GGE_Dev_2026-11-22_pre-PR40-5308eac / -e3e989b / -22ab898.rbxl,
          places/backups/GGE_Dev_2026-11-22_pre-PR41.rbxl (scripts = main @ 7370273)

Evidence: [[Test_Results]] § M1-1 … § Sprint 2 S2-0 (PR #48 @ b404af4); plan: [[Sprint2_Plan]]
Load next: CLAUDE.md, AGENTS.md, this note, Milestones, Game_Design, Test_Results § M1-7
Open items: lane PRs S2-1/S2-2/S2-3; 3-player regression + path re-measure on a1bcc5d;
            controller emulator checks; phone toast layout; real network;
            #17/#23 roadmap proposals (owner)
NOT VERIFIED: literal Command Bar paste; jump over 4-stud rails; >4 players; real network latency;
              physical mobile device
```

## Waiting for approval (do not start)
- Tool installs (Rokit, Rojo, selene, StyLua, Rojo plugin).
- Creating a Roblox experience (Save to Roblox), publishing, any spending.

## CC02 founder decision (2026-11-24)

The founder approved the current Northpole Depot map size. The next dedicated combat-polish sprint prioritizes Fortnite-inspired third-person camera and aiming, dynamic crosshairs, and responsive blaster mechanics. The current recovery focuses on restoring Depot hit registration and completing multiplayer validation. See [[AI_HANDOFF]] and [[Test_Results]].
