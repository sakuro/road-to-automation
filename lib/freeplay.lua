-- Asks players of freeplay to disable this mod, which is of no use there and
-- keeps achievements from being unlocked.
local notice = require("lib.notice")

local freeplay = {}

--- Tells whether a level is freeplay itself.
---
--- The main menu and the game's hints play levels too, and the map editor and
--- other scenarios are none of our business.
---@param level table as in script.level
---@return boolean
function freeplay.is_level(level)
  return level.level_name == "freeplay" and level.mod_name == "base" and not level.is_simulation
end

local function show(player)
  local name = { "mod-name.road-to-automation" }
  notice.show(
    player,
    { "road-to-automation.freeplay-title", name },
    { "road-to-automation.freeplay-text", { "gui-menu.quit-game" }, { "gui-menu.mods" }, name }
  )
end

local function show_all()
  for _, player in pairs(game.players) do
    show(player)
  end
end

--- Registers what stops the game and leaves only the window.
---
--- A save made in this state stays stopped once the mod is gone. The window says
--- not to save.
function freeplay.refuse()
  -- Also called for a save from before the mod was active.
  script.on_init(function()
    if #game.players == 0 then
      -- The opening scene would never end while time stands still.
      remote.call("freeplay", "set_disable_crashsite", true)
      remote.call("freeplay", "set_skip_intro", true)
    end
    show_all()
  end)
  script.on_configuration_changed(show_all)
  script.on_event(defines.events.on_player_created, function(event)
    show(game.get_player(event.player_index))
  end)
  script.on_event(defines.events.on_tick, function()
    -- The game allows this write; luacheck's definitions say otherwise.
    game.tick_paused = true -- luacheck: ignore 122
  end)
end

return freeplay
