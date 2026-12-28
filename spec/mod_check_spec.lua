local mod_check = require("lib.mod-check")

describe("mod_check.has_others", function()
  it("accepts the base game with this mod", function()
    assert.is_false(mod_check.has_others({ base = "2.1.28", ["road-to-automation"] = "0.0.1" }))
  end)

  it("finds any other mod", function()
    assert.is_true(mod_check.has_others({ base = "2.1.28", ["road-to-automation"] = "0.0.1", other = "1.0.0" }))
  end)
end)
