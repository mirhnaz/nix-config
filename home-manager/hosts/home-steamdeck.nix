{
  config,
  lib,
  pkgs,
  ...
}:

{
  # Steam Deck (SteamOS, KDE desktop mode), Nix installed with Lix. Only what
  # differs from Omarchy lives here; the rest is in linux.nix and common.nix.
  imports = [
    ../linux.nix
    ../ghostty.nix # same settings as macOS; the app comes from nixpkgs
    ../rex-steamdeck.nix # Rex server and Rex Rune client
  ];

  home.username = "deck";
  home.homeDirectory = "/home/deck";

  # Bash stays the login shell (SteamOS's session scripts expect it); only Ghostty
  # opens fish.
  programs.ghostty.settings.command = lib.getExe config.programs.fish.package;

  # Needed for the Rex server's user service. Home Manager only touches its own
  # units, not SteamOS's.
  systemd.user.enable = true;

  # KDE caches its app list and misses newly installed Nix apps, because every
  # file in the store has the same date. Drop the cache after each switch, and
  # rebuild it with the running desktop's environment, which the cache is keyed
  # on (the switch may run over SSH). Otherwise the next login rebuilds it.
  home.activation.refreshKdeAppList = lib.hm.dag.entryAfter [ "installPackages" "linkGeneration" ] ''
    run rm -f "$HOME"/.cache/ksycoca6*
    plasma=$(${pkgs.procps}/bin/pgrep -u "$UID" -o -x plasmashell || true)
    if [ -n "$plasma" ] && [ -x /usr/bin/kbuildsycoca6 ]; then
      mapfile -d "" -t plasmaEnv < "/proc/$plasma/environ" || true
      run ${pkgs.coreutils}/bin/env -i "''${plasmaEnv[@]}" /usr/bin/kbuildsycoca6 --noincremental \
        > /dev/null 2>&1 || warnEcho "Could not refresh KDE's app list"
    fi
  '';

  # Hostname colour in the SSH prompt marker (see common.nix).
  programs.starship.settings.hostname.style = "blue bold";

  # Things macOS and Omarchy already have, but SteamOS doesn't.
  home.packages = with pkgs; [
    nodejs # for pele-render; no Homebrew or mise here
    wl-clipboard # clipboard for CLI tools (gh, yazi, ...)
  ];
}
