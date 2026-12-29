-- The maps of chapter 9's exercises, what a player gets for each, and where the
-- enemies come from.
local battlefields = {}

local forest = require("lib.terrain.direction")
local landscape = require("lib.landscape")
local plain = require("lib.terrain.plain")

---@class Battlefield
---@field half integer half of the map's width and height
---@field arrival MapPosition where players appear
---@field supplies ItemStackDefinition[] what a player is given
---@field attackers MapPosition[] the nests that attack
---@field wave integer how many enemies come from each of them
---@field target MapPosition the part of the factory they head for
---@field pollution fun(x: number, y: number): number the level in the chunk around a position
---@field terrain table the ground, in the form of the modules in lib/terrain/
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

-- A lake in the north and cliffs in the south leave a gap of eight tiles.
local CHOKEPOINT_NESTS = { { 48, -40 }, { 48, 40 } }
local function build_chokepoint(surface)
  local water = {}
  for y = -64, -5 do
    -- The shore away from the gap is uneven.
    local bulge = y < -8 and math.floor(3 * math.sin(y / 5) + 3) or 0
    for x = 10 - bulge, 17 + bulge do
      water[#water + 1] = { name = "water", position = { x, y } }
    end
  end
  surface.set_tiles(water)
  for y = 6, 62, 4 do
    surface.create_entity({
      name = "cliff",
      position = { 14, y + 0.5 },
      cliff_orientation = y == 6 and "none-to-south" or "north-to-south",
    })
  end
  machines(surface, { -34, -30, -26 }, { -6, -2, 2, 6 })
  for _, position in ipairs(CHOKEPOINT_NESTS) do
    nest(surface, position)
  end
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
    attackers = { DIRECTION_FAR },
    wave = 25,
    target = { 8, 0 },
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
    attackers = { WALLS_NEST },
    wave = 45,
    target = { -10, 0 },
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
    attackers = CHOKEPOINT_NESTS,
    wave = 45,
    target = { -30, 0 },
    pollution = spread({ -30, 0 }, 70, 15),
    terrain = landscape.meadow(64),
    build = build_chokepoint,
  },
}

--- The exercise that is there when a player first arrives.
battlefields.FIRST = "direction"

return battlefields
