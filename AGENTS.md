# AGENTS.md

Instructions for AI coding agents working in this repo (`ronarwithsonar/dotfiles`, public).
Humans: see `docs/MAINTENANCE.md`.

## What this repo is

Personal dotfiles for several machines, being migrated from **GNU Stow** to **Nix + Home Manager (standalone, flakes)**.
- Branch **`nix`** = the Nix setup (work happens here). Branch **`master`** = old Stow setup, retired at step 10. **Never push to or merge into `master`** unless told to.

## Docs: read only what you need

This file is all you get by default. Docs live in two places; read only the section you need.
- **Public, in this repo:** `docs/MAINTENANCE.md` (concepts, architecture, recipes, the full gotcha list) and `docs/agents/`.
- **Private:** machine status, per-machine details, decisions and history are in `~/dotfiles-private/docs/`, a clone of the private repo `ronarwithsonar/dotfiles-private` (docs map: its `HANDOVER.md` §0). Status and next step → `HANDOVER.md` §2–3 · a machine → `MACHINES.md` · why → `DECISIONS.md`. If the folder is missing, ask the owner. Never copy private docs into this repo.
- Before changing anything on a machine you haven't seen in this session, ask the owner to run `tests/inventory.sh` (read-only) and paste the output.
- End of session: propose doc updates as diffs, following the "update when" table in the private `HANDOVER.md` §0. Private-doc commits go to `dotfiles-private`, never here.

## Living document

When you make a mistake that a rule here would have prevented, add a short rule (≤2 lines) to the matching section in the same change. Long explanations go in `docs/MAINTENANCE.md` §8 (gotchas).

## The owner

The owner is **new to Nix**. Explain Nix concepts briefly when they come up. Work **one small step at a time** and wait for him to paste command output before continuing. State a confidence %. Ask when < 70% sure. For a common problem (clipboard, terminal, WSL), search for the established fix and cite it before proposing your own. Say whether code **replaces** or is **added to** existing content.

## Layout (short)

- `flake.nix` — `machines` attrset (`mac`, `server`, `ubuntu-server`, `gaming`); outputs exposed as short name **and** `user@hostname`. HM auto-picks by `user@hostname`.
- `home.nix` — shared packages; `programs.atuin`/`programs.zoxide` with zsh integration **off**.
- `common.nix` — builds `~/.zshrc` from `zsh/conf.d/*.zsh` + `zsh/hosts/<host>/*.zsh`, **sorted by filename**.
- `zsh/conf.d/` core (every machine) · `zsh/hosts/<host>/` host-only (`gaming` has no folder, so it gets core only) · `zsh/functions/` autoloaded.
- `tmux.nix` — tmux binary + `~/.tmux.conf` = `tmux/tmux.conf` (core) + `tmux/hosts/<host>.conf` (required for every machine) + `run-shell` per nixpkgs plugin. No tpm. Never add a `*/.config/tmux/tmux.conf`: tmux loads it **as well**, after `~/.tmux.conf`.
- `tests/apply.sh` — the only supported way to apply: pull + switch + checks; prints `OK: …` or `STOPPED: …`.
- `tests/inventory.sh` — read-only machine inventory; run first, paste output.
- `tests/catchup.sh` — any machine: fetch; if `origin/nix` moved, run `tests/apply.sh` with its hash.
- `tests/update.sh [input]` — Mac only: `nix flake update`, eval every machine, build Mac, show changes, commit `flake.lock` (no push). Recipe: `docs/MAINTENANCE.md` §5.
- `docs/MAINTENANCE.md` — recipes and gotchas · `docs/agents/` = config for the mattpocock skills. Machine docs are private (see "Docs").
- `config-links.nix` — per-host `xdg.configFile` links (`mkOutOfStoreSymlink`, writable) from a real `~/.config` into the repo (7.6). Only hosts listed there; the others keep the Stow symlink. Also defines `dotfiles.configUnstowed` (true for listed hosts).
- `windows-files.nix` — Windows-side files (`CONTEXT.md`): **copied** (not linked) to `/mnt/c/Users/<windowsUser>/` on each switch; `windowsUser` is set per machine in `flake.nix`. `shared` goes to every host with `windowsUser` (file stays in its tool folder, e.g. `wezterm/wezterm.lua`); `perHost` files live in `<tool>/hosts/<host>/` (e.g. `glazewm/hosts/gaming/`). Edit the repo copy: a Windows-side edit stops the switch.
- `mac/`, `wsl/`, `linux-serv/` — Stow packages. **Still the live config source** on every machine: through the whole-`~/.config` Stow symlink until that machine's 7.6, then through `config-links.nix`. Editing a file there changes the running tool immediately.
- `mac/brewfiles/Brewfile` — Mac casks + formulae not on Nix.
- `wezterm/` — the one WezTerm config (`wezterm.lua`, Mac + Windows via `target_triple`). Mac: `~/.config/wezterm` link. Windows: `%USERPROFILE%\.wezterm.lua` = copy of `wezterm.lua` made by `windows-files.nix` on each switch (auto-reloads; edit the repo file, never the copy).
- `claude/` — Claude Code `settings.json` + `output-styles/`, linked writable into `~/.claude` on every machine (`home.nix`). Commit diffs Claude makes there; never add `~/.claude.json` or other `~/.claude` state.
- `nvim/` — the one Neovim config for every machine. `{mac,wsl,linux-serv}/.config/nvim` are git symlinks to it, so `~/.config/nvim` resolves here. It has its own `AGENTS.md`; read it before editing nvim. `nvim/lazy-lock.json` is tracked: `:Lazy update`/`sync`/`clean` only on the Mac (elsewhere `:Lazy restore`), or `apply.sh` stops on a dirty tree.
- `mac/AGENTS.md`, `wsl/AGENTS.md`, `linux-serv/AGENTS.md` (+ their `README.md`/`STOW_GUIDE.md`) are **stale Stow-era copies**. Ignore them; cleanup in step 10.
- `mac/.config/opencode/` and `mac/.config/raycast/` are vendored tool output, not repo code. Don't hand-edit.

