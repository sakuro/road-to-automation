-- The place of the repair exercises: a surface of its own, where players get a
-- body and items apart from those they left in the factory.
local repair = {}

local SURFACE = "road-to-automation-repair"
local HALF = 32
local ARRIVAL = { 0.5, 6.5 }
-- Enough to rebuild a part of the line in another way.
local SUPPLIES = {
  { name = "transport-belt", count = 10 },
  { name = "inserter", count = 1 },
  { name = "wooden-chest", count = 1 },
}
local STOCK = 400

local function find_surface()
  return game.get_surface(SURFACE)
end

local function create_surface()
  local surface = game.create_surface(SURFACE, {
    default_enable_all_autoplace_controls = false,
    width = 2 * HALF,
    height = 2 * HALF,
    autoplace_settings = {
      entity = { treat_missing_as_default = false },
      decorative = { treat_missing_as_default = false },
    },
    cliff_settings = { cliff_elevation_0 = 0, cliff_elevation_interval = 0, richness = 0 },
  })
  surface.request_to_generate_chunks({ 0, 0 }, 2)
  surface.force_generate_chunk_requests()
  local tiles = {}
  for x = -HALF, HALF - 1 do
    for y = -HALF, HALF - 1 do
      tiles[#tiles + 1] = { name = "grass-1", position = { x, y } }
    end
  end
  surface.set_tiles(tiles)
  surface.always_day = true
  -- Power everywhere without poles, as this exercise is not about electricity.
  surface.create_global_electric_network()
  return surface
end

-- Gears and copper are put on the belt from the same side. Inserters use the far
-- lane, so both end up on one lane, and the gears upstream leave no room for the
-- copper.
local function build_line(surface)
  local direction = defines.direction
  local function build(name, x, y, facing)
    return surface.create_entity({
      name = name,
      position = { x + 0.5, y + 0.5 },
      direction = facing,
      force = "player",
    })
  end
  local source = build("electric-energy-interface", HALF - 3, -HALF + 3)
  source.minable_flag = false
  source.destructible = false
  source.operable = false

  local belts = {}
  for x = -8, 3 do
    belts[#belts + 1] = build("transport-belt", x, 0, direction.east)
  end
  for _, stock in ipairs({ { "iron-gear-wheel", -6 }, { "copper-plate", -3 } }) do
    local item, x = table.unpack(stock)
    build("wooden-chest", x, -2).insert({ name = item, count = STOCK })
    -- An inserter's direction points at where it takes from.
    build("inserter", x, -1, direction.north)
  end
  build("inserter", 4, 0, direction.west)
  build("assembling-machine-1", 6, 0).set_recipe("automation-science-pack")
  build("inserter", 8, 0, direction.west)
  build("wooden-chest", 9, 0)
  -- Already stopped when the player arrives.
  for _, belt in ipairs(belts) do
    for _, position in ipairs({ 0, 0.25, 0.5, 0.75 }) do
      belt.get_transport_line(2).insert_at(position, { name = "iron-gear-wheel", count = 1 })
    end
  end
end

local function supply(player)
  player.clear_cursor()
  player.get_main_inventory().clear()
  for _, stack in ipairs(SUPPLIES) do
    player.insert(stack)
  end
end

--- Tells whether a player is at the exercises.
---
--- It looks at the body, since the map can show another surface.
---@param player LuaPlayer
---@return boolean
function repair.is_away(player)
  return player.physical_surface.name == SURFACE
end

-- A player can only take a body on the surface they are on, so they leave the
-- old one first and travel without any.
local function switch_body(player, surface, position, character)
  if player.controller_type == defines.controllers.remote then
    player.exit_remote_view()
  end
  player.opened = nil
  player.set_controller({ type = defines.controllers.god })
  player.teleport(position, surface)
  player.set_controller({ type = defines.controllers.character, character = character })
end

--- Moves a player to the exercises. Their body stays in the factory with
--- everything it carries.
---@param player LuaPlayer
function repair.go(player)
  if repair.is_away(player) or not player.character then
    return
  end
  local surface = find_surface()
  if not surface then
    surface = create_surface()
    build_line(surface)
  end
  storage.repair_homes = storage.repair_homes or {}
  storage.repair_homes[player.index] = player.character
  local position = surface.find_non_colliding_position("character", ARRIVAL, 10, 0.5) or ARRIVAL
  local character = surface.create_entity({ name = "character", position = position, force = player.force })
  switch_body(player, surface, position, character)
  supply(player)
end

--- Returns a player to the body they left in the factory.
---@param player LuaPlayer
function repair.leave(player)
  if not repair.is_away(player) then
    return
  end
  local visitor = player.character
  local home = storage.repair_homes[player.index]
  if not (home and home.valid) then
    local surface = game.surfaces[1]
    local position = surface.find_non_colliding_position("character", player.force.get_spawn_position(surface), 32, 0.5)
    home = surface.create_entity({ name = "character", position = position, force = player.force })
  end
  switch_body(player, home.surface, home.position, home)
  storage.repair_homes[player.index] = nil
  if visitor and visitor.valid then
    visitor.destroy()
  end
end

--- Puts the exercise and what players were given back to the start.
function repair.reset()
  local surface = find_surface()
  if not surface then
    return
  end
  for _, entity in ipairs(surface.find_entities()) do
    if entity.valid and entity.type ~= "character" then
      entity.destroy()
    end
  end
  build_line(surface)
  for _, player in pairs(game.players) do
    if repair.is_away(player) then
      supply(player)
    end
  end
end

-- Follows a lane downstream and tells whether it carries more than one item.
local function is_mixed(line)
  local item
  local steps = 0
  -- The limit ends the walk on a belt that runs in a circle.
  while line and steps < 200 do
    for _, content in pairs(line.get_contents()) do
      if item and content.name ~= item then
        return true
      end
      item = content.name
    end
    line = line.output_lines[1]
    steps = steps + 1
  end
  return false
end

--- Looks at the line: how many packs its machines made, and whether a lane
--- carries more than one material.
---@return integer packs
---@return boolean mixed
function repair.observe()
  local surface = find_surface()
  if not surface then
    return 0, false
  end
  local packs, mixed = 0, false
  for _, machine in ipairs(surface.find_entities_filtered({ name = "assembling-machine-1" })) do
    local recipe = machine.get_recipe()
    if recipe and recipe.name == "automation-science-pack" then
      packs = packs + machine.products_finished
    end
  end
  for _, belt in ipairs(surface.find_entities_filtered({ type = "transport-belt" })) do
    for index = 1, belt.get_max_transport_line_index() do
      mixed = mixed or is_mixed(belt.get_transport_line(index))
    end
  end
  return packs, mixed
end

return repair
