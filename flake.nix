{
  description = "Ronan's dotfiles";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";  # use the same nixpkgs, not a second copy
    };
  };
  outputs = { nixpkgs, home-manager, ... }:
    let
      lib = nixpkgs.lib;

      # one function, called once per machine
      mkHome = { system, host, username, homeDirectory, windowsUser ? null }:
        home-manager.lib.homeManagerConfiguration {
          # Unfree packages are refused by default; allow only the ones named here.
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [ "claude-code" ];
          };
          extraSpecialArgs = { inherit host windowsUser; };
          modules = [
            ./home.nix
            ./common.nix
            ./tmux.nix
            ./config-links.nix
            ./windows-files.nix
            { home.username = username; home.homeDirectory = homeDirectory; }
          ];
        };

      # One entry per machine. The key is the short name and also `host`
      # (selects zsh/hosts/<host>/). `hostname` = what HM's own (inetutils) `hostname -s` prints (lowercase on macOS).
      # `windowsUser` (WSL hosts only) = the Windows account whose %USERPROFILE% gets windows-files.nix copies.
      machines = {
        mac = {
          system = "aarch64-darwin"; hostname = "ronans-macbook-air";
          username = "ronanmclaughlin"; homeDirectory = "/Users/ronanmclaughlin";
        };
        server = {
          system = "x86_64-linux"; hostname = "proxmox";
          username = "ronan"; homeDirectory = "/home/ronan";
        };
        ubuntu-server = {
          system = "x86_64-linux"; hostname = "ubuntu-media-server";
          username = "ronan"; homeDirectory = "/home/ronan";
        };
        gaming = {
          system = "x86_64-linux"; hostname = "Daisy-PC";
          username = "ronan"; homeDirectory = "/home/ronan";
          windowsUser = "Ronan";
        };
      };

      # Build each machine once, under its short name (transition aliases).
      byShortName = builtins.mapAttrs (host: m: mkHome {
        inherit host;
        inherit (m) system username homeDirectory;
        windowsUser = m.windowsUser or null;
      }) machines;

      # The same configs again under "user@hostname", which
      # `home-manager switch --flake .` (no #name) picks automatically.
      byUserHost = lib.mapAttrs' (host: m:
        lib.nameValuePair "${m.username}@${m.hostname}" byShortName.${host}
      ) machines;
    in {
      homeConfigurations = byShortName // byUserHost;
    };
}
