# ~/.config links into the repo (step 7.6, one machine at a time).
# Each entry becomes ~/.config/<name> -> ~/dotfiles/<path>: a writable link into the
# repo (mkOutOfStoreSymlink), not a read-only /nix/store copy, so edits apply at once.
# A host listed here must have a real ~/.config directory (not the Stow symlink),
# or the switch stops with "would be clobbered". Hosts not listed keep Stow.
# Tools configured through HM settings (atuin) are not linked here: see home.nix.
{ config, lib, host, ... }:
let
  link = path: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/${path}";
  # linux-serv/ is shared by server and ubuntu-server.
  # Not linked: tmux (only tpm clones, untracked) and opencode (all untracked machine state).
  linuxServ = {
    "htop" = "linux-serv/.config/htop";
    "lazygit" = "linux-serv/.config/lazygit";
    "nvim" = "nvim";
    "ohmyposh" = "linux-serv/.config/ohmyposh";
    "todo" = "linux-serv/.config/todo";
  };
  perHost = {
    mac = {
      "aerospace" = "mac/.config/aerospace";
      "htop" = "mac/.config/htop";
      "karabiner" = "mac/.config/karabiner";
      "lazygit" = "mac/.config/lazygit";
      "nvim" = "nvim";
      "ohmyposh" = "mac/.config/ohmyposh";
      # Only this file is tracked; the rest of ~/.config/opencode is opencode's own state.
      "opencode/commands/init.md" = "mac/.config/opencode/commands/init.md";
      "todo" = "mac/.config/todo";
      "tmux" = "mac/.config/tmux";
      "wezterm" = "wezterm";
    };
    server = linuxServ;
    ubuntu-server = linuxServ;
    # Not linked: aerospace/karabiner (Mac apps, copied into wsl/), tmux (only tpm clones
    # besides scripts/dracula-todo.sh, which tmux.nix takes from tmux/scripts/).
    gaming = {
      "htop" = "wsl/.config/htop";
      "lazygit" = "wsl/.config/lazygit";
      "nvim" = "nvim";
      "ohmyposh" = "wsl/.config/ohmyposh";
      "todo" = "wsl/.config/todo";
    };
  };
in
{
  # True on hosts listed above: their ~/.config is a real directory, so HM options
  # that write into it (programs.<tool>.settings) are safe there (AGENTS.md rule 8).
  options.dotfiles.configUnstowed = lib.mkOption {
    type = lib.types.bool;
    readOnly = true;
    description = "~/.config is a real directory (step 7.6 done), not the Stow symlink.";
  };

  config.dotfiles.configUnstowed = perHost ? ${host};

  config.xdg.configFile = lib.mapAttrs (_: path: { source = link path; }) (perHost.${host} or { });
}
