{ lib, ... }:

# macOS `ff` (fastfetch), imported by home-mac.nix. The layout is Omarchy's
# /etc/fastfetch/config.jsonc (Hardware / Software / Age boxes) plus everything
# macOS' default fastfetch output shows. The binary comes from Homebrew
# (macos/Brewfile), hence `package = null`. Omarchy keeps its own config.
#
# Values start in column 7 and have 47 columns before the box's right edge.
# Keep every row within that: shorten it, truncate with `{x:-N}`, or use `more`.
#
# Left out on purpose: `bluetooth` hangs forever here (2026-12, probably the
# macOS Bluetooth permission).

let
  # "Hardware" -> grey ┌───Hardware───┐, 52 columns between the corners.
  line = n: lib.concatStrings (lib.genList (_: "─") n);
  boxTop =
    title:
    let
      free = 52 - lib.stringLength title;
      left = free / 2;
    in
    {
      type = "custom";
      format = "{#90}┌${line left}${title}${line (free - left)}┐";
    };
  boxBottom = {
    type = "custom";
    format = "{#90}└${line 52}┘";
  };

  # Modules that detect nothing print no line, so the last row of each box must
  # be one that is always there, or the tree loses its corner.
  row = color: icon: type: {
    inherit type;
    key = "│ ├${icon}";
    keyColor = color;
  };
  lastRow =
    color: icon: type:
    row color icon type // { key = "└ └${icon}"; };
  # Second row for a value that is too long for one. fastfetch can't wrap, and a
  # newline would land under the logo. A key of one space hides the key.
  more = color: type: format: {
    inherit type;
    key = " ";
    format = "{#1;${color}}│ │   {#}${format}";
  };
  titled = color: key: type: {
    inherit type key;
    keyColor = color;
  };

  hw = row "green";
  sw = row "blue";
  age = titled "magenta";

  dots = lib.concatMapStrings (c: "{#${toString c}}●");
  dateFormat = "%A %-d %B %Y at %H:%M";
in
{
  programs.fastfetch = {
    enable = true;
    package = null;

    settings = {
      logo.padding = {
        top = 8;
        left = 2;
        right = 6;
      };
      display.disableLinewrap = true;

      modules = [
        "break"
        (boxTop "Hardware")
        (titled "green" " Mac" "host")
        (hw "" "cpu")
        (hw "󰍛" "cpucache" // { format = "{level} cache: {sum}"; })
        (hw "" "gpu")
        (hw "󱄄" "display")
        (hw "󰃟" "brightness" // { format = "Brightness: {percentage} ({name})"; })
        (hw "" "memory")
        (hw "" "physicalmemory")
        (hw "󰓡" "swap" // { format = "Swap: {used} / {total} ({percentage})"; })
        (hw "󰋊" "disk")
        # hideVirtual skips mounted disk images (Xcode simulator runtimes).
        (
          hw "" "physicaldisk"
          // {
            hideVirtual = true;
            health = true;
            temp = true;
            format = "{name}{?health}, health {health}{?}{?temperature}, {temperature}{?}";
          }
        )
        (hw "󰕾" "sound" // { format = "{name:-39} ({volume-percentage})"; })
        # No SSID: macOS redacts it without the Location permission.
        (
          hw "󰖩" "wifi"
          // {
            format = "{?protocol}{protocol} - {band} GHz - {security:4} ({signal-quality}){?}{/protocol}{status}{/}";
          }
        )
        (hw "󰩠" "localip" // { format = "{ipv4} ({ifname})"; })
        (hw "󰇧" "dns" // { format = "DNS: {result:-42}"; })
        (hw "󰚥" "poweradapter")
        (
          lastRow "green" "󰁹" "battery"
          // {
            format = "{capacity} [{status}], {cycle-count} cycles{?time-formatted}, {time-hours}h {time-minutes}m left{?}";
          }
        )
        boxBottom
        "break"

        (boxTop "Software")
        (titled "blue" " OS" "os")
        (sw "󰟀" "title" // { format = "{user-name}@{host-name}"; })
        (sw "" "kernel")
        (sw "" "wm")
        (sw "󰉼" "wmtheme")
        (sw "󰔎" "theme")
        (sw "" "font" // { format = "{combined:-47}"; })
        (sw "󰇀" "cursor")
        (sw "󰏖" "packages" // { format = "{brew} (brew), {brew-cask} (brew-cask)"; })
        (more "34" "packages" "{nix-user} (nix-user), {nix-default} (nix-default)")
        (sw "" "shell")
        (sw "" "editor")
        (sw "" "terminal")
        (sw "" "terminalfont")
        (
          sw "󰸌" "custom"
          // {
            format = dots (lib.range 30 37) + " " + dots (lib.range 90 97);
          }
        )
        (lastRow "blue" "󰖟" "locale")
        boxBottom
        "break"

        (boxTop "Age / Uptime / Update")
        # First boot: when Setup Assistant finished.
        (
          age "󱦟 OS Age" "command"
          // {
            text = "echo $(( ($(date +%s) - $(/usr/bin/stat -f %B /var/db/.AppleSetupDone)) / 86400 )) days";
          }
        )
        (age "󱫐 Uptime" "uptime" // { format = "{days}d {hours}h {minutes}m"; })
        (age "󰓅 Load" "loadavg")
        (age "󰓅 Processes" "processes")
        # Last macOS install, from the same receipts as `softwareupdate --history`
        # (which is slower).
        (
          age " macOS" "command"
          // {
            text = ''
              /usr/bin/python3 -c '
              import plistlib, datetime
              log = plistlib.load(open("/Library/Receipts/InstallHistory.plist", "rb"))
              last = max(i["date"] for i in log if i["displayName"].startswith("macOS "))
              print(last.replace(tzinfo=datetime.timezone.utc).astimezone().strftime("${dateFormat}"))
              '
            '';
          }
        )
        # Newest formula or cask directory, i.e. the last install or upgrade.
        (
          age " Homebrew" "command"
          // {
            text = "/bin/date -r $(/usr/bin/stat -f %m /opt/homebrew/Cellar/* /opt/homebrew/Caskroom/* | sort -rn | head -1) '+${dateFormat}'";
          }
        )
        boxBottom
        "break"
      ];
    };
  };
}
