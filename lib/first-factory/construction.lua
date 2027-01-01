-- Builds the map of a defence exercise in small parts. Done at once, it stops
-- the game for about a second.
local construction = {}

local landscape = require("lib.first-factory.landscape")

local CHUNK = 32
-- Each part takes a few milliseconds, well within a tick.
local ROWS, LINES, CHUNKS = 4, 8, 2

---@class ConstructionPart
---@field kind "tiles"|"plants"|"build"|"decoratives"
---@field first integer
---@field last integer

--- Lists the parts of a map in the order they are built.
---@param terrain table a module of lib/first-factory/terrain/
---@return ConstructionPart[]
function construction.plan(terrain)
  local parts = {}
  local function split(kind, count, size)
    for first = 1, count, size do
      parts[#parts + 1] = { kind = kind, first = first, last = math.min(first + size - 1, count) }
    end
  end
  split("tiles", #terrain.rows, ROWS)
  split("plants", #landscape.plant_lines(terrain), LINES)
  split("build", 1, 1)
  split("decoratives", (2 * terrain.half / CHUNK) ^ 2, CHUNKS)
  return parts
end

--- Tells whether the ground is there to be built on.
---@param surface LuaSurface
---@param half integer half of its width and height
---@return boolean
function construction.can_begin(surface, half)
  local edge = half / CHUNK
  for x = -edge, edge - 1 do
    for y = -edge, edge - 1 do
      if not surface.is_chunk_generated({ x, y }) then
        return false
      end
    end
  end
  return true
end

--- Builds one part.
---@param surface LuaSurface
---@param terrain table a module of lib/first-factory/terrain/
---@param part ConstructionPart
---@param build fun(surface: LuaSurface) places what does not belong to the terrain
function construction.perform(surface, terrain, part, build)
  if part.kind == "tiles" then
    landscape.lay(surface, terrain, part.first, part.last)
  elseif part.kind == "plants" then
    landscape.plant(surface, terrain, part.first, part.last)
  elseif part.kind == "build" then
    landscape.raise_cliffs(surface, terrain)
    build(surface)
  else
    local width = 2 * terrain.half / CHUNK
    local chunks = {}
    for number = part.first - 1, part.last - 1 do
      chunks[#chunks + 1] = { number % width - width / 2, math.floor(number / width) - width / 2 }
    end
    surface.regenerate_decorative(nil, chunks)
  end
end

--- Puts everything but the ground back, which players cannot change.
---@param surface LuaSurface an empty one
---@param terrain table a module of lib/first-factory/terrain/
---@param build fun(surface: LuaSurface) places what does not belong to the terrain
function construction.rebuild(surface, terrain, build)
  for _, part in ipairs(construction.plan(terrain)) do
    if part.kind == "plants" or part.kind == "build" then
      construction.perform(surface, terrain, part, build)
    end
  end
end

return construction
