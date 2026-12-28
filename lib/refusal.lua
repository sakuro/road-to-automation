-- Takes the place of the tutorial while other mods are active. An error would
-- stop it too, but looks like a defect to a new player.
local goal_panel = require("lib.goal-panel")
local mod_check = require("lib.mod-check")
local sample = require("lib.sample")

local refusal = {}

local NAME = "road-to-automation-refusal"
local WIDTH = 480

local function close(player)
  local frame = player.gui.screen[NAME]
  if frame then
    frame.destroy()
  end
end

local function show(player)
  close(player)
  goal_panel.hide(player)
  sample.close(player)
  -- After the mods are gone, a game that began with them still has no tutorial.
  local text = { "road-to-automation.refusal-restart", { "gui-menu.quit-game" } }
  if mod_check.has_others(script.active_mods) then
    text = {
      "road-to-automation.refusal-text",
      { "gui-menu.quit-game" },
      { "gui-menu.mods" },
      { "mod-name.base" },
      { "mod-name.road-to-automation" },
      { "road-to-automation.refusal-" .. (storage.refused and "new" or "load") },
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

-- The game allows this write; luacheck's definitions say otherwise.
local function pause(paused)
  game.tick_paused = paused -- luacheck: ignore 122
end

--- Tells whether the tutorial must not run now.
---@return boolean
function refusal.is_needed()
  return storage.refused == true or mod_check.has_others(script.active_mods)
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
    show(game.get_player(event.player_index))
  end)
  -- Pausing has no effect yet while a game is created or loaded, so wait for the
  -- first tick. It is also the last one that runs.
  script.on_event(defines.events.on_tick, function()
    pause(true)
  end)
  script.on_configuration_changed(function()
    for _, player in pairs(game.players) do
      show(player)
    end
  end)
end

--- Refuses a new game. It never gets a tutorial, even without the mods later.
function refusal.start()
  storage.refused = true
  refusal.take_over()
end

--- Lets a game go on that was saved while the window was open.
function refusal.withdraw()
  for _, player in pairs(game.players) do
    if player.gui.screen[NAME] then
      close(player)
      pause(false)
    end
  end
end

return refusal
