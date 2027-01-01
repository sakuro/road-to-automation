-- The goals of a scenario in one line across its chapters, so that the goals of a
-- finished chapter can still be read.
local goal_line = {}

---@class Chapter
---@field LOCALE_PREFIX string? replaces "chapterN" in the names of the locale
---@field CUE string? the sound for completing the chapter
---@field STEPS string[] the goals in the order they are shown
---@field DONE integer the step that stands for the completed chapter
---@field LASTING_HINTS table<string, string>? the hints to show whenever a goal is read again, by its name

--- Creates the line of goals of one scenario.
---@param chapters Chapter[]
---@return table
function goal_line.new(chapters)
  local line = { CHAPTERS = chapters }

  --- Returns what the locale names of a chapter start with.
  ---@param chapter integer
  ---@return string
  function line.key(chapter)
    return chapters[chapter].LOCALE_PREFIX or "chapter" .. chapter
  end

  --- Returns the place of a chapter's step in the line of all goals.
  ---@param chapter integer
  ---@param step integer
  ---@return integer
  function line.position(chapter, step)
    local before = 0
    for number = 1, chapter - 1 do
      before = before + chapters[number].DONE
    end
    return before + step
  end

  --- Returns the chapter and step at a place in the line of all goals.
  ---@param position integer
  ---@return integer chapter
  ---@return integer step
  function line.locate(position)
    local chapter = 1
    while position > chapters[chapter].DONE do
      position = position - chapters[chapter].DONE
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
  function line.browse(shown, delta, reached)
    return math.max(1, math.min(shown + delta, reached))
  end

  --- Returns the sound for showing a place, or nil if the player has seen it.
  ---
  --- The sound for winning the game is kept for the end of the whole scenario.
  ---@param position integer
  ---@param seen integer the furthest place shown so far, 0 for none
  ---@return string? path
  function line.cue(position, seen)
    if position <= seen then
      return nil
    end
    local chapter, step = line.locate(position)
    if step < chapters[chapter].DONE then
      return "utility/new_objective"
    end
    return chapters[chapter].CUE or "utility/achievement_unlocked"
  end

  return line
end

return goal_line
