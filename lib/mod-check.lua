-- Finds out whether the tutorial runs on the base game alone.
local mod_check = {}

local ALLOWED = { base = true, ["road-to-automation"] = true }

--- Tells whether mods are active that could change what the tutorial explains.
---@param active table<string, string> versions by mod name, as in script.active_mods
---@return boolean
function mod_check.has_others(active)
  for name in pairs(active) do
    if not ALLOWED[name] then
      return true
    end
  end
  return false
end

return mod_check
