# The Great Gift Escape — Instructions for Claude

Standalone Roblox game by ASCENSION LABS. **Separate from ASCENSION** (`C:\Users\juani\Projects\ASCENSION`,
placeId 70715757226964). Never open, edit, save or publish the ASCENSION place from this project, and never
use any ASCENSION DataStore.

## Roles
- **Codex** writes code on feature branches and opens PRs to GitHub (see AGENTS.md).
- **Claude** integrates: pulls the PR branch, syncs `src/` into the GGE dev place in Studio, playtests,
  records evidence in `docs/Test_Results.md`, and reports PASS/FAIL on the PR (after approval to comment).
- **Owner** approves merges, publishing, spending (budget: $0), new tools, and anything outward-facing.

## Studio safety
- Target only the Studio instance whose Workspace has attribute `GGE_DevPlace = true`
  (and whose placeId is not 70715757226964). `tools/studio-sync.mjs` payloads enforce this.
- Confirm the instance with `list_roblox_studios` before every write.
- Do not save to Roblox, publish or create experiences without approval. Local `.rbxl` files go in `places/`.

## Code rules
- Server-authoritative: clients send intents only; validate type, range, integer-ness, distance, rate
  and round state for every remote.
- DataStore: `GGE_Profiles_DEV_v1` only. Any schema change needs a version bump + migration + docs update.
- Placeholder parts only until M1 is approved. Original characters/assets only. No paid assets.
- Keep the four labels separate: IMPLEMENTED, TESTED, PLANNED, NOT VERIFIED.

## Definition of done
Tests run in Studio (UI tests reported separately from direct server tests); Output checked; evidence in
`docs/Test_Results.md`; handoff replaced in `docs/Current_Sprint.md`; `node tools/docs-check.mjs` OK.
No commit, push, merge or publish without owner approval.
