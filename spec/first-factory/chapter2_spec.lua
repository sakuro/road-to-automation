local chapter2 = require("lib.first-factory.chapter2")

local function number_of(name)
  for number, step in ipairs(chapter2.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(overrides)
  local result = {
    belts = 0,
    inserters = 0,
    fed_furnaces = 0,
    coal_stock = 0,
    coal_furnaces = 0,
    emptied_furnaces = 0,
    collected_plates = 0,
  }
  for key, value in pairs(overrides or {}) do
    result[key] = value
  end
  return result
end

describe("chapter2.advance", function()
  it("starts at making belts and inserters", function()
    assert.are.equal(number_of("parts"), chapter2.advance(1, state()))
  end)

  it("keeps asking for parts while the belts are short", function()
    local observed = state({ belts = chapter2.BELT_GOAL - 1, inserters = chapter2.INSERTER_GOAL })
    assert.are.equal(number_of("parts"), chapter2.advance(1, observed))
  end)

  it("asks to rearrange once enough parts are there", function()
    local observed = state({ belts = chapter2.BELT_GOAL, inserters = chapter2.INSERTER_GOAL })
    assert.are.equal(number_of("arrange"), chapter2.advance(1, observed))
  end)

  it("asks for a chest of coal once inserters feed both furnaces", function()
    assert.are.equal(number_of("stock"), chapter2.advance(1, state({ fed_furnaces = chapter2.FURNACE_GOAL })))
  end)

  it("does not skip the belts for a chest of coal", function()
    assert.are.equal(number_of("parts"), chapter2.advance(1, state({ coal_stock = chapter2.COAL_GOAL })))
  end)

  it("asks to merge the coal once it is in the chest, even while a furnace waits for ore", function()
    local observed = state({ coal_stock = chapter2.COAL_GOAL })
    assert.are.equal(number_of("merge"), chapter2.advance(number_of("stock"), observed))
  end)

  it("does not go back when the coal is taken out", function()
    assert.are.equal(number_of("merge"), chapter2.advance(number_of("merge"), state()))
  end)

  it("asks to collect the plates once coal reaches both furnaces, with or without a chest", function()
    assert.are.equal(number_of("collect"), chapter2.advance(1, state({ coal_furnaces = chapter2.FURNACE_GOAL })))
  end)

  it("keeps asking to collect while one furnace is left out", function()
    local observed = state({ emptied_furnaces = 1, collected_plates = chapter2.PLATE_GOAL })
    assert.are.equal(number_of("collect"), chapter2.advance(number_of("collect"), observed))
  end)

  it("keeps asking to collect while the plates are short", function()
    local observed = state({ emptied_furnaces = chapter2.FURNACE_GOAL, collected_plates = chapter2.PLATE_GOAL - 1 })
    assert.are.equal(number_of("collect"), chapter2.advance(number_of("collect"), observed))
  end)

  it("completes once plates from both furnaces are in one chest", function()
    local observed = state({ emptied_furnaces = chapter2.FURNACE_GOAL, collected_plates = chapter2.PLATE_GOAL })
    assert.are.equal(chapter2.DONE, chapter2.advance(number_of("collect"), observed))
  end)

  it("does not skip the coal for a chest of plates", function()
    local observed = state({ emptied_furnaces = chapter2.FURNACE_GOAL, collected_plates = chapter2.PLATE_GOAL })
    assert.are.equal(number_of("merge"), chapter2.advance(number_of("merge"), observed))
  end)

  it("stays complete when the plates are taken out", function()
    assert.are.equal(chapter2.DONE, chapter2.advance(chapter2.DONE, state()))
  end)
end)
