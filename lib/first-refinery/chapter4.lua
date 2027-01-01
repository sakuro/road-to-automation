local steps = require("lib.first-refinery.steps")

local chapter4 = {}

---@class OilChapter4Observation
---@field pumped_crude boolean whether a pumpjack brought up crude oil
---@field refineries integer oil refineries that are placed or carried
---@field made_petroleum boolean
---@field oil_gathering_done boolean whether pumpjacks can be crafted
---@field step_minutes number how long the goal has been shown

--- How long a player may look for the way to make stone bricks before being told.
chapter4.HINT_MINUTES = 1

--- What the names of the locale start with.
chapter4.LOCALE_PREFIX = "oil-chapter4"

--- The goals in the order they are shown, by the names used in the locale. The
--- game lets the player craft an oil refinery only after crude oil was pumped.
chapter4.STEPS = { "pumpjack", "refinery", "petroleum" }

--- The hints that still help after their goal is met, by the name of the goal. They
--- are shown whenever the player reads that goal again.
chapter4.LASTING_HINTS = { refinery = "bricks" }

--- Step number that stands for a completed chapter.
chapter4.DONE = #chapter4.STEPS + 1

local IS_MET = {
  pumpjack = function(observed)
    return observed.pumped_crude
  end,
  refinery = function(observed)
    return observed.refineries > 0
  end,
  petroleum = function(observed)
    return observed.made_petroleum
  end,
}

--- Returns the step to show, given the one shown so far and what was observed.
---@param step integer
---@param observed OilChapter4Observation
---@return integer
function chapter4.advance(step, observed)
  return steps.advance(chapter4, IS_MET, step, observed)
end

--- Returns the name of the hint that a goal needs right now, or nil.
---@param key string the name of the goal
---@param observed OilChapter4Observation
---@return string|nil
function chapter4.hint(key, observed)
  if key == "pumpjack" and not observed.oil_gathering_done then
    return "research"
  elseif key == "refinery" and observed.step_minutes >= chapter4.HINT_MINUTES then
    return "bricks"
  end
  return nil
end

return chapter4
