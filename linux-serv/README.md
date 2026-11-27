# Dotfiles

Personal dotfiles managed with GNU Stow.

## Quick Start

### Adding Config Files
```bash
cd ~/dotfiles
cp -r ~/.config/myapp .config/
stow --adopt .
git add . && git commit -m "Add myapp config"
```

### Setting Up New Computer
```bash
git clone <repo-url> ~/dotfiles
cd ~/dotfiles
brew bundle --file=brewfiles/Brewfile-terminal  # macOS only
stow .
```

## Documentation

For detailed instructions, see [STOW_GUIDE.md](STOW_GUIDE.md) which includes:
- Complete setup walkthrough
- Step-by-step updating instructions
- Troubleshooting common issues
- Quick reference guide
