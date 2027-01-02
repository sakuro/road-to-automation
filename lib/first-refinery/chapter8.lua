local spare_gas = require("lib.first-refinery.spare-gas")
local steps = require("lib.first-refinery.steps")

local chapter8 = {}

---@class OilChapter8Observation
---@field made_lubricant boolean whether a chemical plant made lubricant
---@field assembled_motors integer electric engine units that machines made
---@field recent_motors integer electric engine units that machines made lately, with a controlled pump in place
---@field controlled_pumps integer pumps with a condition that are wired to a storage tank
---@field gas_blocked_lately boolean see SpareGasObservation
---@field recent_refining integer see SpareGasObservation
---@field step_minutes number how long the current goal has been shown
---@field lubricant_done boolean whether lubricant can be made
---@field electric_engine_done boolean whether electric engine units can be made
---@field circuit_network_done boolean whether machines can be wired

--- How many electric engine units have to be made within the window. While cracking
--- takes the heavy oil away, three machines make 3 at most. With the pump and its
--- condition they make 8 to 10, the fewer the less petroleum gas is used.
chapter8.MOTOR_GOAL = 6

--- How long the rate looks back, in ticks.
chapter8.MOTOR_WINDOW = 3 * 60 * 60

--- One pump is enough to hold back the cracking of heavy oil.
chapter8.PUMP_GOAL = 1

--- What the names of the locale start with.
chapter8.LOCALE_PREFIX = "oil-chapter8"

--- The goals in the order they are shown, by the names used in the locale.
chapter8.STEPS = { "lubricant", "electric-engine", "control" }

--- Step number that stands for a completed chapter.
chapter8.DONE = #chapter8.STEPS + 1

local IS_MET = {
  lubricant = function(observed)
    return observed.made_lubricant
  end,
  ["electric-engine"] = function(observed)
    return observed.assembled_motors > 0
  end,
  control = function(observed)
    return observed.recent_motors >= chapter8.MOTOR_GOAL and observed.controlled_pumps >= chapter8.PUMP_GOAL
  end,
}

local NEEDED_RESEARCH = {
  lubricant = { observed = "lubricant_done", hint = "lubricant-research" },
  ["electric-engine"] = { observed = "electric_engine_done", hint = "electric-engine-research" },
  control = { observed = "circuit_network_done", hint = "circuit-network-research" },
}

local MORE_THAN = { [">"] = true, ["≥"] = true, [">="] = true }

--- Tells whether a condition lets a pump run only once there is enough of something.
---
--- The game fills in the rest as soon as a signal is chosen, so a signal alone does
--- not show that the player finished the condition.
---@param condition { first_signal: table?, second_signal: table?, comparator: string?, constant: integer? }|nil
---@return boolean
function chapter8.holds_back(condition)
  if not condition or not condition.first_signal or not MORE_THAN[condition.comparator] then
    return false
  end
  return condition.second_signal ~= nil or (condition.constant or 0) > 0
end

--- Returns the step to show, given the one shown so far and what was observed.
---@param step integer
---@param observed OilChapter8Observation
---@return integer
function chapter8.advance(step, observed)
  return steps.advance(chapter8, IS_MET, step, observed)
end

--- Returns the name of the hint that a goal needs right now, or nil.
---@param key string the name of the goal
---@param observed OilChapter8Observation
---@return string|nil
function chapter8.hint(key, observed)
  local needed = NEEDED_RESEARCH[key]
  if not needed then
    return nil
  elseif not observed[needed.observed] then
    return needed.hint
  elseif spare_gas.is_in_the_way(observed) then
    return "gas-full"
  end
  return nil
end

return chapter8
