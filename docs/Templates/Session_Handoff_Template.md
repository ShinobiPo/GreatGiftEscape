---
title: Session Handoff Template
status: template
---

# Session Handoff Template

Write this block into [[Current_Sprint]] under "Session handoff", **replacing** the previous
handoff. It is the only handoff: do not copy it into [[Development_Log]]. Use values and
ids, and link to the notes that hold the details. Leave no field out: write "none" or
"NOT VERIFIED" where needed.

```
## Session handoff (YYYY-MM-DD HH:MM)

Phase done: <what this session finished>
Exact next action: <the first thing the next session (or the owner) does>
Approval needed: <what the owner must approve first, or "none">

In-progress operations: <playtest / test-item cleanup / DataStore operation / source export /
                         Git operation still open, with exact state, or "none">
Unresolved work: <every unfinished item from this session, or "none">

Studio: <place> (local file or placeId) · <N> scripts / <bytes> bytes · <N> remotes ·
        cloud save VERIFIED / NOT VERIFIED · published yes/no
Data: <DEV record state> · test items present yes/no (recorded uids: <where>) ·
      baseline compare <X/Y matched>
Git: HEAD <hash> · uncommitted: <files, or "none">
Snapshot: latest <folder> (<N> scripts) · includes current sprint yes/no

Evidence: [[Test_Results]] § <sprint heading>
Load next: <exact notes / ADRs / Studio scripts the next session needs>
Open items: <ids only, e.g. BAL-001…005, UI-004>
NOT VERIFIED: <short list>
```

Recommend a fresh Claude session once the current subsystem or sprint is approved. Never
start one while an operation listed under "In-progress operations" is running. Finish it,
or record its exact state here first.
