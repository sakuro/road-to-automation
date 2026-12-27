data:extend({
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
