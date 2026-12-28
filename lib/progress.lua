-- One line of goals across the chapters, so that the goals of a finished chapter
-- can still be read.
local chapter1 = require("lib.chapter1")
local chapter2 = require("lib.chapter2")

local progress = {}

--- Returns the place of a chapter's step in the line of all goals.
---@param chapter integer
---@param step integer
---@return integer
function progress.position(chapter, step)
  return chapter == 1 and step or chapter1.DONE + step
end

--- Returns the chapter and step at a place in the line of all goals.
---@param position integer
---@return integer chapter
---@return integer step
function progress.locate(position)
  if position <= chapter1.DONE then
    return 1, position
  end
  return 2, position - chapter1.DONE
end

--- Returns the place to show after browsing from the shown one.
---
--- Goals not yet reached stay hidden, so only one new goal is ever on screen.
---@param shown integer
---@param delta integer
---@param reached integer
---@return integer
function progress.browse(shown, delta, reached)
  return math.max(1, math.min(shown + delta, reached))
end

--- Returns the sound for showing a place, or nil if the player has seen it.
---
--- The sound for winning the game is kept for the end of the whole scenario.
---@param position integer
---@param seen integer the furthest place shown so far, 0 for none
---@return string? path
function progress.cue(position, seen)
  if position <= seen then
    return nil
  end
  local chapter, step = progress.locate(position)
  local done = chapter == 1 and chapter1.DONE or chapter2.DONE
  return step == done and "utility/achievement_unlocked" or "utility/new_objective"
end

return progress
