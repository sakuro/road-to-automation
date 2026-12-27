-- Runtime code of the "First Factory" scenario. It lives outside the scenario
-- folder because a save keeps its own copy of the scenario's files.

local chapter1 = require("lib.chapter1")
local goal_panel = require("lib.goal-panel")
local starting_items = require("lib.starting-items")

local function has_fuel(entity)
  return entity.burner.currently_burning ~= nil or not entity.get_fuel_inventory().is_empty()
end

local function observe()
  local surface = game.surfaces[1]
  local force = game.forces.player
  local observed = {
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

local function update()
  local observed = observe()
  storage.chapter1_step = chapter1.advance(storage.chapter1_step or 1, observed)

  local step = storage.chapter1_step
  local key = step == chapter1.DONE and "done" or tostring(step)
  local plates = math.min(observed.plates, chapter1.PLATE_GOAL)
  for _, player in pairs(game.players) do
    goal_panel.show(
      player,
      { "road-to-automation.chapter1-goal-" .. key, plates, chapter1.PLATE_GOAL },
      { "road-to-automation.chapter1-reason-" .. key },
      step ~= chapter1.DONE and { "road-to-automation.chapter1-how-" .. key } or ""
    )
  end
end

script.on_event(defines.events.on_player_created, function(event)
  local player = assert(game.get_player(event.player_index))
  for _, stack in ipairs(starting_items) do
    player.insert(stack)
  end
  -- Nothing to research yet, so the prompt to start one would only distract.
  local view = player.game_view_settings
  view.show_research_info = false
  player.game_view_settings = view
  update()
end)

script.on_nth_tick(60, update)
