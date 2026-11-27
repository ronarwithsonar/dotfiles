# AGENTS.md - Developer Guide for AI Coding Agents

## Overview

This is a **dotfiles repository** managed with **GNU Stow**. It contains personal configuration files for various tools and applications, primarily targeting macOS with terminal-based workflows.

**Philosophy**: Dotfiles are symlinked from this repository to `~` using GNU Stow, enabling version control and easy synchronization across machines.

**Target Audience**: This guide is written for AI coding agents working in this repository to help maintain consistency and quality.

**For Users**: See `README.md` and `STOW_GUIDE.md` for setup instructions and user-facing documentation.

---

## Repository Structure

### Directory Layout

```
/Users/ronanmclaughlin/dotfiles/
├── .config/                    # XDG config directory (stowed to ~/.config/)
│   ├── nvim/                   # Neovim configuration (kickstart-modular)
│   ├── nvim-lazy/              # Alternative Neovim config (LazyVim)
│   ├── tmux/                   # Tmux configuration
│   ├── alacritty/              # Alacritty terminal emulator config
│   ├── ohmyposh/               # Oh-My-Posh prompt themes
│   ├── lazygit/                # LazyGit configuration
│   ├── aerospace/              # AeroSpace window manager config
│   ├── karabiner/              # Karabiner-Elements keyboard config
│   ├── atuin/                  # Atuin shell history
│   ├── htop/                   # htop system monitor
│   ├── raycast/                # Raycast extensions
│   └── opencode/               # OpenCode configuration
│
├── brewfiles/                  # Homebrew bundle files
│   ├── Brewfile                # Main Brewfile
│   └── Brewfile-terminal       # Terminal-focused tools
│
├── .zshrc                      # Zsh shell configuration
├── .gitignore                  # Git ignore patterns
├── .stow-local-ignore          # Files Stow should ignore
├── README.md                   # User-facing quick start guide
└── STOW_GUIDE.md               # Comprehensive Stow usage guide
```

### Key Concepts

**Stow Management**: This repository uses GNU Stow to symlink files from `~/dotfiles/` to `~`.
- The entire repository is treated as a single stow package (`.`)
- Files maintain their relative paths when symlinked
- Example: `.zshrc` → `~/.zshrc`, `.config/nvim/` → `~/.config/nvim/`

**Separation of Concerns**: Each tool has its own configuration directory or file.

**Nested Git Repositories**: `.config/nvim/` has its own git repository separate from the main dotfiles repo.

---

## Build/Test/Validation Commands

### Stow Operations

This repository doesn't have traditional "build" commands, but uses **GNU Stow** for deployment:

**Deploy all dotfiles**:
```bash
cd ~/dotfiles
stow .
```

**Preview changes (dry run)**:
```bash
stow --no .
```

**Update symlinks after adding/removing files**:
```bash
stow --restow .
```

**Adopt existing files into repository**:
```bash
stow --adopt .
# WARNING: This moves target files into the dotfiles repo
# Always check `git diff` afterwards
```

**Remove all symlinks**:
```bash
stow --delete .
```

**Verbose output for debugging**:
```bash
stow --verbose .
```

### Dependency Installation

**Install all terminal tools (macOS)**:
```bash
cd ~/dotfiles
brew bundle --file=brewfiles/Brewfile-terminal
```

**Verify Homebrew installation**:
```bash
brew bundle check --file=brewfiles/Brewfile-terminal
```

**List installed tools from Brewfile**:
```bash
brew bundle list --file=brewfiles/Brewfile-terminal
```

### Configuration Validation

**Neovim health check**:
```bash
nvim --headless "+checkhealth" +qa
```

**Tmux configuration check**:
```bash
tmux source-file ~/.config/tmux/tmux.conf
```

**Zsh configuration reload**:
```bash
source ~/.zshrc
```

**Verify symlinks**:
```bash
# Check if files are properly symlinked
ls -la ~/.zshrc
ls -la ~/.config/nvim
# Both should show -> ~/dotfiles/...
```

### Git Operations

**Check repository status**:
```bash
cd ~/dotfiles
git status
```

