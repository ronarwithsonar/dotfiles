# Dotfiles

Personal shell, terminal and editor setup shared across the owner's machines (Mac, Daisy-PC under WSL, two Linux servers).

## Language

**Selection owner**:
The layer that draws, copies and clears a mouse text selection: WezTerm, tmux or Claude Code. Exactly one layer owns a given drag; it is the one that captures the mouse.
_Avoid_: highlighter, copy mode (tmux-only)

**Windows-side file**:
A config file a Windows program reads from the Windows filesystem. The repo copy is the source; each switch copies it over, and edits made on the Windows side are replaced.
_Avoid_: synced file, linked file (it is never a link)
