local steps = require("lib.first-refinery.steps")

local chapter3 = {}

---@class OilChapter3Observation
---@field assembled_engines integer engine units that assembling machines made
---@field stored_engines integer engine units in chests

--- Engine units to gather, enough to see that the machines keep working.
chapter3.ENGINE_GOAL = 10

--- What the names of the locale start with.
chapter3.LOCALE_PREFIX = "oil-chapter3"

--- The goals in the order they are shown, by the names used in the locale.
chapter3.STEPS = { "engines", "engine-store" }

--- Step number that stands for a completed chapter.
chapter3.DONE = #chapter3.STEPS + 1

local IS_MET = {
  engines = function(observed)
    return observed.assembled_engines > 0
  end,
  ["engine-store"] = function(observed)
    return observed.stored_engines >= chapter3.ENGINE_GOAL
  end,
}

--- Returns the step to show, given the one shown so far and what was observed.
---@param step integer
---@param observed OilChapter3Observation
---@return integer
function chapter3.advance(step, observed)
  return steps.advance(chapter3, IS_MET, step, observed)
end

return chapter3
