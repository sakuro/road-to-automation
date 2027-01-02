-- Runtime code of the "First Refinery" scenario. It lives outside the scenario
-- folder because a save keeps its own copy of the scenario's files.

local area = require("lib.area")
local chapter1 = require("lib.first-refinery.chapter1")
local chapter2 = require("lib.first-refinery.chapter2")
local chapter3 = require("lib.first-refinery.chapter3")
local chapter4 = require("lib.first-refinery.chapter4")
local chapter5 = require("lib.first-refinery.chapter5")
local chapter6 = require("lib.first-refinery.chapter6")
local chapter7 = require("lib.first-refinery.chapter7")
local chapter8 = require("lib.first-refinery.chapter8")
local entity_state = require("lib.entity-state")
local finish = require("lib.first-refinery.finish")
local goal_line = require("lib.goal-line")
local goal_panel = require("lib.goal-panel")
local hint_news = require("lib.first-refinery.hint-news")
local parts_store = require("lib.first-refinery.parts-store")
local pins = require("lib.pins")
local places = require("lib.first-refinery.places")
local rate = require("lib.rate")
local refusal = require("lib.refusal")
local research = require("lib.first-refinery.research")
local spare_gas = require("lib.first-refinery.spare-gas")
local starting_items = require("lib.first-refinery.starting-items")
local summary = require("lib.summary")

local progress = goal_line.new({
  chapter1,
  chapter2,
  chapter3,
  chapter4,
  chapter5,
  chapter6,
  chapter7,
  chapter8,
  finish,
})

-- Between the power plant and the empty lots, close to the coal of the first goal.
local SPAWN = { x = 30, y = 30 }

-- The factory with its ores, but not the oil field, which comes in chapter 4.
local FACTORY = { { -48, -42 }, { 104, 72 } }

-- The way to the oil field.
local WEST = { { -140, -42 }, { -48, 72 } }

local TICKS_PER_MINUTE = 3600

-- How far from a stopped drill to look for the rest of its ore patch.
local ORE_SEARCH_RADIUS = 15

-- Before dawn, so that the first goals fall into the bright hours.
local START_TIME = 0.70

local function reached_position()
  return progress.position(storage.chapter, storage.step)
end

local function is_at(chapter, name)
  return progress.CHAPTERS[storage.chapter] == chapter and chapter.STEPS[storage.step] == name
end

local function is_finished()
  return progress.CHAPTERS[storage.chapter] == finish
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

-- The production statistics would count what the player crafts by hand too.
local function count_assembled(surface, force, item)
  local made = 0
  for _, machine in ipairs(surface.find_entities_filtered({ type = "assembling-machine", force = force })) do
    local recipe = machine.get_recipe()
    if recipe and recipe.name == item then
      -- The machine counts how often it crafted, which can make several at once.
      made = made + machine.products_finished * recipe.products[1].amount
    end
  end
  return made
end

local function count_held(item)
  local held = 0
  for _, player in pairs(game.players) do
    held = held + player.get_item_count(item)
  end
  return held
end

local function count_refineries(surface, force)
  return surface.count_entities_filtered({ name = "oil-refinery", force = force }) + count_held("oil-refinery")
end

-- Everything a force made of an item, also by hand. It is for items that cannot be
-- crafted by hand, or where that does not matter.
local function count_made(surface, force, item)
  return force.get_item_production_statistics(surface).get_input_count(item)
end

local function has_made_fluid(surface, force, fluid)
  return force.get_fluid_production_statistics(surface).get_input_count(fluid) > 0
end

local function count_made_petroleum()
  return game.forces.player.get_fluid_production_statistics(game.surfaces[1]).get_input_count("petroleum-gas")
end

-- Whether a chemical plant is set to a recipe and its fluid was used. The plant alone
-- does not tell: its count of products stays when it had another recipe before.
local function is_cracking(surface, force, recipe_name, fluid)
  if force.get_fluid_production_statistics(surface).get_output_count(fluid) == 0 then
    return false
  end
  for _, plant in ipairs(surface.find_entities_filtered({ name = "chemical-plant", force = force })) do
    local recipe = plant.get_recipe()
    if recipe and recipe.name == recipe_name then
      return true
    end
  end
  return false
