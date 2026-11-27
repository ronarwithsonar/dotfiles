#!/usr/bin/env bash
# tests/inventory.sh — read-only machine inventory.
# Run it FIRST on any machine you are about to change (new machine, catch-up, cleanup),
# then paste the whole output into the session.
#
# Usage:   tests/inventory.sh [repo-dir]          (default repo-dir: ~/dotfiles)
# Machine on another branch (e.g. still on master):
#          git -C ~/dotfiles fetch && git -C ~/dotfiles show origin/nix:tests/inventory.sh | bash
# No repo yet: copy this file over (or paste it into `bash`).
#
# Changes nothing, except: `git fetch` (remote-tracking refs only) and, before Home Manager
# exists, `nix shell nixpkgs#inetutils` (may download into the Nix store).
# bash 3.2-compatible (macOS). Never stops early: every command prints its output and any rc != 0.

set -u
REPO="${1:-$HOME/dotfiles}"
OS="$(uname -s)"
IS_WSL=0
if [ -r /proc/version ] && grep -qi microsoft /proc/version; then IS_WSL=1; fi

sec() { printf '\n========== %s\n' "$*"; }
# c 'command string' — show the command, run it in a subshell, show output (or "(no output)") and rc if non-zero.
c() {
  printf '\n$ %s\n' "$1"
  local out rc
  out="$( eval "$1" 2>&1 )"; rc=$?
  printf '%s\n' "${out:-(no output)}"
  if [ "$rc" -ne 0 ]; then printf '[rc=%s]\n' "$rc"; fi
}

# --- helpers for commands that are awkward inside a quoted string ---
tool_paths() {
  local t
  for t in atuin fzf zoxide eza bat oh-my-posh rg jq; do
    printf '== %s\n' "$t"
    which -a "$t" 2>/dev/null || echo "(not found)"
  done
}
apt_owners() {
  local f
  for f in /usr/bin/zoxide /usr/bin/eza /usr/bin/fzf /usr/bin/batcat; do
    if [ -e "$f" ]; then dpkg -S "$f" 2>&1 | head -1; else echo "$f: absent"; fi
  done
}
nix_hooks() {
  local f
  for f in /etc/zshrc /etc/zsh/zshrc /etc/bashrc; do
    if [ ! -e "$f" ]; then echo "$f: absent"
    elif grep -q nix-daemon "$f"; then echo "$f: Nix hook present"
    else echo "$f: NO Nix hook"; fi
  done
}
hm_hostnames() {
  local hm ih f out
  if hm="$(command -v home-manager)"; then
    ih="$(grep -o '/nix/store/[^:$]*-inetutils-[^:$/]*/bin' "$hm" | head -1)/hostname"
    if [ -x "$ih" ]; then
      echo "(Home Manager's own inetutils hostname: $ih)"
      for f in -f "" -s; do out="$("$ih" $f 2>&1)"; echo "${f:-plain} -> [$out] rc=$?"; done
    else
      echo "home-manager found but no inetutils path in its script: $hm"
    fi
  elif command -v nix >/dev/null 2>&1 && [ -f "$REPO/flake.nix" ]; then
    echo "(no home-manager yet: inetutils via nix shell, pinned by the flake)"
    ( cd "$REPO" && nix shell --inputs-from . nixpkgs#inetutils -c sh -c \
      'for f in -f "" -s; do out="$(hostname $f 2>&1)"; echo "${f:-plain} -> [$out] rc=$?"; done' )
  else
    echo "skipped: needs home-manager, or nix + $REPO/flake.nix"
  fi
}
brew_receipts() {  # true list of non-core formulae and their taps, independent of tap trust
  local r t
  for r in /opt/homebrew/Cellar/*/*/INSTALL_RECEIPT.json; do
    [ -e "$r" ] || continue
    t="$(jq -r '.source.tap // "unknown"' "$r")"
    if [ "$t" != homebrew/core ]; then echo "$t  $(basename "$(dirname "$(dirname "$r")")")"; fi
  done | sort -u
}
url_code() {
  local u
  for u in https://github.com https://cache.nixos.org/nix-cache-info; do
    printf '%s -> ' "$u"; curl -sS -o /dev/null -w '%{http_code}\n' --max-time 10 "$u" 2>&1
  done
}

