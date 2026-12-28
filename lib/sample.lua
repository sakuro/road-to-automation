-- A small working setup on its own surface, shown in a window, for what is hard
-- to put into words: an inserter takes from one side and puts on the other.
local sample = {}

local SURFACE = "road-to-automation-sample"
local WINDOW = SURFACE .. "-window"
local CLOSE = SURFACE .. "-close"
-- Far enough that items appear and vanish outside the camera's view.
local BELT_END = 15

local function create()
  local surface = game.create_surface(SURFACE, {
    default_enable_all_autoplace_controls = false,
    autoplace_settings = {
      entity = { treat_missing_as_default = false },
      decorative = { treat_missing_as_default = false },
    },
    cliff_settings = { cliff_elevation_0 = 0, cliff_elevation_interval = 0, richness = 0 },
  })
  surface.request_to_generate_chunks({ 0, 0 }, 2)
  surface.force_generate_chunk_requests()
  local tiles = {}
  for x = -BELT_END - 2, BELT_END + 2 do
    for y = -10, 12 do
      tiles[#tiles + 1] = { name = "grass-1", position = { x, y } }
    end
  end
  surface.set_tiles(tiles)
  surface.always_day = true

  -- A force of its own, so that the plates smelted here do not count towards
  -- the player's research.
  local force = game.forces[SURFACE] or game.create_force(SURFACE)
  game.forces.player.set_surface_hidden(surface, true)

  local function build(name, x, y, direction)
    return surface.create_entity({ name = name, position = { x, y }, direction = direction, force = force })
  end
  local parts = {}
  for x = -BELT_END, BELT_END do
    local belt = build("transport-belt", x + 0.5, 0.5, defines.direction.east)
    parts.first = parts.first or belt
    parts.last = belt
    -- Ore is already on the way when the window opens.
    for _, position in ipairs({ 0, 0.5 }) do
      belt.get_transport_line(2).insert_at(position, { name = "iron-ore", count = 1 })
    end
  end
  -- An inserter's direction points at where it takes from.
  parts.inserter = build("burner-inserter", 0.5, 1.5, defines.direction.north)
  parts.furnace = build("stone-furnace", 1, 3)
  -- A camera shows no hover information, so the two sides are written into the
  -- world.
  for key, target in pairs({ take = parts.inserter.pickup_position, put = parts.inserter.drop_position }) do
    rendering.draw_text({
      text = { "road-to-automation.sample-" .. key },
      surface = surface,
      target = { -0.3, target.y },
      color = { 1, 0.8, 0.2 },
      scale = 2,
      alignment = "right",
      vertical_alignment = "middle",
    })
  end
  storage.sample = parts
end

--- Keeps the setup running. It does nothing until the sample was first opened.
function sample.tick()
  local parts = storage.sample
  if not parts then
    return
  end
  parts.first.get_transport_line(2).insert_at_back({ name = "iron-ore", count = 1 })
  for line = 1, 2 do
    parts.last.get_transport_line(line).clear()
  end
  for _, entity in ipairs({ parts.inserter, parts.furnace }) do
    if entity.get_fuel_inventory().get_item_count() < 5 then
      entity.insert({ name = "coal", count = 5 })
    end
  end
  parts.furnace.get_output_inventory().clear()
end

--- Opens the window of one player, or closes it if it is open.
---@param player LuaPlayer
function sample.toggle(player)
  local open = player.gui.screen[WINDOW]
  if open then
    open.destroy()
    return
  end
  if not storage.sample then
    create()
  end
  local frame = player.gui.screen.add({ type = "frame", name = WINDOW, direction = "vertical" })
  frame.location = { 400 * player.display_scale, 120 * player.display_scale }

  local titlebar = frame.add({ type = "flow", name = "titlebar" })
  titlebar.drag_target = frame
  titlebar.add({
    type = "label",
    style = "frame_title",
    caption = { "road-to-automation.sample-inserter" },
    ignored_by_interaction = true,
  })
  local handle =
    titlebar.add({ type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true })
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  titlebar.add({ type = "sprite-button", name = CLOSE, style = "frame_action_button", sprite = "utility/close" })

  local camera = frame.add({
    type = "camera",
    position = { 0.5, 1.5 },
    surface_index = storage.sample.furnace.surface.index,
    zoom = 1,
  })
  camera.style.size = { 400, 300 }
end

--- Tells whether a clicked element closes the window.
---@param element LuaGuiElement
---@return boolean
function sample.closes(element)
  return element.name == CLOSE
end

return sample
