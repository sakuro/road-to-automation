local chapter4 = {}

---@class Chapter4Observation
---@field labs integer labs held or placed
---@field powered_labs integer placed labs that have power
---@field packs integer automation science packs held or in labs
---@field research_percent integer progress of the first research, 100 once finished
---@field automation boolean whether the first research is finished

--- Packs that the first research takes.
chapter4.PACK_GOAL = 10

--- The only research to choose in this chapter, so that no pack is spent elsewhere.
chapter4.RESEARCH = "automation"

--- The goals in the order they are shown, by the names used in the locale.
chapter4.STEPS = { "lab", "place", "packs", "research", "wait" }

--- Step number that stands for a completed chapter.
chapter4.DONE = #chapter4.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter4.STEPS) do
  number_of[name] = number
end

--- Tells whether a step is one where the player needs the research screen.
---@param step integer
---@return boolean
function chapter4.needs_research_screen(step)
  return step >= number_of.research
end

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so the packs that the research uses up do not
--- send the player to craft them again.
---@param step integer
---@param observed Chapter4Observation
---@return integer
function chapter4.advance(step, observed)
  local reached = number_of.lab
  if observed.automation then
    reached = chapter4.DONE
  elseif observed.research_percent > 0 then
    reached = number_of.wait
  elseif step > number_of.place or observed.powered_labs >= 1 then
    reached = observed.packs >= chapter4.PACK_GOAL and number_of.research or number_of.packs
  elseif observed.labs >= 1 then
    reached = number_of.place
  end
  return math.max(step, reached)
end

return chapter4
