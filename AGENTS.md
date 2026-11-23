# The Great Gift Escape — Instructions for Codex (and other coding agents)

## What this repo is
Roblox game source managed as files with Rojo (`default.project.json`). Luau, `--!strict` where practical.
`src/server` → ServerScriptService.Server · `src/client` → StarterPlayerScripts.Client ·
`src/shared` → ReplicatedStorage.Shared.

## How to work
1. One issue → one branch `codex/<issue-number>-<slug>` → one PR into `main`. Never push to `main`.
2. Keep PRs small (one milestone task). Fill in the PR template, including **"How Claude should test this"**.
3. Read `docs/Technical_Design.md` and `docs/Milestones.md` before coding. Follow the service pattern:
   each service module exports `Init(services)` and `Start()`; register it in `src/server/Bootstrap.server.luau`.
4. Add every new remote name to `src/shared/Remotes.luau`; never create remotes elsewhere.
5. Tunable numbers belong in `src/shared/Config/GameConfig.luau`.

For Codex ? Claude transfers, follow the active writer and exact-checkpoint procedure in `docs/Workflow_Codex_Claude.md`.

## Hard rules
- Server-authoritative. Validate every client argument (type, range, integer-ness, distance, rate, round state).
- No third-party asset IDs, marketplace models, paid tools or external HTTP calls. Placeholder Parts only.
- No DataStore other than `GameConfig.DATASTORE_NAME`. Do not change `DATA_VERSION` without a migration.
- No `loadstring`, no `getfenv`/`setfenv`, no admin/cheat commands reachable by players.
- Code must pass `selene src` and `stylua --check src` (CI runs both, plus `rojo build`).

## Studio verification
Use the marked GGE development place when Studio access is available. Describe expected in-game behaviour in the PR so either partner can verify it.
