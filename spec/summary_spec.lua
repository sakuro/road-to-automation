local summary = require("lib.summary")

describe("summary.texts", function()
  it("returns the sections in their order", function()
    local keys = {}
    for index, text in ipairs(summary.texts("oil-finish")) do
      keys[index] = text[1]
    end
    assert.are.same({
      "road-to-automation.oil-finish-section-growth",
      "road-to-automation.oil-finish-section-stay",
      "road-to-automation.oil-finish-section-freeplay",
    }, keys)
  end)

  it("returns nothing for a chapter without sections", function()
    assert.are.same({}, summary.texts("chapter1"))
  end)
end)
