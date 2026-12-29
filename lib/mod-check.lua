-- Finds out whether mods are active that the tutorial was not made for.
local mod_check = {}

-- The official expansions leave everything that the tutorial uses as it is.
local ALLOWED = {
  base = true,
  ["elevated-rails"] = true,
  quality = true,
  recycler = true,
  ["road-to-automation"] = true,
  ["space-age"] = true,
}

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
