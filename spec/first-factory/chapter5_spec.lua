local chapter5 = require("lib.first-factory.chapter5")

local function number_of(name)
  for number, step in ipairs(chapter5.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(changes)
  local observed = {
    assemblers = 0,
    gear_assemblers = 0,
    pack_assemblers = 0,
    lab_inserters = 0,
    drill_research_started = false,
    assembled_packs = 0,
  }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("chapter5.advance", function()
  it("asks for two assembling machines", function()
    assert.are.equal(number_of("assemblers"), chapter5.advance(1, state({ assemblers = 1 })))
    assert.are.equal(number_of("gears"), chapter5.advance(1, state({ assemblers = 2 })))
  end)

  it("follows the line as each machine makes something", function()
    local gears = state({ assemblers = 2, gear_assemblers = 1 })
    assert.are.equal(number_of("assemble"), chapter5.advance(number_of("gears"), gears))
    local packs = state({ assemblers = 2, gear_assemblers = 1, pack_assemblers = 1, assembled_packs = 1 })
    assert.are.equal(number_of("supply"), chapter5.advance(number_of("assemble"), packs))
  end)

  it("needs both an inserter at the lab and the research", function()
    local supply = number_of("supply")
    assert.are.equal(supply, chapter5.advance(supply, state({ pack_assemblers = 1, lab_inserters = 1 })))
    assert.are.equal(supply, chapter5.advance(supply, state({ pack_assemblers = 1, drill_research_started = true })))
    local both = state({ pack_assemblers = 1, lab_inserters = 1, drill_research_started = true, assembled_packs = 3 })
    assert.are.equal(number_of("automate"), chapter5.advance(supply, both))
  end)

  it("completes with enough assembled packs", function()
    local automate = number_of("automate")
    assert.are.equal(automate, chapter5.advance(automate, state({ assembled_packs = chapter5.PACK_GOAL - 1 })))
    assert.are.equal(chapter5.DONE, chapter5.advance(automate, state({ assembled_packs = chapter5.PACK_GOAL })))
  end)

  it("does not complete on packs alone", function()
    local observed = state({ pack_assemblers = 1, assembled_packs = chapter5.PACK_GOAL })
    assert.are.equal(number_of("supply"), chapter5.advance(number_of("supply"), observed))
  end)

  it("never goes back", function()
    for step = 1, chapter5.DONE do
      assert.are.equal(step, chapter5.advance(step, state()))
    end
  end)
end)

describe("chapter5.offers_research", function()
  it("waits until the line makes packs", function()
    assert.is_false(chapter5.offers_research(number_of("assemble")))
    assert.is_true(chapter5.offers_research(number_of("supply")))
  end)
end)
