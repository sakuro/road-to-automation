-- The goals of the "First Factory" scenario.
local chapter1 = require("lib.first-factory.chapter1")
local chapter2 = require("lib.first-factory.chapter2")
local chapter3 = require("lib.first-factory.chapter3")
local chapter4 = require("lib.first-factory.chapter4")
local chapter5 = require("lib.first-factory.chapter5")
local chapter6 = require("lib.first-factory.chapter6")
local chapter7 = require("lib.first-factory.chapter7")
local chapter8 = require("lib.first-factory.chapter8")
local chapter9 = require("lib.first-factory.chapter9")
local finish = require("lib.first-factory.finish")
local goal_line = require("lib.goal-line")

-- The page that ends the main scenario stands before the optional chapter.
return goal_line.new({
  chapter1,
  chapter2,
  chapter3,
  chapter4,
  chapter5,
  chapter6,
  chapter7,
  chapter8,
  finish,
  chapter9,
})
