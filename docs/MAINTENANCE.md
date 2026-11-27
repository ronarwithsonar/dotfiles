# Maintenance guide

> Durable reference for maintaining, refactoring, extending or migrating this dotfiles repo. Written to outlive the Stow → Nix migration.
> Sections marked **(migration-era)** describe the state while Stow is still live; revisit them after step 10.
> Last updated: 2026-10-05.

**Contents:** 1 Concepts · 2 Architecture · 3 Everyday operations · 4 Verification · 5 Recipes · 6 Machine inventory · 7 Conventions · 8 Gotchas · 9 Homebrew (Mac)

---

## 1. Nix concepts used here (short)

| Concept | What it means here |
|---|---|
| **Flake** | `flake.nix` + `flake.lock`: pinned inputs (nixpkgs-unstable, home-manager) and named outputs. Only **Git-tracked** files are visible to it. |
| **Home Manager (HM), standalone** | Manages user files and packages from Nix; no NixOS, no nix-darwin. `home-manager switch` builds and activates. |
| **Activation package / outPath** | The built result of a machine's config, a `/nix/store/…` path. Same outPath = identical config. |
| **Profile** | `~/.local/state/nix/profiles/home-manager` points at the active generation. |
| **`home.packages`** | Just installs binaries into `~/.nix-profile`. |
| **`programs.<tool>`** | HM module: installs + optionally writes config / shell integration. |
| **`extraSpecialArgs`** | How `host` reaches `common.nix`. |
| **`nix eval`** | Evaluates an expression without building — works cross-platform (the Mac can inspect Linux configs). |

---

## 2. Architecture

### Layout
```
dotfiles/
├── flake.nix        # inputs: nixpkgs-unstable + home-manager (follows nixpkgs)
│                    #   machines = { mac, server, ubuntu-server, gaming } each { system hostname username homeDirectory }
│                    #   byShortName (mapAttrs → mkHome, host = key) // byUserHost (mapAttrs' → "user@hostname")
├── flake.lock
├── home.nix         # shared: stateVersion "25.11", programs.home-manager,
│                    #   programs.atuin  (enableZshIntegration = false)
│                    #   programs.zoxide (enableZshIntegration = false)
│                    #   home.packages = with pkgs; [ ripgrep jq fzf eza bat oh-my-posh
│                    #     zsh-completions zsh-autosuggestions zsh-syntax-highlighting
│                    #     (zsh-fzf-tab.overrideAttrs: postFixup rm -rf $out/share/fzf-tab/modules) ]
├── common.nix       # xdg.enable, deploys zsh/functions, builds zshrc from zsh/ folders,
│                    #   programs.zsh.envExtra = skip_global_compinit=1
├── config-links.nix # per-host xdg.configFile: ~/.config/<tool> -> repo (mkOutOfStoreSymlink); 7.6, Mac first
├── tmux.nix         # tmux binary + ~/.tmux.conf = tmux/tmux.conf + tmux/hosts/<host>.conf
│                    #   + run-shell per nixpkgs tmuxPlugins entry (dracula patched with tmux/scripts/dracula-todo.sh)
├── tmux/            # tmux.conf (core) · hosts/{mac,server,ubuntu-server,gaming}.conf (required) · scripts/
├── nvim/            # the one Neovim config; {mac,wsl,linux-serv}/.config/nvim are git symlinks to it
│                    #   lazy-lock.json tracked (plugin updates on the Mac only)
├── tests/apply.sh   # pull --ff-only + HM switch + backup diff + clean-shell checks
│                    #   (+ Mac: Nix-first PATH in a tmux-like shell, brew drift)
├── tests/inventory.sh  # read-only machine inventory (run first on any machine, paste output)
├── mac/brewfiles/Brewfile   # single Mac Brewfile: casks + formulae not on Nix (Stow-era location)
├── AGENTS.md, CLAUDE.md     # prompts for coding agents
├── .stow-local-ignore       # no effect at repo root (Stow reads it only inside a package)
└── zsh/
    ├── conf.d/      # core: 00-env, 01-fastfetch, 15-prompt, 20-functions, 30-completion,
    │                #   40-widgets, 50-history, 60-aliases, 70-keybinds, 80-integrations
    ├── hosts/
    │   ├── mac/            # 05-paths, 62-brew, 65-tmux
    │   ├── server/         # 05-paths
    │   └── ubuntu-server/  # 61-docker
    └── functions/   # autoload → ~/.local/share/zsh/functions (_auto_ls clip gacp gundo ts)
```
**(migration-era)** `mac/`, `wsl/`, `linux-serv/` are Stow packages and still the live source of `~/.config`.

