{
  config,
  lib,
  pkgs,
  ...
}:

# Shared Ghostty configuration for every host — settings live here so the
# terminal behaves identically everywhere. Both hosts install Ghostty natively
# (Homebrew on macOS, pacman on Omarchy), so `package = null` and HM only
# writes ~/.config/ghostty/config.
#
# macos-* keys are accepted on every platform and ignored off macOS, so nothing
# here needs to be platform-guarded except `command` below.

{
  programs.ghostty = {
    enable = true;
    package = lib.mkDefault null;
    systemd.enable = false;

    settings = {
      # Font files come from nerd-fonts.blex-mono in common.nix.
      font-family = "BlexMono Nerd Font";
      # Hosts may override (e.g. home-omarchy.nix on a 4K monitor).
      font-size = lib.mkDefault 13;
      minimum-contrast = 3;
      background-opacity = 1;

      # Theme — run `ghostty +list-themes` to browse built-ins.
      # Hosts may override (home-omarchy.nix follows Omarchy's theme instead).
      theme = lib.mkDefault "Doom One";

      unfocused-split-opacity = 0.6;
      split-divider-color = "#216276";
      # Focus the split under the mouse pointer instead of needing
      # cmd+alt+arrow to move between splits.
      focus-follows-mouse = true;

      # macOS app icon (no-op elsewhere).
      macos-icon = "chalkboard";
    }
    # Linux (Omarchy): the login shell stays bash (Omarchy relies on it), but
    # terminals open fish for its inline history suggestions. macOS already
    # logs in to fish, so it keeps Ghostty's default.
    // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
      command = lib.getExe config.programs.fish.package;
    };
  };
}
