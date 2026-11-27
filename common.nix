{ lib, host, config, ... }:
let
  filesIn = dir:
    if builtins.pathExists dir then
      map (name: { inherit name; path = dir + "/${name}"; })
        (lib.filter (lib.hasSuffix ".zsh") (builtins.attrNames (builtins.readDir dir)))
    else [ ];

  zshFiles = lib.sort (a: b: a.name < b.name)
    (filesIn ./zsh/conf.d ++ filesIn (./zsh/hosts + "/${host}"));
in {
  xdg.enable = true;                                       # standard XDG_* vars on every machine
  xdg.dataFile."zsh/functions".source = ./zsh/functions;   # → ~/.local/share/zsh/functions

  programs.zsh = {
    enable = true;
    enableCompletion = false;
    dotDir = config.home.homeDirectory;                    # keep ~/.zshrc in $HOME
    initContent = lib.concatMapStringsSep "\n" (f: builtins.readFile f.path) zshFiles;
    # Ubuntu's /etc/zsh/zshrc runs compinit before ~/.zshrc (before Nix dirs are on fpath),
    # leaving a .zcompdump without Nix completions. Our only compinit is in 30-completion.
    envExtra = ''
      skip_global_compinit=1
    '';
  };
}
