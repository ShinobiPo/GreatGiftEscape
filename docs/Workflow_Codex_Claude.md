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

## AI development relay

Command Center assigns one active writer (Codex or Claude) per feature branch and worktree. Both
partners can implement and test. The diagram above assigns Codex to implementation and Claude to
Studio verification. GitHub holds the active code checkpoint. The initial relay note can name a separate, already active PR. Record reusable lessons in the
ASCENSION LABS Obsidian vault and keep current task state in GitHub.

1. **Outgoing partner:** Commit a coherent checkpoint and run relevant checks. In a clean feature
   worktree, run `tools/ai-handoff.ps1 -Mode New` with `-Objective`, `-Completed`, `-Remaining`,
   `-Tests`, `-Blockers`, and `-Next`. Copy the output into [[AI_HANDOFF]] and commit that note.
   Push the code and note to the same PR branch when authorized. The note names the code commit
   immediately before the note commit.
2. **Transfer:** Give Command Center the PR, its exact head, the named incoming partner, and the next
   executable action. Release the writer slot and stop writes to that branch and worktree.
3. **Incoming partner:** Wait for Command Center to grant the slot. Fetch and check the exact PR head
   in a separate or explicitly released worktree. Run `tools/ai-handoff.ps1 -Mode Inspect -Ref <head>`,
   confirm the recorded code commit is its ancestor, and run the next action. Read-only review can
   continue while the writer works.

## Roles
| Who | Does | Never does |
|---|---|---|
| Owner | Writes and approves issues; approves merges, publishing, tools and spending | — |
| Codex and Claude | Implement, review, sync, or playtest as assigned by Command Center | Push to `main`, merge or publish without approval, or open the ASCENSION place for GGE work |
| CI (GitHub Actions) | Format, lint, `rojo build`, docs check | Deploy anything |

## Studio verification steps
1. `gh pr checkout <n>` in `%USERPROFILE%\Projects\GreatGiftEscape` (read-only fetch; allowed).
2. Sync: `rojo serve` + plugin (after Rojo approval), or `node tools/studio-sync.mjs`, then apply
   `build/sync.luau` via the Studio MCP to the instance with `GGE_DevPlace = true`.
3. Confirm sync: script count and SHA-256 in Studio == `studio-sync.mjs --check`.
4. Run the PR's "How Claude should test this" steps, plus the milestone acceptance row and exploit checks.
5. Check Output for errors and warnings. Record evidence in [[Test_Results]].
6. Report on the PR as a review comment (needs owner approval to post the first time; after that, per
   standing approval if given).

## Branches and protection
- Existing feature branch names remain in place during a transfer. PRs target `main`.
- Repository setting: **delete branch on merge = on** (set 2026-11-21).
- Branch protection and rulesets are **not available** on a private repository on GitHub Free (API answers
  "Upgrade to GitHub Pro"). Under the $0 rule, `main` is protected by convention: Codex and Claude never push
  to it directly; the owner merges only PRs whose CI `ci / check` passed and the assigned verifier reported PASS.
- Recommended merge method: squash (one commit per PR). Not enforced; owner's choice.
- Local clone config: `push.autoSetupRemote`, `fetch.prune`, `pull.ff=only`.

## Costs
GitHub private repository and Actions within the free allowance: $0. Codex usage runs on the owner's
existing plan. Rojo, StyLua and selene are free and open source.
