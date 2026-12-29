-- The place of the defence exercises. Nests stand only there, and enemies exist
-- only while an attack that the player started is going on.
local defence = {}

local away = require("lib.away")
local battlefields = require("lib.battlefields")
local chapter9 = require("lib.chapter9")

local PREFIX = "road-to-automation-defence-"
local AMMO = defines.inventory.turret_ammo

--- Names the exercise that is placed now.
---@return string
function defence.current()
  return storage.defence_exercise or battlefields.FIRST
end

local function current_field()
  return battlefields.BY_NAME[defence.current()]
end

-- Each exercise has a surface of its own, since their sizes differ.
local function find_surface()
  return game.get_surface(PREFIX .. defence.current())
end

-- Written again and again, since it would spread while the player is thinking.
-- Turning pollution off instead would remove it.
local function hold_pollution(surface)
  local field = current_field()
  for x = -field.half + 16, field.half, 32 do
    for y = -field.half + 16, field.half, 32 do
      surface.set_pollution({ x, y }, field.pollution(x, y))
    end
  end
end

local function place_exercise(surface)
  local field = current_field()
  away.clear(surface, field.half)
  field.build(surface)
  surface.regenerate_decorative()
  -- Without power, the machines would flash a warning. In the northwest, where
  -- no enemies pass.
  away.place_power(surface, { 3 - field.half, 3 - field.half })
  hold_pollution(surface)
  -- The nests and the terrain are what the player has to read.
  game.forces.player.chart(surface, { { -field.half, -field.half }, { field.half - 1, field.half - 1 } })
end

local function open_surface()
  local surface = find_surface()
  if not surface then
    surface = away.create_surface(PREFIX .. defence.current(), current_field().half, true)
    surface.create_global_electric_network()
    place_exercise(surface)
  end
  return surface
end

local function forget_raid()
  for _, unit in ipairs(storage.defence_raid and storage.defence_raid.units or {}) do
    if unit.valid then
      unit.destroy()
    end
  end
  storage.defence_raid, storage.defence_solved, storage.defence_failed = nil, nil, nil
end

