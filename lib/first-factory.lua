-- Runtime code of the "First Factory" scenario. It lives outside the scenario
-- folder because a save keeps its own copy of the scenario's files.

local chapter1 = require("lib.chapter1")
local chapter2 = require("lib.chapter2")
local chapter3 = require("lib.chapter3")
local chapter4 = require("lib.chapter4")
local chapter5 = require("lib.chapter5")
local chapter6 = require("lib.chapter6")
local chapter7 = require("lib.chapter7")
local chapter8 = require("lib.chapter8")
local chapter9 = require("lib.chapter9")
local defence = require("lib.defence")
local finish = require("lib.finish")
local goal_panel = require("lib.goal-panel")
local progress = require("lib.progress")
local rate = require("lib.rate")
local refusal = require("lib.refusal")
local repair = require("lib.repair")
local research = require("lib.research")
local sample = require("lib.sample")
local starting_items = require("lib.starting-items")

local function has_fuel(entity)
  return entity.burner.currently_burning ~= nil or not entity.get_fuel_inventory().is_empty()
end

local function near_iron()
  for _, player in pairs(game.players) do
    local character = player.character
    if
      character
      and character.surface.count_entities_filtered({ position = character.position, radius = 3, name = "iron-ore" })
        > 0
    then
      return true
    end
  end
  return false
end

local function count_held(name)
  local count = 0
  for _, player in pairs(game.players) do
    count = count + player.get_item_count(name)
  end
  return count
end

local function find_at(surface, position, filter)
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

local function count_keys(set)
  local count = 0
  for _ in pairs(set) do
    count = count + 1
  end
  return count
end

-- Tells whether coal is on a belt or about to enter it. A drill sends coal at a
-- multiple of the polling interval, so a look at one tile could miss every
-- piece. A belt moves less than two tiles between polls, so two tiles suffice.
local function coal_arrives(belt)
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

-- Looks at what the burner inserters do, wherever the player put them.
local function observe_inserters(surface, force)
  local smelting, with_coal, emptied = {}, {}, {}
  local collected = 0
  for _, inserter in ipairs(surface.find_entities_filtered({ name = "burner-inserter", force = force })) do
    local furnace = find_at(surface, inserter.drop_position, { name = "stone-furnace" })
    local belt = furnace and find_at(surface, inserter.pickup_position, { type = "transport-belt" })
    if belt then
      local id = furnace.unit_number
      if has_fuel(inserter) and has_fuel(furnace) and furnace.is_crafting() then
        smelting[id] = true
      end
      -- Coal comes by only now and then, so remember having seen it.
      if coal_arrives(belt) then
        storage.coal_seen[id] = true
      end
      with_coal[id] = storage.coal_seen[id]
    end
    local source = find_at(surface, inserter.pickup_position, { name = "stone-furnace" })
    if source then
      emptied[source.unit_number] = true
    end
    local chest = find_at(surface, inserter.drop_position, { type = "container" })
    if chest then
      collected = math.max(collected, chest.get_item_count("iron-plate"))
    end
  end
  return {
    fed_furnaces = count_keys(smelting),
    coal_furnaces = count_keys(with_coal),
    emptied_furnaces = count_keys(emptied),
    collected_plates = collected,
  }
end

local function makes_iron(furnace)
  local recipe = furnace.get_recipe()
  local previous = furnace.previous_recipe
  local name = recipe and recipe.name or previous and previous.name.name
  return name == "iron-plate"
end

-- Looks at the electric inserters that have power and gather iron plates.
local function observe_powered_inserters(surface, force)
  local furnaces, chest_inserters = {}, 0
  for _, inserter in ipairs(surface.find_entities_filtered({ name = "inserter", force = force })) do
    if inserter.is_connected_to_electric_network() and inserter.energy > 0 then
      local furnace = find_at(surface, inserter.pickup_position, { name = "stone-furnace" })
      if furnace and makes_iron(furnace) then
        furnaces[furnace.unit_number] = true
      end
      local chest = find_at(surface, inserter.drop_position, { type = "container" })
      if chest and chest.get_item_count("iron-plate") > 0 then
        chest_inserters = chest_inserters + 1
      end
    end
  end
  return count_keys(furnaces), chest_inserters
end

local function observe_labs(surface, force)
  local powered, packs = 0, 0
  for _, lab in ipairs(surface.find_entities_filtered({ name = "lab", force = force })) do
    if lab.is_connected_to_electric_network() and lab.energy > 0 then
      powered = powered + 1
    end
    packs = packs + lab.get_item_count("automation-science-pack")
  end
  return powered, packs
end

