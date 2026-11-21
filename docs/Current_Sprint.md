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
- **M1-3 RoundService loop + HUD timer:** PLANNED. Not started; no issue filed yet (prep notes in the handoff).

## Session handoff (2026-11-21, M1-2 merged, M1-3 prepared)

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
Exact next action: Owner merges docs PR #4, then approves filing the M1-3 issue (RoundService loop +
                   HUD timer) for Codex. No M1-3 implementation before that.
Approval needed: merge docs PR #4; file M1-3 issue; tool installs; villain name

M1-3 prep (for the issue; Milestones row 3: Intermission 15 → Round 180 → Results 8 → repeat, HUD shows
state and seconds):
  - Keep the loop logic in a pure module with an injected clock (like PlayerSessions) plus luau unit tests;
    deadline-based timing (no drift from accumulated task.wait(1)).
  - Fire RoundStateChanged(state, secondsLeft) to all once per second, and to a joining player at once
    (late joiners must not wait for the next tick). No new remotes; durations from GameConfig.Round.
  - HUD (HudController): built in code; shows state + seconds, coins, carried/capacity from the existing
    events; connect listeners early so the DataService initial events are shown.
  - Testability: Studio tests cannot wait 3+ minutes per cycle repeatedly; allow shortened durations only
    when RunService:IsStudio() (server-side, not reachable by players) or verify by unit tests + one
    full-length cycle. Do not rely on Command Bar require() for live state (see Test_Results § M1-2).
  - Log each transition: [GGE:RoundService] state -> <State> (<seconds>s).

In-progress operations: none (2-player test stopped; temporary capture LocalScript removed)
Unresolved work: Studio instance's own file is places/Place1.rbxl; owner can File → Save As
                 places/GGE_Dev.rbxl so future saves go there directly. Old .rbxl files kept on request.

Studio: places/GGE_Dev.rbxl (authoritative, = Place1.rbxl, SHA-256 c34b0e7f…; PlaceId 0,
        GGE_DevPlace = true, village @ 257f00a) · 11 scripts = main @ dfe096a (synced from 6fdfd4b) ·
        6 remotes created at runtime · cloud save none ·
        published no · ASCENSION untouched
Data: none (no DataStore in a local file; no production data accessed) · test items present no
Git: main = origin/main = dfe096a (merge of PR #5) · test docs on branch claude/m1-1-test-results (PR #4)
Snapshot: places/backups/GGE_Dev_2026-11-21_pre-PR2.rbxl (empty baseplate),
          places/backups/GGE_Dev_2026-11-21_PR2-5bd7d5d.rbxl (first village build),
          places/backups/GGE_Dev_2026-11-21_pre-PR5.rbxl (village @ 257f00a, no scripts)

Evidence: [[Test_Results]] § M1-1 retest of PR #2 @ 257f00a; § M1-2 PR #5 @ 6fdfd4b
Load next: CLAUDE.md, AGENTS.md, this note, Milestones, Technical_Design, Test_Results § M1-2
Open items: PR #4 merge; M1-3 issue filing
NOT VERIFIED: literal Command Bar paste; jump over 4-stud rails; >2 players; real network latency
```

## Waiting for approval (do not start)
- Tool installs (Rokit, Rojo, selene, StyLua, Rojo plugin).
- Creating a Roblox experience (Save to Roblox), publishing, any spending.
