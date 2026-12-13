#!/usr/bin/env bash
# repo-sweep: every git repo directly under ROOT → fetch --prune, switch to the default branch,
# fast-forward pull, delete stale local branches. Stale = merged into origin/<default> (deleted
# with -d) or tracking an upstream that no longer exists (deleted with -D: the remote branch went
# away after its PR merged, squash or otherwise). A dirty checkout is skipped whole; a branch
# checked out in a worktree is refused by git and reported, never forced.
# Usage: sweep.sh [--dry-run] [ROOT]   ROOT defaults to $REPO_SWEEP_ROOT, then the current directory.
set -u
DRY=0; ROOT=""
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY=1 ;;
    -*) echo "repo-sweep: unknown option: $arg" >&2; exit 2 ;;
    *) [ -z "$ROOT" ] || { echo "repo-sweep: one folder at a time, got: $ROOT and $arg" >&2; exit 2; }; ROOT=$arg ;;
  esac
done
ROOT="${ROOT:-${REPO_SWEEP_ROOT:-$PWD}}"
# Absolute, because the loop below changes directory into each repo.
abs=$(CDPATH='' cd -- "$ROOT" 2>/dev/null && pwd) || { echo "repo-sweep: no such directory: $ROOT" >&2; exit 1; }
ROOT=$abs
fmt='%-38s %-9s %-8s %s\n'
printf "$fmt" REPO STATUS DEFAULT BRANCHES
for d in "$ROOT"/*/; do
  [ -d "$d/.git" ] || continue
  name=$(basename "$d")
  cd "$d" || continue
  if [ -n "$(git status --porcelain)" ]; then printf "$fmt" "$name" DIRTY - "skipped (uncommitted changes)"; continue; fi
  if ! git fetch -q --prune 2>/dev/null; then printf "$fmt" "$name" NOFETCH - "skipped (fetch failed)"; continue; fi
  default=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||'); default=${default:-main}
  cur=$(git branch --show-current)
  status=OK
  if [ "$cur" != "$default" ]; then
    if [ $DRY = 1 ]; then status="ON:$cur"; else git switch -q "$default" 2>/dev/null || { printf "$fmt" "$name" NOSWITCH "$cur" "skipped (cannot switch to $default)"; continue; }; fi
  fi
  if [ $DRY = 0 ] && [ "$(git branch --show-current)" = "$default" ]; then git pull -q --ff-only 2>/dev/null || status=PULLFAIL; fi
  ahead_behind=$(git rev-list --left-right --count "$default...origin/$default" 2>/dev/null | awk '{ if ($1==0 && $2==0) print "="; else print "+"$1"/-"$2 }')
  merged=$(git branch --merged "origin/$default" --format='%(refname:short)' | grep -vx "$default")
  gone=$(git branch --format='%(refname:short) %(upstream:track)' | awk '$2=="[gone]"{print $1}')
  out=""
  for b in $(printf '%s\n%s\n' "$merged" "$gone" | sed '/^$/d' | sort -u); do
    [ "$b" = "$cur" ] && [ $DRY = 1 ] && { out="$out $b(current)"; continue; }
    if [ $DRY = 1 ]; then out="$out $b"; continue; fi
    if echo "$gone" | grep -qx "$b"; then flag=-D; else flag=-d; fi
    if git branch $flag "$b" >/dev/null 2>&1; then out="$out $b(deleted)"; else out="$out $b(KEPT: worktree or unmerged)"; fi
  done
  wt=$(($(git worktree list | wc -l) - 1)); [ $wt -gt 0 ] && out="$out [worktrees:$wt]"
  printf "$fmt" "$name" "$status" "$ahead_behind" "${out:- -}"
done
