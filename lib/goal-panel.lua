-- The window that shows a goal, why it matters, and how to do it, with buttons
-- to read earlier goals again.
local goal_panel = {}

local NAME = "road-to-automation-goal"
local DIRECTIONS = { "start", "previous", "next", "finish" }
local PICTURES = {
  start = "road-to-automation-chapter-start",
  previous = "utility/backward_arrow",
  next = "utility/forward_arrow",
  finish = "road-to-automation-chapter-end",
}
local WIDTH = 480
local TOP = 120
local BOTTOM_MARGIN = 8

---@class GoalContent
---@field title LocalisedString
---@field goal LocalisedString
---@field reason_is_heading boolean? whether the reason is a heading of the text below it
---@field reason LocalisedString
---@field how LocalisedString
---@field sections LocalisedString[]? texts below it, set apart by the space between two texts
---@field moves table<Direction, Move> where the buttons of the titlebar lead
---@field next_chapter LocalisedString? the caption of a button that starts the next chapter
---@field has_sample boolean offers to show a working example
---@field travel "go"|"home"|nil offers to go to the exercises or back
---@field has_next_exercise boolean offers to go on to the next exercise
---@field has_reset boolean offers to put the exercise back to the start
---@field raid "ready"|"unready"|nil offers to start the raid, greyed out until every turret is loaded
local NEXT_CHAPTER = NAME .. "-next-chapter"
local SAMPLE = NAME .. "-sample"
local TRAVEL = NAME .. "-travel"
local RESET = NAME .. "-reset"
local NEXT_EXERCISE = NAME .. "-next-exercise"
local RAID = NAME .. "-raid"

local TEXT_MARGIN = 8

-- Takes back the spacing of the flow, so that the text follows its heading like the
-- headings inside of the text.
local HEADING_MARGIN = -4

local function button_name(direction)
  return NAME .. "-" .. direction
end

local function add_text(texts, name)
  local label = texts.add({ type = "label", name = name })
  label.style.single_line = false
  return label
end

local function show_sections(texts, sections)
  for index, section in ipairs(sections) do
    local name = "section-" .. index
    local label = texts[name] or add_text(texts, name)
    label.style.top_margin = TEXT_MARGIN
    label.caption = section
  end
  local index = #sections + 1
  while texts["section-" .. index] do
    texts["section-" .. index].destroy()
    index = index + 1
  end
end

local function create(player)
  local frame = player.gui.screen.add({ type = "frame", name = NAME, direction = "vertical" })
  frame.location = { 8 * player.display_scale, TOP * player.display_scale }

  local titlebar = frame.add({ type = "flow", name = "titlebar" })
  titlebar.drag_target = frame
  titlebar.add({ type = "label", name = "title", style = "frame_title", ignored_by_interaction = true })
  local handle =
    titlebar.add({ type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true })
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  for _, direction in ipairs(DIRECTIONS) do
    titlebar.add({
      type = "sprite-button",
      name = button_name(direction),
      style = "frame_action_button",
      sprite = PICTURES[direction],
    })
  end

  local body = frame.add({ type = "frame", name = "body", style = "inside_shallow_frame", direction = "vertical" })

  local heading = body.add({ type = "frame", name = "heading", style = "subheader_frame" })
  -- The style is one line high; 0 lifts the limit for goals of several lines.
  heading.style.maximal_height = 0
  heading.style.padding = { 8, 12 }
  local goal = heading.add({ type = "label", name = "goal" })
  goal.style.single_line = false
  goal.style.font = "default-bold"

  local details = body.add({ type = "flow", name = "details", direction = "vertical" })
  details.style.padding = 12
  -- Only the text scrolls, so that the buttons below it are always in reach.
  local scroll = details.add({
    type = "scroll-pane",
    name = "scroll",
    style = "naked_scroll_pane",
    horizontal_scroll_policy = "never",
  })
  scroll.style.horizontally_stretchable = true
  local text = scroll.add({ type = "flow", name = "texts", direction = "vertical" })
  for _, name in ipairs({ "reason", "how" }) do
    add_text(text, name)
  end
  local start = details.add({
    type = "button",
    name = NEXT_CHAPTER,
    style = "confirm_button",
  })
  start.style.top_margin = 8
  local attack = details.add({
    type = "button",
    name = RAID,
    style = "confirm_button",
    caption = { "road-to-automation.raid-start" },
  })
  attack.style.top_margin = 8
  local show = details.add({ type = "button", name = SAMPLE, caption = { "road-to-automation.show-sample" } })
  show.style.top_margin = 8
  local exercise = details.add({ type = "flow", name = "exercise", direction = "horizontal" })
  exercise.style.top_margin = 8
  exercise.add({
    type = "button",
    name = NEXT_EXERCISE,
    style = "confirm_button",
    caption = { "road-to-automation.repair-next" },
  })
  exercise.add({ type = "button", name = TRAVEL })
  exercise.add({ type = "button", name = RESET, caption = { "road-to-automation.repair-reset" } })
  return frame
