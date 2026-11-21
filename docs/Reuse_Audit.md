---
title: Reuse Audit (from ASCENSION and existing tools)
status: mixed
last_verified: 2026-11-21
source: read-only audit of C:\Users\juani\Projects\ASCENSION, GitHub (gh, read-only) and installed tools, 2026-11-21
---

# Reuse Audit

Rule: reuse **tools and process**, not production game content or data. Nothing from ASCENSION's
DataStores, place files, player data, game scripts or art was copied.

## Reused (copied and adapted, no game data)
| Item | From | Into | Notes |
|---|---|---|---|
| Docs link/frontmatter checker | ASCENSION `tools/vault-check.mjs` | `tools/docs-check.mjs` | Only the conventions block changed (folders, root notes, ADR path) |
| Note templates (ADR, design note, sprint plan, test section) | ASCENSION `Templates/` | `docs/Templates/` | ASCENSION place id and snapshot wording replaced |
| Session handoff template | ASCENSION `05_Development/` | `docs/Templates/` | Same rules: one handoff in [[Current_Sprint]] |
| Read-only `.rbxl` script extractor | Sprint 6D-0 session tool | `tools/rbxl-scripts.cjs` | Generic; validated 28/28 on a known backup |
| Process rules | ASCENSION `CLAUDE.md` | `CLAUDE.md` / `AGENTS.md` | Server-authority, status labels, evidence-first |

## Reuse later, as patterns re-implemented (not copied)
| Pattern | ASCENSION source (reference only) | When |
|---|---|---|
| Session lock + UpdateAsync profile saves | `SessionLock`, `PlayerDataService` | M2 |
| Versioned schema + migrations | `ProfileSchema` | M2 |
| Studio-only dev harness (server-side, not player-reachable) | `Dev.StudioTestHarness` | M1 tests |
| HUD layout helper | `UI.HUDLayout` | M1/M4 |

Re-implementing these keeps GGE free of ASCENSION's schema and ids, and keeps licensing and ownership
clean between the two games.

## Not reused
ASCENSION place/universe, DataStores, scripts, weapon or art assets, Blender files, snapshots.

## Environment found (2026-11-21)
| Tool | Status |
|---|---|
| git 2.53, GitHub CLI 2.105 (signed in to the owner's account; scopes repo, workflow) | available |
| Node 24 | available (runs all tools in `tools/`) |
| Roblox Studio + Studio MCP | available |
| Rojo, Rokit, selene, StyLua, Wally, Lune | **not installed** (Phase B approval) |
| Codex CLI | not installed (not needed: Codex works through GitHub) |
| Python | not installed (not needed) |

## GitHub audit (read-only)
- Repositories: `ASCENSION` (private, default `main`), `OpenClaw-WorkSpace` (private).
- **Finding:** ASCENSION's local repo now has remote `origin` = the private ASCENSION repository, but the
  remote `main` is at `7662096` (Sprint 6A), while local `main` is many commits ahead with no upstream set.
  ASCENSION's docs still say "no remote, by decision". Owner to decide; nothing was pushed.