## Hard rules

1. **Never `git add .` / `git add -A`** (and never use the `gacp` function here). Stage specific paths. The `~/.config` symlink drops untracked machine files into the repo (`*/.config/nix/nix.conf`, `*/.config/git/`, `atuin-receipt.json`, `opencode/`, `.claude/`, …) — **never commit those**.
2. **Flakes only see Git-tracked files:** `git add` new files before `nix build`/`nix eval`.
3. **Never run `home-manager switch --flake .#<name>`** with an explicit name; use `tests/apply.sh` (it relies on auto-pick; a wrong name once applied the wrong config).
4. **Never** run `brew bundle cleanup`, `brew untap --force`, or uninstall a renamed cask's old name. Prefix read-only brew commands with `HOMEBREW_NO_AUTO_UPDATE=1`.
5. **Check official docs before writing any command that deletes or uninstalls.**
6. **Don't edit generated files** (`~/.zshrc`, `~/.zshenv`, `~/.zprofile` → `/nix/store`). Edit `zsh/`.
7. Host files in `zsh/hosts/<host>/` **must not reuse a core filename**.
8. On a machine whose `~/.config` is still the Stow symlink (not listed in `config-links.nix`), don't set HM options that write into `~/.config` (`settings`, `theme`, `config`, `xdg.configFile`). Check: `nix eval .#homeConfigurations.<name>.config.xdg.configFile --apply builtins.attrNames` (Linux always shows HM's own `environment.d/…` and `systemd/user/tray.target`). Gate such options with `lib.mkIf config.dotfiles.configUnstowed` (set in `config-links.nix`).
9. When renaming or deleting something, `git grep` this file and `CLAUDE.md` in the same change.
10. Don't "fix" deliberate per-machine differences (private `MACHINES.md` §5): system zsh as login shell, tmux prefix `C-a` on server, per-machine floax colours, Mac lowercase hostname.
11. Ask before anything hard to undo: `stow --adopt`/`--delete`, editing `.stow-local-ignore`, force-push, deleting a machine or package.
12. Repo is public: never commit IPs, FQDNs, Tailscale names, keys/tokens, or employer details; secrets live outside the repo (env vars).
13. Never push the `private` remote's history or old local branches (`master`, …) to `origin`: the public repo holds only `nix` (rulesets block other branches and tags).

## Conventions

