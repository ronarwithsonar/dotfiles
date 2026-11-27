# Completion: compinit (once), gcloud completion, zstyles.
# compinit runs exactly once here. Never call it from the brew block.

autoload -Uz compinit
# Full compinit (rebuilds the dump) at most once a day, otherwise -C.
# (#q...) needs extendedglob; setopt it only inside this anonymous
# function (local_options) so the change does not leak into the shell.
() {
  setopt local_options extended_glob
  if [[ -n ~/.zcompdump(#qN.mh+24) ]]; then
    compinit
  else
    compinit -C
  fi
}

# gcloud completion (loads after compinit).
if [[ -f "$HOME/google-cloud-sdk/completion.zsh.inc" ]]; then
  source "$HOME/google-cloud-sdk/completion.zsh.inc"
fi

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
# Unquoted so it expands; quoting makes the setting do nothing.
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
# fzf-tab takes over the menu.
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'eza -1 --color=always $realpath'
