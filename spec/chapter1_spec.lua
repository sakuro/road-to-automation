local chapter1 = require("lib.chapter1")

local function number_of(name)
  for number, step in ipairs(chapter1.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(overrides)
  local result = {
    near_iron = false,
    hand_mined = 0,
    plates = 0,
    drill_on_iron = false,
    drill_feeds_furnace = false,
    both_fueled = false,
  }
  for key, value in pairs(overrides or {}) do
    result[key] = value
  end
  return result
end

describe("chapter1.advance", function()
  it("starts at walking", function()
    assert.are.equal(number_of("walk"), chapter1.advance(1, state()))
  end)

  it("asks to mine once the player stands by the iron", function()
    assert.are.equal(number_of("mine"), chapter1.advance(1, state({ near_iron = true })))
  end)

  it("asks for the drill once enough ore was mined by hand", function()
    assert.are.equal(number_of("drill"), chapter1.advance(1, state({ hand_mined = chapter1.ORE_GOAL })))
  end)

  it("asks for the furnace once the drill is on iron", function()
    assert.are.equal(number_of("furnace"), chapter1.advance(1, state({ drill_on_iron = true })))
  end)

  it("asks for fuel once the drill feeds a furnace", function()
    local observed = state({ drill_feeds_furnace = true })
    assert.are.equal(number_of("fuel"), chapter1.advance(number_of("furnace"), observed))
  end)

  it("asks for plates once both machines have fuel", function()
    local observed = state({ drill_feeds_furnace = true, both_fueled = true })
    assert.are.equal(number_of("plates"), chapter1.advance(number_of("fuel"), observed))
  end)

  it("does not go back when the fuel runs out", function()
    local observed = state({ drill_feeds_furnace = true })
    assert.are.equal(number_of("plates"), chapter1.advance(number_of("plates"), observed))
  end)

  it("completes on the plate count from any step", function()
    assert.are.equal(chapter1.DONE, chapter1.advance(1, state({ plates = chapter1.PLATE_GOAL })))
  end)

  it("stays complete", function()
    assert.are.equal(chapter1.DONE, chapter1.advance(chapter1.DONE, state()))
  end)
end)

describe("chapter1.browse", function()
  it("moves back to an earlier goal", function()
    assert.are.equal(2, chapter1.browse(3, -1, 3))
  end)

  it("does not go before the first goal", function()
    assert.are.equal(1, chapter1.browse(1, -1, 3))
  end)

  it("does not show a goal that was not reached", function()
    assert.are.equal(3, chapter1.browse(3, 1, 3))
  end)
end)