local function research_percent(force)
  local technology = force.technologies[chapter4.RESEARCH]
  if technology.researched then
    return 100
  end
  local current = force.current_research
  local progress_made = current and current.name == chapter4.RESEARCH and force.research_progress
    or technology.saved_progress
  -- Rounded up, so that the first bit of progress shows.
  return math.min(99, math.ceil(progress_made * 100))
end

-- Looks at what the assembling machines have made with their current recipe.
local function observe_assemblers(surface, force)
  local gears, packs, assembled = 0, 0, 0
  for _, machine in ipairs(surface.find_entities_filtered({ name = "assembling-machine-1", force = force })) do
    local recipe = machine.get_recipe()
    if recipe and machine.products_finished > 0 then
      if recipe.name == "iron-gear-wheel" then
        gears = gears + 1
      elseif recipe.name == "automation-science-pack" then
        packs = packs + 1
        assembled = assembled + machine.products_finished
      end
    end
  end
  return gears, packs, assembled
end

local function can_run(inserter)
  if inserter.burner then
    return has_fuel(inserter)
  end
  return inserter.is_connected_to_electric_network() and inserter.energy > 0
end

local function count_lab_inserters(surface, force)
  local count = 0
  for _, inserter in ipairs(surface.find_entities_filtered({ type = "inserter", force = force })) do
    if can_run(inserter) and find_at(surface, inserter.drop_position, { name = "lab" }) then
      count = count + 1
    end
  end
  return count
end

local function research_started(force, name)
  local technology = force.technologies[name]
  local current = force.current_research
  return technology.researched
    or technology.saved_progress > 0
    or (current ~= nil and current.name == name and force.research_progress > 0)
end

local function research_chosen(force, name)
  if research_started(force, name) then
    return true
  end
  for _, technology in ipairs(force.research_queue) do
    if technology.name == name then
      return true
    end
  end
  return false
end

-- Counts the boilers that burn coal which an inserter takes from a belt or a chest.
local function count_fed_boilers(surface, force)
  local fed = {}
  for _, inserter in ipairs(surface.find_entities_filtered({ type = "inserter", force = force })) do
    local boiler = find_at(surface, inserter.drop_position, { name = "boiler" })
    if boiler and has_fuel(boiler) and can_run(inserter) then
      local belt = find_at(surface, inserter.pickup_position, { type = "transport-belt" })
      local chest = find_at(surface, inserter.pickup_position, { type = "container" })
      if belt and coal_arrives(belt) or chest and chest.get_item_count("coal") > 0 then
        fed[boiler.unit_number] = true
      end
    end
  end
  return count_keys(fed)
end

local function count_electric_iron_drills(surface, force)
  local count = 0
  for _, drill in ipairs(surface.find_entities_filtered({ name = "electric-mining-drill", force = force })) do
    local ore = drill.mining_target
    if ore and ore.name == "iron-ore" and drill.is_connected_to_electric_network() and drill.energy > 0 then
      count = count + 1
    end
  end
  return count
end

local function count_steamed_engines(surface, force)
  local count = 0
  for _, engine in ipairs(surface.find_entities_filtered({ name = "steam-engine", force = force })) do
    if engine.get_fluid_count("steam") > 0 then
      count = count + 1
    end
  end
  return count
end

-- Looks at the exercises of chapter 7. The packs are counted between looks, so
-- this runs once per update.
local function observe_repair()
  local arrived, alt_mode = false, false
  for _, player in pairs(game.players) do
    if repair.is_away(player) then
      arrived = true
      alt_mode = alt_mode or player.game_view_settings.show_entity_info
    end
  end
  local name = repair.current()
  repair.make_room()
  local seen = repair.observe()
  local made = math.max(0, seen.packs - (storage.repair_packs or 0))
  storage.repair_clean =
    chapter7.count_clean(storage.repair_clean or 0, storage.repair_packs or 0, seen.packs, seen.mixed)
  storage.repair_packs = seen.packs
  storage.repair_total = (storage.repair_total or 0) + made
  storage.repair_history = storage.repair_history or {}
  local pack_rate = rate.record(storage.repair_history, game.tick, storage.repair_total, chapter7.RATE_WINDOW)

  local powered = name == "shortage" and seen.powered_drills or 0
  if powered < chapter7.POWERED_DRILL_GOAL then
    storage.repair_powered_since = nil
  else
    storage.repair_powered_since = storage.repair_powered_since or game.tick
  end
  -- Each goal looks at its own exercise only.
  local observed = {
    arrived = arrived,
    exercise = name,
    alt_mode = alt_mode,
    clean_packs = name == "mixed" and storage.repair_clean or 0,
    delivered_packs = name == "blocked" and seen.delivered or 0,
    made_packs = name == "blocked" and storage.repair_total or 0,
    powered_drills = powered,
    power_steady = storage.repair_powered_since ~= nil and game.tick - storage.repair_powered_since >= 180,
    pack_rate = name == "slow" and pack_rate or 0,
  }
  -- Kept, so that experiments with a repaired line do not take it back.
  -- The last one completes the chapter, which has its own sound.
  if chapter7.exercise_after(name) and not storage.repair_solved and chapter7.is_solved(name, observed) then
    storage.repair_solved = true
    for _, player in pairs(game.players) do
      player.play_sound({ path = "utility/new_objective" })
    end
  end
  return observed
