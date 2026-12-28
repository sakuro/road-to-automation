-- Runtime code of the "First Factory" scenario. It lives outside the scenario
-- folder because a save keeps its own copy of the scenario's files.

local chapter1 = require("lib.chapter1")
local chapter2 = require("lib.chapter2")
local goal_panel = require("lib.goal-panel")
local progress = require("lib.progress")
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

-- Counts the furnaces that are smelting and that a fuelled inserter feeds from
-- a belt, wherever the player put them.
local function count_fed_furnaces(surface, force)
  local function at(position, filter)
    filter.position = { math.floor(position.x) + 0.5, math.floor(position.y) + 0.5 }
    return surface.find_entities_filtered(filter)[1]
  end
  local counted, count = {}, 0
  for _, inserter in ipairs(surface.find_entities_filtered({ name = "burner-inserter", force = force })) do
    local furnace = at(inserter.drop_position, { name = "stone-furnace" })
    if
      furnace
      and not counted[furnace.unit_number]
      and at(inserter.pickup_position, { type = "transport-belt" })
      and has_fuel(inserter)
      and has_fuel(furnace)
      and furnace.is_crafting()
    then
      counted[furnace.unit_number] = true
      count = count + 1
    end
  end
  return count
end

local function observe()
  local surface = game.surfaces[1]
  local force = game.forces.player
  local observed = {
    near_iron = near_iron(),
    hand_mined = storage.hand_mined,
    plates = force.get_item_production_statistics(surface).get_input_count("iron-plate"),
    stone = count_held("stone"),
    drills = count_held("burner-mining-drill"),
    furnaces = count_held("stone-furnace"),
    drill_on_iron = false,
    drill_feeds_furnace = false,
    both_fueled = false,
    working_pairs = 0,
    belts = count_held("transport-belt") + surface.count_entities_filtered({ name = "transport-belt", force = force }),
    inserters = count_held("burner-inserter")
      + surface.count_entities_filtered({ name = "burner-inserter", force = force }),
    fed_furnaces = count_fed_furnaces(surface, force),
  }
  local counted = {}
  for _, drill in ipairs(surface.find_entities_filtered({ name = "burner-mining-drill", force = force })) do
    -- Not drill.drop_target: it stays nil until the drill has run. The drop
    -- position can lie just outside the furnace's collision box, so look at the
    -- middle of its tile instead.
    local drop = drill.drop_position
    local tile = { math.floor(drop.x) + 0.5, math.floor(drop.y) + 0.5 }
    local target = surface.find_entities_filtered({ position = tile, name = "stone-furnace" })[1]
    local ore = drill.mining_target
    if ore and ore.name == "iron-ore" then
      observed.drill_on_iron = true
      if target then
        observed.drill_feeds_furnace = true
        if has_fuel(drill) and has_fuel(target) then
          observed.both_fueled = true
          if not counted[target.unit_number] then
            counted[target.unit_number] = true
            observed.working_pairs = observed.working_pairs + 1
          end
        end
      end
    end
  end
  return observed
end

local CHAPTERS = { chapter1, chapter2 }

local function reached_position()
  local chapter = storage.chapter
  return progress.position(chapter, chapter == 1 and storage.chapter1_step or storage.chapter2_step)
end

-- The numbers a goal counts, for the goals that count something.
local function counts(chapter, key, observed)
  local function of(value, goal)
    return math.min(value, goal), goal
  end
  if chapter == 1 and key == "mine" then
    return { of(storage.hand_mined, chapter1.ORE_GOAL) }
  elseif chapter == 1 then
    return { of(observed.plates, chapter1.PLATE_GOAL) }
  elseif key == "stone" then
    return { of(observed.stone, chapter2.STONE_GOAL) }
  elseif key == "craft" then
    local drills, drill_goal = of(observed.drills, 1)
    return { drills, drill_goal, of(observed.furnaces, 1) }
  elseif key == "parts" then
    local belts, belt_goal = of(observed.belts, chapter2.BELT_GOAL)
    return { belts, belt_goal, of(observed.inserters, chapter2.INSERTER_GOAL) }
  elseif key == "arrange" then
    return { of(observed.fed_furnaces, chapter2.PAIR_GOAL) }
  end
  return { of(observed.working_pairs, chapter2.PAIR_GOAL) }
