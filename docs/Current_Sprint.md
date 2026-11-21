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
- **M1-5 Sleigh banking + rewards:** PLANNED. Issue #11 filed for Codex (owner-approved): atomic
  `BankCarried` from server-owned records, RequestBank + BankZone prompt, present height fix; not started.

## Session handoff (2026-11-21, M1-4 merged, M1-5 issue filed)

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
Exact next action: Codex implements M1-5 (issue #11: banking + present height fix); Claude tests its PR
                   in the dev place with the test kit. Owner merges the M1-4 docs PR.
Approval needed: merge M1-4 docs PR; any M1-5 merge; tool installs; villain name

Test kit: places/test-kit/ (git-ignored): PROCEDURE-M1-3.md, make-checks.mjs, capture.client.luau,
          analyze-round-log.client.luau, hud-layout.client.luau, make-partial-sync.mjs. Multiplayer: owner starts
          Test → Start Test Session → Server and Clients (F7) from the GGE window; late join via
          Test → Add Clients; phone layout via Test → Device Simulator.

In-progress operations: none (sessions stopped; capture script and scale attribute removed before save)
Unresolved work: Studio instance's own file is places/Place1.rbxl; owner can File → Save As
                 places/GGE_Dev.rbxl so future saves go there directly. Old .rbxl files kept on request.

Studio: places/GGE_Dev.rbxl (authoritative, = Place1.rbxl, SHA-256 a48513fd…; PlaceId 0,
        GGE_DevPlace = true, village @ 257f00a) · 13 scripts = main @ c52dc39 (synced from 5344ee3) ·
        6 remotes created at runtime · cloud save none ·
        published no · ASCENSION untouched
Data: none (no DataStore in a local file; no production data accessed) · test items present no
Git: main = origin/main = c52dc39 (merge of PR #10) · M1-4 evidence on branch claude/m1-4-test-results (docs PR)
Snapshot: places/backups/GGE_Dev_2026-11-21_pre-PR2.rbxl (empty baseplate),
          places/backups/GGE_Dev_2026-11-21_PR2-5bd7d5d.rbxl (first village build),
          places/backups/GGE_Dev_2026-11-21_pre-PR5.rbxl (village @ 257f00a, no scripts),
          places/backups/GGE_Dev_2026-11-21_pre-PR7.rbxl (M1-2 scripts = main @ dfe096a),
          places/backups/GGE_Dev_2026-11-21_pre-PR10.rbxl (M1-3 scripts = main @ 13705ca)

Evidence: [[Test_Results]] § M1-1 … § M1-4 PR #10 @ 5344ee3
Load next: CLAUDE.md, AGENTS.md, this note, Milestones, Technical_Design, Test_Results § M1-4
Open items: M1-4 docs PR merge; M1-5 PR from Codex (incl. present spawn height fix)
NOT VERIFIED: literal Command Bar paste; jump over 4-stud rails; >4 players; real network latency;
              physical mobile device
```

## Waiting for approval (do not start)
- Tool installs (Rokit, Rojo, selene, StyLua, Rojo plugin).
- Creating a Roblox experience (Save to Roblox), publishing, any spending.
