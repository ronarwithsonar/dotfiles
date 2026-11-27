#!/usr/bin/env bash
# Update flake.lock on the Mac: evaluate every machine, build the Mac, show what changed, commit (no push).
# Then run tests/apply.sh here; other machines pick the commit up with tests/apply.sh <hash>.
# Usage: tests/update.sh [input ...]   (no input = all; e.g. `tests/update.sh nixpkgs`)
set -euo pipefail

cd "$(dirname "$0")/.."

for arg in "$@"; do
  case "$arg" in
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
  esac
done

step() { printf '\n--- %s\n' "$*"; }
fail() { printf '\nSTOPPED: %s\n' "$*" >&2; exit 1; }
# Tools with config or data of their own: a major jump needs a look before switching.
tools='[ "neovim" "tmux" "atuin" "zsh" "claude-code" "nodejs_26" ]'
versions() {
  nix eval --raw .#homeConfigurations.mac.pkgs \
    --apply "p: builtins.concatStringsSep \"\" (map (n: n + \" \" + p.\${n}.version + \"\\n\") $tools)"
}

step "machine: $(whoami)@$(hostname) ($(uname -sm))"
if [[ "$(uname -s)" != Darwin ]]; then
  fail "run this on the Mac; other machines only run tests/apply.sh <hash>"
fi

step "branch nix, clean tree, up to date"
branch="$(git rev-parse --abbrev-ref HEAD)"
if [[ "$branch" != nix ]]; then fail "on branch $branch, expected nix"; fi
if ! git diff --quiet || ! git diff --cached --quiet; then
  fail "uncommitted changes to tracked files"
fi
git pull --ff-only
git log --oneline -1

step "versions before"
before="$(versions)"
printf '%s\n' "$before"

step "nix flake update ${*:-(all inputs)}"
if ! nix flake update ${1+"$@"}; then fail "nix flake update failed"; fi
if git diff --quiet flake.lock; then
  echo "flake.lock unchanged"
  step "OK: nothing to update"
  exit 0
fi
git --no-pager diff flake.lock | grep lastModified || true

# Every machine must still evaluate (the Mac can't build Linux, so this is their only check here).
# Machine names = homeConfigurations without the user@hostname aliases.
step "evaluate every machine"
names="$(nix eval --raw .#homeConfigurations \
  --apply 'c: builtins.concatStringsSep " " (builtins.filter (n: builtins.match ".*@.*" n == null) (builtins.attrNames c))')"
for m in $names; do
  if ! out="$(nix eval --raw ".#homeConfigurations.$m.activationPackage.outPath" 2>&1)"; then
    printf '%s\n' "$out" | grep -E 'error' || printf '%s\n' "$out" | tail -20
    git checkout -- flake.lock
    fail "$m no longer evaluates; flake.lock restored"
  fi
  echo "ok $m"
done

step "build mac"
if ! new="$(nix build .#homeConfigurations.mac.activationPackage --no-link --print-out-paths)"; then
  git checkout -- flake.lock
  fail "mac build failed; flake.lock restored"
fi
echo "$new"

step "package changes vs the applied generation"
current="$HOME/.local/state/nix/profiles/home-manager"
if [[ -e "$current" ]]; then
  nix store diff-closures "$current" "$new"
else
  echo "skipped: no $current"
fi

step "versions after (MAJOR = first number changed: read its release notes, test it before switching)"
after="$(versions)"
while read -r name old && read -r name2 new_v <&3; do
  if [[ "$old" == "$new_v" ]]; then
    echo "$name $old"
  elif [[ "${old%%.*}" != "${new_v%%.*}" ]]; then
    echo "$name $old -> $new_v   MAJOR"
  else
    echo "$name $old -> $new_v"
  fi
done <<< "$before" 3<<< "$after"

step "commit flake.lock (not pushed)"
git add flake.lock
staged="$(git diff --cached --name-only)"
if [[ "$staged" != flake.lock ]]; then fail "unexpected staged files: $staged"; fi
git commit -q -m "flake: update ${*:-all inputs} ($(date +%F))"
hash="$(git rev-parse --short HEAD)"
git log --oneline -1

step "OK: flake.lock committed at $hash (not pushed)"
cat <<EOF
Next, by hand:
  1. tests/apply.sh            (from a real terminal)
  2. new terminal: start nvim, tmux, atuin (Ctrl-R); reload WezTerm. No errors?
  3. git push
  4. each other machine: tests/catchup.sh   (= tests/apply.sh $hash once pushed), then update ~/dotfiles-private/docs/MACHINES.md §1
Undo before push: git reset --keep HEAD~1   after push: git revert $hash
EOF
