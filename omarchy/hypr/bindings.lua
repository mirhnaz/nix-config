-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding by unbinding it first, then binding the key again.
-- This example changes SUPER+SPACE from the launcher to the Omarchy root menu.
-- hl.unbind("SUPER + SPACE")
-- o.bind("SUPER + SPACE", "Omarchy menu", "omarchy-menu toggle root")

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + SHIFT + S", nil, "omarchy-capture-screenshot")
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, "omarchy-shell shell toggle omarchy.emojis")

-- learnomarchy: learn to fly Omarchy (https://github.com/MaximilianHansen/learnomarchy)
o.bind("SUPER + ALT + L", "Learnomarchy", "/home/mir/.local/bin/learnomarchy")

-- Super + wheel: navigate scrolling columns, otherwise switch workspaces.
o.rebind("SUPER + mouse_down", "Next scrolling window or workspace", "bash ~/.config/hypr/scripts/mouse-wheel-focus forward")
o.rebind("SUPER + mouse_up", "Previous scrolling window or workspace", "bash ~/.config/hypr/scripts/mouse-wheel-focus back")

o.bind("SUPER + CTRL + G", "Toggle ScrollOverview", function()
  hl.plugin.scrolloverview.overview("toggle all")
end)

-- Screenshots on a Mac keyboard (no Print key), macOS-style Cmd+Ctrl+Shift+3/4.
-- Both copy to the clipboard and save to ~/Pictures/Screenshots.
-- 3: whole focused monitor, captured instantly (no overlay, no click)
-- 4: region picker (Omarchy's default)
o.bind("SUPER + CTRL + SHIFT + code:12", "Screenshot (full screen)", "omasnap fullscreen --copy --save")
o.bind("SUPER + CTRL + SHIFT + code:13", "Screenshot (region)", "omarchy-capture-screenshot")

-- MX Master 3S thumb wheel (horizontal scroll) controls volume via Omarchy's own
-- volume path (OSD, fast in-process sink handling). No logiops needed.
-- Note: this swallows horizontal scrolling in apps.
o.bind("mouse_left", "Volume up (thumb wheel)", { audio = "raise" }, { locked = true })
o.bind("mouse_right", "Volume down (thumb wheel)", { audio = "lower" }, { locked = true })
