-- Runtime code of the "First Refinery" scenario. It lives outside the scenario
-- folder because a save keeps its own copy of the scenario's files.

local chapter1 = require("lib.oil.chapter1")
local chapter2 = require("lib.oil.chapter2")
local chapter3 = require("lib.oil.chapter3")
local entity_state = require("lib.entity-state")
local goal_line = require("lib.goal-line")
local goal_panel = require("lib.goal-panel")
local parts_store = require("lib.oil.parts-store")
local places = require("lib.oil.places")
local refusal = require("lib.refusal")
local research = require("lib.oil.research")
local starting_items = require("lib.oil.starting-items")

local progress = goal_line.new({ chapter1, chapter2, chapter3 })

-- Between the power plant and the empty lots, close to the coal of the first goal.
local SPAWN = { x = 30, y = 30 }

-- The factory with its ores, but not the oil field, which comes in chapter 4.
local FACTORY = { { -48, -42 }, { 104, 72 } }

-- Before dawn, so that the first goals fall into the bright hours.
local START_TIME = 0.70

local function reached_position()
  return progress.position(storage.chapter, storage.step)
end

local function is_at(chapter, name)
  return progress.CHAPTERS[storage.chapter] == chapter and chapter.STEPS[storage.step] == name
end

local function is_touring()
  return is_at(chapter1, "tour")
end

local function count_visited()
  local count = 0
  for _ in pairs(storage.visited) do
    count = count + 1
  end
  return count
end

-- The place where a player is that was not visited yet. The physical position
-- stays with the character while the player looks at the map.
local function new_place(player)
  local name = player.character and places.at(player.physical_position)
  return name and not storage.visited[name] and name or nil
end

local function record_visits()
  for _, player in pairs(game.players) do
    local name = new_place(player)
    if name then
      storage.visited[name] = true
      for _, each in pairs(game.players) do
        each.play_sound({ path = "utility/new_objective" })
      end
    end
  end
end

local function count_stored(surface, force, item)
  local stored = 0
  for _, chest in ipairs(surface.find_entities_filtered({ type = "container", force = force })) do
    stored = stored + chest.get_item_count(item)
  end
  return stored
end

-- Counts the steel in chests, but no more than furnaces made.
local function count_stored_steel(surface, force)
  local made = force.get_item_production_statistics(surface).get_input_count("steel-plate")
  return math.min(count_stored(surface, force, "steel-plate"), made)
end

-- The production statistics would count what the player crafts by hand too.
local function count_assembled(surface, force, item)
  local made = 0
  for _, machine in ipairs(surface.find_entities_filtered({ type = "assembling-machine", force = force })) do
    local recipe = machine.get_recipe()
    if recipe and recipe.name == item then
      made = made + machine.products_finished
    end
  end
  return made
end

