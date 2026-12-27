local chapter1 = {}

---@class Chapter1Observation
---@field near_iron boolean a character stands by iron ore
---@field hand_mined integer iron ore mined by hand
---@field plates integer iron plates produced
---@field drill_on_iron boolean
---@field drill_feeds_furnace boolean
---@field both_fueled boolean

--- Number of iron plates that completes the chapter. It is below the 50 that
--- unlock steam power, because waiting for 50 with one drill felt too long.
chapter1.PLATE_GOAL = 30

--- Number of iron ore to mine by hand before the drill is introduced.
chapter1.ORE_GOAL = 5

--- The goals in the order they are shown, by the names used in the locale.
chapter1.STEPS = { "walk", "mine", "drill", "furnace", "fuel", "plates" }

--- Step number that stands for a completed chapter.
chapter1.DONE = #chapter1.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter1.STEPS) do
  number_of[name] = number
end

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so running out of fuel later does not send the
--- player to an earlier goal. The plate count alone completes the chapter, so a
--- player who smelted without a drill passes too.
---@param step integer
---@param observed Chapter1Observation
---@return integer
function chapter1.advance(step, observed)
  local reached = number_of.walk
  if observed.plates >= chapter1.PLATE_GOAL then
    reached = chapter1.DONE
  elseif observed.drill_feeds_furnace then
    reached = observed.both_fueled and number_of.plates or number_of.fuel
  elseif observed.drill_on_iron then
    reached = number_of.furnace
  elseif observed.hand_mined >= chapter1.ORE_GOAL then
    reached = number_of.drill
  elseif observed.near_iron then
    reached = number_of.mine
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
