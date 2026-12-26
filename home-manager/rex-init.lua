-- Rex configuration shared across Rex (macOS) and Rex Rune (Omarchy Linux).
--
-- Shortcut hierarchy (outside -> inside, zero overlap):
--   L0 Clipboard : Super/Cmd + C / V / X  (OS-level; Omarchy sends Ctrl+Shift+C/V to Rex Rune)
--   L1 OS / WM   : Super (Omarchy) / native Cmd (macOS)  (workspaces, OS windows, Cmd+J)
--   L2 Rex       : Ctrl+Shift (fast pane ops) + Ctrl+Space > ... (tabs, sessions, modes)
--   L3 In-pane   : Plain keys + Ctrl+<key>  (shell, Yazi, Claude, OpenCode, agy, Ctrl+Backspace)

-- Find the split node whose direct children are two leaf panes and include target_id.
local function find_leaf_pair(node, target_id)
  if not node or not node.split then
    return nil
  end
  local s = node.split
  if s.before and s.after and s.before.block_id and s.after.block_id then
    if s.before.block_id == target_id or s.after.block_id == target_id then
      return s
    end
  end
  return find_leaf_pair(s.before, target_id) or find_leaf_pair(s.after, target_id)
end

-- Toggle a 2-pane split (or 2-pane sub-split) between horizontal (side-by-side)
-- and vertical (stacked top/bottom) while keeping both shells, focus, and ratio.
rex.action({
  name = "toggle_split",
  title = "Toggle Split Orientation",
  run = function(ctx)
    local view, err = rex.session.view({ session_id = ctx.session_id })
    if err ~= nil then
      error(err, 0)
    end

    local win
    for _, w in ipairs(view.windows or {}) do
      if w.window_id == view.active_window_id then
        win = w
        break
      end
    end
    if not win then
      return
    end

    local focused = ctx.block_id or win.focused_block_id
    local split
    for _, layer in ipairs(win.layers or {}) do
      if layer.kind == "tiled" then
        split = find_leaf_pair(layer.layout, focused)
        if split then
          break
        end
      end
    end
    if not split then
      return
    end

    local new_dir = (split.direction == "horizontal") and "vertical" or "horizontal"
    local _, move_err = rex.session.move_block({
      session_id = ctx.session_id,
      block_id = split.after.block_id,
      anchor_block_id = split.before.block_id,
      direction = new_dir,
      side = "after",
      ratio = split.ratio,
    })
    if move_err ~= nil then
      error(move_err, 0)
    end
  end,
})

-- Layer 2A: Fast 1-chord pane actions (Ctrl+Shift; leaves C/V for terminal clipboard).
rex.bind("ctrl+shift+j", "toggle_split")
rex.bind("ctrl+shift+d", "pane.split", { direction = "right" })
rex.bind("ctrl+shift+e", "pane.split", { direction = "down" })
rex.bind("ctrl+shift+z", "pane.zoom")
rex.bind("ctrl+shift+p", "client.palette.toggle")

rex.bind("ctrl+shift+left", "pane.focus", { direction = "left" })
rex.bind("ctrl+shift+right", "pane.focus", { direction = "right" })
rex.bind("ctrl+shift+up", "pane.focus", { direction = "up" })
rex.bind("ctrl+shift+down", "pane.focus", { direction = "down" })

-- Layer 2B: Extended Rex actions behind Ctrl+Space leader.
for i = 1, 9 do
  rex.bind("ctrl+space>" .. tostring(i), "client.tab.goto", { index = i })
end

rex.bind("ctrl+space>t", "client.tab.new")
rex.bind("ctrl+space>w", "pane.close")
rex.bind("ctrl+space>s", "session.switch")
rex.bind("ctrl+space>j", "toggle_split")
rex.bind("ctrl+space>=", "pane.balance")

-- Resize mode: Ctrl+Space > r, then Arrows (or h/j/k/l), Escape/Enter to exit.
rex.mode("resize", { exclusive = true })
rex.bind("ctrl+space>r", "client.mode.enter", { name = "resize" })
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/right", "pane.resize", { direction = "right" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/h", "pane.resize", { direction = "left" })
rex.bind("resize/l", "pane.resize", { direction = "right" })
rex.bind("resize/k", "pane.resize", { direction = "up" })
rex.bind("resize/j", "pane.resize", { direction = "down" })
rex.bind("resize/=", "pane.balance")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("resize/enter", "client.mode.exit")
