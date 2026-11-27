# Environment: PATH, fpath, brew, gcloud, misc exports.
# Must load before 30-completion.zsh (compinit).

typeset -U path fpath

# Homebrew (macOS). Linuxbrew on WSL uses /home/linuxbrew/.linuxbrew.
if [[ -f /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Brew completions: prepend site-functions to fpath.
# Do NOT call compinit here; it runs once in 30-completion.zsh.
if [[ -n "$HOMEBREW_PREFIX" ]]; then
  fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" $fpath)
elif command -v brew >/dev/null 2>&1; then
  fpath=("$(brew --prefix)/share/zsh/site-functions" $fpath)
fi

# gcloud SDK (path only; completion loads after compinit in 30-completion.zsh).
if [[ -f "$HOME/google-cloud-sdk/path.zsh.inc" ]]; then
  source "$HOME/google-cloud-sdk/path.zsh.inc"
fi

# ~/.local/bin (native installers, e.g. claude CLI). Appended, so Nix/system tools win.
if [[ -d "$HOME/.local/bin" ]]; then
  path+=("$HOME/.local/bin")
fi

export COLORTERM=truecolor
