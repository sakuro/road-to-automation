local chapter7 = {}

---@class Chapter7Observation
---@field arrived boolean whether a player is or was at the place of the exercises
---@field alt_mode boolean whether a player there sees the details of machines
---@field clean_packs integer packs made in a row without mixed materials

--- Packs to make in a row without mixed materials.
---
--- Taking the surplus off the belt gets about 17 more packs out of the line
--- before it stops again, so the number alone would not prove a repair.
chapter7.PACK_GOAL = 5

--- The goals in the order they are shown, by the names used in the locale.
chapter7.STEPS = { "visit", "alt", "mixed" }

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
  if reached == number_of.mixed and observed.clean_packs >= chapter7.PACK_GOAL then
    reached = chapter7.DONE
  end
  return reached
end

return chapter7
