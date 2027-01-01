local progress = require("lib.first-factory.progress")
local waypoints = require("lib.waypoints")

local function find(chapter, name)
  for _, waypoint in ipairs(waypoints.LIST) do
    if waypoint.chapter == chapter and waypoint.name == name then
      return waypoint
    end
  end
end

describe("waypoints", function()
  it("belong to goals that exist", function()
    local steps = {}
    for number, chapter in ipairs(progress.CHAPTERS) do
      steps[progress.key(number)] = chapter.STEPS
    end
    for number = 1, 8 do
      local chapter = require("lib.first-refinery.chapter" .. number)
      steps[chapter.LOCALE_PREFIX] = chapter.STEPS
    end
    for _, waypoint in ipairs(waypoints.LIST) do
      local is_known = false
      for _, step in ipairs(steps[waypoint.chapter]) do
        is_known = is_known or step == waypoint.step
      end
      assert.is_true(is_known, waypoint.chapter .. " " .. waypoint.name)
    end
  end)

  it("have a name in both languages", function()
    for _, language in ipairs({ "en", "ja" }) do
      local _, texts = require("tools.locale_markup").read("locale/" .. language .. "/road-to-automation.cfg")
      for _, waypoint in ipairs(waypoints.LIST) do
        assert.is_string(texts["pin-" .. waypoint.name], waypoint.name)
      end
    end
  end)

  it("are meant by their goal only", function()
    local coal = find("chapter1", "coal")
    assert.is_true(waypoints.is_meant(coal, { chapter = "chapter1", step = "fuel" }))
    assert.is_false(waypoints.is_meant(coal, { chapter = "chapter1", step = "stone" }))
    assert.is_false(waypoints.is_meant(coal, { chapter = "chapter2", step = "fuel" }))
  end)

  it("show the empty land only until the steel arrives there", function()
    local land = find("oil-chapter2", "empty-land")
    assert.is_true(waypoints.is_meant(land, { chapter = "oil-chapter2", step = "steel-line" }))
    assert.is_false(waypoints.is_meant(land, { chapter = "oil-chapter2", step = "poles" }))
    assert.is_false(waypoints.is_found(land, { x = 48, y = 2 }))
  end)

  it("wait for their hint", function()
    local stone = find("oil-chapter4", "stone")
    assert.is_false(waypoints.is_meant(stone, { chapter = "oil-chapter4", step = "refinery" }))
    assert.is_true(waypoints.is_meant(stone, { chapter = "oil-chapter4", step = "refinery", hint = "bricks" }))
  end)

  it("end with the first product, before the goal is met", function()
    local belt = find("oil-chapter1", "coal-belt")
    local goal = { chapter = "oil-chapter1", step = "steel", made = { ["steel-plate"] = 0 } }
    assert.is_true(waypoints.is_meant(belt, goal))
    goal.made["steel-plate"] = 1
    assert.is_false(waypoints.is_meant(belt, goal))
  end)

  it("are found on arrival, except for those that are easy to lose again", function()
    assert.is_true(waypoints.is_found(find("chapter1", "coal"), { x = 10, y = 0 }))
    assert.is_false(waypoints.is_found(find("chapter1", "coal"), { x = 0, y = 0 }))
    assert.is_false(waypoints.is_found(find("oil-chapter1", "coal-belt"), { x = 74.5, y = 6.5 }))
    assert.is_true(waypoints.is_found(find("oil-chapter1", "coal"), { x = 33, y = 60 }))
    assert.is_false(waypoints.is_found(find("oil-chapter1", "boiler"), { x = 25, y = 47 }))
  end)
end)
