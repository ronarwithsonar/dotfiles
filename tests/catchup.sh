#!/usr/bin/env bash
# Catch this machine up: fetch, show what is new on origin/nix, and run tests/apply.sh <that hash>.
# Does nothing when HEAD already equals origin/nix. Extra args go to apply.sh (e.g. --reset-zcompdump).
# Usage: tests/catchup.sh [--reset-zcompdump]
set -euo pipefail

cd "$(dirname "$0")/.."

for arg in "$@"; do
  case "$arg" in
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
  esac
done

step() { printf '\n--- %s\n' "$*"; }
fail() { printf '\nSTOPPED: %s\n' "$*" >&2; exit 1; }

step "machine: $(whoami)@$(hostname) ($(uname -sm))"
branch="$(git rev-parse --abbrev-ref HEAD)"
if [[ "$branch" != nix ]]; then fail "on branch $branch, expected nix"; fi

step "fetch"
git fetch origin nix
head="$(git rev-parse HEAD)"
target="$(git rev-parse origin/nix)"
if [[ "$head" == "$target" ]]; then
  step "OK: already at origin/nix ($(git log --oneline -1))"
  exit 0
fi
# apply.sh pulls with --ff-only; local commits not on origin/nix would stop it halfway.
if ! git merge-base --is-ancestor HEAD origin/nix; then
  fail "HEAD ${head:0:7} has commits that are not on origin/nix; sort that out by hand"
fi

step "new on origin/nix"
git --no-pager log --oneline HEAD..origin/nix
echo "Manual steps this machine still owes: ~/dotfiles-private/docs/MACHINES.md §1 \"Needs\" (after the pull)."

step "tests/apply.sh ${target:0:7} ${*:-}"
exec tests/apply.sh "${target:0:7}" ${1+"$@"}
