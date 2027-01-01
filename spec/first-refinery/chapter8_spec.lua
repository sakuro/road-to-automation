local chapter8 = require("lib.first-refinery.chapter8")

local function state(changes)
  local observed = {
    made_lubricant = false,
    assembled_motors = 0,
    recent_motors = 0,
    controlled_pumps = 0,
    gas_blocked_lately = false,
    recent_refining = 0,
    step_minutes = 60,
    lubricant_done = true,
    electric_engine_done = true,
    circuit_network_done = true,
  }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("oil chapter8.advance", function()
  it("waits for lubricant, then for an electric engine unit", function()
    assert.are.equal(1, chapter8.advance(1, state()))
    assert.are.equal(2, chapter8.advance(1, state({ made_lubricant = true })))
    assert.are.equal(2, chapter8.advance(2, state()))
    assert.are.equal(3, chapter8.advance(2, state({ assembled_motors = 1 })))
  end)

  it("waits for the pace and for a pump with a condition", function()
    local goal = chapter8.MOTOR_GOAL
    assert.are.equal(3, chapter8.advance(3, state({ recent_motors = goal })))
    assert.are.equal(3, chapter8.advance(3, state({ recent_motors = goal - 1, controlled_pumps = 1 })))
    assert.are.equal(chapter8.DONE, chapter8.advance(3, state({ recent_motors = goal, controlled_pumps = 1 })))
  end)

  it("never goes back", function()
    for step = 1, chapter8.DONE do
      assert.are.equal(step, chapter8.advance(step, state()))
    end
  end)
end)

describe("oil chapter8.holds_back", function()
  local heavy_oil = { type = "fluid", name = "heavy-oil" }

  it("accepts a condition that waits for more than some amount", function()
    assert.is_true(chapter8.holds_back({ first_signal = heavy_oil, comparator = ">", constant = 300 }))
    assert.is_true(chapter8.holds_back({ first_signal = heavy_oil, comparator = "≥", constant = 1000 }))
    assert.is_true(chapter8.holds_back({ first_signal = heavy_oil, comparator = ">", second_signal = heavy_oil }))
  end)

  it("waits until the whole condition is chosen", function()
    assert.is_false(chapter8.holds_back(nil))
    assert.is_false(chapter8.holds_back({ comparator = ">", constant = 300 }))
    assert.is_false(chapter8.holds_back({ first_signal = heavy_oil, comparator = "<", constant = 0 }))
    assert.is_false(chapter8.holds_back({ first_signal = heavy_oil, comparator = ">", constant = 0 }))
  end)
end)

describe("oil chapter8.hint", function()
  it("tells to wait for the research that a goal needs", function()
    assert.are.equal("lubricant-research", chapter8.hint("lubricant", state({ lubricant_done = false })))
    assert.are.equal(
      "electric-engine-research",
      chapter8.hint("electric-engine", state({ electric_engine_done = false }))
    )
    assert.are.equal("circuit-network-research", chapter8.hint("control", state({ circuit_network_done = false })))
  end)

  it("tells when petroleum gas stops the refinery", function()
    assert.are.equal("gas-full", chapter8.hint("control", state({ gas_blocked_lately = true })))
    assert.is_nil(chapter8.hint("control", state({ gas_blocked_lately = true, recent_refining = 24 })))
  end)

  it("has nothing to say otherwise", function()
    for _, key in ipairs(chapter8.STEPS) do
      assert.is_nil(chapter8.hint(key, state()))
    end
    assert.is_nil(chapter8.hint("done", state({ gas_blocked_lately = true })))
  end)
end)