end

local function forget_repair()
  storage.repair_clean, storage.repair_packs, storage.repair_total = 0, 0, 0
  storage.repair_history, storage.repair_powered_since = {}, nil
  storage.repair_solved = nil
end

-- Counts an item in the chests that inserters fill, but no more than machines
-- made, so that items put in by hand do not count.
local function count_stored(surface, force, item)
  local made = 0
  for _, machine in ipairs(surface.find_entities_filtered({ type = "assembling-machine", force = force })) do
    local recipe = machine.get_recipe()
    if recipe and recipe.name == item then
      made = made + machine.products_finished * recipe.products[1].amount
    end
  end
  local stored, unlimited, counted = 0, 0, {}
  for _, inserter in ipairs(surface.find_entities_filtered({ type = "inserter", force = force })) do
    local chest = find_at(surface, inserter.drop_position, { type = "container" })
    if chest and not counted[chest.unit_number] then
      counted[chest.unit_number] = true
      local count = chest.get_item_count(item)
      stored = stored + count
      local inventory = chest.get_inventory(defines.inventory.chest)
      if inventory.get_bar() > #inventory then
        unlimited = math.max(unlimited, count)
      end
    end
  end
  return math.min(stored, made), unlimited
end

-- Looks at the parts and packs of chapter 8.
local function observe_logistic(surface, force)
  local packs = 0
  for _, machine in ipairs(surface.find_entities_filtered({ type = "assembling-machine", force = force })) do
    local recipe = machine.get_recipe()
    if recipe and recipe.name == "logistic-science-pack" then
      packs = packs + machine.products_finished
    end
  end
  -- A total of its own, since a machine that is picked up takes its count along.
  storage.logistic_total = (storage.logistic_total or 0) + math.max(0, packs - (storage.logistic_packs or 0))
  storage.logistic_packs = packs
  storage.logistic_history = storage.logistic_history or {}
  local recent = rate.record(storage.logistic_history, game.tick, storage.logistic_total, chapter8.RATE_WINDOW)

  local belts, unlimited_belts = count_stored(surface, force, "transport-belt")
  local inserters = count_stored(surface, force, "inserter")
  return {
    belts = belts,
    unlimited_belts = unlimited_belts,
    inserters = inserters,
    packs = storage.logistic_total,
    rate = recent,
  }
end

local function is_anyone_at(place)
  for _, player in pairs(game.players) do
    if place.is_away(player) then
      return true
    end
  end
  return false
end

