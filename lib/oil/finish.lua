-- The page after the last chapter of First Refinery. It stands in the line of
-- chapters, so that its text can be read again, but has no goals of its own.
local finish = {}

--- What the names of the locale start with.
finish.LOCALE_PREFIX = "oil-finish"

--- The sound for showing the page.
finish.CUE = "utility/game_won"

--- No goals: the page is shown as soon as the player asks for it.
finish.STEPS = {}

--- Step number that stands for the page itself.
finish.DONE = 1

--- Returns the only step there is.
---@return integer
function finish.advance()
  return finish.DONE
end

return finish
