---
name: repo-sweep
description: Sweep every git repo in a folder — fetch and prune, switch to the default branch, fast-forward pull, delete stale local branches (merged into the default branch, or tracking a remote branch that no longer exists). Use when the user asks to sweep, sync, tidy, or clean up their repos, checkouts, or branches, or to tidy up after a batch of pull requests merged. Skips dirty checkouts and never removes worktrees.
---

# Repo sweep

The sweep covers every repo directly under one folder. Use the folder the user names, else `$REPO_SWEEP_ROOT` if set; if neither, ask which folder holds their repos.

Run the script, dry first, then for real. Show the user the second table.

```bash
~/.claude/skills/repo-sweep/scripts/sweep.sh --dry-run <folder>
~/.claude/skills/repo-sweep/scripts/sweep.sh <folder>
```

## Reading the table

| Column | Meaning |
|---|---|
| STATUS | `OK`; `DIRTY` (uncommitted changes, repo skipped whole); `NOFETCH`; `NOSWITCH` (could not switch to the default branch); `PULLFAIL` (default branch diverged, not fast-forwardable); dry run: `ON:<branch>` when not on the default branch |
| DEFAULT | `=` when the local default branch equals its origin, else `+ahead/-behind` |
| BRANCHES | each stale branch with what happened: `(deleted)`, `(KEPT: worktree or unmerged)`; `[worktrees:N]` when the repo has worktrees |

The default branch is whatever `origin/HEAD` points at, else `main`.

Stale = merged into the origin default branch (deleted with `-d`) or upstream `[gone]` (deleted with `-D`, because a squash-merged PR's branch is not "merged" to git). A branch that is neither is left alone. Worktrees are reported, never removed: another session may own them. Call out every non-`OK` row and every `KEPT` to the user; do not force anything the script refused.

A sweep leaves every clean checkout on its default branch. If the user keeps some repos on another long-lived branch, tell them which repos were moved so they can switch back.