- **Core vs host:** guarded by "tool exists" → `zsh/conf.d/`; unguarded or machine-specific → `zsh/hosts/<host>/`.
- zsh filenames are `NN-name.zsh`. The number sets load order, and host files fill the gaps between core numbers (`05-paths`, `61-docker`, `62-brew`, `65-tmux`). The table of what each core file does is in `docs/MAINTENANCE.md` §2.
- `zsh/functions/` files: one function per file, named after the function, and added to the `autoload` line in `20-functions.zsh`. Avoid generic names, which can shadow zsh internals.
- Tools whose init order matters: install via Nix with zsh integration off, add a guarded init line in the right numbered file.
- Prefer `home.packages` over `programs.<tool>` when the module only adds aliases/config. Before adopting a module: list options, check the locked version, read `home-manager news`.
- Test a new binary version against the real config/data before switching (major jumps **and** downgrades).
- Keep each tool's native config format (`.toml`, `.conf`, `.lua`, `.yml`). Don't convert it into Nix attrsets until that tool's step 7 migration.
- Scripted edits match line number + exact contents; in-place rewrites keep file mode (`command cat "$f.new" > "$f"`; `cat` is aliased to `bat`).
- Moving config lines: copy them from the source file (`cp`/`awk`), don't retype. Retyping silently dropped Nerd Font glyphs; check with a sorted-line `diff` against the old file.
- Guards: `if …; then …; else …; fi`; stop on **any** surprise; one command per independent item.
- `git --no-pager` in commands whose output will be pasted.
- Commands for the owner: copy-pasteable, with expected output and a stop condition; multi-machine blocks start with `echo "== $(hostname)"`.
- No `cd DIR && …` in owner commands: the interactive `cd` hook can return non-zero and stop the chain. Use `git -C DIR` and run scripts by path (`~/dotfiles/tests/apply.sh`; the scripts `cd` themselves).
- No `<placeholder>` in runnable commands (zsh parses `<`/`>` as redirection): fill in the real value, or use a bare `NEWHASH` and say to replace it.
- Chain dependent owner steps with `&&` (a failed merge must not let an uninstall run). Merge by commit hash, not a branch name that may only exist on `origin`.

## Dependencies

- A new tool goes into `home.packages` in `home.nix` (from nixpkgs-unstable, pinned by `flake.lock`). Only Mac GUI apps and formulae that aren't on Nix go into `mac/brewfiles/Brewfile`. Recipe: `docs/MAINTENANCE.md` §5 "Add a CLI tool".
- Prefer a tool that's already installed over a new one doing the same job. Only add widely used, actively maintained packages.
- Name every new package or plugin in your reply. Never slip one into an unrelated change.
- zsh plugins come from Nix and are sourced in `40-widgets.zsh`. zinit and Oh My Zsh were removed (private `DECISIONS.md`), so don't add them back.

## Workflow and static checks

There is no unit-test framework, linter config, or CI for the Nix side. The `stylua.yml` under `nvim/.github/` is vendored kickstart boilerplate and won't run here. The checks:
- Nix: if it evaluates and builds, it passes (commands below). There is no `nix flake check`/formatter set up in the repo.
- Shell: no `shellcheck` in the repo or Brewfile. Review `tests/*.sh` and `zsh/` changes by hand. `tests/*.sh` must stay bash 3.2-compatible (macOS).
- nvim only: `stylua --check .` from `nvim/` (not installed by this repo).
- New real logic (a script, a zsh function), not just config: write the failing check first (a guard in `tests/apply.sh` or a clean-shell assertion), make it pass, then refactor.

## Rolling out to machines

- Finish each step on the Mac first; other machines catch up later, several steps at once (private `DECISIONS.md`).
- A lagging machine changes only through `tests/apply.sh` (pull + switch together), usually via `tests/catchup.sh` (fetch, list new commits, run `apply.sh` with the `origin/nix` hash; no-op when up to date). Never a bare `git pull` there: Stow-live files change on pull.
- A catch-up is done only when **every** item in the private `MACHINES.md` §1 "Needs" is checked, not when `apply.sh` prints `OK:`.
- `apply.sh` always goes to the `origin/nix` head, so the private `MACHINES.md` §1 "Needs" lists every manual step a machine still owes, in order.
- "After all four" cleanups wait until every machine has applied. Repo-structure changes (deletions, dir → link) get a pull test in a scratch clone before push.
- The Mac can't build Linux: `nix eval` each machine's `activationPackage.outPath` before committing; the real build happens at its `apply.sh`.

## Verify before claiming done