end

-- The networks of pipes that a machine is connected to, by their ids, and whether it is
-- connected to another machine without a pipe between them.
local function find_connections(machine, direction)
  local segments, is_direct = {}, false
  for index = 1, machine.fluids_count do
    for _, connection in ipairs(machine.get_fluid_box_pipe_connections(index) or {}) do
      local target = connection.target
      if target and (not direction or connection.flow_direction == direction) then
        if target.has_fluid_segment(connection.target_fluidbox_index) then
          segments[target.get_fluid_segment_id(connection.target_fluidbox_index)] = true
        else
          is_direct = true
        end
      end
    end
  end
  return segments, is_direct
end

-- Whether the petroleum gas of a plant that cracks light oil reaches another machine.
local function is_cracked_gas_joined(surface, force)
  local machines = surface.find_entities_filtered({ name = { "oil-refinery", "chemical-plant" }, force = force })
  for _, plant in ipairs(machines) do
    local recipe = plant.get_recipe()
    if recipe and recipe.name == "light-oil-cracking" then
      local outlets, is_direct = find_connections(plant, "output")
      if is_direct then
        return true
      end
      for _, machine in ipairs(machines) do
        if machine ~= plant then
          for segment in pairs(find_connections(machine)) do
            if outlets[segment] then
              return true
            end
          end
        end
      end
    end
  end
  return false
end

-- Whether a refinery is full, but not of heavy or light oil. A fluid stops the
-- refinery once it holds more than two batches of it.
local function is_gas_blocked(surface, force)
  for _, refinery in ipairs(surface.find_entities_filtered({ name = "oil-refinery", force = force })) do
    local recipe = refinery.get_recipe()
    if recipe and refinery.status == defines.entity_status.full_output then
      local others_full = false
      for _, product in ipairs(recipe.products) do
        if product.name ~= "petroleum-gas" and refinery.get_fluid_count(product.name) > 2 * product.amount then
          others_full = true
        end
      end
      if not others_full then
        return true
      end
    end
  end
  return false
end

local function count_running_engines(surface, force)
  local running = 0
  for _, engine in ipairs(surface.find_entities_filtered({ name = "steam-engine", force = force })) do
    if engine.is_connected_to_electric_network() and engine.get_fluid_count("steam") > 0 then
      running = running + 1
    end
  end
  return running
end

local function count_supplied_labs(surface, force)
  local supplied = 0
  for _, lab in ipairs(surface.find_entities_filtered({ type = "lab", force = force })) do
    if lab.get_item_count("chemical-science-pack") > 0 then
      supplied = supplied + 1
    end
  end
  return supplied
end

-- Returns how much of something machines made lately. The total is kept here, since a
-- machine that is picked up takes its count along. While paused, nothing counts, and the
-- count starts anew afterwards.
local function record_made(name, assembled, window, is_paused)
  storage.made = storage.made or {}
  local made = storage.made[name] or { total = 0, assembled = 0, history = {} }
  storage.made[name] = made
  made.total = made.total + math.max(0, assembled - made.assembled)
  made.assembled = assembled
  if is_paused then
    made.history = {}
  end
  return rate.record(made.history, game.tick, made.total, window)
end

-- Returns whether only petroleum gas blocked a refinery a moment ago.
local function record_gas_block(is_blocked)
  if is_blocked then
    storage.gas_block_tick = game.tick
  end
  return storage.gas_block_tick ~= nil and game.tick - storage.gas_block_tick <= spare_gas.LATELY
end

local function count_refining(surface, force)
  local runs = 0
  for _, refinery in ipairs(surface.find_entities_filtered({ name = "oil-refinery", force = force })) do
    runs = runs + refinery.products_finished
  end
  return runs
end

-- The circuit networks that an entity is wired to, by their ids.
local function find_circuit_networks(entity)
  local networks = {}
  for _, connector in ipairs({ defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green }) do
    local network = entity.get_circuit_network(connector)
    if network then
      networks[network.network_id] = true
    end
  end
  return networks
