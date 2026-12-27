local chapter1 = {}

---@class Chapter1Observation
---@field hand_mined integer iron ore mined by hand
---@field plates integer iron plates produced
---@field drill_on_iron boolean
---@field drill_feeds_furnace boolean
---@field both_fueled boolean

--- Number of iron plates that completes the chapter. It matches the count that
--- unlocks steam power.
chapter1.PLATE_GOAL = 50

--- Number of iron ore to mine by hand before the drill is introduced.
chapter1.ORE_GOAL = 5

--- Step number that stands for a completed chapter.
chapter1.DONE = 6

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so running out of fuel later does not send the
--- player to an earlier goal. The plate count alone completes the chapter, so a
--- player who smelted without a drill passes too.
---@param step integer
---@param observed Chapter1Observation
---@return integer
function chapter1.advance(step, observed)
  local reached = 1
  if observed.plates >= chapter1.PLATE_GOAL then
    reached = chapter1.DONE
  elseif observed.drill_feeds_furnace then
    reached = observed.both_fueled and 5 or 4
  elseif observed.drill_on_iron then
    reached = 3
  elseif observed.hand_mined >= chapter1.ORE_GOAL then
    reached = 2
  end
  return math.max(step, reached)
end

--- Returns the goal to show after browsing from the shown one.
---
--- Goals not yet reached stay hidden, so only one new goal is ever on screen.
---@param shown integer
---@param delta integer
---@param reached integer
---@return integer
function chapter1.browse(shown, delta, reached)
  return math.max(1, math.min(shown + delta, reached))
end

return chapter1
