-- Rectangles on the map.
local area = {}

---@class Area
---@field left number
---@field top number
---@field right number
---@field bottom number

--- Returns the middle of an area.
---@param box Area
---@return MapPosition
function area.center(box)
  return { x = (box.left + box.right) / 2, y = (box.top + box.bottom) / 2 }
end

--- Tells whether a position is inside of an area.
---@param box Area
---@param position MapPosition
---@return boolean
function area.contains(box, position)
  return position.x >= box.left and position.x <= box.right and position.y >= box.top and position.y <= box.bottom
end

return area
