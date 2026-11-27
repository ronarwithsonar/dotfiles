# Integrations: zoxide, jira env.

if command -v zoxide >/dev/null; then
  eval "$(zoxide init --cmd cd zsh)"
fi

# Jira credentials (mode 600). Never put secrets in zsh config files.
if [[ -f ~/.jira_env ]]; then
  source ~/.jira_env
fi

