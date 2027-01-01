local chapter3 = require("lib.first-factory.chapter3")

local function number_of(name)
  for number, step in ipairs(chapter3.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(changes)
  local observed = {
    electronics = false,
    pumps = 0,
    boilers = 0,
    engines = 0,
    steamed_engines = 0,
    poles = 0,
    electric_inserters = 0,
    powered_furnaces = 0,
    powered_chest_inserters = 0,
  }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("chapter3.advance", function()
  it("starts with copper", function()
    assert.are.equal(number_of("copper"), chapter3.advance(1, state()))
  end)

  it("asks for the machines once electronics is unlocked", function()
    assert.are.equal(number_of("machines"), chapter3.advance(1, state({ electronics = true })))
  end)

  it("needs all three machines", function()
    local observed = state({ electronics = true, pumps = 1, boilers = 1 })
    assert.are.equal(number_of("machines"), chapter3.advance(1, observed))
    observed.engines = 1
    assert.are.equal(number_of("power"), chapter3.advance(1, observed))
  end)

  it("does not skip copper for machines made early", function()
    assert.are.equal(number_of("copper"), chapter3.advance(1, state({ pumps = 1, boilers = 1, engines = 1 })))
  end)

  it("asks for poles and inserters once an engine has steam", function()
    assert.are.equal(number_of("wiring"), chapter3.advance(number_of("power"), state({ steamed_engines = 1 })))
  end)

  it("needs both poles and inserters", function()
    local observed = state({ steamed_engines = 1, poles = chapter3.POLE_GOAL })
    assert.are.equal(number_of("wiring"), chapter3.advance(number_of("wiring"), observed))
    observed.electric_inserters = chapter3.INSERTER_GOAL
    assert.are.equal(number_of("replace"), chapter3.advance(number_of("wiring"), observed))
  end)

  it("keeps asking to replace while the chest or a furnace is left out", function()
    local step = number_of("replace")
    assert.are.equal(step, chapter3.advance(step, state({ powered_furnaces = chapter3.FURNACE_GOAL })))
    local one_furnace = state({ powered_furnaces = 1, powered_chest_inserters = chapter3.CHEST_GOAL })
    assert.are.equal(step, chapter3.advance(step, one_furnace))
  end)

  it("completes once all of them run on electricity", function()
    local observed = state({ powered_furnaces = chapter3.FURNACE_GOAL, powered_chest_inserters = chapter3.CHEST_GOAL })
    assert.are.equal(chapter3.DONE, chapter3.advance(number_of("replace"), observed))
  end)

  it("never goes back", function()
    for step = 1, chapter3.DONE do
      assert.are.equal(step, chapter3.advance(step, state()))
    end
  end)
end)
