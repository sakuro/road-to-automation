local chapter6 = require("lib.chapter6")

local function number_of(name)
  for number, step in ipairs(chapter6.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(changes)
  local observed = { next_research_chosen = false, electric_drills = 0, electric_iron_drills = 0 }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("chapter6.advance", function()
  it("asks for the next research first, even with drills at hand", function()
    assert.are.equal(1, chapter6.advance(1, state({ electric_drills = 2, electric_iron_drills = 2 })))
  end)

  it("asks for drills once the research is chosen", function()
    local observed = state({ next_research_chosen = true, electric_drills = 1 })
    assert.are.equal(number_of("electric-drills"), chapter6.advance(1, observed))
  end)

  it("asks to place the drills, until both have power on iron ore", function()
    local held = state({ next_research_chosen = true, electric_drills = 2 })
    assert.are.equal(number_of("electrify"), chapter6.advance(number_of("electric-drills"), held))
    local one = state({ next_research_chosen = true, electric_drills = 2, electric_iron_drills = 1 })
    assert.are.equal(number_of("electrify"), chapter6.advance(number_of("electrify"), one))
    local both = state({ next_research_chosen = true, electric_drills = 2, electric_iron_drills = 2 })
    assert.are.equal(chapter6.DONE, chapter6.advance(number_of("electrify"), both))
  end)

  it("goes on although the research was cancelled", function()
    local observed = state({ electric_drills = 2 })
    assert.are.equal(number_of("electrify"), chapter6.advance(number_of("electric-drills"), observed))
  end)

  it("never goes back", function()
    for step = 1, chapter6.DONE do
      assert.are.equal(step, chapter6.advance(step, state()))
    end
  end)
end)
