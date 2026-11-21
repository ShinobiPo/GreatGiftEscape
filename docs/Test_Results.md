---
title: Test Results
status: mixed
last_verified: 2026-11-21
source: CLAUDE-RUN local checks; no Studio tests yet
---

# Test Results

Rules: label each test **CLAUDE-RUN** or **USER-REPORTED**; keep failures, exploit findings, numbers and
reproduction steps; record the git commit tested. Method key: **UI** (real input in a playtest), **Remote**
(direct remote calls), **Server** (server-side checks), **Offline** (pure logic), **Local** (tools on disk).

## M0 — Scaffold checks (CLAUDE-RUN, 2026-11-21, Local)

| # | Check | Method | Result |
|---|---|---|---|
| 1 | `node tools/studio-sync.mjs --check` maps `src/` with Rojo's rules | Local | PASS: 10 scripts, 3 roots (Shared, Server, Client); `.server`→Script, `.client`→LocalScript, others→ModuleScript |
| 2 | Generated `build/sync.luau` (10,386 bytes): each embedded source parsed back with Luau long-string rules and compared to its file | Local | PASS: 10/10 byte-exact, 0 mismatched, 0 missing |
| 3 | Payload guards present: refuses placeId 70715757226964 and any place without `GGE_DevPlace = true` | Local (read) | PASS (present in the first 3 lines); runtime behaviour NOT VERIFIED |
| 4 | `node tools/docs-check.mjs` | Local | PASS after all notes were written (final count in [[Development_Log]]) |

| 5 | First GitHub Actions run (run 44914745656, commit `20f7edc`) | CI | Tool install PASS; **StyLua format check PASS; selene lint PASS** on all `src/`; Rojo parsed the project but **build FAIL**: output folder `build/` missing on a fresh checkout (git-ignored). Fixed by `mkdir -p build`; re-run result in [[Development_Log]] |

**NOT VERIFIED:** Luau running in Studio; the sync payload's guard inside a real GGE place.
