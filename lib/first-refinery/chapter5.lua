local steps = require("lib.first-refinery.steps")

local chapter5 = {}

---@class OilChapter5Observation
---@field made_plastic integer plastic bars, which only chemical plants can make
---@field made_sulfur integer
---@field stored_plastic integer plastic bars in chests
---@field stored_sulfur integer
---@field plastics_done boolean whether plastic bars can be made
---@field sulfur_done boolean whether sulfur can be made

--- What to gather, enough to see that both chemical plants keep working.
chapter5.PLASTIC_GOAL = 50
chapter5.SULFUR_GOAL = 20

--- What the names of the locale start with.
chapter5.LOCALE_PREFIX = "oil-chapter5"

--- The goals in the order they are shown, by the names used in the locale.
chapter5.STEPS = { "plastic", "sulfur", "solids-store" }

--- Step number that stands for a completed chapter.
chapter5.DONE = #chapter5.STEPS + 1

local IS_MET = {
  plastic = function(observed)
    return observed.made_plastic > 0
  end,
  sulfur = function(observed)
    return observed.made_sulfur > 0
  end,
  ["solids-store"] = function(observed)
    return observed.stored_plastic >= chapter5.PLASTIC_GOAL and observed.stored_sulfur >= chapter5.SULFUR_GOAL
  end,
}

--- Returns the step to show, given the one shown so far and what was observed.
---@param step integer
---@param observed OilChapter5Observation
---@return integer
function chapter5.advance(step, observed)
  return steps.advance(chapter5, IS_MET, step, observed)
end

--- Returns the name of the hint that a goal needs right now, or nil.
---@param key string the name of the goal
---@param observed OilChapter5Observation
---@return string|nil
function chapter5.hint(key, observed)
  if key == "plastic" and not observed.plastics_done then
    return "plastics"
  elseif key == "sulfur" and not observed.sulfur_done then
    return "sulfur-processing"
  end
  return nil
end

return chapter5
