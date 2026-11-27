{ pkgs, lib, host, ... }:
let
  # dracula runs `custom:<x>` as <plugin>/scripts/<x>, so our widget goes inside the plugin.
  draculaWithTodo = pkgs.tmuxPlugins.dracula.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      install -m755 ${./tmux/scripts/dracula-todo.sh} $target/scripts/dracula-todo.sh
    '';
  });

  # nixpkgs' floax (2024-07) ignores @floax-session-name and hardcodes "scratch",
  # the session the `"` popup uses: pin the commit tpm had installed.
  floax = pkgs.tmuxPlugins.tmux-floax.overrideAttrs (_: {
    version = "0-unstable-2026-02-24";
    src = pkgs.fetchFromGitHub {
      owner = "omerxx";
      repo = "tmux-floax";
      rev = "133f526793d90d2caa323c47687dd5544a2c704b";
      hash = "sha256-9Hb9dn2qHF6KcIhtogvycX3Z0MoQrLPLCzZXtjGlPHw=";
    };
  });

  # Same order tpm used. Loaded last, after all @options are set.
  plugins = with pkgs.tmuxPlugins; [
    sensible vim-tmux-navigator yank resurrect continuum
    draculaWithTodo fingers floax
  ];
in {
  home.packages = [ pkgs.tmux ];

  # ~/.tmux.conf, not ~/.config/tmux/tmux.conf (Stow-linked into the repo until 7.6).
  # tmux loads *every* default config that exists, so no Stow tmux.conf may remain.
  # A missing tmux/hosts/<host>.conf fails the build on purpose.
  home.file.".tmux.conf".text = lib.concatStringsSep "\n" ([
    (builtins.readFile ./tmux/tmux.conf)
    (builtins.readFile (./tmux/hosts + "/${host}.conf"))
    "# plugins (nixpkgs tmuxPlugins, pinned by flake.lock)"
  ] ++ map (p: "run-shell ${p.rtp}") plugins) + "\n";
}