### Machine selection
- `flake.nix` has one `machines` attrset. Each key is the short name **and** the `host` (selects `zsh/hosts/<host>/`). `hostname` = what **HM's own** `hostname -s` prints.
- Each machine is built once (`byShortName`) and exposed again as `"username@hostname"` (`byUserHost`); `//` merges them. Both names → same derivation.
- **HM flake lookup** (HM 26.11-pre, `setFlakeAttribute`): with no `#name` it tries `$USER@$(hostname -f)`, `$USER@$(hostname)`, `$USER@$(hostname -s)` — no `break`, **last match wins**, `-v` prints "Using flake homeConfiguration for …" once per match — then falls back to plain `$USER`. No plain `$USER` output exists, so a miss is an error, never a wrong config.
- HM's `hostname` is **GNU inetutils** from the script's own PATH: lowercase on macOS, case kept on Linux.

### zsh assembly
- `common.nix` collects `*.zsh` from `zsh/conf.d/` + `zsh/hosts/<host>/`, **sorts by filename**, concatenates into `programs.zsh.initContent`. `*.zsh.off` skipped. A host with no folder gets core only. **Host files must not reuse a core filename.**
- `programs.zsh`: `enableCompletion = false` (compinit runs once, in `30-completion`), `dotDir = config.home.homeDirectory`, `envExtra = skip_global_compinit=1`. HM also installs `zsh-5.9.2` from Nix (not the login shell).
- HM puts a `for profile in ${(z)NIX_PROFILES}` fpath loop at line 2 of `.zshrc`, so `~/.nix-profile/share/zsh/site-functions` is on fpath before compinit. **Needs `NIX_PROFILES`**, which comes from the Nix installer's snippet in the system rc (`/etc/zsh/zshrc` Debian/Ubuntu, `/etc/zshrc` macOS).
- Plugins sourced from `~/.nix-profile/share/...` in `40-widgets`, each guarded, order: `fzf --zsh` → fzf-tab → autosuggestions → syntax-highlighting.
- Tools whose init order matters: zsh integration **off** in Nix, guarded init line in the right numbered file (atuin in `50-history` after fzf binds Ctrl-R; zoxide in `80-integrations` with `--cmd cd`).

### What each core file provides
| File | Provides |
|---|---|
| 00-env | env vars (XDG vars come from HM `xdg.enable`, not here) |
| 01-fastfetch | fastfetch on startup |
| 15-prompt | `oh-my-posh init zsh --strict --config ~/.config/ohmyposh/p10k.zen.toml`, guarded (not Apple Terminal + binary + config). Config schema `version = 3`, oh-my-posh 30.9.0, no `upgrade` block |
| 20-functions | autoload of `zsh/functions` |
| 30-completion | the only `compinit` |
| 40-widgets | `fzf --zsh` + plugins |
| 50-history | atuin init |
| 60-aliases | eza aliases (guarded), `cat` → `bat --paging=never -p` (guarded), misc, OMZ git aliases `gst gc ga gp gpr`, todo.txt aliases |
| 70-keybinds | key bindings |
| 80-integrations | zoxide init (`--cmd cd`), jira env (`~/.jira_env`) |

---

## 3. Everyday operations

- **Apply on a machine:** `~/dotfiles/tests/apply.sh [expected-commit-prefix] [--reset-zcompdump]`.
  Steps: clean tracked tree → `git pull --ff-only` → optional HEAD check → `home-manager switch --flake . -b backup -v` (must print "Using flake…") → `*.backup` list diffed before/after → optional `.zcompdump` reset → clean-shell checks (no stderr at startup; `~/.zshrc` in `/nix/store`; Tab = `fzf-tab-complete`; `_eza` completion; dc-alias count) → **Mac only:** brew drift → `OK: <config> at <commit>` or `STOPPED: <reason>`. bash 3.2-compatible.
- **Catch a machine up:** `~/dotfiles/tests/catchup.sh [--reset-zcompdump]`: fetches, stops on a branch other than `nix` or local commits not on `origin/nix`, prints `OK: already at origin/nix` or lists the new commits and runs `tests/apply.sh` with the `origin/nix` hash. A machine without `catchup.sh` yet: `tests/apply.sh <hash>` once. Still do the machine's "Needs" steps (private `MACHINES.md` §1).
- **Machine without the script yet:** `git diff --quiet && git diff --cached --quiet && git pull --ff-only && tests/apply.sh <hash> || echo STOPPED`.
- **Change workflow:** edit on any migrated machine → `git add <paths>` → build/eval → inspect → switch (`tests/apply.sh` after a local commit) → commit → push → `tests/apply.sh <hash>` elsewhere.
- **Changing `tests/apply.sh` itself:** commit locally, run it, push only after it passes.
- **Update inputs:** `nix flake update` changes `flake.lock`; treat as a change like any other (build, check versions of tools with configs, apply everywhere). Step by step: §5 "Update Nix packages".
- **Security fixes:** Nix tools only get CVE fixes when `flake.lock` moves. For an advisory, compare the pinned version (`nix eval --raw .#homeConfigurations.server.pkgs.nodejs_26.version`) with the fixed one, then `tests/update.sh nixpkgs`.

---

