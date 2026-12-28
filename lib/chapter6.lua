local chapter6 = {}

---@class Chapter6Observation
---@field next_research_chosen boolean whether the research of this chapter is queued, running, or finished
---@field electric_drills integer electric mining drills held or placed
---@field fed_boilers integer boilers that an inserter supplies with coal
---@field electric_iron_drills integer electric mining drills with power on iron ore

--- Electric mining drills to build: one for the boiler's coal and the rest for iron.
chapter6.DRILL_GOAL = 3

--- Electric mining drills to place on iron ore, one for each burner drill there.
chapter6.IRON_DRILL_GOAL = 2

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
---
--- The boiler comes before the drills on iron ore, because those make it burn
--- coal so much faster that refueling by hand ends in a blackout.
chapter6.STEPS = { "next-research", "electric-drills", "feed-boiler", "electrify" }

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
    if step >= number_of.electrify or observed.fed_boilers >= 1 then
      reached = observed.electric_iron_drills >= chapter6.IRON_DRILL_GOAL and chapter6.DONE or number_of.electrify
    elseif observed.electric_drills >= chapter6.DRILL_GOAL then
      reached = number_of["feed-boiler"]
    else
      reached = number_of["electric-drills"]
    end
  end
  return math.max(step, reached)
end

return chapter6
