local chapter2 = {}

---@class Chapter2Observation
---@field belts integer transport belts held or placed
---@field inserters integer burner inserters held or placed
---@field fed_furnaces integer smelting furnaces that a fuelled inserter feeds from a belt

--- Belts and inserters to have ready before the furnaces are moved. The belt
--- count is a guide, since it depends on where the furnaces go.
chapter2.BELT_GOAL = 20
chapter2.INSERTER_GOAL = 2

--- Number of furnaces to feed from a belt: the two built in chapter 1.
chapter2.FURNACE_GOAL = 2

--- The goals in the order they are shown, by the names used in the locale.
chapter2.STEPS = { "parts", "arrange" }

--- Step number that stands for the end of the goals written so far.
chapter2.DONE = #chapter2.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter2.STEPS) do
  number_of[name] = number
end

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so a furnace that waits for ore does not send the
--- player to an earlier goal.
---@param step integer
---@param observed Chapter2Observation
---@return integer
function chapter2.advance(step, observed)
  local reached = number_of.parts
  if observed.fed_furnaces >= chapter2.FURNACE_GOAL then
    reached = chapter2.DONE
  elseif observed.belts >= chapter2.BELT_GOAL and observed.inserters >= chapter2.INSERTER_GOAL then
    reached = number_of.arrange
  end
  return math.max(step, reached)
end

return chapter2