```sh
# Build without activating (same-platform only; Mac can't build x86_64-linux)
nix build .#homeConfigurations.<name>.activationPackage --no-link --print-out-paths
# Cross-platform inspection
nix eval --raw .#homeConfigurations.<name>.config.programs.zsh.initContent
# Refactor = no-op? Compare before/after
nix eval --raw .#homeConfigurations.<name>.activationPackage.outPath
# Applied machine matches repo?
readlink -f ~/.local/state/nix/profiles/home-manager
# Apply (after a local commit; refuses a dirty tree)
tests/apply.sh [expected-commit-prefix] [--reset-zcompdump]
```
The `apply.sh` hash must be the **final** head of `nix` (after any docs commits), or it stops with `HEAD is …, expected …`.
`zsh -ic` checks get the fastfetch banner on stdout: filter (`grep '^/'`) before `sort | uniq -d`.
Shell checks must use a **clean shell** (`env -i HOME="$HOME" USER="$USER" TERM="$TERM" LANG="$LANG" zsh -il`), never `exec zsh`.
Evaluate every machine your change can reach, not just the Mac. A change in `zsh/conf.d/` or `home.nix` affects all four.

## Testing like a real user

`tests/apply.sh` is the end-to-end test. It runs a real switch and then clean-shell checks: no stderr at startup, `~/.zshrc` points into `/nix/store`, Tab runs fzf-tab, eza completion works, and the brew drift check on the Mac. A change is done only when it reports `OK:` on each affected machine.
Run `apply.sh` from a real terminal: without a TTY its clean-shell check fails with `can't change option: zle` (a false `STOPPED`).

Tool configs (tmux, nvim, …) aren't covered by `apply.sh`. Reload the tool and check that it starts clean. For tmux, never use live sessions. Start a throwaway server on its own socket instead (with the Nix tmux first on `PATH`, since plugins call `tmux`). On a live server, `tmux -V` is only the client: use `tmux display -p '#{version}'`. Check `tmux -L tmux-test display -p '#{version} #{config_files}'`: the version is a fact; man pages and assumptions aren't. `config_files` lists every path tried, including missing ones: `ls` them.
```sh
tmux -L tmux-test -f ~/.tmux.conf new-session -d -s test -x 200 -y 50   # before a switch: <generation>/home-files/.tmux.conf
tmux -L tmux-test kill-server   # always pass -L: plain kill-server kills real sessions
```
TPM plugins aren't installed on that socket, and popups need an attached client. Run a positive control (flip the option and confirm the behaviour flips) so a misfiring branch can't give a false pass.
Filters on `#{pane_current_command}`: check the real name with `tmux list-panes` on each OS (macOS shows Nix-wrapped tools as `.NAME-wrapped`); match with `#{m:*NAME*,…}`.
Windows GUI checks: one test window at a time; confirm its state (process, layered, focused) before trusting what the owner sees. Before blaming a setting, `git log -S` when it changed.

## Shell startup performance

Shell startup time is the only performance concern. Don't add eager `eval "$(tool init)"` calls or heavy `source`s to `zsh/`. Measure before keeping anything (`docs/MAINTENANCE.md` §7). There's only one `compinit`, in `30-completion.zsh`; never add a second.

## Error handling

- Guard every init or source: `command -v tool`, `[[ -f file ]]`. A machine without the tool must start silently and correctly.
- Break loudly rather than behave silently wrong (`20-functions.zsh` header). `2>/dev/null || true` is only for "may legitimately not exist yet", never to hide a real failure.
- Scripts: `set -euo pipefail`, plus the `step`/`fail` helpers that print `STOPPED: <reason>` (see `tests/apply.sh`).

## Commits

- Small, one concern per commit, conventional-ish subject (`brew: …`, `tmux: …`, `flake: …`, `docs(mac): …`).
- Verify `git diff --cached --numstat` matches the intended files exactly.
- A Claude Code worktree branches from `origin`'s default branch (`master`): `git merge --ff-only nix` before the first edit.
- Changes to `tests/apply.sh`: commit locally, run it, push only after it passes. On other machines the run that pulls it still runs the old script: check the new thing by hand that time.

## Agent skills

### Issue tracker

Issues live in GitHub Issues for the private repo `ronarwithsonar/dotfiles-private` (issues are off on this public repo), via the `gh` CLI with `-R ronarwithsonar/dotfiles-private`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `CONTEXT.md` + `docs/adr/` at the repo root (created lazily), plus the private `DECISIONS.md`. See `docs/agents/domain.md`.
