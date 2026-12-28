-- Chapter 9 is optional and follows the final page of the main scenario.
local chapter9 = {}

---@class Chapter9Observation
---@field turret_research boolean the technology of the gun turret is researched
---@field loaded_turrets integer gun turrets in the zone that hold enough ammunition
---@field raid_won boolean a raid was fended off

---@class RaidState
---@field left integer enemies still alive
---@field lost integer entities of the factory destroyed so far
---@field elapsed integer ticks since the raid began

--- Replaces "chapterN" in the names of the locale: the final page comes before
--- this chapter and shifts its place in the line.
chapter9.KEY = "chapter9"

--- The technology that the first goal asks for.
chapter9.RESEARCH = "gun-turret"

--- Turrets to place. One was enough in tests; the second covers for a bad spot.
chapter9.TURRET_GOAL = 2

--- Magazines that each turret needs.
chapter9.MAGAZINE_GOAL = 5

--- Enemies in a raid.
chapter9.WAVE = 10

--- Destroyed entities that a defence may cost.
chapter9.LOSS_LIMIT = 3

--- Ticks after which a raid ends, in case an enemy strays and never arrives.
chapter9.TIME_LIMIT = 2 * 60 * 60

--- The goals in the order they are shown, by the names used in the locale.
chapter9.STEPS = { "turret-research", "turrets", "raid" }

--- Step number that stands for a completed chapter.
chapter9.DONE = #chapter9.STEPS + 1

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back.
---@param step integer
---@param observed Chapter9Observation
---@return integer
function chapter9.advance(step, observed)
  local reached = 1
  if observed.turret_research then
    reached = 2
  end
  if chapter9.is_ready(observed) then
    reached = 3
  end
  if observed.raid_won then
    reached = chapter9.DONE
  end
  return math.max(step, reached)
end

--- Tells whether a raid may begin.
---
--- Asked again before every raid, since turrets can be lost or run empty.
---@param observed Chapter9Observation
---@return boolean
function chapter9.is_ready(observed)
  return observed.loaded_turrets >= chapter9.TURRET_GOAL
end

--- Returns how a raid ended, or nil while it goes on.
---@param raid RaidState
---@return "won"|"lost"|nil
function chapter9.outcome(raid)
  if raid.lost > chapter9.LOSS_LIMIT then
    return "lost"
  elseif raid.left == 0 then
    return "won"
  elseif raid.elapsed >= chapter9.TIME_LIMIT then
    return "lost"
  end
  return nil
end

return chapter9
