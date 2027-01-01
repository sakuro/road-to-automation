-- Pins that show players the way to a place, with an arrow at the edge of the screen.
local area = require("lib.area")
local waypoints = require("lib.waypoints")

local pins = {}

-- Missing from saves made before the pins were added.
local function prepare()
  storage.pins = storage.pins or {}
  storage.unnamed_pins = storage.unnamed_pins or {}
  storage.found_waypoints = storage.found_waypoints or {}
end

--- Pins something for one player.
---
--- A pin only takes plain text, so its name is translated to the language of the
--- player first, which takes a few ticks.
---@param player LuaPlayer
---@param target table what to pin, as for LuaPlayer.add_pin
---@param name LocalisedString
---@return LuaPin
function pins.add(player, target, name)
  prepare()
  local pin = player.add_pin(target)
  local id = player.request_translation(name)
  if id then
    local unnamed = storage.unnamed_pins[player.index] or {}
    storage.unnamed_pins[player.index] = unnamed
    unnamed[id] = pin
  end
  return pin
end

--- Puts the name on a pin once it has been translated.
---@param event EventData.on_string_translated
function pins.take_name(event)
  local unnamed = storage.unnamed_pins and storage.unnamed_pins[event.player_index]
  local pin = unnamed and unnamed[event.id]
  if not pin then
    return
  end
  unnamed[event.id] = nil
  if pin.valid and event.translated then
    pin.label = event.result
  end
end

--- Pins a place for every player.
---
--- A pin that the player removed is kept as invalid and not added again.
---@param id string
---@param find_target fun(): table? returns what to pin, called only for a new pin; nil to try again next time
---@param name LocalisedString
function pins.show(id, find_target, name)
  prepare()
  for _, player in pairs(game.connected_players) do
    local own = storage.pins[player.index] or {}
    storage.pins[player.index] = own
    if not own[id] then
      local target = find_target()
      own[id] = target and pins.add(player, target, name)
    end
  end
end

--- Removes the pins of a place.
---@param id string
function pins.hide(id)
  prepare()
  for _, own in pairs(storage.pins) do
    local pin = own[id]
    if pin and pin.valid then
      pin.destroy()
    end
  end
end

local function is_found(waypoint)
  for _, player in pairs(game.connected_players) do
    if
      player.character
      and player.physical_surface_index == 1
      and waypoints.is_found(waypoint, player.physical_position)
    then
      return true
    end
  end
  return false
end

-- A pin for a whole patch needs the exact position of some ore in it, and any ore can
-- have been mined. The ore also has to be on the map, which it is not yet on the first
-- tick of a game: returns nil until then.
local function target_of(waypoint)
  local surface = game.surfaces[1]
  local center = area.center(waypoint)
  if waypoint.resource then
    local box = { { waypoint.left, waypoint.top }, { waypoint.right, waypoint.bottom } }
    local ores = surface.find_entities_filtered({ name = waypoint.resource, area = box })
    local closest = surface.get_closest(center, ores)
    if closest then
      local position = closest.position
      local force = game.forces.player
      if not force.is_chunk_charted(surface, { math.floor(position.x / 32), math.floor(position.y / 32) }) then
        force.chart(surface, box)
        return nil
      end
      return { surface = surface, position = position, resource = waypoint.resource }
    end
  end
  return { surface = surface, position = center }
end

--- Pins the places that the goal sends the players to, and removes the other ones.
---@param goal ShownGoal
function pins.follow(goal)
  prepare()
  for _, waypoint in ipairs(waypoints.LIST) do
    local id = waypoint.chapter .. "-" .. waypoint.name
    local is_meant = waypoints.is_meant(waypoint, goal)
    if is_meant and is_found(waypoint) then
      storage.found_waypoints[id] = true
    end
    if is_meant and not storage.found_waypoints[id] then
      pins.show(id, function()
        return target_of(waypoint)
      end, { "road-to-automation.pin-" .. waypoint.name })
    else
      pins.hide(id)
    end
  end
end

return pins
