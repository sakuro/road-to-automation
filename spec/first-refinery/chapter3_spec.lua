local chapter3 = require("lib.first-refinery.chapter3")

local function state(changes)
  local observed = { assembled_engines = 0, stored_engines = 0 }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("oil chapter3.advance", function()
  it("waits until a machine has made an engine unit", function()
    assert.are.equal(1, chapter3.advance(1, state()))
    assert.are.equal(2, chapter3.advance(1, state({ assembled_engines = 1 })))
  end)

  it("waits until enough engine units are stored", function()
    local goal = chapter3.ENGINE_GOAL
    assert.are.equal(2, chapter3.advance(2, state({ assembled_engines = goal, stored_engines = goal - 1 })))
    assert.are.equal(chapter3.DONE, chapter3.advance(2, state({ assembled_engines = goal, stored_engines = goal })))
  end)

  it("never goes back", function()
    for step = 1, chapter3.DONE do
      assert.are.equal(step, chapter3.advance(step, state()))
    end
  end)
end)
