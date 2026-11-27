# GNU Stow User Guide for Dotfiles Management

## Table of Contents
1. [What is GNU Stow?](#what-is-gnu-stow)
2. [Installation](#installation)
3. [How Stow Works](#how-stow-works)
4. [Initial Setup](#initial-setup)
5. [Adding New Config Files](#adding-new-config-files)
6. [Updating Existing Config](#updating-existing-config)
7. [Setting Up on a New Computer](#setting-up-on-a-new-computer)
8. [Common Operations](#common-operations)
9. [Troubleshooting](#troubleshooting)

---

## What is GNU Stow?

GNU Stow is a symlink farm manager that helps you manage your dotfiles by creating symbolic links from a central repository to their target locations in your home directory. Instead of copying files, Stow creates symlinks, which means:

- **Single source of truth**: Edit files in your dotfiles repo, changes are immediately active
- **Version control friendly**: All configs in one git repo
- **Easy sync**: Push/pull changes across multiple machines
- **Safe**: Easy to see what's linked and undo changes

---

## Installation

### macOS
```bash
brew install stow
```

### Linux (Debian/Ubuntu)
```bash
sudo apt install stow
```

### Linux (Fedora/RHEL)
```bash
sudo dnf install stow
```

### Verify Installation
```bash
stow --version
```

---

## How Stow Works

### Directory Structure
Stow expects this structure:
```
~/dotfiles/           # Stow directory (source)
├── .config/
│   └── nvim/        # Files in their relative paths
│       └── init.lua
├── .zshrc           # Root-level dotfiles
└── .stow-local-ignore
```

When you run `stow .` from `~/dotfiles/`, Stow creates:
```
~/.config/nvim/init.lua -> ~/dotfiles/.config/nvim/init.lua
~/.zshrc -> ~/dotfiles/.zshrc
```

### Key Concepts
- **Stow directory**: Your dotfiles repo (e.g., `~/dotfiles/`)
- **Target directory**: Where symlinks are created (usually `~`)
- **Package**: A subdirectory in the stow directory (in this setup, `.` represents the entire dotfiles directory as one package)

---

## Initial Setup

### 1. Create Dotfiles Repository
```bash
# Create the dotfiles directory
mkdir -p ~/dotfiles
cd ~/dotfiles

# Initialize git
git init
```

### 2. Create .stow-local-ignore File
This file tells Stow which files to ignore when creating symlinks.

```bash
cat > .stow-local-ignore << 'EOF'
# Comments and blank lines are allowed.

RCS
.+,v

CVS
\.\#.+       # CVS conflict files / emacs lock files
\.cvsignore

\.svn
_darcs
\.hg

\.git
\.gitignore
\.gitmodules

.+~          # emacs backup files
\#.*\#       # emacs autosave files

^/README.*
^/LICENSE.*
^/COPYING
^/STOW_GUIDE.*
EOF
```

### 3. Add to Version Control
```bash
git add .stow-local-ignore
git commit -m "Initial commit: Add stow ignore file"
```

---

## Adding New Config Files

### Method 1: Copy Then Adopt (Recommended for Existing Files)

**Step 1: Copy file to dotfiles directory**
```bash
# Example: Adding nvim config
cd ~/dotfiles
cp -r ~/.config/nvim .config/
```

**Step 2: Adopt the files**
```bash
# From the dotfiles directory
stow --adopt .
```

**What `--adopt` does**: 
- Moves the target files into your dotfiles directory
- Replaces them with symlinks
- Preserves your current files (useful when you already have configs)

**Step 3: Check what changed**
```bash
git status
git diff
```

**Step 4: Commit the changes**
```bash
git add .config/nvim
git commit -m "Add nvim configuration"
```

### Method 2: Create Files Directly (For New Configs)

**Step 1: Create file in dotfiles directory**
```bash
cd ~/dotfiles
mkdir -p .config/myapp
vim .config/myapp/config.conf
```

**Step 2: Stow the package**
```bash
stow .
```

**Step 3: Verify symlink**
```bash
ls -la ~/.config/myapp/config.conf
# Should show: ~/.config/myapp/config.conf -> ~/dotfiles/.config/myapp/config.conf
```

**Step 4: Commit**
```bash
git add .config/myapp
git commit -m "Add myapp configuration"
```

---

## Updating Existing Config

### Scenario 1: File Already Stowed

When a file is already symlinked, just edit it:

```bash
# Edit the file (either location works since it's symlinked)
vim ~/.config/nvim/init.lua
# OR
vim ~/dotfiles/.config/nvim/init.lua

# Changes are immediately active!
```

**Commit the changes:**
```bash
cd ~/dotfiles
git add .config/nvim/init.lua
git commit -m "Update nvim: Add new keymap"
git push
```

### Scenario 2: Adding Files to Existing Config

**Step 1: Create new file in dotfiles**
```bash
cd ~/dotfiles
vim .config/nvim/lua/new-plugin.lua
```

**Step 2: Re-stow (creates symlink for new file)**
```bash
stow --restow .
```

**Step 3: Verify and commit**
```bash
ls -la ~/.config/nvim/lua/new-plugin.lua
git add .config/nvim/lua/new-plugin.lua
git commit -m "Add new plugin configuration"
```

### Scenario 3: Removing Config Files

**Step 1: Remove from dotfiles**
```bash
cd ~/dotfiles
rm .config/nvim/lua/old-plugin.lua
```

**Step 2: Re-stow to remove broken symlink**
```bash
stow --restow .
```

**Step 3: Commit**
```bash
git add .config/nvim/lua/old-plugin.lua
git commit -m "Remove old plugin configuration"
```

---

## Setting Up on a New Computer

### Complete Setup Process

**Step 1: Clone your dotfiles**
```bash
cd ~
git clone https://github.com/yourusername/dotfiles.git
cd dotfiles
```

**Step 2: Backup existing configs (if any)**
```bash
# Check what would conflict
stow --no .

# Backup existing files
mkdir -p ~/dotfiles-backup
mv ~/.zshrc ~/dotfiles-backup/ 2>/dev/null || true
mv ~/.config/nvim ~/dotfiles-backup/ 2>/dev/null || true
```

**Step 3: Install dependencies (optional)**
```bash
# If you have a Brewfile
brew bundle --file=brewfiles/Brewfile-terminal
```

**Step 4: Stow your dotfiles**
```bash
cd ~/dotfiles
stow .
```

**Step 5: Verify symlinks**
```bash
ls -la ~/.zshrc
ls -la ~/.config/nvim
# Both should show symlinks to ~/dotfiles/
```

**Step 6: Reload shell**
```bash
source ~/.zshrc
# OR restart terminal
```

---

## Common Operations

### Preview Changes (Dry Run)
See what Stow would do without making changes:
```bash
stow --no .
```

### Stow Specific Subdirectories
If you organize packages separately:
```bash
# Example structure:
# ~/dotfiles/
# ├── nvim/
# │   └── .config/nvim/
# └── zsh/
#     └── .zshrc

cd ~/dotfiles
stow nvim
stow zsh
```

### Unstow (Remove Symlinks)
```bash
# Remove all symlinks
stow --delete .

# Remove specific package
stow --delete nvim
```

### Restow (Update Symlinks)
Useful after adding/removing files:
```bash
stow --restow .
```

### Change Target Directory
By default, Stow targets the parent directory. To target elsewhere:
```bash
stow --target=/custom/path .
```

### Verbose Output
See exactly what Stow is doing:
```bash
stow --verbose .
```

---

## Troubleshooting

### Error: "WARNING! Stowing . would cause conflicts"

**Cause**: Files already exist at target location and aren't symlinks.

**Solution 1: Use --adopt**
```bash
stow --adopt .
# This moves target files into dotfiles and creates symlinks
# Check git diff to see what changed!
```

**Solution 2: Manual backup and remove**
```bash
mv ~/.config/nvim ~/.config/nvim.backup
stow .
```

### Error: "BUG in find_stowed_path"

**Cause**: Usually a directory structure mismatch.

**Solution**: Use `--verbose` to debug:
```bash
stow --verbose --no .
# Check the output for path issues
```

### Symlinks Not Created for Some Files

**Cause**: Files might be in `.stow-local-ignore`.

**Solution**: Check your ignore file:
```bash
cat .stow-local-ignore
# Remove patterns that match your desired files
```

### Symlink Points to Wrong Location

**Cause**: Stow directory path changed.

**Solution**: Unstow and restow:
```bash
stow --delete .
stow .
```

### Can't Edit Files (Permission Denied)

**Cause**: Target location requires sudo, but symlinks don't preserve that.

**Solution**: Don't stow system files. Use stow only for user configs in `~`.

### Accidentally Deleted Dotfiles

**Cause**: Deleted file from `~` thinking it was just a symlink target.

**Solution**: It's in git! Restore it:
```bash
cd ~/dotfiles
git checkout -- .config/nvim/init.lua
```

---

## Best Practices

### 1. Always Use Git
```bash
# Before making changes
cd ~/dotfiles
git status

# After changes
git add .
git commit -m "Description of changes"
git push
```

### 2. Test Before Pushing
```bash
# Make changes
stow --restow .

# Test the configuration
# If it works, commit
# If it breaks, restore from git
```

### 3. Keep .stow-local-ignore Updated
Add files that shouldn't be symlinked:
```bash
^/README.*
^/STOW_GUIDE.*
^/LICENSE.*
^/.git.*
```

### 4. Document Your Setup
Keep a README with:
- Required dependencies
- Installation steps
- Special configurations
- Machine-specific notes

### 5. Use Branches for Experiments
```bash
git checkout -b test-new-config
# Make changes
# Test
# If good: merge
# If bad: delete branch
```

---

## Quick Reference

| Command | Description |
|---------|-------------|
| `stow .` | Create symlinks for all files |
| `stow --delete .` | Remove all symlinks |
| `stow --restow .` | Update symlinks (add new, remove deleted) |
| `stow --adopt .` | Move target files to dotfiles, create symlinks |
| `stow --no .` | Dry run (show what would happen) |
| `stow --verbose .` | Show detailed output |
| `stow -t /path .` | Target different directory |

---

## Additional Resources

- [GNU Stow Manual](https://www.gnu.org/software/stow/manual/stow.html)
- [Dotfiles Management](https://dotfiles.github.io/)
- [Your dotfiles README](README.md)

---

*Last updated: January 2026*