--- Tells whether a player is at the exercises.
---
--- It looks at the body, since the map can show another surface.
---@param player LuaPlayer
---@return boolean
function defence.is_away(player)
  return player.physical_surface.name:sub(1, #PREFIX) == PREFIX
end

--- Moves a player to the exercises. Their body stays in the factory with
--- everything it carries.
---@param player LuaPlayer
function defence.go(player)
  if defence.is_away(player) or not player.character then
    return
  end
  local field = current_field()
  away.go(player, open_surface(), field.arrival, field.supplies)
  -- They have no weapon, and would come back to life in the factory.
  player.character.destructible = false
end

--- Returns a player to the body they left in the factory.
---@param player LuaPlayer
function defence.leave(player)
  if defence.is_away(player) then
    away.leave(player)
  end
end

--- Puts the exercise and what players were given back to the start.
function defence.reset()
  local surface = find_surface()
  if not surface then
    return
  end
  forget_raid()
  place_exercise(surface)
  local field = current_field()
  for _, player in pairs(game.players) do
    if defence.is_away(player) then
      player.teleport(away.arrival(surface, field.arrival), surface)
      away.supply(player, field.supplies)
    end
  end
end

--- Replaces the exercise with another one and takes along the players there.
---@param name string
function defence.start(name)
  local before = find_surface()
  local visitors = {}
  for _, player in pairs(game.players) do
    if defence.is_away(player) then
      visitors[#visitors + 1] = player
      defence.leave(player)
    end
  end
  forget_raid()
  storage.defence_exercise = name
  if before then
    game.delete_surface(before)
  end
  for _, player in ipairs(visitors) do
    defence.go(player)
  end
end

--- Tells whether an attack is going on.
---@return boolean
function defence.is_running()
  return storage.defence_raid ~= nil
end

-- What stands before the attack, to put it back after a failed one.
local function take_snapshot(surface)
  local snapshot = {}
  for _, entity in ipairs(surface.find_entities_filtered({ force = "player" })) do
    if entity.type ~= "character" then
      snapshot[#snapshot + 1] = {
        name = entity.name,
        position = entity.position,
        direction = entity.direction,
        ammo = entity.type == "ammo-turret" and entity.get_inventory(AMMO).get_contents() or nil,
      }
    end
  end
  return snapshot
end

local function restore(surface, snapshot)
  for _, part in ipairs(snapshot) do
    local entity = surface.find_entity(part.name, part.position)
      or surface.create_entity({
        name = part.name,
        position = part.position,
        direction = part.direction,
        force = "player",
      })
    if entity then
      entity.health = entity.max_health
      if part.ammo then
        local inventory = entity.get_inventory(AMMO)
        inventory.clear()
        for _, stack in ipairs(part.ammo) do
          inventory.insert(stack)
        end
      end
    end
  end
end

--- Sends the enemies of the current exercise.
function defence.attack()
  local surface = find_surface()
  if not surface or defence.is_running() then
    return
  end
  local field = current_field()
  local units = {}
  for _, position in ipairs(field.attackers) do
    local group = surface.create_unit_group({ position = position, force = "enemy" })
    for _ = 1, field.wave do
      local spot = surface.find_non_colliding_position("small-biter", position, 20, 0.5)
      local unit = spot and surface.create_entity({ name = "small-biter", position = spot, force = "enemy" })
      if unit then
        group.add_member(unit)
        units[#units + 1] = unit
      end
    end
    group.set_command({
      type = defines.command.attack_area,
      destination = field.target,
      radius = 20,
      distraction = defines.distraction.by_anything,
    })
    group.start_moving()
  end
  storage.defence_raid = { started = game.tick, units = units, lost = 0, snapshot = take_snapshot(surface) }
  storage.defence_failed = nil
end

--- Counts a destroyed turret or machine. Walls and belts do not matter.
---@param entity LuaEntity
function defence.record_loss(entity)
  local raid = storage.defence_raid
  if
    raid
    and entity.surface == find_surface()
    and entity.force.name == "player"
    and (entity.type == "ammo-turret" or entity.type == "assembling-machine")
  then
    raid.lost = raid.lost + 1
  end
end

local function count_left(raid)
  local left = 0
  for _, unit in ipairs(raid.units) do
    if unit.valid then
      left = left + 1
    end
  end
  return left
end

--- Keeps the map as it is, and ends an attack once it is decided.
---
--- After a failed one the defences stand again as before it, so that the player
--- can improve them instead of starting over.
---@return "won"|"lost"|nil outcome of an attack that ended just now
function defence.update()
  local surface = find_surface()
  if not surface then
    return nil
  end
  hold_pollution(surface)
  local raid = storage.defence_raid
  local outcome = raid
    and chapter9.outcome({ left = count_left(raid), lost = raid.lost, elapsed = game.tick - raid.started })
  if not outcome then
    return nil
  end
  forget_raid()
  if outcome == "won" then
    storage.defence_solved = true
  else
    storage.defence_failed = true
    restore(surface, raid.snapshot)
  end
  return outcome
end

---@class DefenceObservation
---@field turrets integer turrets that stand
---@field loaded integer those of them that hold enough ammunition
---@field enemies integer enemies of a whole attack
---@field defeated integer how many of them are dead

--- Looks at the current exercise.
---@return DefenceObservation
function defence.observe()
  local field = current_field()
  local enemies = field.wave * #field.attackers
  local raid = storage.defence_raid
  local observed = {
    turrets = 0,
    loaded = 0,
    enemies = enemies,
    defeated = raid and #raid.units - count_left(raid) or storage.defence_solved and enemies or 0,
  }
  local surface = find_surface()
  for _, turret in ipairs(surface and surface.find_entities_filtered({ name = "gun-turret" }) or {}) do
    observed.turrets = observed.turrets + 1
    if turret.get_inventory(AMMO).get_item_count() >= chapter9.MAGAZINE_GOAL then
      observed.loaded = observed.loaded + 1
    end
  end
  return observed
end

return defence
