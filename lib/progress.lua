-- One line of goals across the chapters, so that the goals of a finished chapter
-- can still be read.
local chapter1 = require("lib.chapter1")
local chapter2 = require("lib.chapter2")
local chapter3 = require("lib.chapter3")
local chapter4 = require("lib.chapter4")
local chapter5 = require("lib.chapter5")
local chapter6 = require("lib.chapter6")
local chapter7 = require("lib.chapter7")
local chapter8 = require("lib.chapter8")
local chapter9 = require("lib.chapter9")
local finish = require("lib.finish")

local progress = {}

--- The chapters in order, with the page that ends the main scenario before the
--- optional chapter.
progress.CHAPTERS = {
  chapter1,
  chapter2,
  chapter3,
  chapter4,
  chapter5,
  chapter6,
  chapter7,
  chapter8,
  finish,
  chapter9,
}

--- Returns what the locale names of a chapter start with.
---@param chapter integer
---@return string
function progress.key(chapter)
  return progress.CHAPTERS[chapter].KEY or "chapter" .. chapter
end

--- Returns the place of a chapter's step in the line of all goals.
---@param chapter integer
---@param step integer
---@return integer
function progress.position(chapter, step)
  local before = 0
  for number = 1, chapter - 1 do
    before = before + progress.CHAPTERS[number].DONE
  end
  return before + step
end

--- Returns the chapter and step at a place in the line of all goals.
---@param position integer
---@return integer chapter
---@return integer step
function progress.locate(position)
  local chapter = 1
  while position > progress.CHAPTERS[chapter].DONE do
    position = position - progress.CHAPTERS[chapter].DONE
    chapter = chapter + 1
  end
  return chapter, position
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
  if step < progress.CHAPTERS[chapter].DONE then
    return "utility/new_objective"
  end
  return progress.CHAPTERS[chapter].CUE or "utility/achievement_unlocked"
end

return progress
