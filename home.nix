{ pkgs, lib, config, host, ... }: {
  home.stateVersion = "25.11";         # set once, never change it
  programs.home-manager.enable = true;

  programs.atuin = {
    enable = true;
    # Shell init lives in zsh/conf.d/50-history.zsh, after fzf (40), so atuin owns Ctrl-R.
    enableZshIntegration = false;
    # 7.5: one shared config (was mac/.config/atuin, wsl/…, linux-serv/… config.toml).
    # Only where ~/.config is unstowed; elsewhere the Stow config.toml stays live.
    # No daemon, `fuzzy` everywhere, [ai] off: private DECISIONS.md.
    settings = lib.mkIf config.dotfiles.configUnstowed {
      dialect = "uk";
      search_mode = "fuzzy";
      enter_accept = true;
      sync.records = true;
      tmux = {
        enabled = true;
        width = "80%";
        height = "60%";
      };
    };
  };
  
  # zoxide: binary from Nix; init stays in zsh/conf.d/80-integrations.zsh (guarded)
  programs.zoxide = {
    enable = true;
    enableZshIntegration = false;
  };

  # git config: replaces the hand-made ~/.gitconfig (same values, delete it after the switch).
  # Writes ~/.config/git/config (read-only, /nix/store), so only where ~/.config is unstowed.
  # ~/.config/git/ignore stays machine state (7.6 triage): `ignores` is left empty.
  programs.git = {
    enable = config.dotfiles.configUnstowed;
    package = null;   # binary stays in home.packages, so every machine has git
    settings = {
      user.name = "Ronan Mc Laughlin";
      user.email = "6929209+ronarwithsonar@users.noreply.github.com";
      init.defaultBranch = "master";
      core.autocrlf = "input";
      core.editor = "vim";
    };
  };

  # Claude Code config: writable links into the repo (not /nix/store), so changes
  # made from inside Claude (/config, plugin enable) land in claude/ as a git diff.
  home.file = let
    repo = name: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/claude/${name}";
  in {
    ".claude/settings.json".source = repo "settings.json";
    ".claude/keybindings.json".source = repo "keybindings.json";
    ".claude/output-styles".source = repo "output-styles";
  };

  home.packages = with pkgs; [
    ripgrep jq fzf eza bat oh-my-posh
    fd tlrc htop fastfetch git todo-txt-cli   # 7.1: from brew; tlrc provides `tldr`
    claude-code                               # unfree: allowed in flake.nix
    lazygit                                   # 7.4: binary only; Stow config.yml is empty
    gh                                        # GitHub CLI: mattpocock skills use it (docs/agents/issue-tracker.md)
    # 7.3: nvim + toolchain; versioned attrs, the plain ones lag (nodejs = 24, ruby = 3.4).
    # luarocks built for lua5_5 (plain `luarocks` targets Lua 5.2), as brew's did.
    neovim nodejs_26 ruby_4_0 lua5_5 lua5_5.pkgs.luarocks stylua tree-sitter
    # zsh plugins: sourced from ~/.nix-profile/share in zsh/conf.d (order matters there)
    zsh-completions zsh-autosuggestions zsh-syntax-highlighting
    # fzf-tab without its compiled module: a Nix-built .so can't load into the
    # system zsh on Linux (glibc mismatch), so fzf-tab uses its pure-zsh code.
    (zsh-fzf-tab.overrideAttrs (old: {
      postFixup = (old.postFixup or "") + ''
        rm -rf $out/share/fzf-tab/modules
      '';
    }))
  ] ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
    # Mac only. opencode: server uses its own installer in ~/.opencode/bin.
    pngpaste immich-go bitwarden-cli pandoc opencode
  ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    # Linux only (Mac: Apple's clang + unzip). nvim-treesitter compiles parsers with cc;
    # Mason unpacks tools with unzip. A fresh Ubuntu (Daisy-PC) has neither.
    gcc unzip
  ] ++ lib.optionals (lib.elem host [ "mac" "gaming" ]) [
    # Mermaid diagrams in nvim (snacks.nvim `image`): mmdc renders, magick converts.
    # Only the machines with a graphical terminal (WezTerm); mermaid-cli pulls in Chromium (~300 MB).
    mermaid-cli imagemagick
  ];
  # tmux (binary, config, plugins): tmux.nix
}
