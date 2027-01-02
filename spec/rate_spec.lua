local rate = require("lib.rate")

local MINUTE = 60 * 60

describe("rate.record", function()
  it("leaves out what was made before the first note", function()
    local history = {}
    assert.are.equal(0, rate.record(history, 100, 50, MINUTE))
    assert.are.equal(2, rate.record(history, 200, 52, MINUTE))
  end)

  it("counts from the start while the window is not full", function()
    local history = {}
    assert.are.equal(0, rate.record(history, 100, 0, MINUTE))
    assert.are.equal(7, rate.record(history, 1900, 7, MINUTE))
  end)

  it("forgets what is older than the window", function()
    local history = {}
    local recent
    for second = 0, 180 do
      -- One item every 2 seconds, then none after 2 minutes.
      recent = rate.record(history, second * 60, math.floor(math.min(second, 120) / 2), MINUTE)
      if second == 120 then
        assert.are.equal(30, recent)
      end
    end
    assert.are.equal(0, recent)
    assert.is_true(#history <= 61)
  end)

  it("does not grow when looked at more often than once a second", function()
    local history = {}
    for tick = 0, 59 do
      rate.record(history, tick, tick, MINUTE)
    end
    assert.are.equal(1, #history)
  end)
end)
