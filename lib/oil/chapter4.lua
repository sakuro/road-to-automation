local steps = require("lib.oil.steps")

local chapter4 = {}

---@class OilChapter4Observation
---@field pumped_crude boolean whether a pumpjack brought up crude oil
---@field refineries integer oil refineries that are placed or carried
---@field made_petroleum boolean
---@field oil_gathering_done boolean whether pumpjacks can be crafted
---@field held_bricks integer stone bricks that players carry
---@field step_minutes number how long the goal has been shown

--- Stone bricks that one oil refinery takes.
chapter4.BRICK_GOAL = 10

--- How long a player may look for the way to make stone bricks before being told.
chapter4.HINT_MINUTES = 3

--- What the names of the locale start with.
chapter4.LOCALE_PREFIX = "oil-chapter4"

--- The goals in the order they are shown, by the names used in the locale. The
--- game lets the player craft an oil refinery only after crude oil was pumped.
chapter4.STEPS = { "pumpjack", "refinery", "petroleum" }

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
  elseif
    key == "refinery"
    and observed.step_minutes >= chapter4.HINT_MINUTES
    and observed.held_bricks < chapter4.BRICK_GOAL
  then
    return "bricks"
  end
  return nil
end

return chapter4
