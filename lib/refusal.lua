-- Takes the place of the tutorial in a game that was started with other mods.
-- An error would stop it too, but looks like a defect to a new player.
local mod_check = require("lib.mod-check")

local refusal = {}

local NAME = "road-to-automation-refusal"
local WIDTH = 480

local function show(player)
  local old = player.gui.screen[NAME]
  if old then
    old.destroy()
  end
  -- After the mods are gone, this save still has no tutorial in it.
  local text = { "road-to-automation.refusal-restart", { "gui-menu.quit-game" } }
  if mod_check.has_others(script.active_mods) then
    text = {
      "road-to-automation.refusal-text",
      { "gui-menu.quit-game" },
      { "gui-menu.mods" },
      { "mod-name.base" },
      { "mod-name.road-to-automation" },
    }
  end
  local frame = player.gui.screen.add({
    type = "frame",
    name = NAME,
    direction = "vertical",
    caption = { "road-to-automation.refusal-title" },
  })
  local body = frame.add({ type = "frame", style = "inside_shallow_frame_with_padding" })
  body.style.width = WIDTH
  local label = body.add({ type = "label", caption = text })
  label.style.single_line = false
  frame.auto_center = true
end

--- Removes every handler of the tutorial and shows the window instead.
---
--- Has to run again whenever the save is loaded, since handlers are not saved.
function refusal.take_over()
  for _, event in pairs(defines.events) do
    script.on_event(event, nil)
  end
  script.on_nth_tick(nil)
  script.on_event(defines.events.on_player_created, function(event)
    -- Not in on_init, where it has no effect yet. The game allows this write;
    -- luacheck's definitions say otherwise.
    game.tick_paused = true -- luacheck: ignore 122
    show(game.get_player(event.player_index))
  end)
  script.on_configuration_changed(function()
    for _, player in pairs(game.players) do
      show(player)
    end
  end)
end

--- Refuses the new game: time stops, and only the window is left.
function refusal.start()
  storage.refused = true
  refusal.take_over()
end

return refusal
