local chapter4 = require("lib.first-refinery.chapter4")

local function state(changes)
  local observed = {
    pumped_crude = false,
    refineries = 0,
    made_petroleum = false,
    oil_gathering_done = true,
    step_minutes = 0,
  }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("oil chapter4.advance", function()
  it("waits until crude oil was pumped", function()
    assert.are.equal(1, chapter4.advance(1, state()))
    assert.are.equal(2, chapter4.advance(1, state({ pumped_crude = true })))
  end)

  it("waits for an oil refinery", function()
    assert.are.equal(2, chapter4.advance(2, state({ pumped_crude = true })))
    assert.are.equal(3, chapter4.advance(2, state({ pumped_crude = true, refineries = 1 })))
  end)

  it("waits for petroleum gas", function()
    assert.are.equal(3, chapter4.advance(3, state({ refineries = 1 })))
    assert.are.equal(chapter4.DONE, chapter4.advance(3, state({ made_petroleum = true })))
  end)

  it("never goes back", function()
    for step = 1, chapter4.DONE do
      assert.are.equal(step, chapter4.advance(step, state()))
    end
  end)
end)

describe("oil chapter4.hint", function()
  it("tells to wait while pumpjacks cannot be crafted", function()
    assert.are.equal("research", chapter4.hint("pumpjack", state({ oil_gathering_done = false })))
    assert.is_nil(chapter4.hint("pumpjack", state()))
  end)

  it("tells about stone bricks only after a while without an oil refinery", function()
    local late = chapter4.HINT_MINUTES
    assert.is_nil(chapter4.hint("refinery", state({ step_minutes = late / 2 })))
    assert.are.equal("bricks", chapter4.hint("refinery", state({ step_minutes = late })))
  end)

  it("keeps the way to make stone bricks for reading the goal again", function()
    assert.are.equal("bricks", chapter4.LASTING_HINTS.refinery)
  end)

  it("has nothing to say about the last goal", function()
    assert.is_nil(chapter4.hint("petroleum", state({ step_minutes = 60 })))
  end)
end)
