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

--- Shows the window to one player.
---
--- Time goes on, unlike in the tutorial: a save made while it is stopped would
--- stay stopped once this mod is gone.
---@param player LuaPlayer
function freeplay.refuse(player)
  local name = { "mod-name.road-to-automation" }
  notice.show(
    player,
    { "road-to-automation.freeplay-title", name },
    { "road-to-automation.freeplay-text", { "gui-menu.quit-game" }, { "gui-menu.mods" }, name }
  )
end

return freeplay
