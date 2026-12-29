-- Puts terrain that was made in the map editor onto a surface.
local landscape = {}

--- Reads a row of tiles, written as a letter and a count for each run.
---@param row string
---@return { letter: string, count: integer }[]
function landscape.runs(row)
  local runs = {}
  for letter, count in row:gmatch("(%a)(%d+)") do
    runs[#runs + 1] = { letter = letter, count = tonumber(count) }
  end
  return runs
end

--- Reads positions, written as "x,y" with spaces between them.
---@param line string
---@return { x: number, y: number }[]
function landscape.spots(line)
  local spots = {}
  for x, y in line:gmatch("(%-?[%d.]+),(%-?[%d.]+)") do
    spots[#spots + 1] = { x = tonumber(x), y = tonumber(y) }
  end
  return spots
end

--- Places the tiles, cliffs, and trees of a module in lib/terrain/.
---@param surface LuaSurface
---@param terrain table
function landscape.place(surface, terrain)
  local tiles = {}
  for index, row in ipairs(terrain.rows) do
    local x, y = -terrain.half, index - 1 - terrain.half
    for _, run in ipairs(landscape.runs(row)) do
      for _ = 1, run.count do
        tiles[#tiles + 1] = { name = terrain.legend[run.letter], position = { x, y } }
        x = x + 1
      end
    end
  end
  -- Unchanged: correcting the edges would change the shape of the shore.
  surface.set_tiles(tiles, false)
  for _, cliff in ipairs(terrain.cliffs) do
    local name, x, y, orientation = table.unpack(cliff)
    surface.create_entity({ name = name, position = { x, y }, cliff_orientation = orientation })
  end
  for name, lines in pairs(terrain.plants) do
    for _, line in ipairs(lines) do
      for _, position in ipairs(landscape.spots(line)) do
        surface.create_entity({ name = name, position = position })
      end
    end
  end
end

return landscape
