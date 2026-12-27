-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- Prevent Omarchy's default rule from forcing Moonlight into fullscreen.
package.loaded["default.hypr.apps.moonlight"] = true

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")
require("hypr.session")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Treat Rex Rune as a terminal so Omarchy's universal Super+C/V clipboard
-- (sends Ctrl+Shift+C/V) and Ctrl+Space multiplexer prefix pass-through work.
o.window("dev\\.shuv\\.rex-rune", { tag = "+terminal" })

-- Open Moonlight as a resizable floating window; its own display mode setting decides fullscreen.
o.window("com\\.moonlight_stream\\.Moonlight", {
  float = true,
  center = true,
  size = { 1920, 810 }, -- 64:27, same shape as the 5120x2160 stream (no black bars)
  idle_inhibit = "fullscreen",
})

