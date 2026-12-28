local chapter5 = {}

---@class Chapter5Observation
---@field assemblers integer assembling machines held or placed
---@field gear_assemblers integer assembling machines that have made iron gear wheels
---@field pack_assemblers integer assembling machines that have made automation science packs
---@field lab_inserters integer inserters with power or fuel that put into a lab
---@field drill_research_started boolean whether the research of this chapter has moved
---@field assembled_packs integer automation science packs made by assembling machines

--- Assembling machines needed: one for the gears and one for the packs.
chapter5.ASSEMBLER_GOAL = 2

--- Packs to make without crafting by hand.
chapter5.PACK_GOAL = 10

--- What the packs are spent on. Without a research the line stops after 6 packs,
--- short of the goal.
chapter5.RESEARCH = "electric-mining-drill"

--- The goals in the order they are shown, by the names used in the locale.
chapter5.STEPS = { "assemblers", "gears", "assemble", "supply", "automate" }

--- Step number that stands for a completed chapter.
chapter5.DONE = #chapter5.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter5.STEPS) do
  number_of[name] = number
end

--- Tells whether the research of this chapter can be chosen at a step.
---
--- It is held back until the line makes packs, so that it is not done with packs
--- crafted by hand.
---@param step integer
---@return boolean
function chapter5.offers_research(step)
  return step >= number_of.supply
end

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so rebuilding a part of the line does not send
--- the player to an earlier goal.
---@param step integer
---@param observed Chapter5Observation
---@return integer
function chapter5.advance(step, observed)
  local reached = number_of.assemblers
  if step >= number_of.automate or (observed.lab_inserters >= 1 and observed.drill_research_started) then
    reached = observed.assembled_packs >= chapter5.PACK_GOAL and chapter5.DONE or number_of.automate
  elseif observed.pack_assemblers >= 1 then
    reached = number_of.supply
  elseif observed.gear_assemblers >= 1 then
    reached = number_of.assemble
  elseif observed.assemblers >= chapter5.ASSEMBLER_GOAL then
    reached = number_of.gears
  end
  return math.max(step, reached)
end

return chapter5