local function observe()
  local surface = game.surfaces[1]
  local force = game.forces.player
  local inserters = observe_inserters(surface, force)
  local powered_furnaces, powered_chest_inserters = observe_powered_inserters(surface, force)
  local powered_labs, packs_in_labs = observe_labs(surface, force)
  local gear_assemblers, pack_assemblers, assembled_packs = observe_assemblers(surface, force)
  local exercise = observe_repair()
  local logistic = observe_logistic(surface, force)
  local battle = defence.observe()
  local function owned(name)
    return count_held(name) + surface.count_entities_filtered({ name = name, force = force })
  end
  local observed = {
    near_iron = near_iron(),
    hand_mined = storage.hand_mined,
    plates = count_held("iron-plate"),
    stone = count_held("stone"),
    drills = count_held("burner-mining-drill"),
    furnaces = count_held("stone-furnace"),
    drill_on_iron = false,
    drill_feeds_furnace = false,
    working_pairs = 0,
    belts = owned("transport-belt"),
    inserters = owned("burner-inserter"),
    fed_furnaces = inserters.fed_furnaces,
    coal_furnaces = inserters.coal_furnaces,
    emptied_furnaces = inserters.emptied_furnaces,
    collected_plates = inserters.collected_plates,
    coal_stock = 0,
    electronics = force.technologies["electronics"].researched,
    copper_made = force.get_item_production_statistics(surface).get_input_count("copper-plate"),
    pumps = owned("offshore-pump"),
    boilers = owned("boiler"),
    engines = owned("steam-engine"),
    steamed_engines = count_steamed_engines(surface, force),
    poles = owned("small-electric-pole"),
    electric_inserters = owned("inserter"),
    powered_furnaces = powered_furnaces,
    powered_chest_inserters = powered_chest_inserters,
    labs = owned("lab"),
    powered_labs = powered_labs,
    packs = count_held("automation-science-pack") + packs_in_labs,
    research_percent = research_percent(force),
    automation = force.technologies[chapter4.RESEARCH].researched,
    assemblers = owned("assembling-machine-1"),
    gear_assemblers = gear_assemblers,
    pack_assemblers = pack_assemblers,
    lab_inserters = count_lab_inserters(surface, force),
    drill_research_started = research_started(force, chapter5.RESEARCH),
    assembled_packs = assembled_packs,
    next_research_chosen = research_chosen(force, chapter6.RESEARCH),
    electric_drills = owned("electric-mining-drill"),
    fed_boilers = count_fed_boilers(surface, force),
    electric_iron_drills = count_electric_iron_drills(surface, force),
    arrived = exercise.arrived,
    exercise = exercise.exercise,
    alt_mode = exercise.alt_mode,
    clean_packs = exercise.clean_packs,
    delivered_packs = exercise.delivered_packs,
    made_packs = exercise.made_packs,
    powered_drills = exercise.powered_drills,
    power_steady = exercise.power_steady,
    pack_rate = exercise.pack_rate,
    stored_belts = logistic.belts,
    unlimited_belts = logistic.unlimited_belts,
    stored_inserters = logistic.inserters,
    logistic_packs = logistic.packs,
    logistic_rate = logistic.rate,
    turret_research = force.technologies[chapter9.RESEARCH].researched,
    defence_arrived = is_anyone_at(defence),
    defence_exercise = defence.current(),
    defence_solved = storage.defence_solved == true,
    turrets = battle.turrets,
    loaded_turrets = battle.loaded,
    enemies = battle.enemies,
    defeated = battle.defeated,
  }
  local counted = {}
  for _, drill in ipairs(surface.find_entities_filtered({ name = "burner-mining-drill", force = force })) do
    -- Not drill.drop_target: it stays nil until the drill has run. The drop
    -- position can lie just outside the furnace's collision box, so look at the
    -- middle of its tile instead.
    local ore = drill.mining_target
    if ore and ore.name == "coal" then
      local chest = find_at(surface, drill.drop_position, { type = "container" })
      if chest then
        observed.coal_stock = math.max(observed.coal_stock, chest.get_item_count("coal"))
      end
    elseif ore and ore.name == "iron-ore" then
      local target = find_at(surface, drill.drop_position, { name = "stone-furnace" })
      observed.drill_on_iron = true
      if target then
        observed.drill_feeds_furnace = true
        if has_fuel(drill) and has_fuel(target) and not counted[target.unit_number] then
          counted[target.unit_number] = true
          observed.working_pairs = observed.working_pairs + 1
        end
      end
    end
  end
  return observed
end

local CHAPTERS = progress.CHAPTERS

local function step_key(chapter)
  return "chapter" .. chapter .. "_step"
end

-- A save made before a chapter was added has no step for it yet.
local function reached_step(chapter)
  return storage[step_key(chapter)] or 1
end

local function reached_position()
  local chapter = storage.chapter
  return progress.position(chapter, reached_step(chapter))
end

-- The exercises of chapter 9.
local DEFENCE_GOALS = { direction = true, walls = true, chokepoint = true }

