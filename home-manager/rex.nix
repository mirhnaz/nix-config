{ ... }:

# Rex terminal multiplexer config (~/.config/rex/init.lua).
#
# Shared by every host (imported from common.nix) so macOS (Rex) and Omarchy
# (Rex Rune) use the same Layer 2 keymap and `toggle_split` action. Omarchy
# does not touch ~/.config/rex, so Home Manager can own it safely on both hosts.
{
  xdg.configFile."rex/init.lua" = {
    source = ./rex-init.lua;
    # Replace an existing local copy cleanly on first switch.
    force = true;
  };
}
