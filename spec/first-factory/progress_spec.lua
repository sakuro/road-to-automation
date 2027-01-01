local chapter1 = require("lib.first-factory.chapter1")
local finish = require("lib.first-factory.finish")
local progress = require("lib.first-factory.progress")

describe("progress", function()
  it("keeps the positions of chapter 1", function()
    assert.are.equal(3, progress.position(1, 3))
    assert.are.same({ 1, chapter1.DONE }, { progress.locate(chapter1.DONE) })
  end)

  it("puts chapter 2 after the summary of chapter 1", function()
    local position = progress.position(2, 1)
    assert.are.equal(chapter1.DONE + 1, position)
    assert.are.same({ 2, 1 }, { progress.locate(position) })
  end)

  it("locates every step of every chapter at its own position", function()
    local expected = 0
    for chapter, steps in ipairs(progress.CHAPTERS) do
      for step = 1, steps.DONE do
        expected = expected + 1
        assert.are.equal(expected, progress.position(chapter, step))
        assert.are.same({ chapter, step }, { progress.locate(expected) })
      end
    end
  end)
end)

describe("progress.key", function()
  it("numbers the chapters, not counting the final page", function()
    assert.are.equal("chapter8", progress.key(8))
    assert.are.equal("finish", progress.key(9))
    assert.are.equal("chapter9", progress.key(10))
  end)
end)

describe("progress.browse", function()
  it("moves back to an earlier goal", function()
    assert.are.equal(2, progress.browse(3, -1, 3))
  end)

  it("does not go before the first goal", function()
    assert.are.equal(1, progress.browse(1, -1, 3))
  end)

  it("does not show a goal that was not reached", function()
    assert.are.equal(3, progress.browse(3, 1, 3))
  end)

  it("announces a goal the first time only", function()
    assert.are.equal("utility/new_objective", progress.cue(1, 0))
    assert.is_nil(progress.cue(1, 1))
    assert.is_nil(progress.cue(2, 5))
  end)

  it("announces the end of each chapter with its own sound", function()
    for chapter, steps in ipairs(progress.CHAPTERS) do
      if steps ~= finish then
        local position = progress.position(chapter, steps.DONE)
        assert.are.equal("utility/achievement_unlocked", progress.cue(position, position - 1))
        assert.are.equal("utility/new_objective", progress.cue(position - 1, position - 2))
      end
    end
  end)

  it("keeps the sound of winning for the final page", function()
    local position = progress.position(9, finish.DONE)
    assert.are.equal("utility/game_won", progress.cue(position, position - 1))
  end)

  it("plays one sound when several goals are passed at once", function()
    assert.are.equal("utility/new_objective", progress.cue(5, 2))
  end)
end)

describe("the steps of all chapters", function()
  it("have different names, as the interface looks them up by name alone", function()
    local chapter_of = {}
    for number, chapter in ipairs(progress.CHAPTERS) do
      for _, name in ipairs(chapter.STEPS) do
        assert.is_nil(chapter_of[name], name .. " is in chapters " .. tostring(chapter_of[name]) .. " and " .. number)
        chapter_of[name] = number
      end
    end
  end)
end)
