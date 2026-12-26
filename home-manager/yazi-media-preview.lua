-- Toggleable wrapper around Yazi's built-in media previewers/preloaders.
-- Starts disabled by default; press `M` in Yazi to toggle media previews on/off.

local is_enabled = ya.sync(function(st)
  return st.enabled == true
end)

local toggle_enabled = ya.sync(function(st)
  st.enabled = not st.enabled
  return st.enabled
end)

local set_preview_ratio = ya.sync(function(_, preview)
  local r = rt.mgr.ratio
  local old = r[3]
  if preview == 0 and r[1] == 0 and r[2] == 0 then
    preview = old == 1 and 2 or 1
  end
  rt.mgr.ratio = { r[1], r[2], preview }
  return old
end)

local M = {}

function M:entry()
  local enabled = toggle_enabled()
  if not enabled then
    -- Yazi's Peek::act only runs Driver::image_erase when PreviewSig
    -- (url, mime, layout) changes. Temporarily collapsing the preview ratio
    -- forces Reflow + Preview::abort + Driver::image_erase, then restores it.
    local old = set_preview_ratio(0)
    if old > 0 then
      ya.emit("app:resize", {})
      ya.sleep(0.05)
      set_preview_ratio(old)
      ya.emit("app:resize", {})
    else
      ya.emit("peek", { force = true })
    end
  else
    ya.emit("peek", { force = true })
  end
  ya.notify({
    title = "Media Previews",
    content = enabled and "Enabled" or "Disabled",
    timeout = 2,
  })
end

function M:peek(job)
  if not is_enabled() then
    ya.preview_widget(
      job,
      ui.Line("Media previews off (press M to toggle)"):area(job.area):align(ui.Align.CENTER)
    )
    return
  end

  local target = job.args[1]
  if target then
    return require(target):peek(job)
  end
end

function M:seek(job)
  if not is_enabled() then
    return
  end

  local target = job.args[1]
  if target then
    return require(target):seek(job)
  end
end

function M:preload(job)
  if not is_enabled() then
    return true
  end

  local target = job.args[1]
  if target then
    return require(target):preload(job)
  end
  return true
end

return M
