-- The place of the repair exercises: a surface of its own, where players get a
-- body and items apart from those they left in the factory.
local repair = {}

local exercises = require("lib.exercises")

local SURFACE = "road-to-automation-repair"
local HALF = 32
local ARRIVAL = { 0.5, 6.5 }
-- Half of a wooden chest.
local ORE_LIMIT = 400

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
  surface.always_day = true
  return surface
end

--- Names the exercise that is placed now.
---@return string
function repair.current()
  return storage.repair_exercise or exercises.FIRST
end

-- Clears the surface, except for players, and places the current exercise.
local function place_exercise(surface)
  local exercise = exercises.BY_NAME[repair.current()]
  for _, entity in ipairs(surface.find_entities()) do
    if entity.valid and entity.type ~= "character" then
      entity.destroy()
    end
  end
  local tiles = {}
  for x = -HALF, HALF - 1 do
    for y = -HALF, HALF - 1 do
      tiles[#tiles + 1] = { name = "grass-1", position = { x, y } }
    end
  end
  surface.set_tiles(tiles)
  if exercise.power_everywhere ~= surface.has_global_electric_network then
    if exercise.power_everywhere then
      surface.create_global_electric_network()
    else
      surface.destroy_global_electric_network()
    end
  end
  if exercise.power_everywhere then
    local source = surface.create_entity({
      name = "electric-energy-interface",
      position = { HALF - 3, 3 - HALF },
      force = "player",
    })
    source.minable_flag = false
    source.destructible = false
    source.operable = false
  end
  exercise.build(surface)
end

local function supply(player)
  player.clear_cursor()
  player.get_main_inventory().clear()
  for _, stack in ipairs(exercises.BY_NAME[repair.current()].supplies) do
    player.insert(stack)
  end
end

local function arrival(surface)
  return surface.find_non_colliding_position("character", ARRIVAL, 10, 0.5) or ARRIVAL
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
    place_exercise(surface)
  end
  storage.repair_homes = storage.repair_homes or {}
  storage.repair_homes[player.index] = player.character
  local position = arrival(surface)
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
  place_exercise(surface)
  for _, player in pairs(game.players) do
    if repair.is_away(player) then
      -- The new line may stand where the player was.
      player.teleport(arrival(surface), surface)
      supply(player)
    end
  end
end

--- Replaces the exercise with another one.
---@param name string
function repair.start(name)
  storage.repair_exercise = name
  repair.reset()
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

-- Counts the packs in chests that an inserter fills.
local function count_delivered(surface)
  local chests = {}
  for _, inserter in ipairs(surface.find_entities_filtered({ type = "inserter" })) do
    local target = inserter.drop_target
    if target and target.type == "container" then
      chests[target.unit_number] = target
    end
  end
  local delivered = 0
  for _, chest in pairs(chests) do
    delivered = delivered + chest.get_item_count("automation-science-pack")
  end
  return delivered
end

local function count_powered_drills(surface)
  local powered = 0
  for _, drill in ipairs(surface.find_entities_filtered({ name = "electric-mining-drill" })) do
    -- One that stands still for another reason needs no power, so it proves nothing.
    if drill.status == defines.entity_status.working then
      powered = powered + 1
    end
  end
  return powered
end

--- Takes ore out of chests that are getting full.
---
--- Drills with nowhere to put their ore stop and use no power, which would end
--- the power shortage without a repair.
function repair.make_room()
  local surface = find_surface()
  if not surface then
    return
  end
  for _, chest in ipairs(surface.find_entities_filtered({ name = "wooden-chest" })) do
    local surplus = chest.get_item_count("iron-ore") - ORE_LIMIT
    if surplus > 0 then
      chest.remove_item({ name = "iron-ore", count = surplus })
    end
  end
end

---@class RepairObservation
---@field packs integer packs made in all by the machines that stand now
---@field mixed boolean whether a lane carries more than one material
---@field delivered integer packs in chests that an inserter fills
---@field powered_drills integer electric drills that run with enough power

--- Looks at the line of the current exercise.
---@return RepairObservation
function repair.observe()
  local surface = find_surface()
  if not surface then
    return { packs = 0, mixed = false, delivered = 0, powered_drills = 0 }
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
  return {
    packs = packs,
    mixed = mixed,
    delivered = count_delivered(surface),
    powered_drills = count_powered_drills(surface),
  }
end

return repair
