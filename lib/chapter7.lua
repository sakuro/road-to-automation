local chapter7 = {}

---@class Chapter7Observation
---@field arrived boolean whether a player is or was at the place of the exercises
---@field exercise string the exercise that is placed now, by the name of its step
---@field alt_mode boolean whether a player there sees the details of machines
---@field clean_packs integer packs made in a row without mixed materials
---@field delivered_packs integer packs that inserters put into a chest
---@field powered_drills integer electric drills with enough power
---@field power_steady boolean whether all drills have had enough power for a while
---@field pack_rate integer packs made in the last minute

--- Packs to make in a row without mixed materials.
---
--- Taking the surplus off the belt gets about 17 more packs out of the line
--- before it stops again, so the number alone would not prove a repair.
chapter7.PACK_GOAL = 5

--- Packs that have to arrive in the chest of the blocked line.
chapter7.DELIVERY_GOAL = 10

--- Electric drills that need enough power: all that the exercise places, so
--- that removing some to save power does not count.
chapter7.POWERED_DRILL_GOAL = 12

--- Packs a minute for the slow line. Five machines and two furnaces make 30, and
--- neither more machines nor another furnace alone gets beyond 19.
chapter7.RATE_GOAL = 25

local MINUTE = 60 * 60
local SECOND = 60

--- The goals in the order they are shown, by the names used in the locale.
chapter7.STEPS = { "visit", "alt", "mixed", "blocked", "shortage", "slow" }

--- Step number that stands for a completed chapter.
chapter7.DONE = #chapter7.STEPS + 1

local number_of = {}
for number, name in ipairs(chapter7.STEPS) do
  number_of[name] = number
end

--- Counts the packs made since materials were last mixed.
---@param clean integer the count so far
---@param before integer packs made in all at the previous look
---@param now integer packs made in all now; less than before if a machine was picked up
---@param mixed boolean whether a lane carries more than one material
---@return integer
function chapter7.count_clean(clean, before, now, mixed)
  if mixed then
    return 0
  end
  return clean + math.max(0, now - before)
end

--- Notes how many packs were made so far, and returns how many of them in the
--- last minute.
---@param history { tick: integer, total: integer }[] earlier notes, oldest first; changed in place
---@param tick integer
---@param total integer
---@return integer
function chapter7.record_rate(history, tick, total)
  local last = history[#history]
  if not last or tick - last.tick >= SECOND then
    history[#history + 1] = { tick = tick, total = total }
  end
  while history[2] and history[2].tick <= tick - MINUTE do
    table.remove(history, 1)
  end
  return total - history[1].total
end

--- Tells whether an exercise meets its goal.
---@param name string
---@param observed Chapter7Observation
---@return boolean
function chapter7.is_solved(name, observed)
  if name == "mixed" then
    return observed.clean_packs >= chapter7.PACK_GOAL
  elseif name == "blocked" then
    return observed.delivered_packs >= chapter7.DELIVERY_GOAL
  elseif name == "shortage" then
    return observed.power_steady
  end
  return observed.pack_rate >= chapter7.RATE_GOAL
end

--- Names the exercise that follows another.
---@param name string
---@return string? next nil after the last one
function chapter7.exercise_after(name)
  return chapter7.STEPS[number_of[name] + 1]
end

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back, so returning to the factory does not repeat the
--- earlier goals.
---@param step integer
---@param observed Chapter7Observation
---@return integer
function chapter7.advance(step, observed)
  local reached = step
  if reached == number_of.visit and observed.arrived then
    reached = number_of.alt
  end
  if reached == number_of.alt and observed.alt_mode then
    reached = number_of.mixed
  end
  -- The player asks for the next exercise, which changes the line and the goal
  -- together. Solving one only offers it.
  if reached >= number_of.mixed and reached < chapter7.DONE then
    reached = math.max(reached, number_of[observed.exercise])
  end
  if reached == number_of.slow and chapter7.is_solved("slow", observed) then
    reached = chapter7.DONE
  end
  return reached
end

return chapter7
