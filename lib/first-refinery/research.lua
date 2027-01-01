-- Decides what is researched at the start and what the player can choose.
local chapter1 = require("lib.first-refinery.chapter1")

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

local OFFERED = {
  [chapter1.RESEARCH] = true,
  -- It unlocks when crude oil is pumped, but not while it is hidden. A player who
  -- pumps early would never get it, since a full pipe stops the pumpjack.
  ["oil-processing"] = true,
}

-- What becomes useful after another technology, by its name.
local OFFERED_AFTER = {
  plastics = "oil-processing",
  ["sulfur-processing"] = "oil-processing",
  ["advanced-circuit"] = "plastics",
  ["chemical-science-pack"] = "advanced-circuit",
  ["advanced-oil-processing"] = "chemical-science-pack",
  lubricant = "advanced-oil-processing",
  ["electric-engine"] = "lubricant",
  ["circuit-network"] = "advanced-oil-processing",
  -- No chapter uses batteries, so they wait until the player has the rest.
  battery = "electric-engine",
  robotics = "battery",
  ["construction-robotics"] = "robotics",
  ["logistic-robotics"] = "robotics",
}

-- The labs of the ready-made factory would take hours for all of them.
local HEAD_START = {
  plastics = 0.6,
  -- More than the others: there is less to build while it goes on.
  ["sulfur-processing"] = 0.7,
  ["advanced-circuit"] = 0.6,
  -- Less than the others: building for advanced circuits takes longer than this.
  ["chemical-science-pack"] = 0.3,
  ["advanced-oil-processing"] = 0.6,
  lubricant = 0.6,
  ["electric-engine"] = 0.6,
  ["circuit-network"] = 0.6,
  battery = 0.6,
  -- Robotics and what follows start from nothing: while they go on, the science packs
  -- use petroleum gas, without which the refinery of chapter 8 would stop.
}

--- Tells whether a technology that is not finished can be chosen.
---@param name string
---@param is_researched fun(name: string): boolean
---@return boolean
function research.is_offered(name, is_researched)
  if OFFERED[name] then
    return true
  end
  local before = OFFERED_AFTER[name]
  return before ~= nil and is_researched(before)
end

--- Returns the part of a technology that is done when it is offered, from 0 to 1.
---@param name string
---@return number
function research.head_start(name)
  return HEAD_START[name] or 0
end

return research
