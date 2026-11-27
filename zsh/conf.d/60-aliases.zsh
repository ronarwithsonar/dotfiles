# Aliases: eza, misc, todo.txt.

# eza (--color=auto keeps pipes clean). Guarded: if eza is missing, ls stays plain ls.
if command -v eza >/dev/null; then
  alias ls='eza -a --color=auto --group-directories-first --icons=auto'
  alias ll='eza -la --octal-permissions --group-directories-first --icons=auto'
  alias l='eza -bGF --header --git --color=auto --group-directories-first --icons=auto'
  alias ldot='eza -a | grep -E "^\\."'
  alias llm='eza -lbGd --header --git --sort=modified --color=auto --group-directories-first --icons=auto'
  alias la='eza --long --all --group --group-directories-first'
  alias lx='eza -lbhHigUmuSa@ --time-style=long-iso --git --color-scale --color=auto --group-directories-first --icons=auto'
  alias lS='eza -1 --color=auto --group-directories-first --icons=auto'
  alias lt='eza --tree --level=2 --color=auto --group-directories-first --icons=auto'
fi

# git: the oh-my-zsh git aliases actually used (plugin dropped).
if command -v git >/dev/null; then
  alias gst='git status'
  alias gc='git commit --verbose'
  alias ga='git add'
  alias gp='git push'
  alias gpr='git pull --rebase'
fi

# Misc.

# Guarded: if bat is missing, cat stays plain cat.
if command -v bat >/dev/null; then
  alias cat='bat --paging=never -p'
fi

alias c='clear'
alias envs='env | sort'
alias dps='docker ps --format "table {{.ID}}\t{{.Names}}\t{{.Status}}\t{{.State}}\t{{.Image}}"'

# todo.txt (fails quiet if the CLI is not installed).
# Homebrew formula todo-txt installs the binary as todo.sh.
# Edit/delete live in the tmux popup (prefix + o -> ~/.config/todo/todo-fzf).
if command -v todo.sh >/dev/null 2>&1; then
  alias t='todo.sh -d ~/.config/todo/config'
  alias ta='t add'
  alias tl='t ls'
  alias tp='t pri'
  alias td='t do'
fi
