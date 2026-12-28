local chapter9 = require("lib.chapter9")

local function state(changes)
  local observed = { turret_research = false, loaded_turrets = 0, raid_won = false }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

local function raid(changes)
  local current = { left = chapter9.WAVE, lost = 0, elapsed = 60 }
  for key, value in pairs(changes or {}) do
    current[key] = value
  end
  return current
end

describe("chapter9.advance", function()
  it("follows research, turrets, and the raid", function()
    assert.are.equal(1, chapter9.advance(1, state()))
    assert.are.equal(2, chapter9.advance(1, state({ turret_research = true })))
    assert.are.equal(2, chapter9.advance(2, state({ loaded_turrets = chapter9.TURRET_GOAL - 1 })))
    assert.are.equal(3, chapter9.advance(2, state({ loaded_turrets = chapter9.TURRET_GOAL })))
    assert.are.equal(chapter9.DONE, chapter9.advance(3, state({ raid_won = true })))
  end)

  it("never goes back", function()
    for step = 1, chapter9.DONE do
      assert.are.equal(step, chapter9.advance(step, state()))
    end
  end)
end)

describe("chapter9.is_ready", function()
  it("needs the turrets again before another raid", function()
    assert.is_true(chapter9.is_ready(state({ loaded_turrets = chapter9.TURRET_GOAL })))
    assert.is_false(chapter9.is_ready(state({ turret_research = true })))
  end)
end)

describe("chapter9.outcome", function()
  it("goes on while enemies are left", function()
    assert.is_nil(chapter9.outcome(raid()))
    assert.is_nil(chapter9.outcome(raid({ lost = chapter9.LOSS_LIMIT })))
  end)

  it("is won when no enemy is left", function()
    assert.are.equal("won", chapter9.outcome(raid({ left = 0, lost = chapter9.LOSS_LIMIT })))
    assert.are.equal("won", chapter9.outcome(raid({ left = 0, elapsed = chapter9.TIME_LIMIT })))
  end)

  it("is lost with too much destroyed, even if the enemies died", function()
    assert.are.equal("lost", chapter9.outcome(raid({ lost = chapter9.LOSS_LIMIT + 1 })))
    assert.are.equal("lost", chapter9.outcome(raid({ left = 0, lost = chapter9.LOSS_LIMIT + 1 })))
  end)

  it("is lost when an enemy is still around at the end", function()
    assert.are.equal("lost", chapter9.outcome(raid({ left = 1, elapsed = chapter9.TIME_LIMIT })))
  end)
end)
