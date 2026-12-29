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

--- Cuts the middle out of the ground of a larger terrain.
---@param terrain table a module of lib/terrain/
---@param half integer half of the new width and height
---@return table terrain without cliffs, trees, and rocks
function landscape.middle(terrain, half)
  local margin = terrain.half - half
  local rows = {}
  for number = 1, 2 * half do
    local row, start = {}, 0
    for _, run in ipairs(landscape.runs(terrain.rows[number + margin])) do
      local first, last = math.max(start, margin), math.min(start + run.count, margin + 2 * half)
      if first < last then
        row[#row + 1] = run.letter .. last - first
      end
      start = start + run.count
    end
    rows[number] = table.concat(row)
  end
  return { half = half, legend = terrain.legend, rows = rows, cliffs = {}, plants = {} }
end

-- Marks tiles that show the ground below, in modules that hold only water.
local KEEP = "z"

--- Lays water over a ground of the same size.
---@param ground string[] rows
---@param water string[] rows, whose letters the ground must not use
---@return string[] rows
function landscape.overlay(ground, water)
  local rows = {}
  for number, row in ipairs(water) do
    local below, left = {}, 0
    for _, run in ipairs(landscape.runs(ground[number])) do
      below[#below + 1] = { letter = run.letter, first = left, last = left + run.count }
      left = left + run.count
    end
    local merged, start = {}, 0
    for _, run in ipairs(landscape.runs(row)) do
      local stop = start + run.count
      if run.letter ~= KEEP then
        merged[#merged + 1] = run.letter .. run.count
      else
        for _, part in ipairs(below) do
          local first, last = math.max(start, part.first), math.min(stop, part.last)
          if first < last then
            merged[#merged + 1] = part.letter .. last - first
          end
        end
      end
      start = stop
    end
    rows[number] = table.concat(merged)
  end
  return rows
end

--- Lists the lines of positions with the name of what stands there.
---@param terrain table a module of lib/terrain/
---@return { name: string, line: string }[]
function landscape.plant_lines(terrain)
  local all = {}
  for name, lines in pairs(terrain.plants) do
    for _, line in ipairs(lines) do
      all[#all + 1] = { name = name, line = line }
    end
  end
  return all
end

--- Lays some rows of tiles.
---@param surface LuaSurface
---@param terrain table a module of lib/terrain/
---@param first integer
---@param last integer
function landscape.lay(surface, terrain, first, last)
  local tiles = {}
  for number = first, last do
    local x, y = -terrain.half, number - 1 - terrain.half
    for _, run in ipairs(landscape.runs(terrain.rows[number])) do
      for _ = 1, run.count do
        tiles[#tiles + 1] = { name = terrain.legend[run.letter], position = { x, y } }
        x = x + 1
      end
    end
  end
  -- Unchanged: correcting the edges would change the shape of the shore.
  surface.set_tiles(tiles, false)
end

--- Places the trees and rocks of some lines.
---@param surface LuaSurface
---@param terrain table a module of lib/terrain/
---@param first integer
---@param last integer
function landscape.plant(surface, terrain, first, last)
  local all = landscape.plant_lines(terrain)
  for number = first, last do
    for _, position in ipairs(landscape.spots(all[number].line)) do
      surface.create_entity({ name = all[number].name, position = position })
    end
  end
end

--- Places the cliffs.
---@param surface LuaSurface
---@param terrain table a module of lib/terrain/
function landscape.raise_cliffs(surface, terrain)
  for _, cliff in ipairs(terrain.cliffs) do
    local name, x, y, orientation = table.unpack(cliff)
    surface.create_entity({ name = name, position = { x, y }, cliff_orientation = orientation })
  end
end

return landscape
