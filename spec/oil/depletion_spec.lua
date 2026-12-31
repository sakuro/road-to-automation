local depletion = require("lib.oil.depletion")

describe("depletion.news", function()
  local coal = { ore = "coal", position = { x = 1, y = 1 } }
  local iron = { ore = "iron-ore", position = { x = 2, y = 2 } }
  local more_iron = { ore = "iron-ore", position = { x = 3, y = 3 } }

  it("has nothing to tell while all drills run", function()
    assert.are.same({}, depletion.news({}, {}))
  end)

  it("tells about one drill for each kind of ore", function()
    assert.are.same({ coal, iron }, depletion.news({ coal, iron, more_iron }, {}))
  end)

  it("does not tell about the same ore again", function()
    assert.are.same({ iron }, depletion.news({ coal, iron }, { coal = true }))
    assert.are.same({}, depletion.news({ coal, more_iron }, { coal = true, ["iron-ore"] = true }))
  end)
end)
