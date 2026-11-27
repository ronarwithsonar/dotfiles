# Windows-side files (CONTEXT.md): copied, not linked, onto the Windows filesystem on
# every switch, because Windows programs can't follow links into WSL or /nix/store.
# Active only on hosts with `windowsUser` set in flake.nix (`machines`).
# A copy edited on the Windows side stops the switch (its sha256 differs from the last
# copy), and the error prints the command that brings the edit into the repo.
{ config, lib, pkgs, host, windowsUser, ... }:
let
  # Target (relative to %USERPROFILE%) = repo file.
  # Every Windows host (windowsUser set) gets these; the file is shared with the Mac.
  shared = {
    ".wezterm.lua" = "wezterm/wezterm.lua";
  };
  # Per-host files (repo copies in <tool>/hosts/<host>/); they add to or override `shared`.
  perHost = {
    gaming = {
      ".glzr/glazewm/config.yaml" = "glazewm/hosts/gaming/config.yaml";
      ".glzr/glazewm/game-to-workspace.ps1" = "glazewm/hosts/gaming/game-to-workspace.ps1";
      # YASB reloads these itself (watch_config / watch_stylesheet in config.yaml).
      ".config/yasb/config.yaml" = "yasb/hosts/gaming/config.yaml";
      ".config/yasb/styles.css" = "yasb/hosts/gaming/styles.css";
    };
  };
  # A change to one of these targets runs its command after the copy (failure only warns).
  reloadCommands = {
    ".glzr/glazewm/config.yaml" = [ "/mnt/c/Program Files/glzr.io/GlazeWM/cli/glazewm.exe" "command" "wm-reload-config" ];
  };

  files = lib.optionalAttrs (windowsUser != null) shared // (perHost.${host} or { });
  winHome = "/mnt/c/Users/${windowsUser}";
  # tests/apply.sh reads windows-files.list; checksums of the last copies live next to it.
  stateDir = "${config.home.homeDirectory}/.local/state/dotfiles/windows-files";
  q = lib.escapeShellArg;

  copyOne = target: repoPath:
    let
      src = "${./. + "/${repoPath}"}";
      dst = "${winHome}/${target}";
      sum = "${stateDir}/${lib.replaceStrings [ "/" ] [ "_" ] target}.sha256";
      newSum = pkgs.writeText "windows-file.sha256" (builtins.hashFile "sha256" src);
      reload = lib.optionalString (reloadCommands ? ${target}) ''
        if ! (cd /mnt/c && run ${lib.escapeShellArgs reloadCommands.${target}}); then
          warnEcho "windows-files: reload after ${target} failed (program not running?), skipped"
        fi
      '';
    in
    ''
      if ! cmp -s ${q src} ${q dst}; then
        if [[ -e ${q dst} && ! -e ${q "${dst}.bak"} ]]; then
          run cp ${q dst} ${q "${dst}.bak"}
        fi
        run mkdir -p ${q (dirOf dst)}
        run install -m644 ${q src} ${q dst}
        ${reload}
      fi
      run install -D -m644 ${newSum} ${q sum}
    '';

  # Runs for every file before anything is copied, so no Windows-side edit is lost.
  # An edit already brought into the repo (same text, CRs aside) is not a conflict.
  checkOne = target: repoPath:
    let
      src = "${./. + "/${repoPath}"}";
      dst = "${winHome}/${target}";
      sum = "${stateDir}/${lib.replaceStrings [ "/" ] [ "_" ] target}.sha256";
    in
    ''
      if [[ -e ${q dst} && -e ${q sum} ]] && [[ "$(sha256sum < ${q dst} | cut -d' ' -f1)" != "$(< ${q sum})" ]] \
        && ! cmp -s <(tr -d '\r' < ${q dst}) ${q src}; then
        errorEcho "windows-files: ${dst} was edited on the Windows side since the last switch."
        errorEcho "Keep the edit: tr -d '\r' < ${q dst} > ~/dotfiles/${repoPath}, commit, switch again."
        errorEcho "Drop the edit: rm ${q sum}, switch again (the Windows copy is replaced)."
        exit 1
      fi
    '';
in
lib.mkIf (files != { }) {
  assertions = [{
    assertion = windowsUser != null;
    message = "windows-files.nix: host '${host}' lists files but has no windowsUser in flake.nix";
  }];

  home.file.".local/state/dotfiles/windows-files.list".text = lib.concatStrings (lib.mapAttrsToList
    (target: repoPath: "${./. + "/${repoPath}"}\t${winHome}/${target}\n") files);

  home.activation.windowsFiles = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ ! -d ${q winHome} ]]; then
      errorEcho "windows-files: ${winHome} not found (is /mnt/c mounted? is windowsUser right in flake.nix?)"
      exit 1
    fi
    ${lib.concatStrings (lib.mapAttrsToList checkOne files)}
    ${lib.concatStrings (lib.mapAttrsToList copyOne files)}
  '';
}
