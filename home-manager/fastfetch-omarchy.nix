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
            format = "{name}: {size}{?health}, health {health}{?}{?temperature}, {temperature}{?}";
          }
        )
      ]
    # Memory closes the box (└), so the extra rows go before it.
    else if type == "memory" then
      [
        (row "󰖩" "wifi")
        (row "󰩠" "localip" // { format = "{ipv4} ({ifname})"; })
        (row "󰓡" "swap" // { format = "Swap: {used} / {total} ({percentage})"; })
        (row "" "physicalmemory")
        module
      ]
    else
      [ module ];
in
{
  xdg.dataFile."fastfetch/presets/ff.jsonc".text = builtins.toJSON (
    shipped // { modules = lib.concatMap extend shipped.modules; }
  );
}
