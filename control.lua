-- Runs in every game while the mod is active. The tutorial is not started from
-- here but by its scenario.
local freeplay = require("lib.freeplay")

if freeplay.is_level(script.level) then
  local function refuse_all()
    for _, player in pairs(game.players) do
      freeplay.refuse(player)
    end
  end

  -- on_init also covers a save from before the mod was active.
  script.on_init(refuse_all)
  script.on_configuration_changed(refuse_all)
  script.on_event(defines.events.on_player_created, function(event)
    freeplay.refuse(game.get_player(event.player_index))
  end)
end
