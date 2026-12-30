-- Decides what is researched at the start and what the player can choose.
local chapter1 = require("lib.oil.chapter1")

local research = {}

--- Technologies that are finished at the start: what the ready-made factory uses,
--- what oil gathering needs, and what the chapters introduce. Steel axe is among
--- them because it would unlock by itself when the player makes steel.
research.FINISHED = {
  "advanced-material-processing",
  "automation",
  "automation-2",
  "automation-science-pack",
  "electric-energy-distribution-1",
  "electric-mining-drill",
  "electronics",
  "engine",
  "fast-inserter",
  "fluid-handling",
  "logistic-science-pack",
  "logistics",
  "logistics-2",
  "steam-power",
  "steel-axe",
  "steel-processing",
}

local OFFERED = { [chapter1.RESEARCH] = true }

--- Tells whether a technology that is not finished can be chosen.
---@param name string
---@return boolean
function research.is_offered(name)
  return OFFERED[name] == true
end

return research
