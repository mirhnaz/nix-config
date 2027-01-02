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

  # Hostname colour in the SSH prompt marker (see common.nix).
  programs.starship.settings.hostname.style = "blue bold";

  # Things macOS and Omarchy already have, but SteamOS doesn't.
  home.packages = with pkgs; [
    nodejs # for pele-render; no Homebrew or mise here
    wl-clipboard # clipboard for CLI tools (gh, yazi, ...)
  ];
}
