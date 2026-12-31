-- Decides when to tell that a mining drill has used up the ore below it.
local depletion = {}

---@class StoppedDrill
---@field ore string the name of the ore that it mined
---@field position MapPosition

--- How far from a stopped drill to look for the rest of its ore patch.
depletion.SEARCH_RADIUS = 15

--- Returns the drills to tell the player about: the first one for each kind of ore.
---
--- One example teaches how to move a drill, but stopped coal drills say nothing about
--- a lack of iron, so each kind of ore gets its own message.
---@param stopped StoppedDrill[]
---@param told table<string, boolean> the ores that were told about before
---@return StoppedDrill[]
function depletion.news(stopped, told)
  local news = {}
  local included = {}
  for _, drill in ipairs(stopped) do
    if not told[drill.ore] and not included[drill.ore] then
      included[drill.ore] = true
      news[#news + 1] = drill
    end
  end
  return news
end

return depletion
