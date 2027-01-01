-- Decides which technologies stay hidden until the tutorial needs them.
local chapter4 = require("lib.first-factory.chapter4")
local chapter5 = require("lib.first-factory.chapter5")
local chapter6 = require("lib.first-factory.chapter6")
local finish = require("lib.first-factory.finish")
local progress = require("lib.first-factory.progress")

local research = {}

-- Technologies that unlock by themselves, and the first research to choose.
local FROM_START = {
  ["steam-power"] = true,
  electronics = true,
  ["automation-science-pack"] = true,
  [chapter4.RESEARCH] = true,
}

local FROM_CHAPTER_6 = {}
for _, name in ipairs(chapter6.TECHNOLOGIES) do
  FROM_CHAPTER_6[name] = true
end

local function is_past(chapter, target)
  for number = 1, chapter do
    if progress.CHAPTERS[number] == target then
      return number < chapter
    end
  end
  return false
end

--- Tells whether a technology is kept from the player at a point of the tutorial.
---@param name string
---@param chapter integer the chapter reached
---@param step integer the step reached in that chapter
---@return boolean
function research.is_hidden(name, chapter, step)
  local current = progress.CHAPTERS[chapter]
  if FROM_START[name] or current == finish or is_past(chapter, finish) then
    return false
  elseif name == chapter5.RESEARCH then
    return not (is_past(chapter, chapter5) or current == chapter5 and chapter5.offers_research(step))
  elseif FROM_CHAPTER_6[name] then
    return not (is_past(chapter, chapter6) or current == chapter6)
  end
  return true
end

return research
