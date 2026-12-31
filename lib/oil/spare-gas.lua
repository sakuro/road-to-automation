-- Decides when petroleum gas that nobody uses holds up the refinery.
local spare_gas = {}

---@class SpareGasObservation
---@field gas_blocked_lately boolean whether only petroleum gas kept a refinery from running a moment ago
---@field recent_refining integer how often refineries ran within the window
---@field step_minutes number how long the current goal has been shown

--- How long the count of runs looks back, in ticks.
spare_gas.WINDOW = 2 * 60 * 60

--- How long a refinery still counts as blocked, in ticks. It runs once whenever a
--- little gas was used, which must not make the hint come and go.
spare_gas.LATELY = 30 * 60

--- A refinery that is not held up runs 24 times within the window.
spare_gas.MAX_RUNS = 4

--- How long the player may take before the hint: a new recipe has to start first.
spare_gas.STEP_MINUTES = 1

--- Tells whether the player should use up petroleum gas to get the oil flowing.
---@param observed SpareGasObservation
---@return boolean
function spare_gas.is_in_the_way(observed)
  return observed.gas_blocked_lately
    and observed.recent_refining <= spare_gas.MAX_RUNS
    and observed.step_minutes >= spare_gas.STEP_MINUTES
end

return spare_gas
