local chapter1 = require("lib.first-factory.chapter1")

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
    stone = 0,
    drills = 0,
    furnaces = 0,
    drill_on_iron = false,
    drill_feeds_furnace = false,
    working_pairs = 0,
  }
  for key, value in pairs(overrides or {}) do
    result[key] = value
  end
  return result
end

-- The first pair is placed and running.
local function running(overrides)
  local result = state({ drill_on_iron = true, drill_feeds_furnace = true, working_pairs = 1 })
  for key, value in pairs(overrides or {}) do
    result[key] = value
  end
  return result
end

describe("chapter1.advance", function()
  it("starts at walking, although the player holds both machines", function()
    assert.are.equal(number_of("walk"), chapter1.advance(1, state({ drills = 1, furnaces = 1 })))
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

  it("asks for plates once the first pair works", function()
    assert.are.equal(number_of("plates"), chapter1.advance(number_of("fuel"), running()))
  end)

  it("still asks for plates when the stone was gathered first", function()
    local observed = running({ stone = chapter1.STONE_GOAL })
    assert.are.equal(number_of("plates"), chapter1.advance(number_of("plates"), observed))
  end)

  it("asks for stone once enough plates are held", function()
    local observed = running({ plates = chapter1.PLATE_GOAL })
    assert.are.equal(number_of("stone"), chapter1.advance(number_of("plates"), observed))
  end)

  it("asks to craft once the stone is there, even if plates were spent", function()
    local observed = running({ stone = chapter1.STONE_GOAL })
    assert.are.equal(number_of("craft"), chapter1.advance(number_of("stone"), observed))
  end)

  it("goes on to crafting while the first pair is out of fuel", function()
    local observed = running({ working_pairs = 0, stone = chapter1.STONE_GOAL })
    assert.are.equal(number_of("craft"), chapter1.advance(number_of("stone"), observed))
  end)

  it("keeps asking to craft while one machine is missing", function()
    assert.are.equal(number_of("craft"), chapter1.advance(number_of("craft"), running({ drills = 1 })))
  end)

  it("asks to place the second pair once both machines are held", function()
    local observed = running({ drills = 1, furnaces = 1 })
    assert.are.equal(number_of("second"), chapter1.advance(number_of("plates"), observed))
  end)

  it("does not take the first pair, picked up again, for a second one", function()
    local observed = state({ drills = 1, furnaces = 1 })
    assert.are.equal(number_of("plates"), chapter1.advance(number_of("plates"), observed))
  end)

  it("completes with two working pairs from any step", function()
    assert.are.equal(chapter1.DONE, chapter1.advance(1, state({ working_pairs = chapter1.PAIR_GOAL })))
  end)

  it("stays complete", function()
    assert.are.equal(chapter1.DONE, chapter1.advance(chapter1.DONE, state()))
  end)
end)