local function find_steel_furnaces(surface, force)
  local found = {}
  for _, furnace in ipairs(surface.find_entities_filtered({ type = "furnace", force = force })) do
    if entity_state.smelts(furnace, "steel-plate") then
      found[#found + 1] = furnace
    end
  end
  return found
end

local function is_far_from_all(position, entities)
  for _, entity in ipairs(entities) do
    local dx, dy = position.x - entity.position.x, position.y - entity.position.y
    if dx * dx + dy * dy < chapter2.CARRY_DISTANCE ^ 2 then
      return false
    end
  end
  return true
end

local function is_steel_carried(surface, force)
  local furnaces = find_steel_furnaces(surface, force)
  if #furnaces == 0 then
    return false
  end
  for _, belt in ipairs(surface.find_entities_filtered({ type = "transport-belt", force = force })) do
    if belt.get_item_count("steel-plate") > 0 and is_far_from_all(belt.position, furnaces) then
      return true
    end
  end
  return false
end

local function observe()
  local surface = game.surfaces[1]
  local force = game.forces.player
  local assembled_poles = count_assembled(surface, force, "medium-electric-pole")
  local assembled_engines = count_assembled(surface, force, "engine-unit")
  return {
    fed_boilers = entity_state.count_fed_boilers(surface, force),
    oil_gathering_chosen = entity_state.research_chosen(force, chapter1.RESEARCH),
    visited_places = count_visited(),
    tour_closed = storage.tour_closed == true,
    stored_steel = count_stored_steel(surface, force),
    -- It goes through all belts, so it is left out while it does not matter.
    steel_carried = is_at(chapter2, "steel-line") and is_steel_carried(surface, force),
    assembled_poles = assembled_poles,
    stored_poles = math.min(count_stored(surface, force, "medium-electric-pole"), assembled_poles),
    assembled_engines = assembled_engines,
    stored_engines = math.min(count_stored(surface, force, "engine-unit"), assembled_engines),
  }
end

-- The numbers a goal counts.
local function goal_counts(key, observed)
  if key == "start-factory" then
    return { math.min(observed.fed_boilers, chapter1.BOILER_GOAL), chapter1.BOILER_GOAL }
  elseif key == "steel" then
    return { math.min(observed.stored_steel, chapter1.STEEL_GOAL), chapter1.STEEL_GOAL }
  elseif key == "tour" then
    return { observed.visited_places, #places.LIST }
  elseif key == "store" then
    return { math.min(observed.stored_poles, chapter2.POLE_GOAL), chapter2.POLE_GOAL }
  elseif key == "engine-store" then
    return { math.min(observed.stored_engines, chapter3.ENGINE_GOAL), chapter3.ENGINE_GOAL }
  end
  return {}
end

-- The places to see, each with its description once it was reached. All of them
-- stay, so that walking on does not take away what the player is reading.
local function tour_list(prefix)
  local list = { prefix .. "how-tour" }
  for _, place in ipairs(places.LIST) do
    local name = { "road-to-automation.oil-place-" .. place.name }
    if storage.visited[place.name] then
      list[#list + 1] = { "road-to-automation.oil-place-visited", name, { prefix .. "how-tour-" .. place.name } }
    else
      list[#list + 1] = { "road-to-automation.oil-place-unvisited", name }
    end
  end
  return list
end

local function how(prefix, key)
  if key == "tour" then
    return tour_list(prefix)
  elseif key == "oil-gathering" then
    -- The game's own text can only be reached from here, not from our locale files.
    return { prefix .. "how-" .. key, { "gui-technology-preview.start-research" } }
  end
  return { prefix .. "how-" .. key }
end

local function title_part(step, last)
  if step > last then
    return { "road-to-automation.summary" }
  end
  return { "road-to-automation.step-count", step, last }
end

-- The caption of the button below a goal that waits for the player, or nil.
local function next_caption(chapter, key, observed)
  if key == "tour" and observed.visited_places == #places.LIST then
    -- The last place has a text too, so the tour waits until it has been read.
    return { "road-to-automation.oil-tour-close" }
  elseif key == "done" and progress.CHAPTERS[chapter + 1] then
    return { "road-to-automation.next-chapter", chapter + 1 }
  end
  return nil
end

local function render(player, observed)
  local position = storage.viewed[player.index] or reached_position()
  local chapter, step = progress.locate(position)
  local steps = progress.CHAPTERS[chapter]
  local key = steps.STEPS[step] or "done"
  local prefix = "road-to-automation." .. progress.key(chapter) .. "-"

  goal_panel.show(player, {
    title = { prefix .. "title", title_part(step, steps.DONE - 1) },
    goal = { prefix .. "goal-" .. key, table.unpack(goal_counts(key, observed)) },
    reason = { prefix .. "reason-" .. key },
    how = how(prefix, key),
    has_previous = position > 1,
    has_next = position < reached_position(),
    next_chapter = position == reached_position() and next_caption(chapter, key, observed) or nil,
    has_sample = false,
    has_next_exercise = false,
    has_reset = false,
  })

  local cue = progress.cue(position, storage.seen[player.index] or 0)
  if cue then
    player.play_sound({ path = cue })
    storage.seen[player.index] = position
  end
end

-- Marks the places on the map. A tag needs its chunk to be charted, which takes a
-- few ticks after the start.
local function mark_places()
  local surface = game.surfaces[1]
  for _, place in ipairs(places.LIST) do
    if not storage.marked[place.name] then
      local tag = game.forces.player.add_chart_tag(surface, { position = places.center(place), icon = place.icon })
      storage.marked[place.name] = tag ~= nil or nil
    end
  end
end

-- Shows what each machine makes. Only once for each player, so that their own
-- choice stays afterwards.
local function show_alt_mode()
  for _, player in pairs(game.players) do
    if not storage.alt_mode_shown[player.index] then
      storage.alt_mode_shown[player.index] = true
      local view = player.game_view_settings
      view.show_entity_info = true
      player.game_view_settings = view
    end
  end
end

local function update()
  if is_touring() then
    show_alt_mode()
    mark_places()
    record_visits()
  end
  local observed = observe()
  local before = reached_position()
  storage.step = progress.CHAPTERS[storage.chapter].advance(storage.step, observed)
  if reached_position() ~= before then
    -- A new goal takes over from whatever the player was reading.
    storage.viewed = {}
  end
  -- The window follows the introduction instead of appearing along with it.
  if storage.window_pending then
    return
  end
  for _, player in pairs(game.players) do
    render(player, observed)
  end
end

-- Shows the window on the first tick that runs after a player is created, which
-- is right after the introduction is closed. The handler removes itself, so
-- nothing keeps running every tick.
local function show_on_next_tick()
  script.on_event(defines.events.on_tick, function()
    -- This also runs on the tick the player is created in, before the
    -- introduction pauses the game. A map need not start at tick 0.
    if game.tick <= storage.window_pending then
      return
    end
    script.on_event(defines.events.on_tick, nil)
    storage.window_pending = nil
    update()
  end)
end

-- Players can open the research screen at any time, so what is not needed yet is
-- hidden. The names are kept, so that a later chapter can offer them again.
local function hide_research(force)
  for name, technology in pairs(force.technologies) do
    if technology.enabled and not technology.researched and not research.is_offered(name) then
      technology.enabled = false
      storage.hidden_research[#storage.hidden_research + 1] = name
    end
  end
end

local function stock_parts_store(surface)
  for _, stock in ipairs(parts_store) do
    local chest = assert(entity_state.find_at(surface, stock.position, { type = "container" }), stock.name)
    chest.insert({ name = stock.name, count = stock.count })
  end
end

-- The map brings along the state in which it was built.
local function prepare_world()
  local surface = game.surfaces[1]
  local force = game.forces.player
  -- The game allows these writes; luacheck's definitions say otherwise.
  surface.always_day = false -- luacheck: ignore 122
  surface.freeze_daytime = false -- luacheck: ignore 122
  surface.daytime = START_TIME -- luacheck: ignore 122
  force.set_spawn_position(SPAWN, surface)
  force.chart(surface, FACTORY)
  for _, name in ipairs(research.FINISHED) do
    force.technologies[name].researched = true -- luacheck: ignore 122
  end
  hide_research(force)
  stock_parts_store(surface)
end

script.on_load(function()
  if refusal.is_needed() then
    refusal.take_over()
  elseif storage.window_pending then
    show_on_next_tick()
  end
end)

script.on_configuration_changed(function()
  refusal.withdraw()
  -- An expansion that was just enabled brings technologies that are not hidden.
  if storage.hidden_research then
    hide_research(game.forces.player)
  end
end)

script.on_init(function()
  if refusal.is_needed() then
    refusal.start()
    return
  end
  storage.chapter = 1
  storage.step = 1
  storage.viewed = {}
  storage.seen = {}
  storage.visited = {}
  storage.marked = {}
  storage.alt_mode_shown = {}
  storage.hidden_research = {}
  prepare_world()
end)

script.on_event(defines.events.on_player_created, function(event)
  local player = assert(game.get_player(event.player_index))
  for _, stack in ipairs(starting_items) do
    player.insert(stack)
  end
  player.hide_locked_prototypes_in_factoriopedia = false
  local introduction = { "road-to-automation.oil-introduction" }
  if game.is_multiplayer() then
    player.print(introduction)
  else
    game.show_message_dialog({ text = introduction })
  end
  storage.window_pending = event.tick
  show_on_next_tick()
end)

-- Polling alone would miss a player who runs through a place.
script.on_event(defines.events.on_player_changed_position, function(event)
  if is_touring() and new_place(assert(game.get_player(event.player_index))) then
    update()
  end
end)

script.on_event(defines.events.on_gui_click, function(event)
  if goal_panel.starts_next_chapter(event.element) then
    if is_touring() then
      storage.tour_closed = true
    elseif storage.step == progress.CHAPTERS[storage.chapter].DONE and progress.CHAPTERS[storage.chapter + 1] then
      storage.chapter = storage.chapter + 1
      storage.step = 1
      storage.viewed = {}
    end
    update()
    return
  end
  local delta = goal_panel.delta(event.element)
  if delta then
    local shown = storage.viewed[event.player_index] or reached_position()
    storage.viewed[event.player_index] = progress.browse(shown, delta, reached_position())
    update()
  end
end)

script.on_nth_tick(60, update)
