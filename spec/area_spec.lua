local area = require("lib.area")

describe("area", function()
  local box = { left = 1, top = 2, right = 5, bottom = 4 }

  it("has a middle", function()
    assert.are.same({ x = 3, y = 3 }, area.center(box))
  end)

  it("contains its edges and nothing beyond", function()
    assert.is_true(area.contains(box, { x = 1, y = 4 }))
    assert.is_false(area.contains(box, { x = 0.9, y = 3 }))
    assert.is_false(area.contains(box, { x = 3, y = 4.1 }))
  end)
end)
