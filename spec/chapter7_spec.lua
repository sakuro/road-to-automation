local chapter7 = require("lib.chapter7")

local function number_of(name)
  for number, step in ipairs(chapter7.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(changes)
  local observed = { arrived = false, alt_mode = false, clean_packs = 0 }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("chapter7.advance", function()
  it("waits for the player to travel, whatever else holds", function()
    assert.are.equal(1, chapter7.advance(1, state({ alt_mode = true, clean_packs = 5 })))
  end)

  it("asks for Alt-mode on arrival, unless it is already on", function()
    assert.are.equal(number_of("alt"), chapter7.advance(1, state({ arrived = true })))
    assert.are.equal(number_of("mixed"), chapter7.advance(1, state({ arrived = true, alt_mode = true })))
  end)

  it("completes with enough packs in a row", function()
    local mixed = number_of("mixed")
    assert.are.equal(mixed, chapter7.advance(mixed, state({ clean_packs = chapter7.PACK_GOAL - 1 })))
    assert.are.equal(chapter7.DONE, chapter7.advance(mixed, state({ clean_packs = chapter7.PACK_GOAL })))
  end)

  it("never goes back", function()
    for step = 1, chapter7.DONE do
      assert.are.equal(step, chapter7.advance(step, state()))
    end
  end)
end)

describe("chapter7.count_clean", function()
  it("adds the packs made since the last look", function()
    assert.are.equal(4, chapter7.count_clean(1, 10, 13, false))
  end)

  it("starts over when materials are mixed", function()
    assert.are.equal(0, chapter7.count_clean(4, 10, 13, true))
  end)

  it("keeps the count when a machine was picked up", function()
    assert.are.equal(4, chapter7.count_clean(4, 10, 0, false))
  end)
end)
