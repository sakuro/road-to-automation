local chapter6 = require("lib.first-refinery.chapter6")

local function state(changes)
  local observed = {
    running_engines = 4,
    fed_boilers = 2,
    assembled_circuits = 0,
    assembled_science = 0,
    supplied_labs = 0,
    recent_science = 0,
    circuits_done = true,
    science_done = true,
  }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("oil chapter6.advance", function()
  it("waits for a boiler with coal and its steam engines", function()
    local engines, boilers = chapter6.ENGINE_GOAL, chapter6.BOILER_GOAL
    assert.are.equal(3, chapter6.advance(3, state()))
    assert.are.equal(3, chapter6.advance(3, state({ running_engines = engines })))
    assert.are.equal(3, chapter6.advance(3, state({ fed_boilers = boilers })))
    assert.are.equal(4, chapter6.advance(3, state({ running_engines = engines, fed_boilers = boilers })))
  end)

  it("waits for advanced circuits, then for chemical science packs", function()
    assert.are.equal(1, chapter6.advance(1, state()))
    assert.are.equal(2, chapter6.advance(1, state({ assembled_circuits = 1 })))
    assert.are.equal(2, chapter6.advance(2, state()))
    assert.are.equal(3, chapter6.advance(2, state({ assembled_science = 2 })))
  end)

  it("waits until the packs are made fast enough and reach a lab", function()
    local goal = chapter6.RATE_GOAL
    assert.are.equal(4, chapter6.advance(4, state({ recent_science = goal })))
    assert.are.equal(4, chapter6.advance(4, state({ recent_science = goal - 1, supplied_labs = 4 })))
    assert.are.equal(chapter6.DONE, chapter6.advance(4, state({ recent_science = goal, supplied_labs = 1 })))
  end)

  it("never goes back", function()
    for step = 1, chapter6.DONE do
      assert.are.equal(step, chapter6.advance(step, state()))
    end
  end)
end)

describe("oil chapter6.hint", function()
  it("tells to wait for the research that a goal needs", function()
    assert.are.equal("circuit-research", chapter6.hint("advanced-circuit", state({ circuits_done = false })))
    assert.are.equal("science-research", chapter6.hint("chemical-science", state({ science_done = false })))
  end)

  it("has nothing to say otherwise", function()
    for _, key in ipairs(chapter6.STEPS) do
      assert.is_nil(chapter6.hint(key, state()))
    end
  end)
end)
