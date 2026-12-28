-- Counts how much was made lately, from notes of the total so far.
local rate = {}

local SECOND = 60

---@class RateNote
---@field tick integer
---@field total integer

--- Notes the total made so far, and returns how much of it is recent.
---@param history RateNote[] earlier notes, oldest first; changed in place
---@param tick integer
---@param total integer
---@param window integer how many ticks count as recent
---@return integer
function rate.record(history, tick, total, window)
  local last = history[#history]
  if not last or tick - last.tick >= SECOND then
    history[#history + 1] = { tick = tick, total = total }
  end
  while history[2] and history[2].tick <= tick - window do
    table.remove(history, 1)
  end
  return total - history[1].total
end

return rate
