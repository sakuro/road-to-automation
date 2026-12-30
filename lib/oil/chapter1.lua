local places = require("lib.oil.places")

local chapter1 = {}

---@class OilChapter1Observation
---@field fed_boilers integer boilers that an inserter supplies with coal
---@field oil_gathering_chosen boolean whether the research is queued, running, or finished
---@field visited_places integer
---@field tour_closed boolean whether the player has read about the last place
---@field stored_steel integer steel in chests

--- Boilers that have to run on coal from the belt.
chapter1.BOILER_GOAL = 2

--- Steel to gather, enough to see that the new furnaces keep working.
chapter1.STEEL_GOAL = 10

--- The research to start before looking around, so that it runs meanwhile.
chapter1.RESEARCH = "oil-gathering"

--- What the names of the locale start with.
chapter1.LOCALE_PREFIX = "oil-chapter1"

--- The goals in the order they are shown, by the names used in the locale.
chapter1.STEPS = { "start-factory", "oil-gathering", "tour", "steel" }

--- Step number that stands for a completed chapter.
chapter1.DONE = #chapter1.STEPS + 1

local IS_MET = {
  ["start-factory"] = function(observed)
    return observed.fed_boilers >= chapter1.BOILER_GOAL
  end,
  ["oil-gathering"] = function(observed)
    return observed.oil_gathering_chosen
  end,
  tour = function(observed)
    return observed.visited_places >= #places.LIST and observed.tour_closed
  end,
  steel = function(observed)
    return observed.stored_steel >= chapter1.STEEL_GOAL
  end,
}

--- Returns the step to show, given the one shown so far and what was observed.
---
--- Goals that are met already are passed at once, and the result never goes back.
---@param step integer
---@param observed OilChapter1Observation
---@return integer
function chapter1.advance(step, observed)
  while step < chapter1.DONE and IS_MET[chapter1.STEPS[step]](observed) do
    step = step + 1
  end
  return step
end

return chapter1
