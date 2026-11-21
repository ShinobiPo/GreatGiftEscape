# The Great Gift Escape

An original Christmas collect-and-escape game for Roblox by ASCENSION LABS.
Collect presents around a snowy village, dodge **The Wrapscallion** (working name), bank your haul at
Santa's sleigh before the timer runs out, and upgrade how much you can carry.

**This is a standalone game. It shares no code, place, universe or DataStore with ASCENSION.**

| | |
|---|---|
| Status | Pre-production: project scaffold only (no gameplay implemented yet) |
| First playable | Milestone M1 gray-box round loop: [docs/Milestones.md](docs/Milestones.md) |
| Docs (Obsidian vault) | [docs/00_Home.md](docs/00_Home.md) |
| Workflow | Codex writes code via GitHub PRs → Claude syncs into Studio and tests: [docs/Workflow_Codex_Claude.md](docs/Workflow_Codex_Claude.md) |

## Layout

```
default.project.json   Rojo project (file → Roblox instance mapping)
rokit.toml             pinned free tools (rojo, selene, stylua) — install needs owner approval
src/server/            ServerScriptService.Server (authoritative game logic)
src/client/            StarterPlayerScripts.Client (UI, input → intents only)
src/shared/            ReplicatedStorage.Shared (config, remotes list, pure helpers)
tools/                 studio-sync.mjs, docs-check.mjs, rbxl-scripts.cjs (all local, no network)
docs/                  design + technical docs (Obsidian vault)
places/                local .rbxl files (git-ignored)
```

## Quick commands

```
node tools/studio-sync.mjs --check     # list file → instance map with hashes
node tools/studio-sync.mjs             # write build/sync.luau for Claude to apply in Studio
node tools/docs-check.mjs              # check docs links/frontmatter
rojo build -o places/GGE_build.rbxl    # once Rojo is installed
rojo serve                             # live sync with the Rojo Studio plugin
```
