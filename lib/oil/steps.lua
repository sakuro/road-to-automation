local steps = {}

--- Returns the step to show, given the one shown so far and what was observed.
---
--- Goals that are met already are passed at once, and the result never goes back.
---@param chapter Chapter
---@param is_met table<string, fun(observed: table): boolean> tells by the name of a step whether its goal is met
---@param step integer
---@param observed table
---@return integer
function steps.advance(chapter, is_met, step, observed)
  while step < chapter.DONE and is_met[chapter.STEPS[step]](observed) do
    step = step + 1
  end
  return step
end

return steps
