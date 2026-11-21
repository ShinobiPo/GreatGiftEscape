---
title: {{title}}
status: planned
created: {{date:YYYY-MM-DD}}
last_verified: {{date:YYYY-MM-DD}}
source: owner approval in chat + live Studio inspection (GGE dev place)
---

%% Sprint plan template. Put it in 05_Development. Nothing in this note may start before owner approval.
Test evidence goes to [[Test_Results]]; the session handoff goes to [[Current_Sprint]]. %%

# {{title}}

Goal: 
Non-goals: 

## Approved decisions (owner, date)

| # | Decision | Source |
|---|---|---|
| D1 |  |  |

## Stages (stop for owner review after each)

| Stage | Scope | Status |
|---|---|---|
| A |  | NOT STARTED |

## Context manifest (load only these)

- Notes: 
- Decision records: 
- Studio scripts to inspect before editing: 
- Do not load: `06_Source_Backups/` (grep one file if needed)

## Data, security and server authority

- DataStore schema change: none / yes → `MIGRATIONS` entry, `DATA_VERSION` bump, offline migration tests, schema note update
- New or changed remotes: none / list each with its validation (type, range, integer, ownership, active character, rate)
- Studio-only dev tools used: 
- Test data plan: test uids recorded before any grant; removal by exact uid; baseline compare after

## Tests planned

| # | Test | Method (UI / Remote / Server / Offline) | Run by (CLAUDE-RUN / USER-REPORTED) | Pass criterion |
|---|---|---|---|---|
| 1 |  |  |  |  |

## Definition of done

- [ ] Tests run in Studio playtests; Output checked for errors and warnings
- [ ] Evidence recorded in [[Test_Results]] (failures, security findings, values, NOT VERIFIED)
- [ ] Studio scripts == the tested git commit (studio-sync); DEV data matches the baseline
- [ ] Docs updated; handoff written in [[Current_Sprint]]
- [ ] Studio save/publish state reported; commit only after owner approval

## Waiting for separate approval (do not start)

- 
