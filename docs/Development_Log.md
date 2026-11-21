---
title: Development Log
status: mixed
last_verified: 2026-11-21
source: session records
---

# Development Log

## M0 — Project scaffold (2026-11-21, CLAUDE-RUN, local only)

- Created `%USERPROFILE%\Projects\GreatGiftEscape`, separate from ASCENSION ([[ADR-001_Separate_Project_And_Universe]]).
- Rojo-layout source skeleton: shared config/remotes/logger IMPLEMENTED; 4 server services, client bootstrap
  and HUD controller as **stubs** (contracts only, no gameplay).
- Tools: `studio-sync.mjs` (MCP sync fallback with ASCENSION/attribute guards), `docs-check.mjs` and
  `rbxl-scripts.cjs` (both adapted from ASCENSION tooling, see [[Reuse_Audit]]).
- GitHub-ready files: `AGENTS.md`, PR template, CI workflow. First run: StyLua and selene PASS; Rojo build
  failed only for a missing `build/` folder (fixed in the follow-up commit).
- Follow-up: local Windows user paths in 6 docs replaced with `%USERPROFILE%` (privacy).
- Docs vault: [[Game_Design]], [[Technical_Design]], [[Data_Schema]], [[Milestones]],
  [[Workflow_Codex_Claude]], [[Studio_Integration]], ADR-001/002.
- Git: initial commit (owner-approved) pushed to the new private GitHub repository `ShinobiPo/GreatGiftEscape`.
  No Studio place, no Roblox upload, no spending.
- Checks: [[Test_Results]] § M0. Final docs-check: 22 notes, 35 links, 0 broken, 0 issues.
- Git identity: repo-local, the same GitHub noreply identity as ASCENSION (no personal email in history).
