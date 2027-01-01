local chapter9 = require("lib.first-factory.chapter9")

local function number_of(name)
  for number, step in ipairs(chapter9.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(changes)
  local observed = {
    turret_research = false,
    defence_arrived = false,
    defence_exercise = "direction",
    defence_solved = false,
  }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

local function raid(changes)
  local current = { left = 10, lost = 0, elapsed = 60 }
  for key, value in pairs(changes or {}) do
    current[key] = value
  end
  return current
end

describe("chapter9.advance", function()
  it("asks for the research before the exercises", function()
    assert.are.equal(1, chapter9.advance(1, state({ defence_arrived = true })))
    assert.are.equal(number_of("defence-visit"), chapter9.advance(1, state({ turret_research = true })))
    assert.are.equal(
      number_of("direction"),
      chapter9.advance(number_of("defence-visit"), state({ turret_research = true, defence_arrived = true }))
    )
  end)

  it("stays on a solved exercise until the next one is placed", function()
    local direction = number_of("direction")
    assert.are.equal(direction, chapter9.advance(direction, state({ defence_solved = true })))
    assert.are.equal(number_of("walls"), chapter9.advance(direction, state({ defence_exercise = "walls" })))
  end)

  it("completes with the last exercise", function()
    local last = number_of("chokepoint")
    assert.are.equal(last, chapter9.advance(last, state({ defence_exercise = "chokepoint" })))
    assert.are.equal(
      chapter9.DONE,
      chapter9.advance(last, state({ defence_exercise = "chokepoint", defence_solved = true }))
    )
  end)

  it("never goes back", function()
    for step = 1, chapter9.DONE do
      assert.are.equal(step, chapter9.advance(step, state()))
    end
  end)
end)

describe("chapter9.exercise_after", function()
  it("follows the order of the goals and ends", function()
    assert.are.equal("walls", chapter9.exercise_after("direction"))
    assert.are.equal("chokepoint", chapter9.exercise_after("walls"))
    assert.is_nil(chapter9.exercise_after("chokepoint"))
  end)
end)

describe("chapter9.is_ready", function()
  it("needs a turret and ammunition in every one", function()
    assert.is_false(chapter9.is_ready(0, 0))
    assert.is_false(chapter9.is_ready(2, 1))
    assert.is_true(chapter9.is_ready(1, 1))
    assert.is_true(chapter9.is_ready(2, 2))
  end)
end)

describe("chapter9.outcome", function()
  it("goes on while enemies are left", function()
    assert.is_nil(chapter9.outcome(raid()))
  end)

  it("is won when no enemy is left", function()
    assert.are.equal("won", chapter9.outcome(raid({ left = 0 })))
    assert.are.equal("won", chapter9.outcome(raid({ left = 0, elapsed = chapter9.TIME_LIMIT })))
  end)

  it("is lost with anything destroyed, even if the enemies died", function()
    assert.are.equal("lost", chapter9.outcome(raid({ lost = 1 })))
    assert.are.equal("lost", chapter9.outcome(raid({ left = 0, lost = 1 })))
  end)

  it("is lost when an enemy is still around at the end", function()
    assert.are.equal("lost", chapter9.outcome(raid({ left = 1, elapsed = chapter9.TIME_LIMIT })))
  end)
end)
