local steps = require("lib.first-refinery.steps")

local chapter6 = {}

---@class OilChapter6Observation
---@field running_engines integer steam engines that have steam and are connected
---@field fed_boilers integer boilers that a belt or a chest keeps supplied with coal
---@field assembled_circuits integer advanced circuits that machines made
---@field assembled_science integer chemical science packs that machines made
---@field supplied_labs integer labs that hold a chemical science pack
---@field recent_science integer chemical science packs that machines made lately
---@field circuits_done boolean whether advanced circuits can be made
---@field science_done boolean whether chemical science packs can be made

--- The power plant with one more boiler than at the start, and its steam engines.
chapter6.BOILER_GOAL = 3
chapter6.ENGINE_GOAL = 6

--- Labs that show that the packs arrive.
chapter6.LAB_GOAL = 1

--- How many packs have to be made within the window: 4 a minute. Each machine makes
--- two at once every 24 seconds, so the count of a single minute jumps too much.
chapter6.RATE_GOAL = 12

--- How long the rate looks back, in ticks.
chapter6.RATE_WINDOW = 3 * 60 * 60

--- What the names of the locale start with.
chapter6.LOCALE_PREFIX = "oil-chapter6"

--- The goals in the order they are shown, by the names used in the locale. The power
--- comes after the new machines: before them, less than half of it is in use, and
--- the player would see no reason to expand the power plant.
chapter6.STEPS = { "advanced-circuit", "chemical-science", "power", "science-pace" }

--- Step number that stands for a completed chapter.
chapter6.DONE = #chapter6.STEPS + 1

local IS_MET = {
  power = function(observed)
    return observed.running_engines >= chapter6.ENGINE_GOAL and observed.fed_boilers >= chapter6.BOILER_GOAL
  end,
  ["advanced-circuit"] = function(observed)
    return observed.assembled_circuits > 0
  end,
  ["chemical-science"] = function(observed)
    return observed.assembled_science > 0
  end,
  ["science-pace"] = function(observed)
    return observed.recent_science >= chapter6.RATE_GOAL and observed.supplied_labs >= chapter6.LAB_GOAL
  end,
}

--- Returns the step to show, given the one shown so far and what was observed.
---@param step integer
---@param observed OilChapter6Observation
---@return integer
function chapter6.advance(step, observed)
  return steps.advance(chapter6, IS_MET, step, observed)
end

--- Returns the name of the hint that a goal needs right now, or nil.
---@param key string the name of the goal
---@param observed OilChapter6Observation
---@return string|nil
function chapter6.hint(key, observed)
  if key == "advanced-circuit" and not observed.circuits_done then
    return "circuit-research"
  elseif key == "chemical-science" and not observed.science_done then
    return "science-research"
  end
  return nil
end

return chapter6
