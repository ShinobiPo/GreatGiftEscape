---
title: Workflow — Codex develops, Claude integrates and tests
status: planned
last_verified: 2026-11-21
source: owner kickoff brief 2026-11-21; needs the GitHub repository (owner approval) before it can run
---

# Workflow: Codex → GitHub → Claude → Studio

```
Owner ──issue──▶ GitHub ──▶ Codex (cloud, connected to the repo)
                              │ branch codex/<n>-<slug>, PR into main (CI: stylua, selene, rojo build, docs)
                              ▼
                 Claude (this PC): gh pr checkout <n> → studio-sync / rojo serve → playtest in the GGE dev place
                              │ evidence → docs/Test_Results.md (on the PR branch or a docs PR)
                              ▼
                 PR review comment: PASS/FAIL + numbers  ──▶ Owner approves merge
```

## Roles
| Who | Does | Never does |
|---|---|---|
| Owner | Writes and approves issues; approves merges, publishing, tools and spending | — |
| Codex | Implements one issue per PR; follows `AGENTS.md`; describes how to test | Push to `main`, add asset IDs, touch DataStores other than the DEV name |
| Claude | Checks out PRs, syncs into Studio, playtests, records evidence, reports | Merge, push to `main`, publish, or open the ASCENSION place for GGE work |
| CI (GitHub Actions) | Format, lint, `rojo build`, docs check | Deploy anything |

## Per-PR steps for Claude
1. `gh pr checkout <n>` in `C:\Users\juani\Projects\GreatGiftEscape` (read-only fetch; allowed).
2. Sync: `rojo serve` + plugin (after Rojo approval), or `node tools/studio-sync.mjs`, then apply
   `build/sync.luau` via the Studio MCP to the instance with `GGE_DevPlace = true`.
3. Confirm sync: script count and SHA-256 in Studio == `studio-sync.mjs --check`.
4. Run the PR's "How Claude should test this" steps, plus the milestone acceptance row and exploit checks.
5. Check Output for errors and warnings. Record evidence in [[Test_Results]].
6. Report on the PR as a review comment (needs owner approval to post the first time; after that, per
   standing approval if given).

## Branch protection (recommended once the repo exists)
`main`: require a PR, require CI `ci / check` to pass, and no force-push.

## Costs
GitHub private repository and Actions within the free allowance: $0. Codex usage runs on the owner's
existing plan. Rojo, StyLua and selene are free and open source.
