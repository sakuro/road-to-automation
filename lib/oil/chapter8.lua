local steps = require("lib.oil.steps")

local chapter8 = {}

---@class OilChapter8Observation
---@field made_lubricant boolean whether a chemical plant made lubricant
---@field assembled_motors integer electric engine units that machines made
---@field recent_motors integer electric engine units that machines made lately
---@field controlled_pumps integer pumps with a condition that are wired to a storage tank
---@field gas_blocked_minutes number how long only petroleum gas has kept a refinery from running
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

--- How long petroleum gas may block a refinery before the player is told.
chapter8.BLOCKED_MINUTES = 1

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
  elseif observed.gas_blocked_minutes >= chapter8.BLOCKED_MINUTES then
    return "gas-full"
  end
  return nil
end

return chapter8
