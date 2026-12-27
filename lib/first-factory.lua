-- Runtime code of the "First Factory" scenario. It lives outside the scenario
-- folder because a save keeps its own copy of the scenario's files.

local chapter1 = require("lib.chapter1")
local goal_panel = require("lib.goal-panel")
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

local function observe()
  local surface = game.surfaces[1]
  local force = game.forces.player
  local observed = {
    near_iron = near_iron(),
    hand_mined = storage.hand_mined,
    plates = force.get_item_production_statistics(surface).get_input_count("iron-plate"),
    drill_on_iron = false,
    drill_feeds_furnace = false,
    both_fueled = false,
  }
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
        observed.both_fueled = observed.both_fueled or (has_fuel(drill) and has_fuel(target))
      end
    end
  end
  return observed
end

local function render(player, observed)
  local reached = storage.chapter1_step
  local step = storage.chapter1_viewed[player.index] or reached
  local done = step == chapter1.DONE
  local key = chapter1.STEPS[step] or "done"

  local count, goal_count = math.min(observed.plates, chapter1.PLATE_GOAL), chapter1.PLATE_GOAL
  if key == "mine" then
    count, goal_count = math.min(storage.hand_mined, chapter1.ORE_GOAL), chapter1.ORE_GOAL
  end

  goal_panel.show(player, {
    title = { "road-to-automation.chapter1-title", math.min(step, chapter1.DONE - 1), chapter1.DONE - 1 },
    goal = { "road-to-automation.chapter1-goal-" .. key, count, goal_count },
    reason = { "road-to-automation.chapter1-reason-" .. key },
    how = not done and { "road-to-automation.chapter1-how-" .. key } or "",
    has_previous = step > 1,
    has_next = step < reached,
  })
end

local function update()
  local observed = observe()
  local step = chapter1.advance(storage.chapter1_step or 1, observed)
  if step ~= storage.chapter1_step then
    -- A new goal takes over from whatever the player was reading.
    storage.chapter1_step = step
    storage.chapter1_viewed = {}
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
  storage.chapter1_viewed = {}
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

script.on_event(defines.events.on_gui_click, function(event)
  local delta = goal_panel.delta(event.element)
  if delta then
    local shown = storage.chapter1_viewed[event.player_index] or storage.chapter1_step
    storage.chapter1_viewed[event.player_index] = chapter1.browse(shown, delta, storage.chapter1_step)
    update()
  end
end)

script.on_nth_tick(60, update)
