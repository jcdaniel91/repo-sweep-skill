# repo-sweep skill for Claude Code

A Claude Code skill that tidies every git repo in a folder: fetch and prune, switch to the default branch, fast-forward pull, and delete stale local branches (merged, or whose remote branch is gone after a squash merge). Dirty checkouts are skipped and worktrees are never removed. One delete is forced: a branch whose remote branch is gone is removed with `git branch -D`, because git cannot tell that a squash-merged branch was merged. Run the dry run first.

## Install

1. Clone this repo into your Claude Code skills folder:
   ```
   git clone https://github.com/jcdaniel91/repo-sweep-skill.git ~/.claude/skills/repo-sweep
   ```
2. Optional: set the folder that holds your repos, so you don't have to name it each time:
   ```
   export REPO_SWEEP_ROOT=~/code
   ```
3. In Claude Code, ask it to "sweep my repos", or run `/repo-sweep`.

You can also run the script yourself: `scripts/sweep.sh --dry-run ~/code`, then without `--dry-run`.

Requires `git` and `bash`. Tested on macOS.

## License

[0BSD](LICENSE): use it for anything, no attribution needed. Provided as is, with no warranty.
