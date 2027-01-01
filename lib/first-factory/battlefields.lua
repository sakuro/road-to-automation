-- The maps of chapter 9's exercises, what a player gets for each, and where the
-- enemies come from.
local battlefields = {}

local forest = require("lib.first-factory.terrain.direction")
local landscape = require("lib.first-factory.landscape")
local pass = require("lib.first-factory.terrain.chokepoint")
local plain = require("lib.first-factory.terrain.plain")

---@class Battlefield
---@field half integer half of the map's width and height
---@field arrival MapPosition where players appear
---@field supplies ItemStackDefinition[] what a player is given
---@field attackers { from: MapPosition, target: MapPosition }[] nests, and the part of the factory each heads for
---@field wave integer how many enemies come from each of them
---@field pollution fun(x: number, y: number): number the level in the chunk around a position
---@field terrain table the ground, in the form of the modules in lib/first-factory/terrain/
---@field build fun(surface: LuaSurface) places everything else

local CHUNK = 32

local function machines(surface, columns, rows)
  for _, x in ipairs(columns) do
    for _, y in ipairs(rows) do
      surface.create_entity({ name = "assembling-machine-1", position = { x, y }, force = "player" })
    end
  end
end

-- The enemies of an attack are placed by the script. A nest that works would
-- send its own while the player is still thinking.
local function nest(surface, position)
  for _, offset in ipairs({ { 0, 0 }, { 5, 6 }, { 5, -6 } }) do
    local spawner = surface.create_entity({
      name = "biter-spawner",
      position = { position[1] + offset[1], position[2] + offset[2] },
      force = "enemy",
    })
    spawner.disabled_by_script = true
    spawner.destructible = false
  end
end

-- Falls by the same amount per chunk in every direction from the factory.
local function spread(center, peak, drop)
  return function(x, y)
    local chunks = math.max(math.abs(x - center[1]), math.abs(y - center[2])) / CHUNK
    return math.max(0, peak - drop * chunks)
  end
end

-- The factory is long, so that turrets in its middle cover neither end. The
-- player has to choose a side.
local DIRECTION_FAR = { 108, 0 }
local around_long_factory = spread({ -16, 0 }, 70, 12)
local function build_direction(surface)
  machines(surface, { -42, -38 }, { -4, 0, 4 })
  machines(surface, { 6, 10 }, { -4, 0, 4 })
  for x = -36, 3 do
    surface.create_entity({
      name = "transport-belt",
      position = { x + 0.5, 0.5 },
      direction = defines.direction.east,
      force = "player",
    })
  end
  nest(surface, { -108, 0 })
  nest(surface, DIRECTION_FAR)
end

local WALLS_NEST = { 52, 0 }
local function build_walls(surface)
  machines(surface, { -14, -10, -6 }, { -6, -2, 2, 6 })
  nest(surface, WALLS_NEST)
end

-- A lake in the north and cliffs in the south leave a gap. The factory has two
-- halves, too far apart for turrets beside one to cover the other, while all
-- enemies come through the gap.
local CHOKEPOINT_NESTS = { { 48, -40 }, { 48, 40 } }
local function build_chokepoint(surface)
  machines(surface, { -34, -30, -26 }, { -28, -24, 24, 28 })
  for y = -21, 20 do
    surface.create_entity({
      name = "transport-belt",
      position = { -29.5, y + 0.5 },
      direction = defines.direction.south,
      force = "player",
    })
  end
  for _, position in ipairs(CHOKEPOINT_NESTS) do
    nest(surface, position)
  end
end

local function lake_and_cliffs()
  local ground = landscape.middle(plain, pass.half)
  local legend = {}
  for _, part in ipairs({ ground.legend, pass.legend }) do
    for letter, tile in pairs(part) do
      legend[letter] = tile
    end
  end
  return {
    half = pass.half,
    legend = legend,
    rows = landscape.overlay(ground.rows, pass.rows),
    cliffs = pass.cliffs,
    plants = pass.plants,
  }
end

--- The maps by the name of the goal that shows them.
---@type table<string, Battlefield>
battlefields.BY_NAME = {
  direction = {
    half = 128,
    arrival = { -16, 6 },
    supplies = {
      { name = "gun-turret", count = 2 },
      { name = "firearm-magazine", count = 20 },
    },
    attackers = { { from = DIRECTION_FAR, target = { 8, 0 } } },
    wave = 25,
    -- The forest keeps it from the nest behind.
    pollution = function(x, y)
      if x < -96 then
        return 0
      end
      return x < -64 and math.min(8, around_long_factory(x, y)) or around_long_factory(x, y)
    end,
    terrain = {
      half = plain.half,
      legend = plain.legend,
      rows = plain.rows,
      cliffs = forest.cliffs,
      plants = forest.plants,
    },
    build = build_direction,
  },
  walls = {
    half = 64,
    arrival = { 0, 10 },
    supplies = {
      { name = "gun-turret", count = 2 },
      { name = "firearm-magazine", count = 20 },
      { name = "stone-wall", count = 45 },
    },
    attackers = { { from = WALLS_NEST, target = { -10, 0 } } },
    wave = 45,
    pollution = spread({ -10, 0 }, 60, 15),
    terrain = landscape.middle(plain, 64),
    build = build_walls,
  },
  chokepoint = {
    half = 64,
    arrival = { -18, 10 },
    supplies = {
      { name = "gun-turret", count = 4 },
      { name = "firearm-magazine", count = 40 },
      { name = "stone-wall", count = 8 },
    },
    attackers = {
      { from = CHOKEPOINT_NESTS[1], target = { -30, -26 } },
      { from = CHOKEPOINT_NESTS[2], target = { -30, 26 } },
    },
    wave = 35,
    pollution = spread({ -30, 0 }, 70, 15),
    terrain = lake_and_cliffs(),
    build = build_chokepoint,
  },
}

--- The exercise that is there when a player first arrives.
battlefields.FIRST = "direction"

return battlefields
