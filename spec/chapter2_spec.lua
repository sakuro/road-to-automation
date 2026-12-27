local chapter2 = require("lib.chapter2")

local function number_of(name)
  for number, step in ipairs(chapter2.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(overrides)
  local result = { stone = 0, drills = 0, furnaces = 0, working_pairs = 0, belts = 0, inserters = 0, fed_furnaces = 0 }
  for key, value in pairs(overrides or {}) do
    result[key] = value
  end
  return result
end

describe("chapter2.advance", function()
  it("starts at gathering stone", function()
    assert.are.equal(number_of("stone"), chapter2.advance(1, state()))
  end)

  it("asks to craft once enough stone is held", function()
    assert.are.equal(number_of("craft"), chapter2.advance(1, state({ stone = chapter2.STONE_GOAL })))
  end)

  it("asks to place once both machines are held", function()
    assert.are.equal(number_of("second"), chapter2.advance(1, state({ drills = 1, furnaces = 1 })))
  end)

  it("keeps asking to craft while one machine is missing", function()
    assert.are.equal(number_of("craft"), chapter2.advance(number_of("craft"), state({ drills = 1 })))
  end)

  it("asks for belts and inserters once two pairs work", function()
    assert.are.equal(number_of("parts"), chapter2.advance(1, state({ working_pairs = chapter2.PAIR_GOAL })))
  end)

  it("asks to rearrange once enough parts are there", function()
    local observed = state({ belts = chapter2.BELT_GOAL, inserters = chapter2.INSERTER_GOAL })
    assert.are.equal(number_of("arrange"), chapter2.advance(1, observed))
  end)

  it("keeps asking for parts while the belts are short", function()
    local observed = state({ belts = chapter2.BELT_GOAL - 1, inserters = chapter2.INSERTER_GOAL })
    assert.are.equal(number_of("parts"), chapter2.advance(number_of("parts"), observed))
  end)

  it("completes once inserters feed both furnaces", function()
    assert.are.equal(chapter2.DONE, chapter2.advance(1, state({ fed_furnaces = chapter2.PAIR_GOAL })))
  end)

  it("does not go back when the stone is spent", function()
    assert.are.equal(number_of("craft"), chapter2.advance(number_of("craft"), state()))
  end)
end)
