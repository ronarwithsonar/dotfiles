# Mac-only PATH additions.
export PATH=~/repos/devops-scripts/kubernetes/scripts:$PATH

# Nix first, also inside tmux: there the nix-daemon hook in /etc/zshrc is skipped
# (tmux passes __ETC_PROFILE_NIX_SOURCED on) and path_helper has already moved Nix
# behind /usr/bin; brew shellenv (00-env.zsh) then put brew in front too.
# typeset -U (00-env.zsh) drops the later duplicates. Checked by tests/apply.sh.
if [[ -d "$HOME/.nix-profile/bin" ]]; then
  path=("$HOME/.nix-profile/bin" /nix/var/nix/profiles/default/bin $path)
fi
