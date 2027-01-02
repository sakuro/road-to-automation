local chapter5 = require("lib.first-refinery.chapter5")

local function state(changes)
  local observed = {
    made_plastic = 0,
    made_sulfur = 0,
    stored_plastic = 0,
    stored_sulfur = 0,
  }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("oil chapter5.advance", function()
  it("waits for plastic bars, then for sulfur", function()
    assert.are.equal(1, chapter5.advance(1, state()))
    assert.are.equal(2, chapter5.advance(1, state({ made_plastic = 2 })))
    assert.are.equal(2, chapter5.advance(2, state({ made_plastic = 2 })))
    assert.are.equal(3, chapter5.advance(2, state({ made_plastic = 2, made_sulfur = 2 })))
  end)

  it("accepts sulfur that was made first", function()
    assert.are.equal(1, chapter5.advance(1, state({ made_sulfur = 2 })))
    assert.are.equal(3, chapter5.advance(1, state({ made_plastic = 2, made_sulfur = 2 })))
  end)

  it("waits until enough of both is stored", function()
    local plastic, sulfur = chapter5.PLASTIC_GOAL, chapter5.SULFUR_GOAL
    assert.are.equal(3, chapter5.advance(3, state({ stored_plastic = plastic, stored_sulfur = sulfur - 1 })))
    assert.are.equal(3, chapter5.advance(3, state({ stored_plastic = plastic - 1, stored_sulfur = sulfur })))
    assert.are.equal(chapter5.DONE, chapter5.advance(3, state({ stored_plastic = plastic, stored_sulfur = sulfur })))
  end)

  it("never goes back", function()
    for step = 1, chapter5.DONE do
      assert.are.equal(step, chapter5.advance(step, state()))
    end
  end)
end)
