local steps = require("lib.first-refinery.steps")

local chapter2 = {}

---@class OilChapter2Observation
---@field steel_carried boolean whether steel is on a belt far from where it is smelted
---@field assembled_poles integer medium electric poles that assembling machines made
---@field stored_poles integer medium electric poles in chests

--- How far a belt has to bring the steel, in tiles. The empty lot next to the
--- parts store is about 35 away from the smelter.
chapter2.CARRY_DISTANCE = 30

--- Medium electric poles to gather, enough to see that the machines keep working.
chapter2.POLE_GOAL = 10

--- What the names of the locale start with.
chapter2.LOCALE_PREFIX = "oil-chapter2"

--- The goals in the order they are shown, by the names used in the locale.
chapter2.STEPS = { "steel-line", "poles", "store" }

--- Step number that stands for a completed chapter.
chapter2.DONE = #chapter2.STEPS + 1

local IS_MET = {
  -- Building next to the steel smelter works too, and needs no long belt.
  ["steel-line"] = function(observed)
    return observed.steel_carried or observed.assembled_poles > 0
  end,
  poles = function(observed)
    return observed.assembled_poles > 0
  end,
  store = function(observed)
    return observed.stored_poles >= chapter2.POLE_GOAL
  end,
}

--- Returns the step to show, given the one shown so far and what was observed.
---@param step integer
---@param observed OilChapter2Observation
---@return integer
function chapter2.advance(step, observed)
  return steps.advance(chapter2, IS_MET, step, observed)
end

return chapter2
