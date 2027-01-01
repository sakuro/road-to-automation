local area = require("lib.area")
local places = require("lib.first-refinery.places")

describe("oil places", function()
  it("finds each place at its middle, so that no area hides another", function()
    for _, place in ipairs(places.LIST) do
      assert.are.equal(place.name, places.at(area.center(place)))
    end
  end)

  it("have areas that do not overlap", function()
    for i, a in ipairs(places.LIST) do
      for j = i + 1, #places.LIST do
        local b = places.LIST[j]
        local apart = a.right < b.left or b.right < a.left or a.bottom < b.top or b.bottom < a.top
        assert.is_true(apart, a.name .. " and " .. b.name)
      end
    end
  end)

  it("finds nothing where the player starts", function()
    assert.is_nil(places.at({ x = 30, y = 30 }))
  end)
end)
