-- The raid of chapter 9. The map has no spawners, so enemies only exist while a
-- raid that the player started is going on.
local chapter9 = require("lib.chapter9")

local raid = {}

-- North of the factory. Turrets on its other sides are out of reach of the
-- enemies' way in and do not protect it.
local ZONE = { left_top = { x = -15, y = -19 }, right_bottom = { x = 15, y = -9 } }
local ENTRANCE = { x = 0, y = -30 }
local TARGET = { x = 0, y = 2 }

--- Tells whether a raid is going on.
---@return boolean
function raid.is_running()
  return storage.raid ~= nil
end

--- Counts the gun turrets in the zone that hold enough ammunition of any kind.
---@param surface LuaSurface
---@param force LuaForce
---@return integer
function raid.count_loaded_turrets(surface, force)
  local count = 0
  for _, turret in ipairs(surface.find_entities_filtered({ name = "gun-turret", area = ZONE, force = force })) do
    if turret.get_inventory(defines.inventory.turret_ammo).get_item_count() >= chapter9.MAGAZINE_GOAL then
      count = count + 1
    end
  end
  return count
end

--- Shows or hides the frame around the zone, in the world and on the map.
---@param surface LuaSurface
---@param visible boolean
function raid.mark_zone(surface, visible)
  if visible and not storage.raid_zone then
    storage.raid_zone = {}
    for _, mode in ipairs({ "game", "chart" }) do
      table.insert(
        storage.raid_zone,
        rendering.draw_rectangle({
          surface = surface,
          left_top = ZONE.left_top,
          right_bottom = ZONE.right_bottom,
          color = { 1, 0.8, 0.2 },
          width = 4,
          filled = false,
          draw_on_ground = mode == "game",
          render_mode = mode,
        })
      )
    end
  elseif not visible and storage.raid_zone then
    for _, mark in ipairs(storage.raid_zone) do
      mark.destroy()
    end
    storage.raid_zone = nil
  end
end

--- Sends the enemies.
---@param surface LuaSurface
function raid.start(surface)
  local group = surface.create_unit_group({ position = ENTRANCE, force = "enemy" })
  local units = {}
  for _ = 1, chapter9.WAVE do
    local position = surface.find_non_colliding_position("small-biter", ENTRANCE, 12, 0.5)
    local unit = position and surface.create_entity({ name = "small-biter", position = position, force = "enemy" })
    if unit then
      group.add_member(unit)
      units[#units + 1] = unit
    end
  end
  group.set_command({
    type = defines.command.attack_area,
    destination = TARGET,
    radius = 20,
    distraction = defines.distraction.by_anything,
  })
  group.start_moving()
  storage.raid = { started = game.tick, units = units, lost = {} }
  storage.raid_failed = nil
end

--- Remembers a destroyed part of the factory, so that it can be put back.
---@param entity LuaEntity
function raid.record_loss(entity)
  if not storage.raid or entity.force.name ~= "player" or entity.type == "character" then
    return
  end
  local recipe, recipe_quality
  if entity.type == "assembling-machine" then
    recipe, recipe_quality = entity.get_recipe()
  end
  local inventory = entity.type == "container" and entity.get_inventory(defines.inventory.chest)
  table.insert(storage.raid.lost, {
    surface = entity.surface,
    parameters = {
      name = entity.name,
      quality = entity.quality,
      position = entity.position,
      direction = entity.direction,
      force = entity.force,
      type = entity.type == "underground-belt" and entity.belt_to_ground_type or nil,
      recipe = recipe and recipe.name or nil,
      recipe_quality = recipe_quality and recipe_quality.name or nil,
      -- get_bar names the first blocked slot, but this wants the number of open ones.
      bar = inventory and inventory.get_bar() - 1 or nil,
    },
  })
end

local function restore(lost)
  for _, loss in ipairs(lost) do
    -- The player may have built something else there in the meantime.
    if
      loss.surface.can_place_entity({
        name = loss.parameters.name,
        position = loss.parameters.position,
        direction = loss.parameters.direction,
        force = loss.parameters.force,
        build_check_type = defines.build_check_type.script,
      })
    then
      loss.surface.create_entity(loss.parameters)
    end
  end
end

--- Ends the raid once it is decided, and puts back what was destroyed.
---
--- The factory is restored after a win too: a gap in a line is easy to miss, and
--- finding faults is not what this chapter is about.
function raid.check()
  local current = storage.raid
  if not current then
    return
  end
  local outcome = chapter9.outcome({
    left = raid.count_left(),
    lost = #current.lost,
    elapsed = game.tick - current.started,
  })
  if not outcome then
    return
  end
  -- First, so that the removal below is not taken for part of the raid.
  storage.raid = nil
  for _, unit in ipairs(current.units) do
    if unit.valid then
      unit.destroy()
    end
  end
  restore(current.lost)
  storage.raid_won = storage.raid_won or outcome == "won"
  storage.raid_failed = outcome == "lost"
end

--- Counts the enemies still alive.
---@return integer
function raid.count_left()
  local left = 0
  for _, unit in ipairs(storage.raid and storage.raid.units or {}) do
    if unit.valid then
      left = left + 1
    end
  end
  return left
end

return raid