-- The numbers a goal counts, for the goals that count something.
local function counts(key, observed)
  local function of(value, goal)
    return math.min(value, goal), goal
  end
  if key == "mine" then
    return { of(observed.hand_mined, chapter1.ORE_GOAL) }
  elseif key == "plates" then
    return { of(observed.plates, chapter1.PLATE_GOAL) }
  elseif key == "stone" then
    return { of(observed.stone, chapter1.STONE_GOAL) }
  elseif key == "craft" then
    local drills, drill_goal = of(observed.drills, 1)
    return { drills, drill_goal, of(observed.furnaces, 1) }
  elseif key == "second" then
    return { of(observed.working_pairs, chapter1.PAIR_GOAL) }
  elseif key == "parts" then
    local belts, belt_goal = of(observed.belts, chapter2.BELT_GOAL)
    return { belts, belt_goal, of(observed.inserters, chapter2.INSERTER_GOAL) }
  elseif key == "arrange" then
    return { of(observed.fed_furnaces, chapter2.FURNACE_GOAL) }
  elseif key == "stock" then
    return { of(observed.coal_stock, chapter2.COAL_GOAL) }
  elseif key == "merge" then
    return { of(observed.coal_furnaces, chapter2.FURNACE_GOAL) }
  elseif key == "collect" then
    local furnaces, furnace_goal = of(observed.emptied_furnaces, chapter2.FURNACE_GOAL)
    return { furnaces, furnace_goal, of(observed.collected_plates, chapter2.PLATE_GOAL) }
  elseif key == "copper" then
    return { of(observed.copper_made, chapter3.COPPER_GOAL) }
  elseif key == "machines" then
    local pumps, pump_goal = of(observed.pumps, 1)
    local boilers, boiler_goal = of(observed.boilers, 1)
    return { pumps, pump_goal, boilers, boiler_goal, of(observed.engines, 1) }
  elseif key == "power" then
    return { of(observed.steamed_engines, 1) }
  elseif key == "wiring" then
    local poles, pole_goal = of(observed.poles, chapter3.POLE_GOAL)
    return { poles, pole_goal, of(observed.electric_inserters, chapter3.INSERTER_GOAL) }
  elseif key == "replace" then
    local furnaces, furnace_goal = of(observed.powered_furnaces, chapter3.FURNACE_GOAL)
    return { furnaces, furnace_goal, of(observed.powered_chest_inserters, chapter3.CHEST_GOAL) }
  elseif key == "lab" then
    return { of(observed.labs, 1) }
  elseif key == "place" then
    return { of(observed.powered_labs, 1) }
  elseif key == "packs" then
    return { of(observed.packs, chapter4.PACK_GOAL) }
  elseif key == "wait" then
    return { of(observed.research_percent, 100) }
  elseif key == "assemblers" then
    return { of(observed.assemblers, chapter5.ASSEMBLER_GOAL) }
  elseif key == "gears" then
    return { of(observed.gear_assemblers, 1) }
  elseif key == "assemble" then
    return { of(observed.pack_assemblers, 1) }
  elseif key == "automate" then
    return { of(observed.assembled_packs, chapter5.PACK_GOAL) }
  elseif key == "electric-drills" then
    return { of(observed.electric_drills, chapter6.DRILL_GOAL) }
  elseif key == "feed-boiler" then
    return { of(observed.fed_boilers, 1) }
  elseif key == "electrify" then
    return { of(observed.electric_iron_drills, chapter6.IRON_DRILL_GOAL) }
  elseif key == "mixed" then
    return { of(observed.clean_packs, chapter7.PACK_GOAL) }
  elseif key == "blocked" then
    local delivered, delivery_goal = of(observed.delivered_packs, chapter7.DELIVERY_GOAL)
    return { delivered, delivery_goal, of(observed.made_packs, chapter7.RESTART_GOAL) }
  elseif key == "shortage" then
    return { of(observed.powered_drills, chapter7.POWERED_DRILL_GOAL) }
  elseif key == "slow" then
    return { of(observed.pack_rate, chapter7.RATE_GOAL) }
  elseif key == "stores" then
    local belts, belt_goal = of(observed.stored_belts, chapter8.BELT_GOAL)
    return { belts, belt_goal, of(observed.stored_inserters, chapter8.INSERTER_GOAL) }
  elseif key == "logistic" then
    return { of(observed.logistic_packs, 1) }
  elseif key == "pace" then
    return { of(observed.logistic_rate, chapter8.RATE_GOAL) }
  elseif DEFENCE_GOALS[key] then
    return { of(observed.defeated, observed.enemies) }
  end
  return {}
end

-- The goals whose hint comes with a working example.
local SAMPLES = { arrange = "inserter", merge = "merge" }

-- The crafting tab that a chapter's hints name. From chapter 3 on, players find
-- the tab by themselves.
local TABS = { "production", "logistics" }

-- The goals whose hint names the button that starts a research. The game's own
-- text can only be reached from here, not from our locale files.
local STARTS_RESEARCH = {
  research = true,
  supply = true,
  ["next-research"] = true,
  ["turret-research"] = true,
}

-- The status shown on the machines, so that the reason names it alike.
local STATUS_WORDS = {
  mixed = "entity-status.item-ingredient-shortage",
  blocked = "entity-status.full-output",
  shortage = "entity-status.low-power",
}

-- The words of the game or of our buttons that a hint refers to.
local function hint_words(chapter, key)
  if DEFENCE_GOALS[key] then
    return { "road-to-automation.raid-start" }, { "airborne-pollutant-name.pollution" }
  elseif STARTS_RESEARCH[key] then
    -- The button changes to the second one while another research is running.
    return { "gui-technology-preview.start-research" }, { "gui-technology-preview.enqueue-research" }
  elseif key == "visit" or key == "defence-visit" then
    return { "road-to-automation.repair-go" }, { "road-to-automation.repair-home" }
  elseif key == "mixed" then
    return { "road-to-automation.repair-reset" }
  elseif chapter == 7 and key == "done" then
    return { STATUS_WORDS.mixed }, { STATUS_WORDS.blocked }, { "gui-electric-network.satisfaction" }
  elseif key == "pace" then
    return { "gui-production.production" }, { "gui-side-menu.production-statistics" }
  elseif CHAPTERS[chapter] == finish then
    return { "gui-map-generator.no-enemies-mode-checkbox" }, { "gui-map-generator.peaceful-mode-checkbox" }, {
      "gui-menu.mods",
    }
  elseif chapter == 8 and key == "done" then
    return { "gui-side-menu.production-statistics" }
  elseif key == "shortage" then
    return { "gui-electric-network.title" }, { "gui-electric-network.satisfaction" }, {
      "gui-electric-network.production",
    }
  elseif TABS[chapter] then
    return { "item-group-name." .. TABS[chapter] }
  end
