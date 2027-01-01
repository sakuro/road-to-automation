local research = require("lib.first-refinery.research")

local function researched(...)
  local done = {}
  for _, name in ipairs({ ... }) do
    done[name] = true
  end
  return function(name)
    return done[name] == true
  end
end

describe("oil research.is_offered", function()
  it("offers oil gathering and what pumping crude oil unlocks from the start", function()
    assert.is_true(research.is_offered("oil-gathering", researched()))
    assert.is_true(research.is_offered("oil-processing", researched()))
  end)

  it("offers plastics and sulfur once crude oil was pumped", function()
    for _, name in ipairs({ "plastics", "sulfur-processing" }) do
      assert.is_false(research.is_offered(name, researched("oil-gathering")))
      assert.is_true(research.is_offered(name, researched("oil-gathering", "oil-processing")))
    end
  end)

  it("offers what chapter 6 needs one after the other", function()
    assert.is_false(research.is_offered("advanced-circuit", researched("oil-processing")))
    assert.is_true(research.is_offered("advanced-circuit", researched("plastics")))
    assert.is_false(research.is_offered("chemical-science-pack", researched("plastics")))
    assert.is_true(research.is_offered("chemical-science-pack", researched("plastics", "advanced-circuit")))
  end)

  it("offers advanced oil processing once its packs can be made", function()
    assert.is_false(research.is_offered("advanced-oil-processing", researched("oil-processing")))
    assert.is_true(research.is_offered("advanced-oil-processing", researched("chemical-science-pack")))
  end)

  it("offers what chapter 8 needs after advanced oil processing", function()
    for _, name in ipairs({ "lubricant", "circuit-network" }) do
      assert.is_false(research.is_offered(name, researched("chemical-science-pack")))
      assert.is_true(research.is_offered(name, researched("advanced-oil-processing")))
    end
    assert.is_false(research.is_offered("electric-engine", researched("advanced-oil-processing")))
    assert.is_true(research.is_offered("electric-engine", researched("lubricant")))
  end)

  it("offers batteries and robotics after what the chapters use, to keep the labs busy", function()
    assert.is_false(research.is_offered("battery", researched("advanced-oil-processing")))
    assert.is_true(research.is_offered("battery", researched("electric-engine")))
    assert.is_false(research.is_offered("robotics", researched("advanced-oil-processing")))
    assert.is_true(research.is_offered("robotics", researched("battery")))
    assert.are.equal(0, research.head_start("robotics"))
    for _, name in ipairs({ "construction-robotics", "logistic-robotics" }) do
      assert.is_false(research.is_offered(name, researched("battery")))
      assert.is_true(research.is_offered(name, researched("robotics")))
      assert.are.equal(0, research.head_start(name))
    end
  end)

  it("does not offer anything else", function()
    assert.is_false(research.is_offered("toolbelt", researched("oil-processing")))
  end)
end)

describe("oil research.head_start", function()
  it("shortens only the long waits", function()
    assert.are.equal(0.6, research.head_start("plastics"))
    assert.are.equal(0.7, research.head_start("sulfur-processing"))
    assert.are.equal(0.3, research.head_start("chemical-science-pack"))
    assert.are.equal(0, research.head_start("oil-gathering"))
  end)
end)
