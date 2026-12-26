-- Toggleable wrapper around Yazi's built-in media previewers/preloaders.
-- Starts disabled by default; press `M` in Yazi to toggle media previews on/off.

local is_enabled = ya.sync(function(st)
  return st.enabled == true
end)

local toggle_enabled = ya.sync(function(st)
  st.enabled = not st.enabled
  return st.enabled, cx.active.preview.skip
end)

local M = {}

function M:entry()
  local enabled, skip = toggle_enabled()
  -- Yazi skips `Driver::image_erase` when `peek` sees the same (url, mime,
  -- skip, layout) signature. Bouncing `skip` forces `Preview::abort` +
  -- `Driver::image_erase` synchronously, then restores the original offset.
  local alt_skip = skip == 0 and 1 or 0
  ya.emit("peek", { alt_skip, force = true })
  ya.emit("peek", { skip, force = true })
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
