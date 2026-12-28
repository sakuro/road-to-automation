local chapter8 = {}

---@class Chapter8Observation
---@field stored_belts integer belts that machines made and inserters put into a chest
---@field stored_inserters integer inserters stored the same way
---@field logistic_packs integer logistic science packs made by machines
---@field logistic_rate integer how many of them in the last two minutes

--- Belts to store. They fit in one slot, the limit that the hint suggests.
chapter8.BELT_GOAL = 50

--- Inserters to store.
chapter8.INSERTER_GOAL = 5

--- Packs to make in two minutes. Two machines make 20 at best, so they may stand
--- still for a moment.
chapter8.RATE_GOAL = 16

--- The time in ticks that the rate is measured over.
chapter8.RATE_WINDOW = 2 * 60 * 60

--- Belts in a chest without a limit that call for advice: two slots full.
chapter8.SURPLUS = 200

--- The goals in the order they are shown, by the names used in the locale.
chapter8.STEPS = { "stores", "logistic", "pace" }

--- Step number that stands for a completed chapter.
chapter8.DONE = #chapter8.STEPS + 1

--- Returns the step to show, given the one shown so far and what was observed.
---
--- The result never goes back. A player who already makes packs skips the
--- goals before.
---@param step integer
---@param observed Chapter8Observation
---@return integer
function chapter8.advance(step, observed)
  local reached = 1
  if observed.stored_belts >= chapter8.BELT_GOAL and observed.stored_inserters >= chapter8.INSERTER_GOAL then
    reached = 2
  end
  if observed.logistic_packs >= 1 then
    reached = 3
  end
  if observed.logistic_rate >= chapter8.RATE_GOAL then
    reached = chapter8.DONE
  end
  return math.max(step, reached)
end

return chapter8