**Commit workflow**:
```bash
git add .
git commit -m "description of changes"
git push
```

**View recent changes**:
```bash
git log --oneline --max-count=10
git diff
```

---

## Code Style Guidelines

### File Organization

**Configuration Format**: Files use appropriate formats for their tools:
- `.toml` - Alacritty, Aerospace, Oh-My-Posh, Atuin
- `.conf` - Tmux
- `.lua` - Neovim configuration
- `.yml`/`.yaml` - LazyGit
- `.zshrc` - Zsh shell script
- `Brewfile` - Homebrew bundle format

**Directory Structure**: Follow XDG Base Directory specification:
- User configs go in `.config/`
- Root-level dotfiles (`.zshrc`) stay at repository root

**Naming Conventions**:
- Use lowercase with hyphens for directories: `oh-my-posh`, `lazy-git`
- Configuration files follow tool conventions: `alacritty.toml`, `tmux.conf`
- Brewfiles use capitalized naming: `Brewfile-terminal`

### Shell Script Style (.zshrc)

**Comment Style**: Use `#` for comments
```bash
# This is a comment explaining the next block
```

**Conditional Checks**: Always check for existence before sourcing/evaluating
```bash
if [[ -f "/opt/homebrew/bin/brew" ]] then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi
```

**Plugin Management**: Uses Zinit for Zsh plugin management
- Light syntax for plugins: `zinit light plugin/name`
- Ice modifiers for complex installations: `zinit ice as"command" from"gh-r"`
- Oh-My-Zsh snippets: `zinit snippet OMZP::plugin-name`

**Aliases**: Keep related aliases grouped together
```bash
# File listing aliases (eza)
alias ls='eza -a --color=always --group-directories-first --icons'
alias ll='eza -la --icons --octal-permissions --group-directories-first --icons'
```

**Keybindings**: Document purpose in comments
```bash
# Keybindings for alacritty
bindkey "^[[1;5D" backward-word  # Ctrl+Left
bindkey "^[[1;5C" forward-word   # Ctrl+Right
```

### TOML Configuration Style

**Section Organization**: Group related settings
```toml
[window]
padding.x = 0
padding.y = 0
dynamic_padding = true

[font]
normal.family = "CaskaydiaCove Nerd Font"
size = 14
```

**Boolean Values**: Use lowercase `true`/`false`

**String Quoting**: Use double quotes for strings

**Comments**: Use `#` for inline comments

### Tmux Configuration Style

**Command Format**: Use long-form options for clarity
```bash
set-option -sa terminal-overrides ",xterm*:Tc"
set -g mouse on
```

**Keybinding Documentation**: Comment above bind commands
```bash
# bind \ and - to split vertically and horizontally
bind - split-window -v -c "#{pane_current_path}"
bind '\' split-window -h -c "#{pane_current_path}"
```

**Plugin Declarations**: Group plugins together
```bash
set -g @plugin 'tmux-plugins/tpm'
set -g @plugin 'tmux-plugins/tmux-sensible'
```

---

## Tool-Specific Guidelines

### Neovim Configuration

The `.config/nvim/` directory has its own `AGENTS.md` file. When working on Neovim:
- **Read** `.config/nvim/AGENTS.md` first
- Uses **kickstart-modular.nvim** as base
- Format with StyLua: `stylua .`
- Run health checks: `:checkhealth kickstart`

### Tmux Configuration

**Plugin Manager**: Uses TPM (Tmux Plugin Manager)
- Plugins listed with `set -g @plugin`
- Install plugins: `prefix + I` (Ctrl+Space then Shift+I)
- Update plugins: `prefix + U`

**Keybinding Prefix**: Changed from default `Ctrl+b` to `Ctrl+Space`

