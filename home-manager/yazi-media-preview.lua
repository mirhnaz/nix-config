-- Toggleable wrapper around Yazi's built-in media previewers/preloaders.
-- Starts disabled by default; press `M` in Yazi to toggle media previews on/off.

local is_enabled = ya.sync(function(st)
  return st.enabled == true
end)

local toggle_enabled = ya.sync(function(st)
  st.enabled = not st.enabled
  return st.enabled
end)

local M = {}

function M:entry()
  local enabled = toggle_enabled()
  ya.emit("peek", { force = true })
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
