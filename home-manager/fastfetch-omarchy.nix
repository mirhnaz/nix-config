{ lib, ... }:

# Omarchy `ff`: Omarchy's own fastfetch layout plus motherboard, SSDs, RAM type,
# swap, Wi-Fi and local IP. Imported by home-omarchy.nix.
#
# fastfetch-omarchy.json is a verbatim copy of Omarchy's shipped
# /etc/fastfetch/config.jsonc; the extra rows are inserted here. When Omarchy
# changes its file the fish greeting (home-omarchy.nix) says so: copy it again.
#
# Written as a preset that only `ff` uses (`fastfetch -c ff`, see aliases.nix),
# not as ~/.config/fastfetch/config.jsonc. That file would turn off the sizing and
# logo animation of Omarchy's About window, and would put the Wi-Fi name and
# local IP into the logs `omarchy-upload-log` sends.

let
  shipped = builtins.fromJSON (builtins.readFile ./fastfetch-omarchy.json);

  row = icon: type: {
    inherit type;
    key = "│ ├${icon}";
    keyColor = "green";
  };

  # Second row for a value that is too long for one; same trick as Omarchy's CPU
  # rows. Values have 47 columns before the box's right edge.
  more = color: type: format: {
    inherit type;
    key = " ";
    format = "{#1;${color}}│ │   {#}${format}";
  };

  isTheme = module: lib.hasInfix "omarchy-theme-current" (module.text or "");
  terminalFont = lib.filter (module: module.type or null == "terminalfont") shipped.modules;

  extend =
    module:
    let
      type = module.type or null; # "break" is a plain string
    in
    # The board vendor leaves the PC model empty, so show the motherboard.
    if type == "host" then
      [ (module // { type = "board"; }) ]
    else if type == "disk" then
      [
        module
        (
          row "" "physicaldisk"
          // {
            hideVirtual = true;
            health = true;
            temp = true;
            format = "{name~0,15} {size}{?health}, health {health}{?}{?temperature}, {temperature}{?}";
          }
        )
      ]
    # Memory closes the box (└), so the extra rows go before it.
    else if type == "memory" then
      [
        (row "󰖩" "wifi" // { format = "{?ssid}{ssid} ({signal-quality}){?}{/ssid}{status}{/}"; })
        (more "32" "wifi" "{?protocol}{protocol} - {band} GHz - {security}{?}")
        (row "󰩠" "localip" // { format = "{ipv4} ({ifname})"; })
        (row "󰓡" "swap" // { format = "Swap: {used} / {total} ({percentage})"; })
        (row "" "physicalmemory")
        module
      ]
    else if type == "packages" then
      [
        (
          module
          // {
            format = "{pacman} (pacman){?flatpak-system}, {flatpak-system} (flatpak){?}{?flatpak-user}, {flatpak-user} (flatpak-user){?}";
          }
        )
        (more "34" "packages" "{nix-user} (nix-user), {nix-default} (nix-default)")
      ]
    # Omarchy closes the Software box with the terminal font, which prints nothing
    # in terminals fastfetch doesn't know (Rex). Close it with the theme instead.
    else if type == "terminalfont" then
      [ ]
    else if type != null && isTheme module then
      map (font: font // { key = lib.replaceStrings [ "└ └" ] [ "│ ├" ] font.key; }) terminalFont
      ++ [ (module // { key = lib.replaceStrings [ "│ ├" ] [ "└ └" ] module.key; }) ]
    else
      [ module ];
in
{
  xdg.dataFile."fastfetch/presets/ff.jsonc".text = builtins.toJSON (
    shipped // { modules = lib.concatMap extend shipped.modules; }
  );
}
