local goal_line = require("lib.goal-line")

-- The goals are 1 to 3, 4 to 5, and 6 to 9.
local line = goal_line.new({
  { STEPS = { "a", "b", "done" }, DONE = 3 },
  { STEPS = { "c", "done" }, DONE = 2 },
  { STEPS = { "d", "e", "f", "done" }, DONE = 4 },
})

describe("line.moves", function()
  local function move(direction, shown, reached)
    local found = line.moves(shown, reached)[direction]
    return { found.target, found.name, found.is_possible }
  end

  it("goes to the goals next to the shown one", function()
    assert.are.same({ 3, "previous-goal", true }, move("previous", 4, 7))
    assert.are.same({ 5, "next-goal", true }, move("next", 4, 7))
  end)

  it("stays within the goals that were reached", function()
    assert.are.same({ 1, "previous-goal", false }, move("previous", 1, 7))
    assert.are.same({ 7, "next-goal", false }, move("next", 7, 7))
  end)

  it("goes to the start of the chapter, and from there to that of the chapter before", function()
    assert.are.same({ 6, "chapter-start", true }, move("start", 7, 7))
    assert.are.same({ 4, "previous-chapter-start", true }, move("start", 6, 7))
    assert.are.same({ 1, "previous-chapter-start", true }, move("start", 4, 7))
  end)

  it("has no start before the first goal", function()
    assert.are.same({ 1, "chapter-start", false }, move("start", 1, 7))
  end)

  it("goes to the end of the chapter, and from there to that of the next chapter", function()
    assert.are.same({ 3, "chapter-end", true }, move("finish", 1, 7))
    assert.are.same({ 5, "next-chapter-end", true }, move("finish", 3, 7))
  end)

  it("goes to the current goal in a chapter that is not finished", function()
    assert.are.same({ 7, "current-goal", true }, move("finish", 5, 7))
    assert.are.same({ 7, "current-goal", true }, move("finish", 6, 7))
    assert.are.same({ 7, "current-goal", false }, move("finish", 7, 7))
  end)

  it("has no end after the last one reached", function()
    assert.are.same({ 5, "chapter-end", false }, move("finish", 5, 5))
    assert.are.same({ 9, "chapter-end", false }, move("finish", 9, 9))
  end)
end)
