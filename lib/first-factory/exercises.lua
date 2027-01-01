-- The broken or slow lines of chapter 7, and what a player gets to repair each.
local exercises = {}

---@class Exercise
---@field supplies ItemStackDefinition[] what a player is given
---@field power_everywhere boolean whether machines run without poles
---@field build fun(surface: LuaSurface) places the line on an empty surface

local PACK = "automation-science-pack"
local LANE_POSITIONS = { 0, 0.25, 0.5, 0.75 }

-- Returns a function that places an entity by the tile of its center.
--
-- An inserter's direction points at where it takes from.
local function builder(surface)
  return function(name, x, y, direction)
    return surface.create_entity({
      name = name,
      position = { x + 0.5, y + 0.5 },
      direction = direction,
      force = "player",
    })
  end
end

local function stocked_chest(build, x, y, items)
  local chest = build("wooden-chest", x, y)
  for name, count in pairs(items) do
    chest.insert({ name = name, count = count })
  end
end

local function pack_machine(build, x, y)
  local machine = build("assembling-machine-1", x, y)
  machine.set_recipe(PACK)
  return machine
end

local function belts(build, from, to, y)
  local placed = {}
  for x = from, to do
    placed[#placed + 1] = build("transport-belt", x, y, defines.direction.east)
  end
  return placed
end

local function fill_lane(placed, lane, item)
  for _, belt in ipairs(placed) do
    for _, position in ipairs(LANE_POSITIONS) do
      belt.get_transport_line(lane).insert_at(position, { name = item, count = 1 })
    end
  end
end

-- Gears and copper are put on the belt from the same side. Inserters use the far
-- lane, so both end up on one lane, and the gears upstream leave no room for the
-- copper.
local function build_mixed(surface)
  local direction = defines.direction
  local build = builder(surface)
  local belt = belts(build, -8, 3, 0)
  for _, stock in ipairs({ { "iron-gear-wheel", -6 }, { "copper-plate", -3 } }) do
    local item, x = table.unpack(stock)
    stocked_chest(build, x, -2, { [item] = 400 })
    build("inserter", x, -1, direction.north)
  end
  build("inserter", 4, 0, direction.west)
  pack_machine(build, 6, 0)
  build("inserter", 8, 0, direction.west)
  build("wooden-chest", 9, 0)
  -- Already stopped when the player arrives.
  fill_lane(belt, 2, "iron-gear-wheel")
end

-- The last inserter faces the wrong way: it would take from the chest.
local function build_blocked(surface)
  local direction = defines.direction
  local build = builder(surface)
  for item, y in pairs({ ["iron-gear-wheel"] = -1, ["copper-plate"] = 1 }) do
    stocked_chest(build, -9, y, { [item] = 200 })
    build("inserter", -8, y, direction.west)
  end
  local machine = pack_machine(build, -6, 0)
  build("inserter", -4, 0, direction.west)
  local belt = belts(build, -3, 4, 0)
  build("inserter", 5, 0, direction.east)
  build("wooden-chest", 6, 0)
  -- As the line would stop by itself: an inserter fills the far lane only, and
  -- the machine holds a few packs. Any more would have to drain first, and a
  -- repaired line would look broken for most of a minute.
  fill_lane(belt, 2, PACK)
  machine.get_output_inventory().insert({ name = PACK, count = 4 })
end

-- Twelve drills and two machines need about 1.2 MW; one steam engine makes 0.9.
-- There is room for a second one at the end of the first.
local function build_shortage(surface)
  local direction = defines.direction
  local build = builder(surface)
  local water = {}
  for x = -20, -5 do
    for y = -8, 8 do
      water[#water + 1] = { name = "water", position = { x, y } }
    end
  end
  surface.set_tiles(water)
  build("offshore-pump", -4, 0, direction.west)
  build("pipe", -3, 0)
  build("pipe", -2, 0)
  -- The boiler is two tiles high, so its center lies between two rows.
  local boiler =
    surface.create_entity({ name = "boiler", position = { 0.5, 0 }, direction = direction.north, force = "player" })
  boiler.insert({ name = "coal", count = 5 })
  build("steam-engine", 0, -4, direction.north)
  build("burner-inserter", 0, 1, direction.south).insert({ name = "coal", count = 1 })
  stocked_chest(build, 0, 2, { coal = 800 })

  for x = 8, 17 do
    for y = -11, 8 do
      surface.create_entity({ name = "iron-ore", position = { x + 0.5, y + 0.5 }, amount = 5000 })
    end
  end
  for y = -9, 6, 3 do
    build("electric-mining-drill", 10, y, direction.east)
    build("electric-mining-drill", 14, y, direction.west)
    build("wooden-chest", 12, y)
    build("small-electric-pole", 12, y + 1)
  end
  for _, y in ipairs({ 8, 12 }) do
    stocked_chest(build, -1, y, { ["iron-gear-wheel"] = 200, ["copper-plate"] = 200 })
    build("inserter", 0, y, direction.west)
    pack_machine(build, 2, y)
    build("inserter", 4, y, direction.west)
    build("wooden-chest", 5, y)
  end
  for _, position in ipairs({ { 3, -3 }, { 7, 0 }, { 3, 4 }, { 3, 10 }, { 0, 10 }, { 4, 10 } }) do
    build("small-electric-pole", position[1], position[2])
  end
end

-- One furnace smelts copper for 18 packs a minute, and the four machines could
-- make 24. Another machine alone does not help, and a furnace alone falls short
-- of the goal.
local function build_slow(surface)
  local direction = defines.direction
  local build = builder(surface)
  local supply = belts(build, -9, 13, 0)
  belts(build, -1, 14, -6)
  local ore = belts(build, -11, -2, 5)
  stocked_chest(build, -9, -2, { ["iron-gear-wheel"] = 1500 })
  build("inserter", -9, -1, direction.north)
  stocked_chest(build, -13, 5, { ["copper-ore"] = 800 })
  build("inserter", -12, 5, direction.west)
  build("inserter", -6, 4, direction.south)
  local furnace = surface.create_entity({ name = "stone-furnace", position = { -5, 3 }, force = "player" })
  furnace.insert({ name = "coal", count = 50 })
  furnace.insert({ name = "copper-ore", count = 2 })
  build("inserter", -6, 1, direction.south)
  for _, x in ipairs({ 0, 3, 6, 9 }) do
    build("inserter", x, -1, direction.south)
    pack_machine(build, x, -3).insert({ name = "iron-gear-wheel", count = 2 })
    build("inserter", x, -5, direction.south)
  end
  build("inserter", 15, -6, direction.west)
  build("wooden-chest", 16, -6)
  -- As the line looks after a few minutes: what waits before the furnace shows
  -- where it is slow. The copper lane stays empty, since copper in stock would
  -- meet the goal without a second furnace.
  fill_lane(supply, 2, "iron-gear-wheel")
  fill_lane(ore, 2, "copper-ore")
end

--- The exercises by the name of the goal that shows them.
---@type table<string, Exercise>
exercises.BY_NAME = {
  mixed = {
    supplies = {
      { name = "transport-belt", count = 10 },
      { name = "inserter", count = 1 },
      { name = "wooden-chest", count = 1 },
    },
    power_everywhere = true,
    build = build_mixed,
  },
  blocked = {
    supplies = {
      { name = "transport-belt", count = 5 },
      { name = "inserter", count = 1 },
    },
    power_everywhere = true,
    build = build_blocked,
  },
  shortage = {
    supplies = {
      { name = "steam-engine", count = 1 },
      { name = "pipe", count = 5 },
      { name = "small-electric-pole", count = 3 },
    },
    power_everywhere = false,
    build = build_shortage,
  },
  slow = {
    supplies = {
      { name = "assembling-machine-1", count = 1 },
      { name = "stone-furnace", count = 1 },
      { name = "inserter", count = 4 },
      { name = "transport-belt", count = 5 },
      -- About 37 minutes in one furnace: running out of fuel would look like
      -- another slow step.
      { name = "coal", count = 50 },
    },
    power_everywhere = true,
    build = build_slow,
  },
}

--- The exercise that is there when a player first arrives.
exercises.FIRST = "mixed"

return exercises
