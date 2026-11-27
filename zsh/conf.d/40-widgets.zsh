# Widget plugins, in this order (plugins from Nix, in ~/.nix-profile/share).
# fzf-tab must be the last thing to bind ^I; syntax-highlighting loads last.

# zsh switches to vi mode if $EDITOR/$VISUAL contains "vi"; Ctrl-arrow bindings assume emacs.
bindkey -e

if command -v fzf >/dev/null; then
  eval "$(fzf --zsh)"
fi

[[ -f "$HOME/.nix-profile/share/fzf-tab/fzf-tab.plugin.zsh" ]] && \
  source "$HOME/.nix-profile/share/fzf-tab/fzf-tab.plugin.zsh"
[[ -f "$HOME/.nix-profile/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && \
  source "$HOME/.nix-profile/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
[[ -f "$HOME/.nix-profile/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && \
  source "$HOME/.nix-profile/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
