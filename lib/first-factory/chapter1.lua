local chapter1 = {}

---@class Chapter1Observation
---@field near_iron boolean a character stands by iron ore
---@field hand_mined integer iron ore mined by hand
---@field plates integer iron plates the players hold
---@field stone integer stone the players hold
---@field drills integer burner mining drills the players hold
---@field furnaces integer stone furnaces the players hold
---@field drill_on_iron boolean
---@field drill_feeds_furnace boolean
---@field working_pairs integer fuelled drills on iron, each feeding its own fuelled furnace

--- Number of iron ore to mine by hand before the drill is introduced.
chapter1.ORE_GOAL = 5

--- Iron plates to take out before crafting. The second pair needs nine.
chapter1.PLATE_GOAL = 10

--- Stone for one stone furnace and the one inside a burner mining drill.
chapter1.STONE_GOAL = 10

--- Number of drill and furnace pairs that completes the chapter.
chapter1.PAIR_GOAL = 2

--- The goals in the order they are shown, by the names used in the locale.
chapter1.STEPS = { "walk", "mine", "drill", "furnace", "fuel", "plates", "stone", "craft", "second" }

--- Step number that stands for a completed chapter.
chapter1.DONE = #chapter1.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter1.STEPS) do
  number_of[name] = number
end

-- The step reached while making the second pair, once the first one has run.
local function advance_second_pair(step, observed)
  -- The player starts out holding one of each machine, and may pick the first
  -- pair up again. Only count held machines while the first pair stands.
  if observed.drill_feeds_furnace and observed.drills > 0 and observed.furnaces > 0 then
    return number_of.second
  end
  local had_plates = step > number_of.plates or observed.plates >= chapter1.PLATE_GOAL
  if not had_plates then
    return number_of.plates
  end
  return observed.stone >= chapter1.STONE_GOAL and number_of.craft or number_of.stone
end

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so running out of fuel or spending the stone does
--- not send the player to an earlier goal.
---@param step integer
---@param observed Chapter1Observation
---@return integer
function chapter1.advance(step, observed)
  local reached = number_of.walk
  if observed.working_pairs >= chapter1.PAIR_GOAL then
    reached = chapter1.DONE
  elseif observed.working_pairs > 0 or step >= number_of.plates then
    reached = advance_second_pair(step, observed)
  elseif observed.drill_feeds_furnace then
    reached = number_of.fuel
  elseif observed.drill_on_iron then
    reached = number_of.furnace
  elseif observed.hand_mined >= chapter1.ORE_GOAL then
    reached = number_of.drill
  elseif observed.near_iron then
    reached = number_of.mine
  end
  return math.max(step, reached)
end

return chapter1
