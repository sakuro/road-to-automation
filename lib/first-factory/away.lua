-- Places apart from the factory where exercises are done. Players get a body
-- and items there, and those they left in the factory stay as they are.
local away = {}

--- Creates a surface. Its ground is still to be generated.
---@param name string
---@param half integer half of its width and height, a multiple of 32
---@param decorated boolean lets grass and pebbles grow where the ground suits them
---@return LuaSurface
function away.create_surface(name, half, decorated)
  -- Named one by one: the default includes those of the expansions' planets,
  -- which cover the ground with ice and snow.
  local nauvis = game.planets.nauvis.prototype.map_gen_settings.autoplace_settings.decorative.settings
  local surface = game.create_surface(name, {
    default_enable_all_autoplace_controls = decorated,
    width = 2 * half,
    height = 2 * half,
    autoplace_settings = {
      entity = { treat_missing_as_default = false },
      decorative = { treat_missing_as_default = false, settings = decorated and nauvis or {} },
    },
    -- Those of grassland. Left to the map seed, desert plants may grow on grass.
    property_expression_names = { moisture = "0.6", aux = "0.3" },
    cliff_settings = { cliff_elevation_0 = 0, cliff_elevation_interval = 0, richness = 0 },
  })
  surface.request_to_generate_chunks({ 0, 0 }, half / 32)
  surface.always_day = true
  return surface
end

--- Removes everything but players.
---@param surface LuaSurface
function away.remove_entities(surface)
  for _, entity in ipairs(surface.find_entities()) do
    if entity.valid and entity.type ~= "character" then
      entity.destroy()
    end
  end
end

--- Removes everything but players and lays grass everywhere.
---@param surface LuaSurface
---@param half integer half of its width and height
function away.clear(surface, half)
  away.remove_entities(surface)
  local tiles = {}
  for x = -half, half - 1 do
    for y = -half, half - 1 do
      tiles[#tiles + 1] = { name = "grass-1", position = { x, y } }
    end
  end
  surface.set_tiles(tiles)
end

--- Places a source of electricity that players cannot change. It feeds the
--- global network of a surface.
---@param surface LuaSurface
---@param position MapPosition
function away.place_power(surface, position)
  local source = surface.create_entity({ name = "electric-energy-interface", position = position, force = "player" })
  source.minable_flag = false
  source.destructible = false
  source.operable = false
end

--- Finds a free spot for a player.
---@param surface LuaSurface
---@param position MapPosition
---@return MapPosition
function away.arrival(surface, position)
  return surface.find_non_colliding_position("character", position, 10, 0.5) or position
end

--- Replaces what a player carries.
---@param player LuaPlayer
---@param supplies ItemStackDefinition[]
function away.supply(player, supplies)
  player.clear_cursor()
  player.get_main_inventory().clear()
  for _, stack in ipairs(supplies) do
    player.insert(stack)
  end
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

--- Moves a player from the factory to another surface. Their body stays in the
--- factory with everything it carries.
---@param player LuaPlayer
---@param surface LuaSurface
---@param position MapPosition
---@param supplies ItemStackDefinition[]
function away.go(player, surface, position, supplies)
  storage.repair_homes = storage.repair_homes or {}
  storage.repair_homes[player.index] = player.character
  local spot = away.arrival(surface, position)
  local character = surface.create_entity({ name = "character", position = spot, force = player.force })
  switch_body(player, surface, spot, character)
  away.supply(player, supplies)
end

--- Returns a player to the body they left in the factory.
---@param player LuaPlayer
function away.leave(player)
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

return away
