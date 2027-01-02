local chapter7 = require("lib.first-refinery.chapter7")

local function state(changes)
  local observed = {
    made_heavy = false,
    cracked_heavy = false,
    cracked_light = false,
    cracked_gas_joined = true,
    step_petroleum = 0,
    gas_blocked_lately = false,
    recent_refining = 0,
    advanced_oil_done = true,
    step_minutes = 0,
  }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("oil chapter7.advance", function()
  it("waits for heavy oil, then for its cracking", function()
    assert.are.equal(1, chapter7.advance(1, state()))
    assert.are.equal(2, chapter7.advance(1, state({ made_heavy = true })))
    assert.are.equal(2, chapter7.advance(2, state({ made_heavy = true })))
    assert.are.equal(3, chapter7.advance(2, state({ cracked_heavy = true })))
  end)

  it("waits until light oil is cracked and petroleum gas flows again", function()
    local goal = chapter7.PETROLEUM_GOAL
    assert.are.equal(3, chapter7.advance(3, state({ step_petroleum = goal })))
    assert.are.equal(3, chapter7.advance(3, state({ cracked_light = true, step_petroleum = goal - 1 })))
    assert.are.equal(chapter7.DONE, chapter7.advance(3, state({ cracked_light = true, step_petroleum = goal })))
  end)

  it("waits until the gas from cracking goes somewhere", function()
    local done = { cracked_light = true, step_petroleum = chapter7.PETROLEUM_GOAL, cracked_gas_joined = false }
    assert.are.equal(3, chapter7.advance(3, state(done)))
  end)

  it("shows the last goal before it counts the petroleum gas", function()
    local all = { made_heavy = true, cracked_heavy = true, cracked_light = true, step_petroleum = 9999 }
    assert.are.equal(2, chapter7.advance(1, state(all)))
    assert.are.equal(3, chapter7.advance(2, state(all)))
  end)

  it("never goes back", function()
    for step = 1, chapter7.DONE do
      assert.are.equal(step, chapter7.advance(step, state()))
    end
  end)
end)

describe("oil chapter7.hint", function()
  it("waits for the research, without which more room for gas does not help", function()
    local full = { gas_blocked_lately = true, step_minutes = chapter7.HINT_MINUTES }
    assert.are.equal("gas-full", chapter7.hint("advanced-oil", state(full)))
    full.advanced_oil_done = false
    assert.is_nil(chapter7.hint("advanced-oil", state(full)))
  end)

  it("tells when a refinery stays full of petroleum gas", function()
    local minutes = chapter7.HINT_MINUTES
    assert.is_nil(chapter7.hint("heavy-cracking", state({ gas_blocked_lately = true })))
    assert.are.equal(
      "gas-full",
      chapter7.hint("heavy-cracking", state({ gas_blocked_lately = true, step_minutes = minutes }))
    )
  end)

  it("tells first that the gas from cracking goes nowhere", function()
    local open = { cracked_light = true, cracked_gas_joined = false }
    assert.is_nil(chapter7.hint("light-cracking", state(open)))
    open.step_minutes = chapter7.HINT_MINUTES
    open.gas_blocked_lately = true
    assert.are.equal("gas-outlet", chapter7.hint("light-cracking", state(open)))
  end)

  it("has nothing to say otherwise", function()
    assert.is_nil(chapter7.hint("light-cracking", state({ step_minutes = 60 })))
    assert.is_nil(chapter7.hint("done", state({ gas_blocked_lately = true, step_minutes = 60 })))
  end)
end)
