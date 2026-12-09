{ ... }:

# macOS Ghostty configuration (imported by home-mac.nix). The app comes from
# Homebrew (the nixpkgs ghostty package is Linux-only), so `package = null` and
# HM only writes ~/.config/ghostty/config. On Omarchy, Omarchy owns Ghostty's
# config directly so its font/text-size/theme UI works without symlink conflicts.

{
  programs.ghostty = {
    enable = true;
    package = null;

    settings = {
      # Font files come from nerd-fonts.blex-mono in common.nix.
      font-family = "BlexMono Nerd Font";
      font-size = 13;
      minimum-contrast = 3;
      background-opacity = 1;

      # Theme — run `ghostty +list-themes` to browse built-ins.
      theme = "Doom One";

      unfocused-split-opacity = 0.6;
      split-divider-color = "#216276";
      # Focus the split under the mouse pointer instead of needing
      # cmd+alt+arrow to move between splits.
      focus-follows-mouse = true;

      macos-icon = "chalkboard";
    };
  };
}
