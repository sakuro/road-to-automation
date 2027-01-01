local chapter3 = {}

---@class Chapter3Observation
---@field electronics boolean whether poles and inserters can be crafted
---@field pumps integer offshore pumps held or placed
---@field boilers integer boilers held or placed
---@field engines integer steam engines held or placed
---@field steamed_engines integer placed steam engines that hold steam
---@field poles integer small electric poles held or placed
---@field electric_inserters integer electric inserters held or placed
---@field powered_furnaces integer iron furnaces that a powered inserter takes from
---@field powered_chest_inserters integer powered inserters that fill a chest of iron plates

--- Copper plates that unlock electronics. The game decides when that happens;
--- this is only the number to show.
chapter3.COPPER_GOAL = 10

--- Poles to have ready: four reach from the lake to the furnaces, and the rest
--- cover the chest and detours.
chapter3.POLE_GOAL = 6

--- The inserters of chapter 2 that carry no coal: two at furnaces, one at the chest.
chapter3.FURNACE_GOAL = 2
chapter3.CHEST_GOAL = 1
chapter3.INSERTER_GOAL = chapter3.FURNACE_GOAL + chapter3.CHEST_GOAL

--- The goals in the order they are shown, by the names used in the locale.
chapter3.STEPS = { "copper", "machines", "power", "wiring", "replace" }

--- Step number that stands for a completed chapter.
chapter3.DONE = #chapter3.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter3.STEPS) do
  number_of[name] = number
end

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so a boiler that runs out of coal does not send
--- the player to an earlier goal.
---@param step integer
---@param observed Chapter3Observation
---@return integer
function chapter3.advance(step, observed)
  local reached = number_of.copper
  if step > number_of.power or observed.steamed_engines >= 1 then
    local replaced = observed.powered_furnaces >= chapter3.FURNACE_GOAL
      and observed.powered_chest_inserters >= chapter3.CHEST_GOAL
    local ready = observed.poles >= chapter3.POLE_GOAL and observed.electric_inserters >= chapter3.INSERTER_GOAL
    reached = replaced and chapter3.DONE or ready and number_of.replace or number_of.wiring
  elseif step > number_of.copper or observed.electronics then
    local crafted = observed.pumps >= 1 and observed.boilers >= 1 and observed.engines >= 1
    reached = crafted and number_of.power or number_of.machines
  end
  return math.max(step, reached)
end

return chapter3
