---
title: ADR-002 — Files in Git are the source of truth (Rojo layout)
status: proposed
date: 2026-11-21
source: owner kickoff brief 2026-11-21 (Rojo or equivalent file-based workflow)
---

# ADR-002 — Files in Git are the source of truth (Rojo layout)

**Proposal.** Unlike ASCENSION (where Studio is authoritative), GGE scripts live in `src/` and are synced
into Studio. Layout and naming follow Rojo 7 (`default.project.json`). Until Rojo is installed,
`tools/studio-sync.mjs` applies the same mapping through the Studio MCP.

**Why.** Codex can only work on files in GitHub; CI can lint and build them; reviews become diffs.

**Open points (owner).** Approve installing Rokit/Rojo/selene/StyLua (free). Decide when the map moves
from a builder script to Rojo model files.

**Consequences.** Never hand-edit synced scripts in Studio; any Studio-side edit is lost on the next sync.
The world (parts) is built by a script until models are tracked.
