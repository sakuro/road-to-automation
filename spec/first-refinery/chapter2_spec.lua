local chapter2 = require("lib.first-refinery.chapter2")

local function state(changes)
  local observed = { steel_carried = false, assembled_poles = 0, stored_poles = 0 }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("oil chapter2.advance", function()
  it("goes on once the steel has come far enough", function()
    assert.are.equal(2, chapter2.advance(1, state({ steel_carried = true })))
  end)

  it("accepts poles that are made next to the steel smelter", function()
    assert.are.equal(3, chapter2.advance(1, state({ assembled_poles = 1 })))
  end)

  it("waits until a machine has made a pole", function()
    assert.are.equal(2, chapter2.advance(2, state({ steel_carried = true })))
    assert.are.equal(3, chapter2.advance(2, state({ assembled_poles = 1 })))
  end)

  it("waits until enough poles are stored", function()
    local poles = chapter2.POLE_GOAL
    assert.are.equal(3, chapter2.advance(3, state({ assembled_poles = poles, stored_poles = poles - 1 })))
    assert.are.equal(chapter2.DONE, chapter2.advance(3, state({ assembled_poles = poles, stored_poles = poles })))
  end)

  it("never goes back", function()
    for step = 1, chapter2.DONE do
      assert.are.equal(step, chapter2.advance(step, state()))
    end
  end)
end)
