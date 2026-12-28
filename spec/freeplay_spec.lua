local freeplay = require("lib.freeplay")

describe("freeplay.is_level", function()
  it("recognizes freeplay", function()
    assert.is_true(freeplay.is_level({ level_name = "freeplay", mod_name = "base" }))
  end)

  it("leaves everything else alone", function()
    assert.is_false(freeplay.is_level({ level_name = "first-factory", mod_name = "road-to-automation" }))
    assert.is_false(freeplay.is_level({ level_name = "sandbox", mod_name = "base" }))
    assert.is_false(freeplay.is_level({ level_name = "freeplay", mod_name = "base", is_simulation = true }))
  end)
end)
