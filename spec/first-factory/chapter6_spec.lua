local chapter6 = require("lib.first-factory.chapter6")

local function number_of(name)
  for number, step in ipairs(chapter6.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(changes)
  local observed = { next_research_chosen = false, electric_drills = 0, fed_boilers = 0, electric_iron_drills = 0 }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("chapter6.advance", function()
  it("asks for the next research first, even with everything else built", function()
    local observed = state({ electric_drills = 3, fed_boilers = 1, electric_iron_drills = 2 })
    assert.are.equal(1, chapter6.advance(1, observed))
  end)

  it("asks for drills once the research is chosen", function()
    local observed = state({ next_research_chosen = true, electric_drills = 2 })
    assert.are.equal(number_of("electric-drills"), chapter6.advance(1, observed))
  end)

  it("asks to feed the boiler before the drills on iron ore count", function()
    local held = state({ next_research_chosen = true, electric_drills = 3 })
    assert.are.equal(number_of("feed-boiler"), chapter6.advance(number_of("electric-drills"), held))
    local placed = state({ next_research_chosen = true, electric_drills = 3, electric_iron_drills = 2 })
    assert.are.equal(number_of("feed-boiler"), chapter6.advance(number_of("feed-boiler"), placed))
  end)

  it("asks to place the drills on iron ore, until both have power", function()
    local electrify = number_of("electrify")
    local fed = state({ next_research_chosen = true, electric_drills = 3, fed_boilers = 1, electric_iron_drills = 1 })
    assert.are.equal(electrify, chapter6.advance(number_of("feed-boiler"), fed))
    local both = state({ next_research_chosen = true, electric_drills = 3, electric_iron_drills = 2 })
    assert.are.equal(chapter6.DONE, chapter6.advance(electrify, both))
  end)

  it("goes on although the research was cancelled", function()
    assert.are.equal(
      number_of("feed-boiler"),
      chapter6.advance(number_of("electric-drills"), state({ electric_drills = 3 }))
    )
  end)

  it("never goes back", function()
    for step = 1, chapter6.DONE do
      assert.are.equal(step, chapter6.advance(step, state()))
    end
  end)
end)
