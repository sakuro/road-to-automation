local chapter8 = require("lib.first-factory.chapter8")

local function state(changes)
  local observed = { stored_belts = 0, stored_inserters = 0, logistic_packs = 0, logistic_rate = 0 }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("chapter8.advance", function()
  it("needs both parts in store", function()
    assert.are.equal(1, chapter8.advance(1, state({ stored_belts = chapter8.BELT_GOAL })))
    assert.are.equal(1, chapter8.advance(1, state({ stored_inserters = chapter8.INSERTER_GOAL })))
    assert.are.equal(
      2,
      chapter8.advance(1, state({ stored_belts = chapter8.BELT_GOAL, stored_inserters = chapter8.INSERTER_GOAL }))
    )
  end)

  it("skips ahead for a player who already makes packs", function()
    assert.are.equal(3, chapter8.advance(1, state({ logistic_packs = 1 })))
  end)

  it("completes at the goal rate", function()
    local observed = state({ logistic_packs = 30, logistic_rate = chapter8.RATE_GOAL - 1 })
    assert.are.equal(3, chapter8.advance(3, observed))
    observed.logistic_rate = chapter8.RATE_GOAL
    assert.are.equal(chapter8.DONE, chapter8.advance(3, observed))
  end)

  it("never goes back", function()
    for step = 1, chapter8.DONE do
      assert.are.equal(step, chapter8.advance(step, state()))
    end
  end)
end)
