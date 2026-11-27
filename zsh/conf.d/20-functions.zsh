# User autoload functions.
# Must load before 30-completion.zsh (compinit) so user functions are on fpath first.

# fpath ordering tradeoffs:
#   PREPEND: user config wins collisions and resolution is predictable (`which -a`).
#     Risk: a filename matching a zsh internal (compinit, promptinit, add-zsh-hook,
#     _git) silently shadows it.
#   APPEND: internals are always safe, but user functions can't override defaults
#     and plugins can silently shadow them.
#   Mitigation: use descriptive, non-generic filenames, and prefix risky ones with
#     `_my_`. Prefer breaking on startup over silently wrong behavior.
fpath=(~/.local/share/zsh/functions $fpath)
autoload -Uz add-zsh-hook ts clip _auto_ls gacp gundo
add-zsh-hook chpwd _auto_ls
