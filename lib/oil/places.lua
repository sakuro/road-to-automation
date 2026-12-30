-- The places of the ready-made factory to look at, as they are on the map.
local places = {}

---@class Place
---@field name string what the names of the locale end with
---@field icon SignalID marks the place on the map
---@field left number
---@field top number
---@field right number
---@field bottom number

--- The places in the order they are listed. The areas do not overlap.
places.LIST = {
  { name = "power", icon = { name = "steam-engine" }, left = 11, top = 34, right = 40, bottom = 61 },
  { name = "smelting", icon = { name = "stone-furnace" }, left = 52, top = -8, right = 80, bottom = 13 },
  { name = "automation", icon = { name = "automation-science-pack" }, left = 30, top = -26, right = 44, bottom = -18 },
  { name = "logistic", icon = { name = "logistic-science-pack" }, left = 30, top = -39, right = 58, bottom = -27 },
  { name = "labs", icon = { name = "lab" }, left = 14, top = -33, right = 29, bottom = -24 },
  { name = "parts", icon = { name = "assembling-machine-1" }, left = 16, top = 0, right = 43, bottom = 15 },
}

--- The oil field, which is not a part of the factory and comes in chapter 4.
---@type Place
places.OIL_FIELD = {
  name = "oil-field",
  icon = { type = "entity", name = "crude-oil" },
  left = -131,
  top = 43,
  right = -121,
  bottom = 52,
}

--- Returns the name of the place at a position.
---@param position MapPosition
---@return string|nil
function places.at(position)
  for _, place in ipairs(places.LIST) do
    if
      position.x >= place.left
      and position.x <= place.right
      and position.y >= place.top
      and position.y <= place.bottom
    then
      return place.name
    end
  end
  return nil
end

--- Returns the middle of a place.
---@param place Place
---@return MapPosition
function places.center(place)
  return { x = (place.left + place.right) / 2, y = (place.top + place.bottom) / 2 }
end

return places