**Custom Features**:
- Popup scratch terminal: `prefix + "`
- Floating session: `prefix + z`
- Window switching: `Alt+H`/`Alt+L`
- Pane splits: `prefix + -` (horizontal), `prefix + \` (vertical)

### Alacritty Configuration

**Theme Import**: Uses external theme files
```toml
[general]
import = ["~/.config/alacritty/themes/kanagawa-dragon.toml"]
```

**Custom Keybindings**: Defined in `[keyboard]` section
- Control+Space: `chars = "\u0000"`
- Control+Backspace: `chars = "\u001b[127;5u"`

### Zsh Configuration

**History Settings**: Configured for deduplication
```bash
HISTSIZE=10000
HISTFILE=~/.zsh_history
setopt hist_ignore_all_dups
setopt hist_save_no_dups
```

**Shell Integrations**: Loaded at end of file
- fzf: `eval "$(fzf --zsh)"`
- zoxide: `eval "$(zoxide init --cmd cd zsh)"`
- SDKMAN: Must be at end of file

**Plugin Load Order**:
1. Homebrew initialization
2. Zinit installation/loading
3. Oh-My-Posh prompt
4. Zinit plugins
5. Completions
6. History settings
7. Aliases and keybindings
8. Shell integrations

---

## Git and Version Control

### Commit Message Style

Based on recent commits, use this format:
```
<verb> <what changed>
```

**Examples**:
- `removing yabai and skhd`
- `adding usage guide for stow`
- `updated alacritty cursor styling`
- `added obsidian plugin to neovim`

**Guidelines**:
- Use present tense or gerund form (-ing)
- Lowercase first letter
- No period at end
- Be descriptive but concise

### What to Commit

**Always commit**:
- Configuration file changes
- `.stow-local-ignore` updates
- Brewfile modifications
- README/documentation updates

**Never commit**:
- Plugin directories (tmux plugins, raycast extensions)
- Lock files for plugins (except nvim `lazy-lock.json`)
- Generated files
- Temporary files

**Tracked in `.gitignore`**:
- `.config/raycast` (extensions are user-specific)
- `.config/tmux/plugins` (auto-installed by TPM)
- `brewfiles/Brewfile-terminal.lock.json`
- `.config/nvim/lazy-lock.json` (separate git repo)
- `lazy-lock.json` (if at root)

### Working with Nested Git Repositories

**Neovim has separate git repo**: `.config/nvim/` is its own repository
- Commit Neovim changes separately: `cd .config/nvim && git commit`
- Main dotfiles repo doesn't track nvim internals
- Both repos should be pushed independently

---

## Common Operations

### Adding New Configuration

**Scenario: Adding config for a new tool**

1. **Copy existing config to dotfiles**:
```bash
cd ~/dotfiles
cp -r ~/.config/newtool .config/
```

2. **Adopt and symlink**:
```bash
stow --adopt .
```

3. **Check what was adopted**:
```bash
git status
git diff
```

4. **Commit changes**:
```bash
git add .config/newtool
git commit -m "added newtool configuration"
git push
```

### Updating Existing Configuration

**Files are already symlinked**, so:

1. **Edit file in either location** (they're the same):
```bash
vim ~/.config/tmux/tmux.conf
# OR
vim ~/dotfiles/.config/tmux/tmux.conf
```

2. **Changes are immediately active** (symlink benefit)

3. **Commit changes**:
```bash
cd ~/dotfiles
git add .config/tmux/tmux.conf
git commit -m "updated tmux: added new keybinding"
git push
```

### Setting Up on New Machine

1. **Clone dotfiles**:
```bash
git clone <repo-url> ~/dotfiles
cd ~/dotfiles
```

2. **Install dependencies**:
```bash
brew bundle --file=brewfiles/Brewfile-terminal
```

3. **Backup existing configs** (if any):
```bash
mkdir -p ~/dotfiles-backup
mv ~/.zshrc ~/dotfiles-backup/ 2>/dev/null || true
mv ~/.config/nvim ~/dotfiles-backup/ 2>/dev/null || true
```

4. **Deploy dotfiles**:
```bash
stow .
```

5. **Verify symlinks**:
```bash
ls -la ~/.zshrc
ls -la ~/.config/tmux
```

6. **Reload shell**:
```bash
exec zsh
```

### Troubleshooting Stow Conflicts

**Error: "WARNING! Stowing . would cause conflicts"**

This means files already exist at target location.

**Solution 1: Use --adopt** (moves existing files into dotfiles):
```bash
stow --adopt .
git diff  # Check what changed!
```

**Solution 2: Manual backup**:
```bash
mv ~/.config/conflicting-file ~/.config/conflicting-file.backup
stow .
```

**Solution 3: Delete and re-stow**:
```bash
rm ~/.config/existing-file
stow .
```

---

## Best Practices

### ✅ Do This

**Always preview changes with dry run**:
```bash
stow --no .
```

**Check git diff after --adopt**:
- `--adopt` moves files, which may overwrite your repo
- Always review changes: `git diff`

**Test configuration after changes**:
- Zsh: `source ~/.zshrc`
- Tmux: `tmux source-file ~/.config/tmux/tmux.conf`
- Neovim: `nvim --headless "+checkhealth" +qa`

**Commit small, focused changes**:
- One tool per commit when possible
- Descriptive commit messages
- Push regularly to backup changes

**Document why, not what**:
- Comments explain reasoning
- Configuration shows what it does
- Help future you remember context

**Keep .stow-local-ignore updated**:
- Add README files: `^/README.*`
- Add documentation: `^/STOW_GUIDE.*`
- Add git files: `^/.git.*`

**Use branches for major changes**:
```bash
git checkout -b test-new-theme
# Make changes, test
# If good: merge to main
# If bad: delete branch
```

### ❌ Avoid This

**Don't modify .stow-local-ignore carelessly**:
- Wrong patterns can break stow behavior
- Test with `stow --no .` first

**Don't commit plugin directories**:
- Tmux plugins are auto-installed
- Raycast extensions are synced separately
- Keep these in `.gitignore`

**Don't forget to commit both git repos**:
- Main dotfiles: `~/dotfiles`
- Neovim config: `~/dotfiles/.config/nvim`
- Both need separate commits/pushes

**Don't skip testing after changes**:
- Broken configs can make shell/editor unusable
- Always test before pushing

**Don't use --adopt without reviewing**:
- Can overwrite your dotfiles with system files
- Always check `git diff` after adopting

**Don't ignore stow warnings**:
- Conflicts indicate existing files
- Symlink errors mean paths don't match
- Debug with `stow --verbose`

---

## Key Tools Reference

### Shell and Terminal

- **Zsh**: Shell with Zinit plugin manager
- **Alacritty**: GPU-accelerated terminal emulator
- **Tmux**: Terminal multiplexer with TPM plugins
- **Oh-My-Posh**: Cross-shell prompt theme engine
- **Atuin**: Magical shell history (via Zinit)
- **fzf**: Fuzzy finder for command-line
- **zoxide**: Smarter cd command

### Development Tools

- **Neovim**: Modal text editor (kickstart-modular config)
- **LazyGit**: Terminal UI for git commands
- **Git**: Version control with git-extras
- **Ripgrep**: Fast recursive grep (rg)
- **fd**: Fast find alternative
- **bat**: Cat clone with syntax highlighting
- **eza**: Modern ls replacement

### System Tools

- **GNU Stow**: Symlink farm manager
- **Homebrew**: Package manager for macOS
- **AeroSpace**: Tiling window manager for macOS
- **Karabiner-Elements**: Keyboard customization
- **Raycast**: Launcher and productivity tool

### File Locations

```
~/.zshrc                        → ~/dotfiles/.zshrc
~/.config/nvim/                 → ~/dotfiles/.config/nvim/
~/.config/tmux/tmux.conf        → ~/dotfiles/.config/tmux/tmux.conf
~/.config/alacritty/            → ~/dotfiles/.config/alacritty/
~/.config/ohmyposh/             → ~/dotfiles/.config/ohmyposh/
```

---

## Additional Resources

- **Stow Usage**: See `STOW_GUIDE.md` for comprehensive guide
- **Neovim**: See `.config/nvim/AGENTS.md` for Neovim-specific guidelines
- **GNU Stow Manual**: https://www.gnu.org/software/stow/manual/stow.html
- **Dotfiles Resources**: https://dotfiles.github.io/

---

*Last updated: January 2026*