echo "== $(hostname)  ($OS$( [ "$IS_WSL" = 1 ] && echo ', WSL'))  $(date '+%Y-%m-%d %H:%M')"

sec "Identity and shell"
c 'whoami; echo "HOME=$HOME"; uname -m; echo "SHELL=$SHELL"; hostname'
c 'command -v zsh && zsh --version'

sec "Nix"
c 'command -v nix && nix --version'
c 'ls -la /etc/nix/nix.conf ~/.config/nix/nix.conf'
c 'grep -n experimental-features /etc/nix/nix.conf ~/.config/nix/nix.conf'
c 'nix_hooks'
c 'echo "NIX_PROFILES=[${NIX_PROFILES:-}]   (from the calling shell)"'
c 'grep -n skip_global_compinit /etc/zsh/zshrc'

sec "Home Manager files and ~/.config"
c 'ls -la ~/.zshrc ~/.zshenv ~/.zprofile ~/.config'
c 'ls -A ~/.config/'
c 'find ~ -maxdepth 1 -name "*.backup"'
c 'readlink -f ~/.local/state/nix/profiles/home-manager'

sec "Tools (duplicates?)"
c 'tool_paths'
if [ "$OS" = Linux ]; then c 'apt_owners'; c 'snap list'; fi
c 'ls ~/.cargo/bin ~/.local/bin'

sec "Git identity"
c 'git config --show-origin --get user.name; git config --show-origin --get user.email'

sec "Repo ($REPO)"
if [ -d "$REPO/.git" ]; then
  c "cd \"$REPO\" && git fetch"
  c "cd \"$REPO\" && git status -sb"
  c "cd \"$REPO\" && git --no-pager log --oneline origin/master..master"
  c "cd \"$REPO\" && git --no-pager log --oneline master..origin/master | wc -l"
  c "cd \"$REPO\" && git --no-pager log --oneline origin/nix..nix"
  c "cd \"$REPO\" && git --no-pager log -1 --format='HEAD %h %s'"
  c "cd \"$REPO\" && git --no-pager diff --stat"
  c "cd \"$REPO\" && git ls-files '*/.config/borg' '*/.config/.claude'"
  c "cd \"$REPO\" && for p in mac wsl linux-serv; do git check-ignore -v \"\$p/.config/borg\" \"\$p/.config/.claude\"; done"
else
  echo "no git repo at $REPO"
fi

sec "Hostname Home Manager will look up (use the -s value in flake.nix machines)"
c 'hm_hostnames'

sec "Network"
c 'ip -br link'

if [ "$OS" = Darwin ]; then
  sec "Mac extras"
  c 'sw_vers'
  c 'for k in ComputerName LocalHostName HostName; do printf "%s: " $k; scutil --get $k 2>&1; done'
  c 'HOMEBREW_NO_AUTO_UPDATE=1 brew --version'
  c 'HOMEBREW_NO_AUTO_UPDATE=1 brew tap'
  c 'brew_receipts'
fi

if [ "$IS_WSL" = 1 ]; then
  sec "WSL extras"
  c 'ps -p 1 -o comm='
  c 'cat /etc/wsl.conf'
  c 'echo "$PATH" | tr ":" "\n" | grep -c "^/mnt/c"'
  c 'df -h /'
  c 'ls ~/.ssh'
  c 'url_code'
  echo
  echo "On Windows (normal user, not elevated): wsl -l -v ; wsl --version"
fi

sec "What to look for (from docs/MAINTENANCE.md §6)"
cat <<'EOF'
- Nix missing (multi-user install, flakes in /etc/nix/nix.conf) · zsh missing (install it BEFORE Nix)
- No Nix hook in the system zsh rc (/etc/zshrc Mac, /etc/zsh/zshrc Linux) · Mac: HostName unset
- Which Stow package ~/.config points at (shared with another machine?)
- `M` files in git status (save a drift patch before switching branches) · unpushed commits and their author
- Untracked sensitive dirs · duplicate tool installs (which -a shows >1)
- Host-specific values (tmux interface/prefix) · old *.backup files
- Git identity (fresh machines invent user@hostname) · Ubuntu global compinit (needs skip_global_compinit)
- HM's hostname -s value (case!) — that is what goes into flake.nix
EOF
echo
echo "INVENTORY DONE: $(hostname)"
