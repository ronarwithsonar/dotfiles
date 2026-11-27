fastfetch

# Config is split into ~/.config/zsh/conf.d/*.zsh, loaded in filename order.
# Numeric prefixes matter (compinit / widget plugin ordering).
# Disable a file by renaming it to *.zsh.off.
for f in ~/.config/zsh/conf.d/*.zsh(N); do source "$f"; done
unset f

#THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!!!
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"