end

-- A player who has the pump open may still be entering the condition.
local function is_open(entity)
  for _, player in pairs(game.players) do
    if player.opened == entity then
      return true
    end
  end
  return false
end

local function has_condition(pump)
  local behavior = pump.get_control_behavior()
  return behavior ~= nil and behavior.circuit_enable_disable and chapter8.holds_back(behavior.circuit_condition)
end

-- The pumps with a condition that are wired to a storage tank.
local function find_controlled_pumps(surface, force)
  local tank_networks = {}
  for _, tank in ipairs(surface.find_entities_filtered({ type = "storage-tank", force = force })) do
    for id in pairs(find_circuit_networks(tank)) do
      tank_networks[id] = true
    end
  end
  local controlled = {}
  for _, pump in ipairs(surface.find_entities_filtered({ type = "pump", force = force })) do
    if has_condition(pump) then
      for id in pairs(find_circuit_networks(pump)) do
        if tank_networks[id] then
          controlled[#controlled + 1] = pump
          break
        end
      end
    end
  end
  return controlled
end

local function count_closed(entities)
  local closed = 0
  for _, entity in ipairs(entities) do
    if not is_open(entity) then
      closed = closed + 1
    end
  end
  return closed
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
  local made_steel = count_made(surface, force, "steel-plate")
  local made_plastic = count_made(surface, force, "plastic-bar")
  local made_sulfur = count_made(surface, force, "sulfur")
  local assembled_science = count_assembled(surface, force, "chemical-science-pack")
  local assembled_motors = count_assembled(surface, force, "electric-engine-unit")
  local controlled_pumps = find_controlled_pumps(surface, force)
  return {
    fed_boilers = entity_state.count_fed_boilers(surface, force),
    oil_gathering_chosen = entity_state.research_chosen(force, chapter1.RESEARCH),
    visited_places = count_visited(),
    tour_closed = storage.tour_closed == true,
    made_steel = made_steel,
    stored_steel = math.min(count_stored(surface, force, "steel-plate"), made_steel),
    -- It goes through all belts, so it is left out while it does not matter.
    steel_carried = is_at(chapter2, "steel-line") and is_steel_carried(surface, force),
    assembled_poles = assembled_poles,
    stored_poles = math.min(count_stored(surface, force, "medium-electric-pole"), assembled_poles),
    assembled_engines = count_assembled(surface, force, "engine-unit"),
    -- They cannot be crafted by hand, so all of them come from machines.
    stored_engines = count_stored(surface, force, "engine-unit"),
    pumped_crude = has_made_fluid(surface, force, "crude-oil"),
    refineries = count_refineries(surface, force),
    made_petroleum = has_made_fluid(surface, force, "petroleum-gas"),
    oil_gathering_done = force.technologies[chapter1.RESEARCH].researched,
    step_minutes = (game.tick - storage.step_tick) / TICKS_PER_MINUTE,
    made_plastic = made_plastic,
    made_sulfur = made_sulfur,
    stored_plastic = math.min(count_stored(surface, force, "plastic-bar"), made_plastic),
    stored_sulfur = math.min(count_stored(surface, force, "sulfur"), made_sulfur),
    running_engines = count_running_engines(surface, force),
    assembled_circuits = count_assembled(surface, force, "advanced-circuit"),
    assembled_science = assembled_science,
    supplied_labs = count_supplied_labs(surface, force),
    recent_science = record_made("chemical-science-pack", assembled_science, chapter6.RATE_WINDOW),
    circuits_done = force.technologies["advanced-circuit"].researched,
    science_done = force.technologies["chemical-science-pack"].researched,
    made_heavy = has_made_fluid(surface, force, "heavy-oil"),
    cracked_heavy = is_cracking(surface, force, "heavy-oil-cracking", "heavy-oil"),
    cracked_light = is_cracking(surface, force, "light-oil-cracking", "light-oil"),
    cracked_gas_joined = is_at(chapter7, "light-cracking") and is_cracked_gas_joined(surface, force),
    step_petroleum = count_made_petroleum() - storage.step_petroleum,
    gas_blocked_lately = record_gas_block(is_gas_blocked(surface, force)),
    recent_refining = record_made("refining", count_refining(surface, force), spare_gas.WINDOW),
    advanced_oil_done = force.technologies["advanced-oil-processing"].researched,
    made_lubricant = has_made_fluid(surface, force, "lubricant"),
    assembled_motors = assembled_motors,
    -- Lubricant that piled up before would make enough of them without any control. A pump
    -- that the player only opens to have a look does not start the count anew.
    recent_motors = record_made(
      "electric-engine-unit",
      assembled_motors,
      chapter8.MOTOR_WINDOW,
      #controlled_pumps == 0
    ),
    controlled_pumps = count_closed(controlled_pumps),
    lubricant_done = force.technologies["lubricant"].researched,
    electric_engine_done = force.technologies["electric-engine"].researched,
    circuit_network_done = force.technologies["circuit-network"].researched,
  }
end

-- What fills the gaps in the text of a goal: mostly the numbers it counts.
local function goal_parameters(key, observed)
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
  elseif key == "solids-store" then
    return {
      math.min(observed.stored_plastic, chapter5.PLASTIC_GOAL),
      chapter5.PLASTIC_GOAL,
      math.min(observed.stored_sulfur, chapter5.SULFUR_GOAL),
      chapter5.SULFUR_GOAL,
    }
  elseif key == "power" then
    return {
      math.min(observed.running_engines, chapter6.ENGINE_GOAL),
      chapter6.ENGINE_GOAL,
      math.min(observed.fed_boilers, chapter6.BOILER_GOAL),
      chapter6.BOILER_GOAL,
    }
  elseif key == "science-pace" then
    return {
      math.min(observed.recent_science, chapter6.RATE_GOAL),
      chapter6.RATE_GOAL,
      math.min(observed.supplied_labs, chapter6.LAB_GOAL),
      chapter6.LAB_GOAL,
    }
  elseif key == "advanced-oil" then
    return { { "recipe-name.advanced-oil-processing" } }
  elseif key == "light-cracking" then
    return {
      math.floor(math.min(observed.step_petroleum, chapter7.PETROLEUM_GOAL)),
      chapter7.PETROLEUM_GOAL,
    }
  elseif key == "control" then
    return {
      math.min(observed.recent_motors, chapter8.MOTOR_GOAL),
      chapter8.MOTOR_GOAL,
      math.min(observed.controlled_pumps, chapter8.PUMP_GOAL),
      chapter8.PUMP_GOAL,
    }
  end
  return {}
end

local function place_name(place)
  return { "road-to-automation.oil-place-" .. place.name }
end

-- The places to see, each with its description once it was reached. All of them
-- stay, so that walking on does not take away what the player is reading.
local function tour_list(prefix)
  local list = { prefix .. "how-tour" }
  local priority = { "gui-splitter.output-priority" }
  for _, place in ipairs(places.LIST) do
    local name = place_name(place)
    if storage.visited[place.name] then
      list[#list + 1] =
        { "road-to-automation.oil-place-visited", name, { prefix .. "how-tour-" .. place.name, priority } }
    else
      list[#list + 1] = { "road-to-automation.oil-place-unvisited", name }
    end
  end
  return list
end

local function how(chapter, prefix, key)
  if key == "tour" then
    return tour_list(prefix)
  elseif key == "oil-gathering" then
    -- The game's own text can only be reached from here, not from our locale files.
    return { prefix .. "how-" .. key, { "gui-technology-preview.start-research" } }
  elseif key == "petroleum" then
    return { prefix .. "how-" .. key, { "recipe-name.basic-oil-processing" } }
  elseif key == "power" then
    return {
      prefix .. "how-" .. key,
      { "gui-electric-network.title" },
      { "gui-electric-network.satisfaction" },
      { "gui-electric-network.production" },
    }
  elseif key == "heavy-cracking" then
    return { prefix .. "how-" .. key, { "entity-status.full-output" }, { "recipe-name.heavy-oil-cracking" } }
  elseif key == "light-cracking" then
    return { prefix .. "how-" .. key, { "entity-status.full-output" }, { "recipe-name.light-oil-cracking" } }
  elseif key == "electric-engine" then
    return { prefix .. "how-" .. key, { "gui-splitter.output-priority" } }
  elseif key == "control" then
    return { prefix .. "how-" .. key, { "gui-control-behavior-modes.enable-if" } }
  elseif progress.CHAPTERS[chapter] == finish then
    return { prefix .. "how-" .. key, { "gui-menu.mods" } }
  end
  return { prefix .. "how-" .. key }
end

-- The name of the hint that is needed right now, or nil.
local function current_hint(chapter, key, observed)
  local find_hint = progress.CHAPTERS[chapter].hint
  return find_hint and find_hint(key, observed) or nil
end

-- The name of the hint that helps even after the goal is met, or nil.
local function lasting_hint(chapter, key)
  local hints = progress.CHAPTERS[chapter].LASTING_HINTS
  return hints and hints[key]
end

local function how_with_hint(chapter, prefix, key, hint)
  local text = how(chapter, prefix, key)
  if hint then
    return { "", text, "\n\n", { prefix .. "hint-" .. hint } }
  end
  return text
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
  elseif key == "done" and progress.CHAPTERS[chapter + 1] == finish then
    return { "road-to-automation.to-finish" }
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
  local hint
  if position == reached_position() then
    hint = current_hint(chapter, key, observed)
  else
    hint = lasting_hint(chapter, key)
  end

  goal_panel.show(player, {
    title = { prefix .. "title", title_part(step, steps.DONE - 1) },
    goal = { prefix .. "goal-" .. key, table.unpack(goal_parameters(key, observed)) },
    reason = { prefix .. "reason-" .. key },
    -- The last page says something there instead.
    reason_is_heading = key == "done" and progress.CHAPTERS[chapter] ~= finish,
    how = how_with_hint(chapter, prefix, key, hint),
    sections = key == "done" and summary.texts(progress.key(chapter)) or nil,
    moves = progress.moves(position, reached_position()),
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

-- Marks a place on the map. A tag needs its chunk to be charted, which takes a few
-- ticks, so this is repeated until it works.
local function mark_place(place)
  if not storage.tags[place.name] then
    local position = area.center(place)
    storage.tags[place.name] =
      game.forces.player.add_chart_tag(game.surfaces[1], { position = position, icon = place.icon })
  end
end

local function show_way(place, is_needed)
  mark_place(place)
  local tag = storage.tags[place.name]
  if not is_needed then
    -- The tag stays on the map, so that the place can be found again.
    pins.hide(place.name)
  elseif tag and tag.valid then
    pins.show(place.name, function()
      return { chart_tag = tag }
    end, place_name(place))
  end
end

local function show_tour()
  for _, place in ipairs(places.LIST) do
    show_way(place, not storage.visited[place.name])
  end
end

local function show_oil_field()
  if not storage.tags[places.OIL_FIELD.name] then
    game.forces.player.chart(game.surfaces[1], WEST)
  end
  show_way(places.OIL_FIELD, is_at(chapter4, "pumpjack"))
end

local function is_researched(name)
  return game.forces.player.technologies[name].researched
end

-- Brings back what was hidden once the player can use it, and the rest at the end
-- for players who go on in the same factory.
local function offer_research()
  local still_hidden = {}
  for _, name in ipairs(storage.hidden_research) do
    -- Technologies come and go with the expansions, which can change in a save.
    local technology = game.forces.player.technologies[name]
    if technology and (is_finished() or research.is_offered(name, is_researched)) then
      -- The game allows these writes; luacheck's definitions say otherwise.
      technology.enabled = true -- luacheck: ignore 122
      if not technology.researched then
        local progress_made = math.max(technology.saved_progress, research.head_start(name))
        technology.saved_progress = progress_made -- luacheck: ignore 122
      end
    else
      still_hidden[#still_hidden + 1] = name
    end
  end
  storage.hidden_research = still_hidden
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

-- Returns a drill that has no ore left, and the ore that is still close by. A drill
-- does not say what it used to mine, so the closest ore tells.
local function find_depleted_drill()
  local surface = game.surfaces[1]
  for _, drill in ipairs(surface.find_entities_filtered({ type = "mining-drill", force = game.forces.player })) do
    if drill.status == defines.entity_status.no_minable_resources then
      local ores = surface.find_entities_filtered({
        type = "resource",
        position = drill.position,
        radius = ORE_SEARCH_RADIUS,
      })
      local closest = surface.get_closest(drill.position, ores)
      if closest then
        return drill, closest
      end
    end
  end
  return nil
end

-- Only for the first drill, which is enough to learn how to move one. Goes to the
-- chat, since it has nothing to do with the goal in the window.
local function tell_first_depletion()
  if storage.depletion_shown then
    return
  end
  local drill, ore = find_depleted_drill()
  if not drill then
    return
  end
  storage.depletion_shown = true
  local link = string.format("[gps=%.1f,%.1f]", drill.position.x, drill.position.y)
  game.print({ "road-to-automation.oil-depletion", drill.name, ore.name, link })
  -- The game removes the pin together with the drill.
  local name = { "road-to-automation.oil-depleted-drill", drill.localised_name, drill.name }
  for _, player in pairs(game.connected_players) do
    pins.add(player, { entity = drill }, name)
  end
end

-- The goal that the players are at, whatever they are reading.
local function shown_goal(observed)
  local step = progress.CHAPTERS[storage.chapter].STEPS[storage.step] or "done"
  return {
    chapter = progress.key(storage.chapter),
    step = step,
    hint = current_hint(storage.chapter, step, observed),
    made = { ["steel-plate"] = observed.made_steel },
  }
end

-- Notes what the goal that is shown now is measured from.
local function start_step()
  storage.step_tick = game.tick
  storage.step_petroleum = count_made_petroleum()
  storage.told_hints = nil
end

-- The window grows without a sound, so a hint that is added later is easy to miss.
local function tell_new_hint(hint)
  if hint_news.is_news(storage.told_hints, hint) then
    game.print({ "road-to-automation.hint-added" }, {
      sound = defines.print_sound.always,
      sound_path = "utility/new_objective",
      skip = defines.print_skip.never,
    })
  end
  storage.told_hints = storage.told_hints or {}
  if hint then
    storage.told_hints[hint] = true
  end
end

local function update()
  -- Missing from saves made before the pins were added.
  storage.tags = storage.tags or {}
  if is_touring() then
    show_alt_mode()
    record_visits()
    show_tour()
  elseif progress.CHAPTERS[storage.chapter] == chapter4 then
    show_oil_field()
  end
  offer_research()
  if not storage.step_petroleum then
    start_step()
  end
  local observed = observe()
  local before = reached_position()
  storage.step = progress.CHAPTERS[storage.chapter].advance(storage.step, observed)
  if reached_position() ~= before then
    -- A new goal takes over from whatever the player was reading.
    storage.viewed = {}
    start_step()
    -- The new goal counts from now on, not from where the last one started.
    observed = observe()
  end
  -- The window follows the introduction instead of appearing along with it.
  if storage.window_pending then
    return
  end
  tell_first_depletion()
  local goal = shown_goal(observed)
  tell_new_hint(goal.hint)
  pins.follow(goal)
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
    if technology.enabled and not technology.researched and not research.is_offered(name, is_researched) then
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
  if storage.hidden_research and not is_finished() then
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
  storage.tags = {}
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

script.on_event(defines.events.on_string_translated, pins.take_name)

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
      start_step()
      storage.viewed = {}
    end
    update()
    return
  end
  local direction = goal_panel.direction(event.element)
  if direction then
    local shown = storage.viewed[event.player_index] or reached_position()
    storage.viewed[event.player_index] = progress.moves(shown, reached_position())[direction].target
    update()
  end
end)

script.on_nth_tick(60, update)
