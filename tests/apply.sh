#!/usr/bin/env bash
# Pull this repo and apply its Home Manager config on the current machine.
# HM picks the config by user@hostname; the script stops on any surprise.
# Usage: tests/apply.sh [expected-commit-prefix] [--reset-zcompdump]
set -euo pipefail

cd "$(dirname "$0")/.."

expect=""; reset_zcompdump=0
for arg in "$@"; do
  case "$arg" in
    --reset-zcompdump) reset_zcompdump=1 ;;
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
    *) expect="$arg" ;;
  esac
done

step() { printf '\n--- %s\n' "$*"; }
fail() { printf '\nSTOPPED: %s\n' "$*" >&2; exit 1; }
# HM links files into $HOME, ~/.claude and ~/.config; with -b it moves clashing files to *.backup.
# ~/.config: depth 3 covers the deepest config-links.nix entry (opencode/commands/init.md);
# -H follows ~/.config itself where it is still a symlink into the repo (Stow / ln -s).
list_backups() {
  {
    find "$HOME" -maxdepth 1 -name '*.backup'
    if [[ -d "$HOME/.claude" ]]; then find "$HOME/.claude" -maxdepth 1 -name '*.backup'; fi
    if [[ -d "$HOME/.config" ]]; then find -H "$HOME/.config" -maxdepth 3 -name '*.backup'; fi
  } | sort
}

step "machine: $(whoami)@$(hostname) ($(uname -sm))"

step "clean tree (untracked files are fine)"
if ! git diff --quiet || ! git diff --cached --quiet; then
  fail "uncommitted changes to tracked files"
fi
echo ok

step "pull"
git pull --ff-only
git log --oneline -1
if [[ -n "$expect" ]]; then
  head="$(git rev-parse HEAD)"
  if [[ "$head" != "$expect"* ]]; then
    fail "HEAD is ${head:0:7}, expected $expect"
  fi
fi

step "switch"
before="$(list_backups)"
if ! out="$(home-manager switch --flake . -b backup -v 2>&1)"; then
  printf '%s\n' "$out" | grep -E '^error|error:' || printf '%s\n' "$out" | tail -20
  fail "home-manager switch failed"
fi
used="$(printf '%s\n' "$out" | grep -m1 '^Using flake homeConfiguration for ' || true)"
if [[ -z "$used" ]]; then
  fail "no 'Using flake…' line: HM did not pick a user@hostname config"
fi
echo "$used"

step "new backup files (expect none)"
new="$(comm -13 <(printf '%s\n' "$before") <(list_backups) | sed '/^$/d')"
if [[ -n "$new" ]]; then
  printf '%s\n' "$new"
  fail "HM moved existing files aside; inspect them"
fi
echo none

# Windows-side files (windows-files.nix) are copies, not links: each "source<TAB>target"
# line of the list must be byte-identical after the switch. No list = host has none.
winlist="$HOME/.local/state/dotfiles/windows-files.list"
if [[ -f "$winlist" ]]; then
  step "Windows-side files match the repo"
  while IFS=$'\t' read -r src dst; do
    if [[ -z "$src" ]]; then continue; fi
    if ! cmp -s "$src" "$dst"; then fail "$dst differs from $src"; fi
    echo "ok $dst"
  done < "$winlist"
fi

if (( reset_zcompdump )); then
  step "reset completion cache"
  rm -fv "$HOME/.zcompdump" "$HOME/.zcompdump.zwc"
fi

step "clean-shell checks"
errfile="$(mktemp)"
checks="$(env -i HOME="$HOME" USER="$USER" TERM="${TERM:-xterm-256color}" LANG="${LANG:-en_US.UTF-8}" \
  zsh -ilc '
    print -r -- "CHECK zshrc=${${:-$HOME/.zshrc}:A}"
    print -r -- "CHECK tab=$(bindkey "^I")"
    if (( $+_comps[eza] )); then print "CHECK eza-completion=yes"; else print "CHECK eza-completion=no"; fi
    print -r -- "CHECK dc-aliases=$(grep -cE "alias dc[mdu]=" ~/.zshrc)"
  ' 2>"$errfile" | grep '^CHECK ' || true)"
