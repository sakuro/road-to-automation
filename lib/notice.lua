-- A window in the middle of the screen that the player cannot close.
local notice = {}

local NAME = "road-to-automation-notice"
local WIDTH = 480

--- Tells whether the window is open.
---@param player LuaPlayer
---@return boolean
function notice.is_open(player)
  return player.gui.screen[NAME] ~= nil
end

--- Closes the window if it is open.
---@param player LuaPlayer
function notice.close(player)
  local frame = player.gui.screen[NAME]
  if frame then
    frame.destroy()
  end
end

--- Shows the window, in place of one that is already open.
---@param player LuaPlayer
---@param title LocalisedString
---@param text LocalisedString
function notice.show(player, title, text)
  notice.close(player)
  local frame = player.gui.screen.add({ type = "frame", name = NAME, direction = "vertical", caption = title })
  local body = frame.add({ type = "frame", style = "inside_shallow_frame_with_padding" })
  body.style.width = WIDTH
  local label = body.add({ type = "label", caption = text })
  label.style.single_line = false
  frame.auto_center = true
end

return notice
