-- Small working setups on a surface of their own, shown in a window, for what is
-- hard to put into words.
local sample = {}

local SURFACE = "road-to-automation-sample"
local WINDOW = SURFACE .. "-window"
local CLOSE = SURFACE .. "-close"
-- Far enough that items appear and vanish outside the camera's view.
local REACH = 15
-- Row of the merging belts, out of view of the inserter.
local MERGE_ROW = 40

---@alias SampleKind "inserter"|"merge"

-- What the camera of each setup looks at.
local VIEWS = {
  inserter = { 0.5, 1.5 },
  merge = { 0.5, MERGE_ROW - 0.5 },
}

local function create_surface()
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
  for x = -REACH - 2, REACH + 2 do
    for y = -10, MERGE_ROW + 10 do
      tiles[#tiles + 1] = { name = "grass-1", position = { x, y } }
    end
  end
  surface.set_tiles(tiles)
  surface.always_day = true
  game.forces.player.set_surface_hidden(surface, true)
  return surface
end

local function create()
  local surface = create_surface()
  -- A force of its own, so that the plates smelted here do not count towards
  -- the player's research.
  local force = game.forces[SURFACE] or game.create_force(SURFACE)
  local parts = { feeds = {}, ends = {} }

  local function build(name, x, y, direction)
    return surface.create_entity({ name = name, position = { x, y }, direction = direction, force = force })
  end
  -- Items are already on the way when the window opens.
  local function fill(belt, line, item)
    for _, position in ipairs({ 0, 0.5 }) do
      belt.get_transport_line(line).insert_at(position, { name = item, count = 1 })
    end
  end
  local function ore_belt(row)
    for x = -REACH, REACH do
      local belt = build("transport-belt", x + 0.5, row + 0.5, defines.direction.east)
      fill(belt, 2, "iron-ore")
      if x == -REACH then
        parts.feeds[#parts.feeds + 1] = { belt = belt, line = 2, item = "iron-ore" }
      elseif x == REACH then
        parts.ends[#parts.ends + 1] = belt
      end
    end
  end

  ore_belt(0)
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

  ore_belt(MERGE_ROW)
  for y = MERGE_ROW - REACH, MERGE_ROW - 1 do
    local belt = build("transport-belt", 0.5, y + 0.5, defines.direction.south)
    fill(belt, 1, "coal")
    if y == MERGE_ROW - REACH then
      parts.feeds[#parts.feeds + 1] = { belt = belt, line = 1, item = "coal" }
    end
  end
  storage.sample = parts
end

--- Keeps the setups running. It does nothing until a sample was first opened.
function sample.tick()
  local parts = storage.sample
  if not parts then
    return
  end
  for _, feed in ipairs(parts.feeds) do
    feed.belt.get_transport_line(feed.line).insert_at_back({ name = feed.item, count = 1 })
  end
  for _, belt in ipairs(parts.ends) do
    for line = 1, 2 do
      belt.get_transport_line(line).clear()
    end
  end
  for _, entity in ipairs({ parts.inserter, parts.furnace }) do
    if entity.get_fuel_inventory().get_item_count() < 5 then
      entity.insert({ name = "coal", count = 5 })
    end
  end
  parts.furnace.get_output_inventory().clear()
end

--- Closes the window of one player, if it is open.
---@param player LuaPlayer
function sample.close(player)
  local open = player.gui.screen[WINDOW]
  if open then
    open.destroy()
  end
end

--- Closes the window of one player unless it shows the given setup, so that an
--- example does not outlive the goal it belongs to.
---@param player LuaPlayer
---@param kind SampleKind?
function sample.keep_only(player, kind)
  local open = player.gui.screen[WINDOW]
  if open and open.tags.kind ~= kind then
    open.destroy()
  end
end

--- Opens the window of one player on a setup, or closes it if it shows that one.
---@param player LuaPlayer
---@param kind SampleKind
function sample.toggle(player, kind)
  local open = player.gui.screen[WINDOW]
  local shown = open and open.tags.kind
  sample.close(player)
  if shown == kind then
    return
  end
  if not storage.sample then
    create()
  end
  local frame = player.gui.screen.add({ type = "frame", name = WINDOW, direction = "vertical", tags = { kind = kind } })
  -- To the right of the goal window.
  frame.location = { 524 * player.display_scale, 120 * player.display_scale }

  local titlebar = frame.add({ type = "flow", name = "titlebar" })
  titlebar.drag_target = frame
  titlebar.add({
    type = "label",
    style = "frame_title",
    caption = { "road-to-automation.sample-" .. kind },
    ignored_by_interaction = true,
  })
  local handle =
    titlebar.add({ type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true })
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  titlebar.add({ type = "sprite-button", name = CLOSE, style = "frame_action_button", sprite = "utility/close" })

  local camera = frame.add({
    type = "camera",
    position = VIEWS[kind],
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
