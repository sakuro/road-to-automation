local direction = require("lib.terrain.direction")
local landscape = require("lib.landscape")

describe("landscape.runs", function()
  it("reads a letter and a count for each run", function()
    assert.are.same({ { letter = "a", count = 51 }, { letter = "b", count = 3 } }, landscape.runs("a51b3"))
  end)
end)

describe("landscape.spots", function()
  it("reads positions with signs and fractions", function()
    assert.are.same({ { x = -1.5, y = 20 }, { x = 3, y = -0.4 } }, landscape.spots("-1.5,20 3,-0.4"))
  end)
end)

describe("the terrain modules", function()
  it("cover the whole map with known tiles", function()
    assert.are.equal(2 * direction.half, #direction.rows)
    for number, row in ipairs(direction.rows) do
      local width = 0
      for _, run in ipairs(landscape.runs(row)) do
        assert.is_string(direction.legend[run.letter])
        width = width + run.count
      end
      assert.are.equal(2 * direction.half, width, "row " .. number)
    end
  end)
end)
