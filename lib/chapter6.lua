local chapter6 = {}

---@class Chapter6Observation
---@field next_research_chosen boolean whether the research of this chapter is queued, running, or finished
---@field electric_drills integer electric mining drills held or placed
---@field electric_iron_drills integer electric mining drills with power on iron ore

--- Electric mining drills to build, one for each burner drill on iron ore.
chapter6.DRILL_GOAL = 2

--- The research to look for.
chapter6.RESEARCH = "logistic-science-pack"

--- Technologies to offer from this chapter on: the ones about production that
--- need no more than the first two science packs. Searching only makes sense
--- with a number of them on the screen.
chapter6.TECHNOLOGIES = {
  chapter6.RESEARCH,
  "advanced-material-processing",
  "automation-2",
  "concrete",
  "electric-energy-distribution-1",
  "fast-inserter",
  "lamp",
  "landfill",
  "logistics",
  "logistics-2",
  "research-speed-1",
  "research-speed-2",
  "solar-energy",
  "steel-processing",
  "toolbelt",
}

--- The goals in the order they are shown, by the names used in the locale.
chapter6.STEPS = { "next-research", "electric-drills", "electrify" }

--- Step number that stands for a completed chapter.
chapter6.DONE = #chapter6.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter6.STEPS) do
  number_of[name] = number
end

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so moving a drill does not send the player to an
--- earlier goal.
---@param step integer
---@param observed Chapter6Observation
---@return integer
function chapter6.advance(step, observed)
  local reached = number_of["next-research"]
  if step > reached or observed.next_research_chosen then
    if observed.electric_iron_drills >= chapter6.DRILL_GOAL then
      reached = chapter6.DONE
    elseif observed.electric_drills >= chapter6.DRILL_GOAL then
      reached = number_of.electrify
    else
      reached = number_of["electric-drills"]
    end
  end
  return math.max(step, reached)
end

return chapter6