end

-- Goes back to the start of the text for a new goal, but not when the same goal is
-- drawn again while the player reads.
local function scroll_to_new_goal(frame, title)
  local shown = helpers.table_to_json({ title })
  if frame.tags.title ~= shown then
    frame.body.details.scroll.scroll_to_top()
    frame.tags = { title = shown }
  end
end

--- Creates or updates the window of one player.
---@param player LuaPlayer
---@param content GoalContent
function goal_panel.show(player, content)
  local frame = player.gui.screen[NAME]
  local parts = frame and frame.body.heading and frame.body.details.exercise
  if
    frame
    and not (
      parts
      and parts[NEXT_EXERCISE]
      and frame.body.details[RAID]
      and frame.body.details.scroll
      and frame.titlebar[button_name("start")]
    )
  then
    -- A save can hold a window from before these parts were added.
    frame.destroy()
    frame = nil
  end
  frame = frame or create(player)
  frame.visible = true
  -- Set here rather than on creation, so that a window kept in a save follows.
  -- The parts need it too: they would shrink to the wrapped text, not fill the body.
  frame.style.maximal_height = player.display_resolution.height / player.display_scale - TOP - BOTTOM_MARGIN
  frame.body.style.width = WIDTH
  frame.body.heading.style.width = WIDTH
  frame.body.details.style.width = WIDTH
  local text = frame.body.details.scroll.texts
  text.how.style.top_margin = content.reason_is_heading and HEADING_MARGIN or TEXT_MARGIN
  frame.titlebar.title.caption = content.title
  for _, direction in ipairs(DIRECTIONS) do
    local button, move = frame.titlebar[button_name(direction)], content.moves[direction]
    button.enabled = move.is_possible
    button.tooltip = { "road-to-automation." .. move.name }
  end
  frame.body.heading.goal.caption = content.goal
  text.reason.caption = content.reason
  text.how.caption = content.how
  show_sections(text, content.sections or {})
  scroll_to_new_goal(frame, content.title)
  frame.body.details[NEXT_CHAPTER].visible = content.next_chapter ~= nil
  frame.body.details[NEXT_CHAPTER].caption = content.next_chapter or ""
  frame.body.details[RAID].visible = content.raid ~= nil
  frame.body.details[RAID].enabled = content.raid == "ready"
  frame.body.details[RAID].tooltip = content.raid == "unready" and { "road-to-automation.raid-unready" } or ""
  frame.body.details[SAMPLE].visible = content.has_sample
  local exercise = frame.body.details.exercise
  exercise.visible = content.travel ~= nil or content.has_reset or content.has_next_exercise
  exercise[NEXT_EXERCISE].visible = content.has_next_exercise
  exercise[TRAVEL].visible = content.travel ~= nil
  exercise[TRAVEL].caption = content.travel and { "road-to-automation.repair-" .. content.travel } or ""
  exercise[RESET].visible = content.has_reset
end

--- Hides the window of one player until it is shown again.
---@param player LuaPlayer
function goal_panel.hide(player)
  local frame = player.gui.screen[NAME]
  if frame then
    frame.visible = false
  end
end

--- Tells which way a clicked element browses the goals.
---@param element LuaGuiElement
---@return Direction? direction nil for any other element
function goal_panel.direction(element)
  for _, direction in ipairs(DIRECTIONS) do
    if element.name == button_name(direction) then
      return direction
    end
  end
  return nil
end

--- Tells whether a clicked element starts the next chapter.
---@param element LuaGuiElement
---@return boolean
function goal_panel.starts_next_chapter(element)
  return element.name == NEXT_CHAPTER
end

--- Tells whether a clicked element asks for the working example.
---@param element LuaGuiElement
---@return boolean
function goal_panel.wants_sample(element)
  return element.name == SAMPLE
end

--- Tells whether a clicked element goes to the exercises or back.
---@param element LuaGuiElement
---@return boolean
function goal_panel.wants_travel(element)
  return element.name == TRAVEL
end

--- Tells whether a clicked element asks for the next exercise.
---@param element LuaGuiElement
---@return boolean
function goal_panel.wants_next_exercise(element)
  return element.name == NEXT_EXERCISE
end

--- Tells whether a clicked element starts the raid.
---@param element LuaGuiElement
---@return boolean
function goal_panel.starts_raid(element)
  return element.name == RAID
end

--- Tells whether a clicked element puts the exercise back to the start.
---@param element LuaGuiElement
---@return boolean
function goal_panel.wants_reset(element)
  return element.name == RESET
end

return goal_panel
