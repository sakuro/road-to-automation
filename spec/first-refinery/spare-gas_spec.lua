local spare_gas = require("lib.first-refinery.spare-gas")

local function state(changes)
  local observed = { gas_blocked_lately = true, recent_refining = 0, step_minutes = spare_gas.STEP_MINUTES }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("spare_gas.is_in_the_way", function()
  it("is true while a refinery hardly runs because of petroleum gas", function()
    assert.is_true(spare_gas.is_in_the_way(state()))
    assert.is_true(spare_gas.is_in_the_way(state({ recent_refining = spare_gas.MAX_RUNS })))
  end)

  it("is false for a refinery that runs, or that something else stops", function()
    assert.is_false(spare_gas.is_in_the_way(state({ recent_refining = spare_gas.MAX_RUNS + 1 })))
    assert.is_false(spare_gas.is_in_the_way(state({ gas_blocked_lately = false })))
  end)

  it("gives a new goal some time", function()
    assert.is_false(spare_gas.is_in_the_way(state({ step_minutes = spare_gas.STEP_MINUTES / 2 })))
  end)
end)
