local spare_gas = require("lib.first-refinery.spare-gas")
local steps = require("lib.first-refinery.steps")

local chapter7 = {}

---@class OilChapter7Observation
---@field made_heavy boolean whether a refinery made heavy oil
---@field cracked_heavy boolean whether a chemical plant cracks heavy oil
---@field cracked_light boolean whether a chemical plant cracks light oil
---@field cracked_gas_joined boolean whether the gas of a plant that cracks light oil reaches another machine
---@field step_petroleum number petroleum gas made since the current goal was shown
---@field gas_blocked_lately boolean see SpareGasObservation
---@field recent_refining integer see SpareGasObservation
---@field advanced_oil_done boolean whether the recipes of this chapter can be used
---@field step_minutes number how long the current goal has been shown

--- Petroleum gas that shows that the oil flows again. A refinery without cracking
--- makes only 165 before it stops.
chapter7.PETROLEUM_GOAL = 500

--- How long the player may take to connect the gas from cracking before a hint.
chapter7.HINT_MINUTES = 1

--- What the names of the locale start with.
chapter7.LOCALE_PREFIX = "oil-chapter7"

--- The goals in the order they are shown, by the names used in the locale.
chapter7.STEPS = { "advanced-oil", "heavy-cracking", "light-cracking" }

--- Step number that stands for a completed chapter.
chapter7.DONE = #chapter7.STEPS + 1

local IS_MET = {
  ["advanced-oil"] = function(observed)
    return observed.made_heavy
  end,
  ["heavy-cracking"] = function(observed)
    return observed.cracked_heavy
  end,
  ["light-cracking"] = function(observed)
    return observed.cracked_light and observed.cracked_gas_joined and observed.step_petroleum >= chapter7.PETROLEUM_GOAL
  end,
}

--- Returns the step to show, given the one shown so far and what was observed.
---
--- It moves on by one goal at most, since the petroleum gas of the last goal is
--- counted from when that goal is shown.
---@param step integer
---@param observed OilChapter7Observation
---@return integer
function chapter7.advance(step, observed)
  return math.min(step + 1, steps.advance(chapter7, IS_MET, step, observed))
end

--- Returns the name of the hint that a goal needs right now, or nil.
---@param key string the name of the goal
---@param observed OilChapter7Observation
---@return string|nil
function chapter7.hint(key, observed)
  -- Before the research, making room for petroleum gas would not help yet.
  if key == "done" or not observed.advanced_oil_done then
    return nil
  elseif
    key == "light-cracking"
    and observed.cracked_light
    and not observed.cracked_gas_joined
    and observed.step_minutes >= chapter7.HINT_MINUTES
  then
    -- It comes first: the gas of the refinery can be full at the same time.
    return "gas-outlet"
  elseif spare_gas.is_in_the_way(observed) then
    return "gas-full"
  end
  return nil
end

return chapter7
