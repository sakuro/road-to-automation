local chapter2 = {}

---@class Chapter2Observation
---@field stone integer stone the players hold
---@field drills integer burner mining drills the players hold
---@field furnaces integer stone furnaces the players hold
---@field working_pairs integer fuelled drills on iron, each feeding its own fuelled furnace
---@field belts integer transport belts held or placed
---@field inserters integer burner inserters held or placed
---@field fed_furnaces integer smelting furnaces that a fuelled inserter feeds from a belt

--- Stone for one stone furnace and the one inside a burner mining drill.
chapter2.STONE_GOAL = 10

--- Number of drill and furnace pairs, counting the one from chapter 1.
chapter2.PAIR_GOAL = 2

--- Belts and inserters to have ready before the furnaces are moved. The belt
--- count is a guide, since it depends on where the furnaces go.
chapter2.BELT_GOAL = 20
chapter2.INSERTER_GOAL = 2

--- The goals in the order they are shown, by the names used in the locale.
chapter2.STEPS = { "stone", "craft", "second", "parts", "arrange" }

--- Step number that stands for the end of the goals written so far.
chapter2.DONE = #chapter2.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter2.STEPS) do
  number_of[name] = number
end

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so spending the stone on crafting does not send
--- the player to gather it again.
---@param step integer
---@param observed Chapter2Observation
---@return integer
function chapter2.advance(step, observed)
  local reached = number_of.stone
  if observed.fed_furnaces >= chapter2.PAIR_GOAL then
    reached = chapter2.DONE
  elseif observed.belts >= chapter2.BELT_GOAL and observed.inserters >= chapter2.INSERTER_GOAL then
    reached = number_of.arrange
  elseif observed.working_pairs >= chapter2.PAIR_GOAL then
    reached = number_of.parts
  elseif observed.drills > 0 and observed.furnaces > 0 then
    reached = number_of.second
  elseif observed.stone >= chapter2.STONE_GOAL then
    reached = number_of.craft
  end
  return math.max(step, reached)
end

return chapter2
