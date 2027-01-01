-- Decides when a hint that joins the goal window is worth a line in the chat.
local hint_news = {}

--- Tells whether the players should be told that a hint was added.
---
--- A hint that comes along with its goal is no news, since the goal has a sound of
--- its own. Nor is one that went away and came back.
---@param told table<string, boolean>|nil the hints of this goal so far, nil if the goal is new
---@param hint string|nil the hint that is needed right now
---@return boolean
function hint_news.is_news(told, hint)
  return told ~= nil and hint ~= nil and not told[hint]
end

return hint_news
