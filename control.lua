-- Runs in every game while the mod is active. The tutorial is not started from
-- here but by its scenario.
local freeplay = require("lib.freeplay")

if freeplay.is_level(script.level) then
  freeplay.refuse()
end
