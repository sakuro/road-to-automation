-- The places that a goal sends the player to, other than the tour and the oil field.
-- They are as they are on the maps of the two scenarios.
local area = require("lib.area")

local waypoints = {}

---@class Waypoint: Area
---@field name string what the name of the pin in the locale ends with
---@field chapter string the key of the chapter
---@field step string the goal that needs the place
---@field hint string? shown only together with this hint of the goal
---@field resource string? the ore whose patch is meant
---@field product string? no longer needed once the first of this item has been made
---@field stays boolean? for places that are easy to lose again: shown until the goal is met

---@class ShownGoal
---@field chapter string the key of the chapter
---@field step string
---@field hint string? the hint below the goal
---@field made table<string, integer>? how many of an item have been made

--- All places of both scenarios.
---@type Waypoint[]
waypoints.LIST = {
  {
    name = "coal",
    chapter = "chapter1",
    step = "fuel",
    resource = "coal",
    left = 7,
    top = -13,
    right = 28,
    bottom = 7,
  },
  {
    name = "stone",
    chapter = "chapter1",
    step = "stone",
    resource = "stone",
    left = 11,
    top = 9,
    right = 25,
    bottom = 25,
  },
  {
    name = "copper-ore",
    chapter = "chapter3",
    step = "copper",
    resource = "copper-ore",
    left = -30,
    top = 17,
    right = -10,
    bottom = 36,
  },
  { name = "shore", chapter = "chapter3", step = "power", left = -11, top = 30, right = 5, bottom = 36 },
  {
    name = "coal",
    chapter = "oil-chapter1",
    step = "start-factory",
    resource = "coal",
    left = 24,
    top = 52,
    right = 42,
    bottom = 69,
  },
  -- Two boilers next to each other, either of which will do. The player comes back
  -- to them with the coal.
  {
    name = "boiler",
    chapter = "oil-chapter1",
    step = "start-factory",
    stays = true,
    left = 22,
    top = 46,
    right = 29,
    bottom = 48,
  },
  {
    name = "iron-plate-belt",
    chapter = "oil-chapter1",
    step = "steel",
    product = "steel-plate",
    stays = true,
    left = 73,
    top = -14,
    right = 74,
    bottom = -13,
  },
  {
    name = "coal-belt",
    chapter = "oil-chapter1",
    step = "steel",
    product = "steel-plate",
    stays = true,
    left = 74,
    top = 6,
    right = 75,
    bottom = 7,
  },
  -- The middle of the land to build on. The player walks back and forth while
  -- laying the long belt to it.
  {
    name = "empty-land",
    chapter = "oil-chapter2",
    step = "steel-line",
    stays = true,
    left = 44,
    top = -10,
    right = 52,
    bottom = 14,
  },
  -- The two belts run side by side, so their arrows would cover each other.
  {
    name = "plate-belts",
    chapter = "oil-chapter2",
    step = "poles",
    stays = true,
    left = 39,
    top = -2,
    right = 43,
    bottom = 6,
  },
  {
    name = "stone",
    chapter = "oil-chapter4",
    step = "refinery",
    hint = "bricks",
    resource = "stone",
    left = -45,
    top = -32,
    right = -32,
    bottom = -20,
  },
  -- The end of the belt that feeds the boilers.
  {
    name = "coal-belt",
    chapter = "oil-chapter5",
    step = "plastic",
    stays = true,
    left = 22,
    top = 49,
    right = 23,
    bottom = 50,
  },
  { name = "shore", chapter = "oil-chapter5", step = "sulfur", left = -20, top = 35, right = -4, bottom = 41 },
  -- The free spot next to the two boilers, for the third.
  {
    name = "boiler",
    chapter = "oil-chapter6",
    step = "power",
    stays = true,
    left = 30,
    top = 46,
    right = 33,
    bottom = 48,
  },
}

--- Tells whether a goal sends the player to a place now.
---@param waypoint Waypoint
---@param goal ShownGoal
---@return boolean
function waypoints.is_meant(waypoint, goal)
  if waypoint.product and goal.made and (goal.made[waypoint.product] or 0) > 0 then
    return false
  end
  return waypoint.chapter == goal.chapter
    and waypoint.step == goal.step
    and (waypoint.hint == nil or waypoint.hint == goal.hint)
end

--- Tells whether a place has been found, so that nothing needs to show the way.
---@param waypoint Waypoint
---@param position MapPosition where a player is
---@return boolean
function waypoints.is_found(waypoint, position)
  return not waypoint.stays and area.contains(waypoint, position)
end

return waypoints
