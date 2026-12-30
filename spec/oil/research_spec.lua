local research = require("lib.oil.research")

describe("oil research", function()
  it("offers oil gathering only", function()
    assert.is_true(research.is_offered("oil-gathering"))
    assert.is_false(research.is_offered("plastics"))
  end)
end)
