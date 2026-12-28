local chapter2 = {}

---@class Chapter2Observation
---@field belts integer transport belts held or placed
---@field inserters integer burner inserters held or placed
---@field fed_furnaces integer smelting furnaces that a fuelled inserter feeds from a belt
---@field coal_stock integer coal in the fullest chest that a coal drill fills
---@field coal_furnaces integer furnaces whose inserter has coal on the belt it takes from
---@field emptied_furnaces integer furnaces that an inserter takes from
---@field collected_plates integer iron plates in the fullest chest that an inserter fills

--- Belts and inserters to have ready before the furnaces are moved. The belt
--- count is a guide, since it depends on where the furnaces go.
chapter2.BELT_GOAL = 20
chapter2.INSERTER_GOAL = 2

--- Number of furnaces to feed from a belt: the two built in chapter 1.
chapter2.FURNACE_GOAL = 2

--- Coal to collect in a chest, less than a minute's work for one drill.
chapter2.COAL_GOAL = 10

--- Iron plates to collect in one chest. An inserter without fuel still moves
--- six or seven, so the goal must be well above what two of them bring.
chapter2.PLATE_GOAL = 30

--- The goals in the order they are shown, by the names used in the locale.
chapter2.STEPS = { "parts", "arrange", "stock", "merge", "collect" }

--- Step number that stands for a completed chapter.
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
  -- A chest of coal alone must not skip the belts, so it only counts once the
  -- furnaces have been fed from one.
  local arranged = step > number_of.arrange or observed.fed_furnaces >= chapter2.FURNACE_GOAL
  local merged = step > number_of.merge or observed.coal_furnaces >= chapter2.FURNACE_GOAL
  if merged then
    local collected = observed.emptied_furnaces >= chapter2.FURNACE_GOAL
      and observed.collected_plates >= chapter2.PLATE_GOAL
    reached = collected and chapter2.DONE or number_of.collect
  elseif arranged then
    reached = observed.coal_stock >= chapter2.COAL_GOAL and number_of.merge or number_of.stock
  elseif observed.belts >= chapter2.BELT_GOAL and observed.inserters >= chapter2.INSERTER_GOAL then
    reached = number_of.arrange
  end
  return math.max(step, reached)
end

return chapter2
