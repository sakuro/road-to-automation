local chapter1 = require("lib.first-refinery.chapter1")
local places = require("lib.first-refinery.places")

local function state(changes)
  local observed =
    { fed_boilers = 0, oil_gathering_chosen = false, visited_places = 0, tour_closed = false, stored_steel = 0 }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("oil chapter1.advance", function()
  it("waits until both boilers get coal by themselves", function()
    assert.are.equal(1, chapter1.advance(1, state({ fed_boilers = 1 })))
    assert.are.equal(2, chapter1.advance(1, state({ fed_boilers = 2 })))
  end)

  it("goes on to the tour as soon as the research is chosen", function()
    assert.are.equal(3, chapter1.advance(2, state({ oil_gathering_chosen = true })))
  end)

  it("keeps the last place on screen until the player goes on", function()
    assert.are.equal(3, chapter1.advance(3, state({ visited_places = #places.LIST })))
    assert.are.equal(4, chapter1.advance(3, state({ visited_places = #places.LIST, tour_closed = true })))
  end)

  it("skips the steel when enough is stored already", function()
    local observed = state({ visited_places = #places.LIST, tour_closed = true, stored_steel = chapter1.STEEL_GOAL })
    assert.are.equal(chapter1.DONE, chapter1.advance(3, observed))
  end)

  it("never goes back", function()
    for step = 1, chapter1.DONE do
      assert.are.equal(step, chapter1.advance(step, state()))
    end
  end)
end)
