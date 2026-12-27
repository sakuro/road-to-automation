local chapter2 = require("lib.chapter2")

local function number_of(name)
  for number, step in ipairs(chapter2.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(overrides)
  local result = { stone = 0, drills = 0, furnaces = 0, working_pairs = 0 }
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

  it("completes with two working pairs from any step", function()
    assert.are.equal(chapter2.DONE, chapter2.advance(1, state({ working_pairs = chapter2.PAIR_GOAL })))
  end)

  it("does not go back when the stone is spent", function()
    assert.are.equal(number_of("craft"), chapter2.advance(number_of("craft"), state()))
  end)
end)
