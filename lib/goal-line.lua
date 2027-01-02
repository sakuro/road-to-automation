-- The goals of a scenario in one line across its chapters, so that the goals of a
-- finished chapter can still be read.
local goal_line = {}

---@class Chapter
---@field LOCALE_PREFIX string? replaces "chapterN" in the names of the locale
---@field CUE string? the sound for completing the chapter
---@field STEPS string[] the goals in the order they are shown
---@field DONE integer the step that stands for the completed chapter
---@field LASTING_HINTS table<string, string>? the hints to show whenever a goal is read again, by its name

---@alias Direction "start"|"previous"|"next"|"finish"

---@class Move
---@field target integer the place to show
---@field name string the locale name of what is there
---@field is_possible boolean false if the target is already shown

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

  local function to_start(shown)
    local chapter, step = line.locate(shown)
    if step == 1 and chapter > 1 then
      return line.position(chapter - 1, 1), "previous-chapter-start"
    end
    return line.position(chapter, 1), "chapter-start"
  end

  local function to_end(shown, reached)
    local chapter, step = line.locate(shown)
    local name = "chapter-end"
    if step == chapters[chapter].DONE and shown < reached then
      chapter, name = chapter + 1, "next-chapter-end"
    end
    local last = line.position(chapter, chapters[chapter].DONE)
    if last > reached then
      return reached, "current-goal"
    end
    return last, name
  end

  --- Returns where each button of the window leads from the shown place.
  ---
  --- Goals not yet reached stay hidden, so only one new goal is ever on screen.
  ---@param shown integer
  ---@param reached integer
  ---@return table<Direction, Move>
  function line.moves(shown, reached)
    local function move(target, name)
      return { target = target, name = name, is_possible = target ~= shown }
    end
    return {
      start = move(to_start(shown)),
      previous = move(math.max(1, shown - 1), "previous-goal"),
      next = move(math.min(shown + 1, reached), "next-goal"),
      finish = move(to_end(shown, reached)),
    }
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