end

local function reason_word(key)
  return STATUS_WORDS[key] and { STATUS_WORDS[key] } or nil
end

local function shown_goal(player)
  local position = storage.viewed[player.index] or reached_position()
  local chapter, step = progress.locate(position)
  return position, chapter, step, CHAPTERS[chapter].STEPS[step] or "done"
end

-- The place of a chapter's exercises, or nil while it has none to go to.
local function place_of(chapter)
  if chapter == 7 then
    return repair
  elseif CHAPTERS[chapter] == chapter9 and reached_step(chapter) > 1 then
    return defence
  end
  return nil
end

-- The place of exercises where a player is.
local function away_place(player)
  return repair.is_away(player) and repair or defence.is_away(player) and defence or nil
end

-- Which way the travel button leads. The way back is offered on every goal, so
-- that reading earlier goals does not strand the player.
local function travel_choice(player, chapter)
  if away_place(player) then
    return "home"
  end
  return chapter == storage.chapter and place_of(chapter) and "go" or nil
end

-- The numbers of a solved exercise, whatever happened to its line since.
local function full_counts(key, observed)
  if DEFENCE_GOALS[key] then
    return { observed.enemies, observed.enemies }
  end
  local goals = {
    mixed = { chapter7.PACK_GOAL },
    blocked = { chapter7.DELIVERY_GOAL, chapter7.RESTART_GOAL },
    shortage = { chapter7.POWERED_DRILL_GOAL },
  }
  local shown = {}
  for _, goal in ipairs(goals[key]) do
    shown[#shown + 1] = goal
    shown[#shown + 1] = goal
  end
  return shown
end

-- Whether the shown goal is that of a solved exercise with another to follow.
local function shows_solved(position, key)
  if position ~= reached_position() then
    return false
  elseif DEFENCE_GOALS[key] then
    return storage.defence_solved == true and defence.current() == key and chapter9.exercise_after(key) ~= nil
  end
  return storage.repair_solved == true and repair.current() == key and chapter7.exercise_after(key) ~= nil
end

-- Whether the exercise can be put back to the start. Not once the defence is
-- complete: there would be no attack left to start.
local function can_reset(player)
  local place = away_place(player)
  return place ~= nil and not (place == defence and reached_step(#CHAPTERS) == chapter9.DONE)
end

-- What the button to the next chapter says, or nil after the last one.
local function next_caption(chapter)
  local following = CHAPTERS[chapter + 1]
  if not following then
    return nil
  elseif following == finish then
    return { "road-to-automation.to-finish" }
  elseif following == chapter9 then
    return { "road-to-automation.to-defence" }
  end
  return { "road-to-automation.next-chapter", chapter + 1 }
end

-- Whether the attack can be started. Not while one is going on, nor from an
-- earlier goal that the player is reading again.
local function raid_choice(player, position, key, observed)
  if
    not DEFENCE_GOALS[key]
    or position ~= reached_position()
    or not defence.is_away(player)
    or defence.is_running()
    or observed.defence_solved
  then
    return nil
  end
  return chapter9.is_ready(observed.turrets, observed.loaded_turrets) and "ready" or "unready"
end

-- What follows the chapter's name in the title. The page after the last goal is
-- not a goal, so it has no number.
local function title_part(step, last)
  if step > last then
    return { "road-to-automation.summary" }
  end
  return { "road-to-automation.step-count", step, last }
end

local function render(player, observed)
  local position, chapter, step, key = shown_goal(player)
  local last = CHAPTERS[chapter].DONE - 1
  local prefix = "road-to-automation." .. progress.key(chapter) .. "-"
  local goal = { prefix .. "goal-" .. key, table.unpack(counts(key, observed)) }
  local solved = shows_solved(position, key)
  if solved then
    goal = { "road-to-automation.solved", { prefix .. "goal-" .. key, table.unpack(full_counts(key, observed)) } }
  end

  local failed = DEFENCE_GOALS[key] and position == reached_position() and storage.defence_failed

  goal_panel.show(player, {
    title = { prefix .. "title", title_part(step, last) },
    goal = goal,
    reason = { prefix .. "reason-" .. key, reason_word(key) },
    how = { prefix .. "how-" .. key .. (failed and "-retry" or ""), hint_words(chapter, key) },
    has_previous = position > 1,
    has_next = position < reached_position(),
    next_chapter = chapter == storage.chapter and key == "done" and next_caption(chapter) or nil,
    has_sample = SAMPLES[key] ~= nil,
    raid = raid_choice(player, position, key, observed),
    travel = travel_choice(player, chapter),
    has_reset = can_reset(player),
    has_next_exercise = solved and away_place(player) ~= nil,
  })
  sample.keep_only(player, SAMPLES[key])

  local seen = storage.seen[player.index] or 0
  local cue = progress.cue(position, seen)
  if cue then
    player.play_sound({ path = cue })
    storage.seen[player.index] = position
  end
end

-- Hides the technologies that are not needed yet, since players can open the
-- research screen at any time. The names are kept, so that a later chapter can
-- offer them again.
local function hide_research(force)
  local chapter = storage.chapter
  for name, technology in pairs(force.technologies) do
    if
      technology.enabled
      and not technology.researched
      and research.is_hidden(name, chapter, reached_step(chapter))
    then
      technology.enabled = false
      storage.hidden_research[#storage.hidden_research + 1] = name
    end
  end
end

local function limit_research(force)
  if storage.hidden_research then
    return
  end
  storage.hidden_research = {}
  hide_research(force)
  local current = force.current_research
  if current and current.name ~= chapter4.RESEARCH then
    force.research_queue = {}
  end
end

-- For players who go on in the same factory after the main scenario.
local function offer_all_research(force)
  for _, name in ipairs(storage.hidden_research) do
    -- Technologies come and go with the expansions, which can change in a save.
    local technology = force.technologies[name]
    if technology then
      technology.enabled = true
    end
  end
  storage.hidden_research = {}
end

local function offer_research(force, name)
  for index, hidden in ipairs(storage.hidden_research) do
    if hidden == name then
      force.technologies[name].enabled = true
      table.remove(storage.hidden_research, index)
      return
    end
  end
end

local function show_research_info()
  for _, player in pairs(game.players) do
    local view = player.game_view_settings
    if not view.show_research_info then
      view.show_research_info = true
      player.game_view_settings = view
    end
  end
end

-- Lets players look up what they have not researched yet. Only once for each
-- player, so that their own choice in Factoriopedia stays.
local function show_unresearched(player)
  -- Missing from saves made before this was added.
  storage.unresearched_shown = storage.unresearched_shown or {}
  if not storage.unresearched_shown[player.index] then
    storage.unresearched_shown[player.index] = true
    player.hide_locked_prototypes_in_factoriopedia = false
  end
end

local function update()
  -- Already done in a new game; this is for saves from before it was.
  limit_research(game.forces.player)
  local outcome = defence.update()
  local observed = observe()
  local before = reached_position()
  local chapter = storage.chapter
  storage[step_key(chapter)] = CHAPTERS[chapter].advance(reached_step(chapter), observed)
  if CHAPTERS[chapter] == chapter9 and reached_step(chapter) < chapter9.DONE then
    defence.prepare()
  end
  -- The last exercise completes the chapter, which has its own sound.
  if outcome == "lost" or outcome == "won" and chapter9.exercise_after(defence.current()) then
    for _, player in pairs(game.players) do
      player.play_sound({ path = outcome == "won" and "utility/new_objective" or "utility/cannot_build" })
    end
  end
  if chapter == 4 and chapter4.needs_research_screen(reached_step(4)) then
    show_research_info()
  end
  if chapter == 5 and chapter5.offers_research(reached_step(5)) then
    offer_research(game.forces.player, chapter5.RESEARCH)
  end
  if chapter == 6 then
    for _, name in ipairs(chapter6.TECHNOLOGIES) do
      offer_research(game.forces.player, name)
    end
  end
  if CHAPTERS[chapter] == finish then
    offer_all_research(game.forces.player)
  end
  if CHAPTERS[chapter] == chapter9 then
    -- Shown on the map as the reason for attacks. The factory has no nests, so it
    -- draws none there.
    -- The game allows this write; luacheck's definitions say otherwise.
    game.map_settings.pollution.enabled = true -- luacheck: ignore 122
  end
  if chapter == 8 and not storage.limit_advised and observed.unlimited_belts > chapter8.SURPLUS then
    storage.limit_advised = true
    game.print({ "road-to-automation.limit-advice" })
  end
  if reached_position() ~= before then
    -- A new goal takes over from whatever the player was reading.
    storage.viewed = {}
  end
  -- The window follows the introduction instead of appearing along with it.
  if storage.window_pending then
    return
  end
  -- Missing from saves made before the sounds were added.
  storage.seen = storage.seen or {}
  for _, player in pairs(game.players) do
    show_unresearched(player)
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

script.on_load(function()
  if refusal.is_needed() then
    refusal.take_over()
  elseif storage.window_pending then
    show_on_next_tick()
  end
end)

script.on_configuration_changed(function()
  refusal.withdraw()
  defence.stop_building()
  -- Up to 0.5.0 chapter 9 was a single attack on the factory, with other steps.
  if storage.raid_zone or storage.raid_won ~= nil or storage.raid then
    for _, mark in ipairs(storage.raid_zone or {}) do
      mark.destroy()
    end
    for _, unit in ipairs(storage.raid and storage.raid.units or {}) do
      if unit.valid then
        unit.destroy()
      end
    end
    storage.raid, storage.raid_zone, storage.raid_won, storage.raid_failed = nil, nil, nil, nil
    storage[step_key(#CHAPTERS)] = 1
    storage.viewed = {}
  end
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
  storage.hand_mined = 0
  storage.chapter = 1
  storage.viewed = {}
  storage.seen = {}
  storage.coal_seen = {}
  limit_research(game.forces.player)
end)

script.on_event(defines.events.on_player_created, function(event)
  local player = assert(game.get_player(event.player_index))
  for _, stack in ipairs(starting_items) do
    player.insert(stack)
  end
  -- Nothing to research yet, so the prompt to start one would only distract.
  local view = player.game_view_settings
  view.show_research_info = false
  player.game_view_settings = view
  local introduction = { "road-to-automation.introduction" }
  if game.is_multiplayer() then
    player.print(introduction)
  else
    game.show_message_dialog({ text = introduction })
  end
  storage.window_pending = event.tick
  show_on_next_tick()
end)

-- Polling alone would make the first goal feel unresponsive, or miss a player
-- who walks across the patch.
script.on_event(defines.events.on_player_changed_position, function()
  if chapter1.STEPS[reached_step(1)] == "walk" and near_iron() then
    update()
  end
end)

script.on_event(defines.events.on_player_mined_entity, function(event)
  if event.entity.name == "iron-ore" then
    storage.hand_mined = storage.hand_mined + 1
    update()
  end
end)

-- Technologies that unlock by themselves along the way. The game announces them
-- without saying what to do, so a line of ours follows.
local UNLOCK_NOTICES = {
  ["steam-power"] = "steam-power-later",
  electronics = "electronics-unlocked",
  ["automation-science-pack"] = "science-pack-unlocked",
}

script.on_event(defines.events.on_research_finished, function(event)
  local notice = UNLOCK_NOTICES[event.research.name]
  -- The examples run under a force of their own, which unlocks things too.
  if notice and event.research.force.name == "player" then
    game.print({ "road-to-automation." .. notice })
  end
end)

script.on_event(defines.events.on_entity_died, function(event)
  defence.record_loss(event.entity)
end)

script.on_event(defines.events.on_player_toggled_alt_mode, update)

-- Crafting and taking out items should show at once, not on the next poll.
script.on_event(defines.events.on_player_main_inventory_changed, update)

script.on_event(defines.events.on_gui_click, function(event)
  if goal_panel.starts_next_chapter(event.element) then
    for _, each in pairs(game.players) do
      repair.leave(each)
      defence.leave(each)
    end
    storage.chapter = math.min(storage.chapter + 1, #CHAPTERS)
    storage.viewed = {}
    update()
    return
  end
  local player = assert(game.get_player(event.player_index))
  if sample.closes(event.element) then
    sample.close(player)
    return
  elseif goal_panel.wants_sample(event.element) then
    local _, _, _, key = shown_goal(player)
    sample.toggle(player, SAMPLES[key])
    return
  end
  if goal_panel.starts_raid(event.element) then
    -- Checked again: the turrets may have changed since the button was drawn.
    local observed = observe()
    if chapter9.is_ready(observed.turrets, observed.loaded_turrets) and not observed.defence_solved then
      defence.attack()
    end
    update()
    return
  end
  if goal_panel.wants_travel(event.element) then
    local place = away_place(player)
    if place then
      place.leave(player)
    elseif place_of(storage.chapter) then
      place_of(storage.chapter).go(player)
    end
    update()
    return
  elseif goal_panel.wants_reset(event.element) then
    if defence.is_away(player) then
      defence.reset()
    else
      repair.reset()
      forget_repair()
    end
    update()
    return
  elseif goal_panel.wants_next_exercise(event.element) then
    local position, _, _, key = shown_goal(player)
    -- Another player may have pressed it first.
    if shows_solved(position, key) and DEFENCE_GOALS[key] then
      defence.start(assert(chapter9.exercise_after(key)))
    elseif shows_solved(position, key) then
      repair.start(assert(chapter7.exercise_after(key)))
      forget_repair()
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

script.on_nth_tick(2, defence.build)
script.on_nth_tick(16, sample.tick)
script.on_nth_tick(60, update)