end

local function render(player, observed)
  local reached = reached_position()
  local shown = storage.viewed[player.index] or reached
  local chapter, step = progress.locate(shown)
  local goals = CHAPTERS[chapter]
  local key = goals.STEPS[step] or "done"
  local prefix = "road-to-automation.chapter" .. chapter .. "-"
  local group = key == "parts" and "logistics" or "production"

  goal_panel.show(player, {
    title = { prefix .. "title", math.min(step, goals.DONE - 1), goals.DONE - 1 },
    goal = { prefix .. "goal-" .. key, table.unpack(counts(chapter, key, observed)) },
    reason = { prefix .. "reason-" .. key },
    how = { prefix .. "how-" .. key, { "item-group-name." .. group } },
    has_previous = shown > 1,
    has_next = shown < reached,
    next_chapter = chapter == 1 and key == "done" and storage.chapter == 1,
    has_sample = chapter == 2 and key == "arrange",
  })
end

local function update()
  local observed = observe()
  local before = reached_position()
  if storage.chapter == 1 then
    storage.chapter1_step = chapter1.advance(storage.chapter1_step, observed)
  else
    storage.chapter2_step = chapter2.advance(storage.chapter2_step, observed)
  end
  if reached_position() ~= before then
    -- A new goal takes over from whatever the player was reading.
    storage.viewed = {}
  end
  -- Not on the first tick, so that the window follows the introduction instead
  -- of appearing along with it.
  if game.tick == 0 then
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
    if game.tick == 0 then
      return
    end
    script.on_event(defines.events.on_tick, nil)
    storage.window_pending = nil
    update()
  end)
end

script.on_load(function()
  if storage.window_pending then
    show_on_next_tick()
  end
end)

script.on_init(function()
  storage.hand_mined = 0
  storage.chapter = 1
  storage.chapter1_step = 1
  storage.chapter2_step = 1
  storage.viewed = {}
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
  storage.window_pending = true
  show_on_next_tick()
end)

-- Polling alone would make the first goal feel unresponsive, or miss a player
-- who walks across the patch.
script.on_event(defines.events.on_player_changed_position, function()
  if chapter1.STEPS[storage.chapter1_step] == "walk" and near_iron() then
    update()
  end
end)

script.on_event(defines.events.on_player_mined_entity, function(event)
  if event.entity.name == "iron-ore" then
    storage.hand_mined = storage.hand_mined + 1
    update()
  end
end)

-- Steam power unlocks by itself while the player is still busy with iron, so
-- say that the game's notice about it calls for nothing.
script.on_event(defines.events.on_research_finished, function(event)
  if event.research.name == "steam-power" then
    game.print({ "road-to-automation.steam-power-later" })
  end
end)

-- Crafting and taking out items should show at once, not on the next poll.
script.on_event(defines.events.on_player_main_inventory_changed, function()
  if storage.chapter == 2 then
    update()
  end
end)

script.on_event(defines.events.on_gui_click, function(event)
  if goal_panel.starts_next_chapter(event.element) then
    storage.chapter = 2
    storage.viewed = {}
    update()
    return
  end
  if goal_panel.wants_sample(event.element) or sample.closes(event.element) then
    sample.toggle(assert(game.get_player(event.player_index)))
    return
  end
  local delta = goal_panel.delta(event.element)
  if delta then
    local shown = storage.viewed[event.player_index] or reached_position()
    storage.viewed[event.player_index] = progress.browse(shown, delta, reached_position())
    update()
  end
end)

script.on_nth_tick(16, sample.tick)
script.on_nth_tick(60, update)
