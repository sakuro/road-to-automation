local chapter4 = require("lib.first-factory.chapter4")

local function number_of(name)
  for number, step in ipairs(chapter4.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(changes)
  local observed = { labs = 0, powered_labs = 0, packs = 0, research_percent = 0, automation = false }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("chapter4.advance", function()
  it("starts with the lab", function()
    assert.are.equal(number_of("lab"), chapter4.advance(1, state()))
  end)

  it("asks to place the lab, and stays there until it has power", function()
    assert.are.equal(number_of("place"), chapter4.advance(1, state({ labs = 1 })))
    assert.are.equal(number_of("place"), chapter4.advance(number_of("place"), state({ labs = 1 })))
  end)

  it("asks for packs once the lab has power", function()
    assert.are.equal(number_of("packs"), chapter4.advance(2, state({ labs = 1, powered_labs = 1, packs = 9 })))
  end)

  it("asks to choose the research once the packs are ready", function()
    local observed = state({ labs = 1, powered_labs = 1, packs = chapter4.PACK_GOAL })
    assert.are.equal(number_of("research"), chapter4.advance(number_of("packs"), observed))
  end)

  it("waits once the research moves, although packs were used up", function()
    local observed = state({ labs = 1, powered_labs = 1, packs = 9, research_percent = 1 })
    assert.are.equal(number_of("wait"), chapter4.advance(number_of("research"), observed))
  end)

  it("completes with the research", function()
    local observed = state({ research_percent = 100, automation = true })
    assert.are.equal(chapter4.DONE, chapter4.advance(number_of("wait"), observed))
  end)

  it("never goes back", function()
    for step = 1, chapter4.DONE do
      assert.are.equal(step, chapter4.advance(step, state()))
    end
  end)
end)

describe("chapter4.needs_research_screen", function()
  it("is false until the packs are ready", function()
    assert.is_false(chapter4.needs_research_screen(number_of("packs")))
    assert.is_true(chapter4.needs_research_screen(number_of("research")))
    assert.is_true(chapter4.needs_research_screen(chapter4.DONE))
  end)
end)
