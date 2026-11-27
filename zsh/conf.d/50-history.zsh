# History settings.
# atuin owns Ctrl-R.

HISTSIZE=10000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE

setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_find_no_dups

# atuin init must run after fzf (40-widgets), which also binds Ctrl-R.
if (( $+commands[atuin] )); then
  eval "$(atuin init zsh)"
fi
