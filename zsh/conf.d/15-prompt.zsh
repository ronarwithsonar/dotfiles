# Prompt: oh-my-posh (binary from Nix). Skip in Apple Terminal.
# Config stays Stow-managed until step 6: ~/.config/ohmyposh/p10k.zen.toml
if [[ "$TERM_PROGRAM" != "Apple_Terminal" ]] && command -v oh-my-posh >/dev/null \
   && [[ -f "$HOME/.config/ohmyposh/p10k.zen.toml" ]]; then
  eval "$(oh-my-posh init zsh --strict --config "$HOME/.config/ohmyposh/p10k.zen.toml")"
fi
