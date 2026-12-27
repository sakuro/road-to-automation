-- Runtime code of the "First Factory" scenario. It lives outside the scenario
-- folder because a save keeps its own copy of the scenario's files.

local starting_items = require("lib.starting-items")

script.on_event(defines.events.on_player_created, function(event)
  local player = assert(game.get_player(event.player_index))
  for _, stack in ipairs(starting_items) do
    player.insert(stack)
  end
end)
