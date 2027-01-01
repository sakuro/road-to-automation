local construction = require("lib.first-factory.construction")
local forest = require("lib.first-factory.terrain.direction")
local landscape = require("lib.first-factory.landscape")
local plain = require("lib.first-factory.terrain.plain")

local function covered(parts, kind)
  local last = 0
  for _, part in ipairs(parts) do
    if part.kind == kind then
      assert.are.equal(last + 1, part.first)
      last = part.last
    end
  end
  return last
end

describe("construction.plan", function()
  it("covers every row, line, and chunk once", function()
    local terrain = { half = plain.half, rows = plain.rows, plants = forest.plants }
    local parts = construction.plan(terrain)
    assert.are.equal(256, covered(parts, "tiles"))
    assert.are.equal(#landscape.plant_lines(terrain), covered(parts, "plants"))
    assert.are.equal(1, covered(parts, "build"))
    assert.are.equal(64, covered(parts, "decoratives"))
  end)

  it("lays the ground first and lets grass grow last", function()
    local parts = construction.plan(landscape.middle(plain, 64))
    assert.are.equal("tiles", parts[1].kind)
    assert.are.equal("build", parts[33].kind)
    assert.are.equal("decoratives", parts[#parts].kind)
  end)
end)