## 4. Verification

| Check | Command | Meaning |
|---|---|---|
| Machine = repo | `nix eval --raw .#homeConfigurations.<m>.activationPackage.outPath` vs `readlink -f ~/.local/state/nix/profiles/home-manager` | identical = exactly what the repo describes |
| Refactor is a no-op | record each machine's outPath before and after an edit | identical = unchanged; works on Linux for the Mac config |
| Build without activating | `nix build .#homeConfigurations.<name>.activationPackage --no-link --print-out-paths` | Mac can't build x86_64-linux; use `nix eval` |
| Inspect a generated zshrc | `nix eval --raw .#homeConfigurations.<m>.config.programs.zsh.initContent \| grep …` | |
| HM config files | `nix eval .#homeConfigurations.mac.config.xdg.configFile --apply builtins.attrNames` | the `config-links.nix` list for that host (Linux also HM's own `environment.d/…`, `systemd/user/tray.target`) |
| Module options | `nix eval .#homeConfigurations.mac.options.programs.<tool> --apply builtins.attrNames` | |
| Locked tool version | `nix eval --raw --inputs-from . nixpkgs#<tool>.version` | |
| Test a binary before switching | `nix build --inputs-from . nixpkgs#<tool> --no-link --print-out-paths` | run it against real config/data |
| HM changelog | `home-manager news --flake .#mac \| grep -i <tool>` | |
| Clean shell | new SSH/terminal outside tmux, or `env -i HOME="$HOME" USER="$USER" TERM="$TERM" LANG="$LANG" zsh -il` | not `exec zsh`; with empty PATH, `zsh` = `/bin/zsh` = login shell |
| Tool provenance | `which -a` / `whence -pa` + `--version` | Linux: `dpkg -S`; Mac: `ls -la`, receipts |
| Backups | diff `*.backup` list before/after | never `find -newer` |
| Host fingerprint | `grep -cE 'alias dc[mdu]=' ~/.zshrc` | 3 on ubuntu-server, 0 elsewhere |

---

## 5. Recipes

### New Linux / WSL machine
1. Run `tests/inventory.sh` (§6).
2. **Install zsh (apt) BEFORE Nix** — or afterwards append the installer's `# Nix … # End Nix` block from `/etc/zshrc` to `/etc/zsh/zshrc`.
3. Nix multi-user; flakes in `/etc/nix/nix.conf`.
4. SSH key + `git clone -b nix`.
5. HM's hostname before HM exists: `nix shell --inputs-from . nixpkgs#inetutils -c hostname -s`.
6. Add to `machines` in `flake.nix` (`git add`).
7. `nix run home-manager/master -- switch --flake . -b backup -v`, then `tests/apply.sh`.
8. `chsh -s /usr/bin/zsh`.
9. **(migration-era)** `ln -s dotfiles/<pkg>/.config ~/.config` (move an existing `~/.config` aside first), then `tests/apply.sh`.
WSL extras: systemd on; keep `appendWindowsPath` on (default: Claude Code copies and pastes images via `powershell.exe`); tmux copy via `clip.exe` (`tmux/hosts/gaming.conf`); `windowsUser` in its `machines` entry (WezTerm config copied by `windows-files.nix`); `wsl --shutdown` as the same Windows user after `wsl.conf` edits.

### New Mac
- Pin the hostname first: `sudo scutil --set HostName <lowercase-name>`.
- Then the Linux recipe (zsh is preinstalled; Nix patches `/etc/zshrc`).
- `brew bundle --file=mac/brewfiles/Brewfile` (taps carry `trusted: true`).

### After every macOS update
- `grep -l nix-daemon /etc/zshrc` must match, and `hostname` must be right.
- If the Nix hook is gone (guarded): check `cmp -s /etc/zshrc /etc/zshrc.backup-before-nix`, back up, then
  `printf '\n%s\n' "$(sed -n '/^# Nix$/,/^# End Nix$/p' /etc/bashrc)" | sudo tee -a /etc/zshrc >/dev/null`.

### Add a CLI tool
1. Worth keeping? (atuin history)
2. Duplicates (`which -a`), versions (locked Nix vs current; test major jumps/downgrades against real config).
3. Add to `home.packages` (or `programs.<tool>` with zsh integration off + guarded init line). Unfree package (build says `has an unfree license`)? Add its name to `allowUnfreePredicate` in `flake.nix`.
4. Build → apply → remove the old copy (apt: `dpkg -S`, `apt-get -s remove` first; brew: §9) → clean shell check.

### Update Nix packages (`flake.lock`)
Every Nix tool (nvim, tmux, atuin, zsh, claude-code, node, …) moves only when `flake.lock` moves. Not covered here: nvim plugins (`nvim/lazy-lock.json`, `:Lazy update` on the Mac), Homebrew (§9). Mac only; other machines only run `apply.sh`.
1. `~/dotfiles/tests/update.sh` (all inputs) or `~/dotfiles/tests/update.sh nixpkgs` (one input, e.g. a security fix). It checks branch `nix` + clean tree, pulls, runs `nix flake update`, evaluates every machine (restores `flake.lock` and stops if one fails), builds the Mac, prints `nix store diff-closures` against the applied generation and the before/after versions of tools with config or data, then commits `flake.lock` (not pushed). Ends with `OK: …` or `STOPPED: …`.
2. A version marked `MAJOR`: read the tool's release notes, and `home-manager news --flake .` for module changes. Test it before switching (§4 "Test a binary before switching"): e.g. `"$(nix build --inputs-from . nixpkgs#neovim --no-link --print-out-paths)/bin/nvim" --headless +qa`, tmux on the `tmux-test` socket (`AGENTS.md` "Testing like a real user"), `atuin doctor`.
3. `tests/apply.sh` → `OK:`. Open a new terminal; start nvim, tmux, atuin (`Ctrl-R`), WezTerm reload: no errors. Then `git push`.
4. Every other machine: `tests/catchup.sh` (fetches, then runs `tests/apply.sh` with the `origin/nix` hash; the build happens here for Linux), same start checks, then record the hash in the private `MACHINES.md` §1.
Undo before push: `git reset --keep HEAD~1`. After push: `git revert NEWHASH`, push, `tests/apply.sh` on each machine that applied it. Instant local undo on one machine (until the next apply): `home-manager generations`, then run the previous generation's `…/activate`.
To watch another tool's version, add it to `tools` at the top of `tests/update.sh` (nixpkgs attribute name).

### Add a host-specific zsh setting
- New file in `zsh/hosts/<host>/NN-name.zsh` with a number that sorts where it must run and a name **not** used in core. `git add` it before building.

### Add a Windows-side file (WSL hosts)
- The host needs `windowsUser` (its Windows account) in its `machines` entry in `flake.nix`.
- Same file on every Windows host (WezTerm): add it to `shared` in `windows-files.nix`, pointing at the tool's existing repo file. One host only: bring the file in without CRs (`tr -d '\r' < /mnt/c/Users/…/file > TOOL/hosts/HOST/file`) and add `"<path under %USERPROFILE%>" = "TOOL/hosts/HOST/file";` to that host in `perHost`. Either way add a `reloadCommands` entry if the program does not reload by itself. `git add` before building.
- Build, `home-manager switch --flake . --dry-run` (shows the `cp`/`install`/reload lines), commit, `tests/apply.sh` (checks each copy with `cmp`). The first copy leaves the old file as `*.bak`.
- Change the file in the repo, never on Windows: a Windows-side edit stops the next switch, and the error prints the commands to keep or drop it.

### Remove a machine
- Delete from `machines`; check `AGENTS.md`/`CLAUDE.md` and `zsh/hosts/<host>/`.

### Rename a host
- Change the `machines` key, rename `zsh/hosts/<old>` → `<new>`, `git grep` old name (incl. agent prompts), compare outPaths before/after.

---

## 6. Machine inventory (read-only, run first on every machine)

Run `tests/inventory.sh` and paste the **whole** output. It never stops early; failed commands show `[rc=N]`.

| Situation | Command |
|---|---|
| Machine on branch `nix` | `~/dotfiles/tests/inventory.sh` |
| Repo on another branch (e.g. still on `master`) | `git -C ~/dotfiles fetch && git -C ~/dotfiles show origin/nix:tests/inventory.sh \| bash` |
| No repo yet | copy the file over (or paste it into `bash`) |

**What it covers:** identity/shell; Nix version, both `nix.conf` files and their `experimental-features`; Nix hook in `/etc/zshrc`, `/etc/zsh/zshrc`, `/etc/bashrc`; `NIX_PROFILES`; Ubuntu `skip_global_compinit`; HM-managed files, `~/.config` link, `*.backup` files, active HM profile; duplicate tools (`which -a`, apt owners, snap, `~/.cargo/bin`, `~/.local/bin`); Git identity; repo state (fetch, status, unpushed/unpulled commits, diff, sensitive dirs tracked/ignored); **the hostname HM will look up** (HM's own inetutils, or `nix shell nixpkgs#inetutils` before HM exists; use the `-s` value in `flake.nix`); network links.
**Mac extras (auto):** `sw_vers`, `ComputerName`/`LocalHostName`/`HostName`, brew version and taps, receipts loop (§9).
**WSL extras (auto):** systemd as PID 1, `/etc/wsl.conf`, `/mnt/c` entries on PATH, disk, `~/.ssh`, reachability of github.com and cache.nixos.org. On Windows run `wsl -l -v` / `wsl --version` yourself (normal user, not elevated).

**Side effects:** only `git fetch` (remote-tracking refs) and, before HM exists, `nix shell` may download inetutils into the store.

**Look for** (also printed at the end): missing Nix; **zsh missing (install before Nix)**; no Nix hook in the system zsh rc; which Stow package is shared; `M` files (save a drift patch before switching branches); unpushed commits and their author; untracked sensitive dirs; duplicate tool installs; host-specific values (tmux interface/prefix); old `*.backup` files; Git identity (fresh machines invent `user@hostname`); Ubuntu global compinit; HM's `hostname -s` (case!); on Macs, unset `HostName`.

**Changing the script:** add a `c '…'` line (or a helper function for anything with tricky quoting); keep it bash 3.2-compatible and read-only; commit locally, run it, push only once the output looks right.

---

## 7. Conventions

### Structure
- **Core vs host:** lines guarded by "tool exists" → core; unguarded, machine- or role-specific → `hosts/<host>/`. Same rule for tmux and future configs.
- `~/.zshrc` is generated and read-only. XDG vars from HM.
- Prefer `home.packages` when a `programs.*` module only adds aliases/config.
- Measure before keeping or migrating anything (atuin history).
- `AGENTS.md`/`CLAUDE.md` are agent prompts: `git grep` them when renaming/deleting.

### Git
- Stage specific paths; never `git add .`; never `gacp` in `~/dotfiles`.
- `git --no-pager` in pasted blocks.
- Verify `git diff --cached --numstat` exactly before committing.
- Live-on-other-machines paths: check for untracked copies there first; compare, back up, remove, then pull.

### Scripts and commands
- Copy-paste blocks; each check states expected output and stop condition. Multi-machine blocks start with `echo "== $(hostname)"`.
- `…` placeholders = illustration, never run.
- Guards stop on **any** surprise, including better-than-expected.
- Check official docs before scripting anything that deletes; if docs are vague, inspect affected files first.
- Destructive blocks: subshell with `setopt err_exit pipe_fail`, helpers `fail`/`step`/`rm_path`, preconditions first, irreversible extras commented out.
- Guard deletions by content when known (then no backup needed).
- Chain dependents: `( block ) && tests/apply.sh && git push …`.
- One command per independent item; check files one at a time.
- `if …; then …; else …; fi`, never `a && { …; false; } || b`.
- Verify independently of the tool being verified.
- Interactive uninstallers: let them prompt.
- Capture before grepping for display: `out="$(cmd 2>&1)"; rc=$?`; empty → `echo "${out:-none}"`.
- `grep` in guards, `rg` interactively.
- Scripted edits: line number + exact line match (guarded `awk`, count check in `END`), stage, show diff.
- In-place rewrite: `"$f.new"` then `command cat "$f.new" > "$f"; rm "$f.new"` (keeps mode).
- **(migration-era)** Live Stow file change: test staged file through the live symlink (tmux: headless session + `source-file`).

---

## 8. Gotchas (full list)

### Nix / Home Manager
- Flakes only see Git-tracked files; "Git tree is dirty" is normal with untracked files.
- A `tests/apply.sh` run that **pulls** a change to `apply.sh` still runs the old script (bash already loaded it). Its checks are the old ones for that run; run it again, or check the new thing by hand.
- HM skips an existing file whose content is identical to the new one (warning only, no backup); a differing one becomes `<file>.backup` with `-b backup`.
- `mkOutOfStoreSymlink` links (`~/.claude/*` → `claude/`): writes go through into the repo; Claude Code writes in place, so the link survives (tested with `claude plugin disable/enable`).
- Two modules setting `programs.zsh.initContent` are **merged**.
- Replacing a folder link (`~/.config/<tool>` → repo, from `config-links.nix`) with HM files *inside* that folder (`programs.<tool>.settings`): `rm` the link by hand right before `apply.sh`. HM checks and links the new file **through** the old link: the collision check sees the repo file, and with `-b backup` it would move the tracked repo file to `.backup`. Its cleanup never removes the old link either (the path still exists in the new generation, as a directory). (HM `modules/files/check-link-targets.sh`).
- atuin recreates a missing `~/.config/atuin/config.toml` (its defaults) on the next shell command. If that happens before HM links the folder, HM moves it to `~/.config/atuin.backup`; `tests/apply.sh` scans `~`, `~/.claude` and `~/.config` (depth 3, following a `~/.config` symlink) for backups.
- `config-links.nix` links are two hops: `~/.config/<name>` → `…-home-manager-files/.config/<name>` → `~/dotfiles/…`. Check them with `readlink -f`; plain `readlink` shows only the `/nix/store` hop.
- `atuin doctor` run right after `pkill -f 'atuin daemon'` can print `database schema is locked: main` (the daemon still releasing the DB). Rerun it; clean the second time.
- HM `programs.zsh` installs Nix `zsh-5.9.2` everywhere; first on PATH on Linux. Login shell stays system zsh.
- Nix-built zsh `.so` modules can't load into system zsh on Linux (glibc) → fzf-tab without `share/fzf-tab/modules`.
- The `home-manager` script sets its own PATH (line 4: coreutils, findutils, gnused, jq, inetutils…) → its `hostname` is inetutils. macOS: `-f`/`-s` lowercase; Linux: case kept. Mac `-f` can return a VPN-assigned name (never use).
- Verify automatic choices by making the fallback impossible.
- `home-manager -v` mentions "…libgpg-error…": grep `^error`.
- `mv` keeps mtime; HM `-b backup` renames → diff backup lists instead of `find -newer`.
- HM 26.11-pre on the Mac.

### Shell
- `exec zsh` keeps the old env; tmux panes inherit the tmux server's env. `env -i` drops `LANG` (oh-my-posh shows only `❯`) → pass `LANG="$LANG"`.
- Removing a binary breaks the prompt in older shells (oh-my-posh embeds its full path). Open a new session.
- PATH order Linux: `~/.nix-profile/bin` before `~/.cargo/bin`, `~/.local/bin`, `/usr/bin`. Mac: Nix, then brew, then `/usr/bin` (since `a7fe5cf`; brew used to come first).
- **Mac + tmux PATH:** tmux passes `__ETC_PROFILE_NIX_SOURCED=1` on, so `/etc/zshrc` skips the Nix hook, and `path_helper` (`/etc/zprofile`) moves `/usr/bin` ahead of the inherited Nix entry: Apple's `ruby`/`git` won inside tmux only. `zsh/hosts/mac/05-paths.zsh` re-prepends Nix; `tests/apply.sh` checks it in a tmux-like clean shell.
- Ubuntu `/etc/zsh/zshrc` runs compinit unless `skip_global_compinit=1` (also WSL).
- **Nix installer only patches shell rc files whose folder exists** → install zsh first. `--reset-zcompdump` alone won't fix it.
- **macOS updates replace `/etc/zshrc`** (27.0.1: no `nix` on PATH, `NIX_PROFILES` empty; `/etc/bashrc` kept its block).
- **macOS Private Wi-Fi makes `hostname` generic** (`Mac`) when `HostName` is unset → pin it.
- bash caches command paths: `hash -r`.
- `compinit -C` reuses `~/.zcompdump` up to 24 h → delete after fpath changes.
- OMZ plugins call `compdef`, which only exists after compinit.
- eza ≥ 0.18: bare `--icons` swallows the next argument → `--icons=auto|always`. `ls` aliased to eza: errors look like `(os error 2)`.
- `fzf --zsh` binds Ctrl-R; atuin init after it. fzf ≥ 0.48.
- zsh: unmatched globs error before the command runs → `(N)` qualifier; `find~/path` missing space; use `"$HOME/…"`. `echo "-"` prints nothing → `print -r -- -`.
- zsh doesn't read `~/.profile`. bash login reads the first of `~/.bash_profile`, `~/.bash_login`, `~/.profile` → handle together.
- macOS `grep -s` hides "no such file" but still exits 2 → check files one at a time.
- `… | sort | uniq -c || echo none` never prints `none`.

### Git
- `git stash pop` with conflict keeps the stash; `--ours` = branch, `--theirs` = stash. Merges can duplicate blocks.
- `.gitignore` mid-slash patterns are root-anchored (use `**/`); never affects tracked files.
- Git doesn't track empty folders.
- `git status` collapses untracked folders → `--untracked-files=all`.
- `git pull` refuses to overwrite untracked files with newly tracked ones.
- When a pull turns a tracked folder into a symlink, **ignored** files inside it are deleted silently (pull test 2026-10-08: `lazy-lock.json` in `*/.config/nvim`). Untracked, non-ignored files should make the pull refuse instead (git's rule; not tested here).
- Tracked `nvim/lazy-lock.json` on a machine with old plugins: the first `nvim` start installs a missing plugin and rewrites `nvim/lazy-lock.json` from the commits already installed, so a later `:Lazy restore` does nothing (it reads the rewritten lock). Fix: `git restore nvim/lazy-lock.json`, start `nvim` again (nothing missing now, so no rewrite), `:Lazy restore`.
- Pager truncates pasted output → `git --no-pager`.
- With `programs.git`, `~/.config/git/config` is a read-only `/nix/store` link. Once `~/.gitconfig` is gone, `git config --global …` fails (it writes to the XDG file): change `programs.git.settings` in `home.nix` instead. While `~/.gitconfig` exists, `git config --global --list` shows only that file (seen on the Mac, git 2.55), so move it away before checking the new config.

### Platform
- Linux `apt autoremove` can list `unzip`/`zip` (auto-installed, e.g. with an old apt nvim toolchain). Nix doesn't install them and Mason needs `unzip`: `sudo apt-mark manual unzip zip` first.
- Proxmox: etckeeper auto-commits `/etc` before apt.
- WSL: `wsl.conf` needs `wsl --shutdown` as the same Windows user (an elevated PowerShell may run as another Windows user with no distros); check `uptime -s` vs file mtime. With `appendWindowsPath=false`, full paths to Windows tools.
- WezTerm: config is `wezterm/wezterm.lua` (Mac via `~/.config/wezterm` link; Windows via the `windows-files.nix` copy, which auto-reloads after each switch). Check a change without the GUI: `wezterm --config-file ~/.config/wezterm/wezterm.lua show-keys` / `ls-fonts --text a` (errors go to stderr). New tabs inherit the pane's folder; `default_cwd = '~'` on `wsl_domains`; paste `Ctrl+Shift+V`; `window_padding` insets the tmux bar too.
- tmux: plugins from `prefix I` need `tmux kill-server` (tpm era, before 7.2). tmux-yank `@override_copy_command`; OSC 52 needs `tr -d "\n"`.
- WSL 2 + WezTerm: OSC 52 never reaches the Windows clipboard (ConPTY's conhost consumes it; the ConPTY-free mux route is WSL 1 only). Copy via `clip.exe` fed **UTF-16LE without BOM** (`iconv -f UTF-8 -t UTF-16LE`): UTF-8 garbles non-ASCII, a BOM stays in the clipboard as U+FEFF.
- Claude Code on WSL copies (and reads pasted images) with `powershell.exe` looked up on PATH; with `appendWindowsPath=false` it shows "copied N characters" and copies nothing. Fullscreen keeps the selection highlighted after copying (by design, `copySelectionNoClear`, 2.1.250–2.1.296).
- Claude Code fullscreen never clears its selection after copy-on-select; the tmux `pane-set-clipboard` hook (core `tmux/tmux.conf`) sends F12 (`selection:clear` in `claude/keybindings.json`) to clear it. Match `*claude*`: on macOS, Nix-wrapped tools show in `#{pane_current_command}` as `.NAME-wrapped` (`.claude-wrapped`), so an exact `claude` match never fired (`54b3698`).
- WezTerm on Windows (until 2026-10-13 a stub loading the repo file over `\\wsl.localhost`): if WSL was stopped the share was missing and the stub's fallback was used, opening tabs in the Windows home folder. The copy from `windows-files.nix` needs no WSL at start; its `wsl_domains` start WSL when a tab opens.
- WezTerm on Windows draws an opaque background with the default WebGpu front end (wezterm #8148): `front_end = 'OpenGL'`. On NVIDIA, OpenGL also needs NVIDIA Control Panel → Manage 3D Settings → Program Settings → `wezterm-gui.exe` → OpenGL GDI compatibility = Prefer compatible (wezterm #7594). Without it, windows started from Start/CLI are opaque, but Ctrl+Shift+N windows are not.
- Transparency tests under GlazeWM: `other_windows.transparency` makes every window that loses focus `WS_EX_LAYERED` for good (one alpha for the whole window, so a transparent background shows opaque). Test on a fresh window with GlazeWM paused (Alt+Shift+P), one test window at a time.
- WezTerm `window_decorations = 'NONE'` has no resize frame, and GlazeWM floats any window it can't resize, so the WezTerm rule needs `set-tiling`. GlazeWM `toggle_workspace_on_refocus: true` also applies to `move --workspace X`: a window already on X goes to the previous workspace. Rules that must land on X go through a helper workspace (`12`) first.
- Windows-side copies (`windows-files.nix`): an edit to `wezterm/wezterm.lua` changes nothing on Windows until `apply.sh`. For a quick test, use `wezterm-gui.exe --config key=\"value\"` (from Win+R or cmd, Lua strings need `\"`; `'` and plain `"` are stripped).
- HM activation runs with its own short PATH (coreutils, diffutils, …): no Windows dirs, so call a `.exe` from `home.activation` by full path, from a `/mnt/c` working directory (`windows-files.nix`).
- `/mnt/c` (drvfs, no `metadata` option) ignores file modes: `install -m644` succeeds and the file still shows `rwxrwxrwx`.
- A fresh Ubuntu has no `cc` or `unzip`: treesitter parsers and Mason installs fail. Both come from Nix on Linux (`01cbb03`).
- tmux-yank with no override and no pbcopy/clip.exe/wl-copy/xsel/xclip on PATH rebinds copy-mode `y` to "Error! tmux-yank dependencies not installed!" (seen with Windows PATH off).
- tmux loads **every** default config that exists (`~/.tmux.conf` and `~/.config/tmux/tmux.conf`), despite the man page's "or". `#{config_files}` lists every path tried, **including missing ones** (`/etc/tmux.conf` too): check which exist with `ls`.
- After a switch, an old zsh still has `tmux` hashed to the old path (`hash -r` or a new shell), even with `~/.nix-profile/bin` first on PATH. `rehash` may not be enough in a pre-switch login shell; `/usr/bin/tmux kill-server; exec zsh -l` was.
- `tmux -V` prints the **client** version. The running server's is `tmux display -p '#{version}'`; check that after a `kill-server`.
- tmux after the 7.2 switch: a running server keeps its old binary and old config (tested: Nix 3.7c client attaches to an apt 3.4 server fine). New config and version only after `tmux kill-server` (ends all sessions).
- nixpkgs `tmuxPlugins` can lag upstream by years: before switching, compare each against the tpm checkout (`git log` since the nixpkgs date). floax 2024-07 hardcodes session `scratch` (pinned with `overrideAttrs` + `fetchFromGitHub` in `tmux.nix`); resurrect 2022 defaults to `~/.tmux/resurrect` (tpm clones used `~/.local/share/tmux/resurrect`; core `@resurrect-dir` pins that, `bf3653b`).
- dracula `custom:<x>` runs `<plugin>/scripts/<x>`: with a `/nix/store` plugin the script must be inside the plugin (`tmux.nix` override).
- floax (2024-07 and pinned `133f526`) logs six `unknown variable: FLOAX_*` lines in `show-messages` on every load (its `utils.sh` reads them before `floax.tmux` sets them). Harmless upstream noise, not a config error.
- tmux tests: `-f` without `-L` joins the live server. `run-shell` blocks while a `display-popup` is open (use `-b`). Without an attached client, `display -p` (no `-t`) resolves to the most recent session, so plugin branch logic (floax) misfires.
- floax sets `status off` only on a session it creates itself. A `floax` session restored by resurrect/continuum keeps the status bar; the `session-created` hook in core `tmux/tmux.conf` (`6be9e45`) covers it. The hook hardcodes `floax`: keep it in step with `@floax-session-name`. It only fires on creation, so an already-running session needs `tmux set -t floax status off` once (or `kill-server`).
- `rustup self uninstall` prompts (y/N); docs don't list edited profile files.
- WSL: `gh auth login` can't open a browser (`xdg-open,…,wslview: executable file not found`). Open `https://github.com/login/device` on Windows and type the code; login still completes.
- Windows env vars (`[Environment]::SetEnvironmentVariable(…, 'User')`): a program reads them only at start, from its launcher's environment. Explorer (Start menu) picks up the change; an already-running launcher such as the PowerToys Command Palette doesn't, so YASB started from it still had no `YASB_WEATHER_API_KEY` (log: `API key or location is missing`). Restart the program from the Start menu, or restart the launcher first. Check the parent with `Get-CimInstance Win32_Process`.

### Paste hygiene
- Clear the line (`Ctrl-U`) before pasting (glued paste once created a file `1cd`).

---

## 9. Homebrew (Mac)

- Brew = GUI casks + CLI formulae not on Nix. Nix'd CLI tools are **not** in brew. Casks stay in brew long-term.
- **Read-only queries:** prefix `HOMEBREW_NO_AUTO_UPDATE=1`.
- **Uninstall:** `HOMEBREW_NO_AUTOREMOVE=1 brew uninstall …` → review `brew autoremove --dry-run` → `brew autoremove`. Then `ls -la` the binary path: `brew uninstall` only removes brew's own symlinks (real files survive).
- **Brewfile edits:** regenerate with `brew bundle dump --file=/tmp/Brewfile.candidate --force --no-vscode --no-go --no-cargo --no-uv --no-npm`, or `brew bundle add --file=mac/brewfiles/Brewfile [--cask|--tap] <name>`. Don't hand-type tap-qualified names.
- **Drift:** read `tests/apply.sh`'s drift section (`DRIFT installed, not in Brewfile` / `DRIFT in Brewfile, not installed` / `none`); act by hand.
- **Never:** `brew bundle cleanup` (prompts, uninstalls, resets trust store); `brew untap --force` (uninstalls the tap's packages); uninstalling a renamed cask's old name (`eloston-chromium → ungoogled-chromium`, `logi-options-plus → logi-options+`).
- **Tap trust (Homebrew 7):** untrusted third-party tap formulae vanish from `brew leaves`, `brew info --installed`, `brew bundle dump`; their casks show `tap: null`; `untap`/`info` refuse. Multi-tap `brew untap` aborts at the first error. `brew trust <tap>` / `brew untrust <tap>`; list in `~/.homebrew/trust.json` (or `$XDG_CONFIG_HOME/homebrew/trust.json`). Trusting lets brew run the tap's Ruby.
- Kept taps (trusted): `nikitabobko/tap` (aerospace), `smittytone/smittytone` (pdfmaker).
- `brew bundle dump` with trusted taps writes fully qualified names (`cask "nikitabobko/tap/aerospace"`) and `trusted: true`.
- Cask uninstall removes helpers/daemons even if the `.app` is gone.
- Empty Cellar folder shows as a version-less entry in `brew list --versions` → `rmdir`.
- **True installed formulae and taps (independent of trust):**
  ```sh
  for r in /opt/homebrew/Cellar/*/*/INSTALL_RECEIPT.json; do t="$(jq -r '.source.tap // "unknown"' "$r")"; [[ $t != homebrew/core ]] && echo "$t  ${${r:h:h}:t}"; done | sort -u
  ```
