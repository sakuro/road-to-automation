local chapter1 = {}

--- Number of iron plates that completes the chapter. It matches the count that
--- unlocks steam power.
chapter1.PLATE_GOAL = 50

--- Step number that stands for a completed chapter.
chapter1.DONE = 5

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so running out of fuel later does not send the
--- player to an earlier goal. The plate count alone completes the chapter, so a
--- player who smelted without a drill passes too.
---@param step integer
---@param observed {plates: integer, drill_on_iron: boolean, drill_feeds_furnace: boolean, both_fueled: boolean}
---@return integer
function chapter1.advance(step, observed)
  local reached = 1
  if observed.plates >= chapter1.PLATE_GOAL then
    reached = chapter1.DONE
  elseif observed.drill_feeds_furnace then
    reached = observed.both_fueled and 4 or 3
  elseif observed.drill_on_iron then
    reached = 2
  end
  return math.max(step, reached)
end

return chapter1
