# ubuntu-server: docker compose stacks in /opt/docker.
alias dcm='docker compose --project-directory /opt/docker -f /opt/docker/media.yml'
alias dcd='docker compose --project-directory /opt/docker -f /opt/docker/downloads.yml'
alias dcu='docker compose --project-directory /opt/docker -f /opt/docker/utils.yml'
alias memcheck='free -h && echo "---" && docker stats --no-stream --format "table {{.Name}}\t{{.MemUsage}}\t{{.MemPerc}}"'
