# Tools installed outside Nix (for now). ~/.local/bin comes from core 00-env.zsh.
# Array syntax, so typeset -U drops duplicates (an inherited PATH, e.g. in tmux, already has them).
path+=("$HOME/.cargo/bin")
path=("$HOME/.opencode/bin" $path)
