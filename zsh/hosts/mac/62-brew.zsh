# Mac: brew aliases kept from the oh-my-zsh brew plugin (plugin dropped).
if command -v brew >/dev/null; then
  alias bubo='brew update && brew outdated'
  alias bup='brew upgrade'
  alias bubu='bubo && bup'
fi
