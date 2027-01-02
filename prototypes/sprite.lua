-- Whole pictures, since a button draws every layer of a sprite in its center and
-- ignores the shift, so the arrows of the game cannot be combined with a bar.
local function button_picture(name)
  return {
    type = "sprite",
    name = "road-to-automation-" .. name,
    filename = "__road-to-automation__/graphics/" .. name .. ".png",
    size = 32,
    mipmap_count = 2,
    flags = { "gui-icon" },
  }
end

data:extend({
  button_picture("chapter-start"),
  button_picture("chapter-end"),
  -- The picture of an empty fuel slot, so that a hint can show where the fuel
  -- goes. The game only defines it as part of burner-usage, which rich text
  -- cannot refer to.
  {
    type = "sprite",
    name = "road-to-automation-fuel-slot",
    filename = "__core__/graphics/icons/mip/empty-fuel-slot.png",
    size = 64,
    mipmap_count = 2,
    flags = { "gui-icon" },
  },
})
