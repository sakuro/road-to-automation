-- Chapter 9 is optional and follows the final page of the main scenario.
local chapter9 = {}

---@class Chapter9Observation
---@field turret_research boolean the technology of the gun turret is researched
---@field defence_arrived boolean a player is at the exercises
---@field defence_exercise string the exercise that is placed now
---@field defence_solved boolean its attack was fended off

---@class RaidState
---@field left integer enemies still alive
---@field lost integer turrets and machines destroyed so far
---@field elapsed integer ticks since the attack began

--- Replaces "chapterN" in the names of the locale: the final page comes before
--- this chapter and shifts its place in the line.
chapter9.LOCALE_PREFIX = "chapter9"

--- The technology that the first goal asks for.
chapter9.RESEARCH = "gun-turret"

--- Magazines that every turret needs before the attack. Players get just as many,
--- so they have to share them out evenly.
chapter9.MAGAZINE_GOAL = 10

--- Ticks after which an attack ends, in case an enemy strays and never arrives.
chapter9.TIME_LIMIT = 2 * 60 * 60

--- The goals in the order they are shown, by the names used in the locale.
chapter9.STEPS = { "turret-research", "defence-visit", "direction", "walls", "chokepoint" }

--- The step after the last goal: the chapter is complete.
chapter9.DONE = #chapter9.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter9.STEPS) do
  number_of[name] = number
end

--- Names the exercise that follows another one.
---@param name string
---@return string? next nil after the last one
function chapter9.exercise_after(name)
  return chapter9.STEPS[number_of[name] + 1]
end

--- Returns the step to show next. It never goes back.
---
--- A solved exercise stays until the player asks for the next one, except the
--- last, which completes the chapter.
---@param step integer
---@param observed Chapter9Observation
---@return integer
function chapter9.advance(step, observed)
  local reached = step
  if reached == number_of["turret-research"] and observed.turret_research then
    reached = number_of["defence-visit"]
  end
  if reached == number_of["defence-visit"] and observed.defence_arrived then
    reached = number_of.direction
  end
  if reached >= number_of.direction and reached < chapter9.DONE then
    reached = math.max(reached, number_of[observed.defence_exercise])
    if observed.defence_solved and not chapter9.exercise_after(observed.defence_exercise) then
      reached = chapter9.DONE
    end
  end
  return reached
end

--- Tells whether the attack can be started: no turret was left without enough
--- ammunition, which is easily forgotten.
---@param turrets integer turrets that stand
---@param loaded integer those of them that hold enough ammunition
---@return boolean
function chapter9.is_ready(turrets, loaded)
  return turrets > 0 and loaded == turrets
end

--- Decides an attack.
---
--- A single lost turret or machine fails it. Walls are there to be damaged.
---@param raid RaidState
---@return "won"|"lost"|nil outcome nil while it goes on
function chapter9.outcome(raid)
  if raid.lost > 0 then
    return "lost"
  elseif raid.left == 0 then
    return "won"
  elseif raid.elapsed >= chapter9.TIME_LIMIT then
    return "lost"
  end
  return nil
end

return chapter9