errs="$(cat "$errfile")"; rm -f "$errfile"
printf '%s\n' "$checks"
if [[ -n "$errs" ]]; then printf '%s\n' "$errs"; fail "zsh printed errors at startup"; fi
if [[ "$checks" != *"zshrc=/nix/store/"* ]]; then fail "~/.zshrc is not a Home Manager file"; fi
if [[ "$checks" != *'"^I" fzf-tab-complete'* ]]; then fail "Tab is not fzf-tab-complete"; fi
if [[ "$checks" != *"eza-completion=yes"* ]]; then fail "no _eza completion (try --reset-zcompdump)"; fi

if [[ "$(uname -s)" == Darwin ]]; then
  step "PATH order in a tmux-like shell (Mac)"
  # tmux passes __ETC_PROFILE_NIX_SOURCED on, so /etc/zshrc skips the Nix hook,
  # and path_helper (/etc/zprofile) moves /usr/bin ahead of the inherited Nix entry.
  order="$(env -i HOME="$HOME" USER="$USER" TERM="${TERM:-xterm-256color}" LANG="${LANG:-en_US.UTF-8}" \
    __ETC_PROFILE_NIX_SOURCED=1 PATH="/usr/bin:/bin:/usr/sbin:/sbin:$HOME/.nix-profile/bin" \
    zsh -ilc '
      n=${path[(ie)$HOME/.nix-profile/bin]} u=${path[(ie)/usr/bin]} b=${path[(ie)/opt/homebrew/bin]}
      if (( n < u && n < b )); then v=yes; else v=no; fi
      print -r -- "CHECK nix-first=$v (nix=$n usr=$u brew=$b) ruby=${commands[ruby]}"
    ' 2>/dev/null | grep '^CHECK ' || true)"
  printf '%s\n' "$order"
  if [[ "$order" != *"nix-first=yes"* ]]; then
    fail "Nix is not first in PATH in a tmux-like shell (see zsh/hosts/mac/05-paths.zsh)"
  fi
fi

if [[ "$(uname -s)" == Darwin ]] && command -v brew >/dev/null 2>&1; then
  step "brew drift vs mac/brewfiles/Brewfile (report only, never stops)"
  brew_entries() {
    awk -F'"' '/^[[:space:]]*(tap|brew|cask)[[:space:]]/ { t = $1; gsub(/[[:space:]]/, "", t); print t, $2 }' | sort -u
  }
  if dumped="$(HOMEBREW_NO_AUTO_UPDATE=1 brew bundle dump --file=- --no-describe \
      --no-vscode --no-go --no-cargo --no-uv --no-npm 2>/dev/null)"; then
    installed="$(printf '%s\n' "$dumped" | brew_entries)"
    wanted="$(brew_entries < mac/brewfiles/Brewfile)"
    drift="$(
      comm -23 <(printf '%s\n' "$installed") <(printf '%s\n' "$wanted") | sed '/^$/d; s/^/DRIFT installed, not in Brewfile: /'
      comm -13 <(printf '%s\n' "$installed") <(printf '%s\n' "$wanted") | sed '/^$/d; s/^/DRIFT in Brewfile, not installed: /'
    )"
    if [[ -n "$drift" ]]; then
      printf '%s\n' "$drift"
      echo "(fix by hand: brew bundle add --file=mac/brewfiles/Brewfile --cask|--formula|--tap <name>, or brew uninstall / brew untap)"
    else
      echo none
    fi
  else
    echo "skipped: brew bundle dump failed"
  fi
fi

step "OK: ${used#Using flake homeConfiguration for } at $(git log --oneline -1)"
