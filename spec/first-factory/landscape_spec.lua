local landscape = require("lib.first-factory.landscape")
local pass = require("lib.first-factory.terrain.chokepoint")
local plain = require("lib.first-factory.terrain.plain")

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

describe("landscape.middle", function()
  it("cuts the same margin off every side", function()
    local terrain = { half = 3, legend = {}, rows = { "a6", "a2b4", "a1b1a4", "b5a1", "a6", "b6" } }
    assert.are.same({ "a1b3", "b1a3", "b4", "a4" }, landscape.middle(terrain, 2).rows)
  end)
end)

describe("landscape.overlay", function()
  it("shows the ground where there is no water", function()
    local rows = landscape.overlay({ "a4b2", "a6", "b6" }, { "z1u2z3", "z6", "u6" })
    assert.are.same({ "a1u2a1b2", "a6", "u6" }, rows)
  end)
end)

describe("the terrain modules", function()
  local function check(terrain, legend)
    assert.are.equal(2 * terrain.half, #terrain.rows)
    for number, row in ipairs(terrain.rows) do
      local width = 0
      for _, run in ipairs(landscape.runs(row)) do
        assert.is_string(legend[run.letter])
        width = width + run.count
      end
      assert.are.equal(2 * terrain.half, width, "row " .. number)
    end
  end

  it("cover the whole map with known tiles", function()
    check(plain, plain.legend)
    check(pass, { u = pass.legend.u, z = "the ground below" })
  end)

  it("use other letters for water than for the ground", function()
    for letter in pairs(pass.legend) do
      assert.is_nil(plain.legend[letter])
    end
  end)
end)
