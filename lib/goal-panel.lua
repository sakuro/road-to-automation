-- The panel that shows the current goal, why it matters, and how to do it.
local goal_panel = {}

local NAME = "road-to-automation-goal"

--- Creates or updates the panel of one player.
---@param player LuaPlayer
---@param goal LocalisedString
---@param reason LocalisedString
---@param how LocalisedString
function goal_panel.show(player, goal, reason, how)
  local frame = player.gui.left[NAME]
  if not frame then
    frame = player.gui.left.add({ type = "frame", name = NAME, direction = "vertical" })
    frame.style.maximal_width = 360
    for _, name in ipairs({ "goal", "reason", "how" }) do
      local label = frame.add({ type = "label", name = name })
      label.style.single_line = false
    end
    frame.goal.style.font = "default-bold"
    frame.how.style.top_margin = 8
  end
  frame.goal.caption = goal
  frame.reason.caption = reason
  frame.how.caption = how
end

return goal_panel
