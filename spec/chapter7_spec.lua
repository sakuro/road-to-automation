local chapter7 = require("lib.chapter7")

local function number_of(name)
  for number, step in ipairs(chapter7.STEPS) do
    if step == name then
      return number
    end
  end
end

local function state(changes)
  local observed = {
    arrived = false,
    exercise = "mixed",
    alt_mode = false,
    clean_packs = 0,
    delivered_packs = 0,
    powered_drills = 0,
    power_steady = false,
    pack_rate = 0,
  }
  for key, value in pairs(changes or {}) do
    observed[key] = value
  end
  return observed
end

describe("chapter7.advance", function()
  it("waits for the player to travel, whatever else holds", function()
    assert.are.equal(1, chapter7.advance(1, state({ alt_mode = true, clean_packs = 5 })))
  end)

  it("asks for Alt-mode on arrival, unless it is already on", function()
    assert.are.equal(number_of("alt"), chapter7.advance(1, state({ arrived = true })))
    assert.are.equal(number_of("mixed"), chapter7.advance(1, state({ arrived = true, alt_mode = true })))
  end)

  it("stays on a solved exercise until the next one is placed", function()
    local mixed = number_of("mixed")
    assert.are.equal(mixed, chapter7.advance(mixed, state({ clean_packs = chapter7.PACK_GOAL })))
    assert.are.equal(number_of("blocked"), chapter7.advance(mixed, state({ exercise = "blocked" })))
  end)

  it("completes when the last line is fast enough", function()
    local slow = number_of("slow")
    local observed = state({ exercise = "slow", pack_rate = chapter7.RATE_GOAL - 1 })
    assert.are.equal(slow, chapter7.advance(slow, observed))
    observed.pack_rate = chapter7.RATE_GOAL
    assert.are.equal(chapter7.DONE, chapter7.advance(slow, observed))
  end)

  it("never goes back", function()
    for step = 1, chapter7.DONE do
      assert.are.equal(step, chapter7.advance(step, state()))
    end
  end)
end)

describe("chapter7.is_solved", function()
  it("looks at the goal of the named exercise only", function()
    local solved = {
      mixed = { clean_packs = chapter7.PACK_GOAL },
      blocked = { delivered_packs = chapter7.DELIVERY_GOAL },
      shortage = { power_steady = true },
      slow = { pack_rate = chapter7.RATE_GOAL },
    }
    for name in pairs(solved) do
      for other, changes in pairs(solved) do
        assert.are.equal(name == other, chapter7.is_solved(name, state(changes)))
      end
    end
  end)

  it("needs the power to last, not only to reach every drill", function()
    assert.is_false(chapter7.is_solved("shortage", state({ powered_drills = chapter7.POWERED_DRILL_GOAL })))
  end)
end)

describe("chapter7.exercise_after", function()
  it("follows the order of the steps and ends", function()
    assert.are.equal("blocked", chapter7.exercise_after("mixed"))
    assert.is_nil(chapter7.exercise_after("slow"))
  end)
end)

describe("chapter7.record_rate", function()
  it("counts from the start during the first minute", function()
    local history = {}
    assert.are.equal(0, chapter7.record_rate(history, 100, 0))
    assert.are.equal(7, chapter7.record_rate(history, 1900, 7))
  end)

  it("forgets what is older than a minute", function()
    local history = {}
    local rate
    for second = 0, 180 do
      -- One pack every 2 seconds, then none after 2 minutes.
      rate = chapter7.record_rate(history, second * 60, math.floor(math.min(second, 120) / 2))
      if second == 120 then
        assert.are.equal(30, rate)
      end
    end
    assert.are.equal(0, rate)
    assert.is_true(#history <= 61)
  end)

  it("does not grow when looked at more often than once a second", function()
    local history = {}
    for tick = 0, 59 do
      chapter7.record_rate(history, tick, tick)
    end
    assert.are.equal(1, #history)
  end)
end)

describe("chapter7.count_clean", function()
  it("adds the packs made since the last look", function()
    assert.are.equal(4, chapter7.count_clean(1, 10, 13, false))
  end)

  it("starts over when materials are mixed", function()
    assert.are.equal(0, chapter7.count_clean(4, 10, 13, true))
  end)

  it("keeps the count when a machine was picked up", function()
    assert.are.equal(4, chapter7.count_clean(4, 10, 0, false))
  end)
end)
