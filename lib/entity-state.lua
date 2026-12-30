-- Looks at machines and research, for the goals of every scenario.
local entity_state = {}

--- Tells whether a machine that burns fuel has any left.
---@param entity LuaEntity
---@return boolean
function entity_state.has_fuel(entity)
  return entity.burner.currently_burning ~= nil or not entity.get_fuel_inventory().is_empty()
end

--- Tells whether a furnace smelts something, or did so last while it waits.
---@param furnace LuaEntity
---@param item string also the name of the recipe
---@return boolean
function entity_state.smelts(furnace, item)
  local recipe = furnace.get_recipe()
  local previous = furnace.previous_recipe
  local name = recipe and recipe.name or previous and previous.name.name
  return name == item
end

--- Finds an entity on the tile of a position.
---@param surface LuaSurface
---@param position MapPosition
---@param filter EntitySearchFilters  its position is overwritten
---@return LuaEntity|nil
function entity_state.find_at(surface, position, filter)
  filter.position = { math.floor(position.x) + 0.5, math.floor(position.y) + 0.5 }
  return surface.find_entities_filtered(filter)[1]
end

local function carries(belt, item)
  for line = 1, belt.get_max_transport_line_index() do
    if belt.get_transport_line(line).get_item_count(item) > 0 then
      return true
    end
  end
  return false
end

--- Tells whether coal is on a belt or about to enter it.
---
--- A drill sends coal at a multiple of the polling interval, so a look at one tile
--- could miss every piece. A belt moves less than two tiles between polls, so two
--- tiles suffice.
---@param belt LuaEntity
---@return boolean
function entity_state.coal_arrives(belt)
  if carries(belt, "coal") then
    return true
  end
  for _, source in ipairs(belt.belt_neighbours.inputs) do
    if carries(source, "coal") then
      return true
    end
  end
  return false
end

--- Tells whether an inserter has fuel or power.
---@param inserter LuaEntity
---@return boolean
function entity_state.can_run(inserter)
  if inserter.burner then
    return entity_state.has_fuel(inserter)
  end
  return inserter.is_connected_to_electric_network() and inserter.energy > 0
end

--- Counts the boilers that burn coal which an inserter takes from a belt or a chest.
---@param surface LuaSurface
---@param force LuaForce
---@return integer
function entity_state.count_fed_boilers(surface, force)
  local fed = {}
  for _, inserter in ipairs(surface.find_entities_filtered({ type = "inserter", force = force })) do
    local boiler = entity_state.find_at(surface, inserter.drop_position, { name = "boiler" })
    if boiler and entity_state.has_fuel(boiler) and entity_state.can_run(inserter) then
      local belt = entity_state.find_at(surface, inserter.pickup_position, { type = "transport-belt" })
      local chest = entity_state.find_at(surface, inserter.pickup_position, { type = "container" })
      if belt and entity_state.coal_arrives(belt) or chest and chest.get_item_count("coal") > 0 then
        fed[boiler.unit_number] = true
      end
    end
  end
  local count = 0
  for _ in pairs(fed) do
    count = count + 1
  end
  return count
end

--- Tells whether any of a research is done.
---@param force LuaForce
---@param name string
---@return boolean
function entity_state.research_started(force, name)
  local technology = force.technologies[name]
  local current = force.current_research
  return technology.researched
    or technology.saved_progress > 0
    or (current ~= nil and current.name == name and force.research_progress > 0)
end

--- Tells whether a research is queued, running, or finished.
---@param force LuaForce
---@param name string
---@return boolean
function entity_state.research_chosen(force, name)
  if entity_state.research_started(force, name) then
    return true
  end
  for _, technology in ipairs(force.research_queue) do
    if technology.name == name then
      return true
    end
  end
  return false
end

return entity_state
