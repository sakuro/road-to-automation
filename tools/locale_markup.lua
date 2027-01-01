-- Marks up the names in the texts of the goal window.
--
-- Usage:
--   lua tools/locale_markup.lua [--write] FILE...
--
-- Prints the keys whose markup differs from the rules and exits 1 when there are any.
-- --write puts the markup into the files instead.
--
-- The rules:
-- - Names of items, entities, fluids, and technologies are amber.
-- - The first mention in the heading of a window, and the first one in its body, has the
--   icon in front. The body is the reason, the how, and the hint or the sections of a
--   summary, in this order.
-- - In Japanese, a break tag follows each 、 and 。 inside of a line that has other tags,
--   and the closing bracket and particle right after a name, a key, or a picture.
--   The game moves everything between two tags to the next line when it does not fit
--   into the rest of the current one, which leaves short lines after the names.
-- - Names of recipes are amber too. The game has no __RECIPE__, so the code passes the name
--   as a parameter. It is recognized by the icon in front, which is written by hand:
--   [recipe=basic-oil-processing]__1__
-- - Entries of a list start with ▸, since the usual dots are hard to see, and a no-break
--   space: after a normal one, a long Japanese entry moves to the next line as a whole.
--
-- Names are inserted with __ITEM__ and the like, in English too, although they then stay
-- capitalized and singular. A colored name that is written out is an error.
local summary = require("lib.summary")

local markup = {}

local AMBER = "[color=255,200,100]"
local CLOSE = "[/color]"
local BREAK = "[color=white][/color]"
local ENTRY = "▸\194\160" -- followed by a no-break space

local ICON_TYPES = { ITEM = "item", ENTITY = "item", FLUID = "fluid", TECHNOLOGY = "technology" }

-- Names whose icon is not that of an item with the same name. Crude oil in the ground is
-- an entity; as a material it is a fluid.
local ICONS = {
  ["__ITEM__red-wire__"] = "[shortcut=give-red-wire]",
  ["__ENTITY__crude-oil__"] = "[entity=crude-oil]",
}

-- The goals below which a hint can appear.
local HINT_STEPS = {
  ["oil-chapter4-hint-research"] = { "pumpjack" },
  ["oil-chapter4-hint-bricks"] = { "refinery" },
  ["oil-chapter5-hint-plastics"] = { "plastic" },
  ["oil-chapter5-hint-sulfur-processing"] = { "sulfur" },
  ["oil-chapter6-hint-circuit-research"] = { "advanced-circuit" },
  ["oil-chapter6-hint-science-research"] = { "chemical-science" },
  ["oil-chapter7-hint-oil-research"] = { "advanced-oil", "heavy-cracking", "light-cracking" },
  ["oil-chapter7-hint-gas-full"] = { "advanced-oil", "heavy-cracking", "light-cracking" },
  ["oil-chapter7-hint-gas-outlet"] = { "light-cracking" },
  ["oil-chapter8-hint-lubricant-research"] = { "lubricant" },
  ["oil-chapter8-hint-electric-engine-research"] = { "electric-engine" },
  ["oil-chapter8-hint-circuit-network-research"] = { "control" },
  ["oil-chapter8-hint-gas-full"] = { "lubricant", "electric-engine", "control" },
}

-- What stays on the line of the name or key in front of it. The first match counts.
local PARTICLES = {
  "だけでは",
  "だけなら",
  "どうし",
  "とも",
  "として",
  "という",
  "からは",
  "からも",
  "です",
  "には",
  "では",
  "とは",
  "への",
  "での",
  "から",
  "まで",
  "より",
  "だけ",
  "にも",
  "でも",
  "を",
  "に",
  "は",
  "が",
  "の",
  "で",
  "と",
  "も",
  "や",
  "へ",
}

-- Texts that are drawn outside of a window or that list raw icons on purpose.
local function is_marked_up(key)
  return key:find("^[%w-]*chapter%d+%-")
    or key:find("^[%w-]*finish%-")
    or key:find("^oil%-place%-")
    or key:find("^pin%-")
    or key == "introduction"
    or key == "oil-introduction"
    or key == "raid-unready"
end

local function icon_of(kind, name)
  return ICONS[("__%s__%s__"):format(kind, name)] or ("[%s=%s]"):format(ICON_TYPES[kind], name)
end

local function strip(text)
  text = text:gsub("%[color=white%]%[/color%]", "")
  local function bare(kind, name)
    return ICON_TYPES[kind] and ("__%s__%s__"):format(kind, name) or nil
  end
  text = text:gsub("%[color=[^%]]*%](%[recipe=[^%]]*%]__%d__)%[/color%]", "%1")
  text = text:gsub("%[color=[^%]]*%]%[%l+=[^%]]*%]__(%u+)__([%w-]+)__%[/color%]", bare)
  text = text:gsub("%[color=[^%]]*%]__(%u+)__([%w-]+)__%[/color%]", bare)
  return (text:gsub("%[%l+=[^%]]*%]__(%u+)__([%w-]+)__", bare))
end

-- Whether a name was shown with its icon before. The mark of a list entry counts too.
local function has_icon(seen, before, icon)
  return seen[icon] or before:sub(-#icon - 1) == icon .. " "
end

-- Colors the names, and puts an icon in front of those that are not in `seen` yet.
local function color_names(text, seen)
  local result = {}
  local position = 1
  while true do
    local name_start, name_end, kind, name = text:find("__(%u+)__([%w-]+)__", position)
    while name_start and not ICON_TYPES[kind] do
      name_start, name_end, kind, name = text:find("__(%u+)__([%w-]+)__", name_end + 1)
    end
    if name_start then
      local before = text:sub(position, name_start - 1)
      local icon = icon_of(kind, name)
      result[#result + 1] = before
      result[#result + 1] = AMBER
        .. (has_icon(seen, before, icon) and "" or icon)
        .. text:sub(name_start, name_end)
        .. CLOSE
      seen[icon] = true
      position = name_end + 1
    else
      result[#result + 1] = text:sub(position)
      return table.concat(result)
    end
  end
end

local function color_recipes(text)
  return (text:gsub("%[recipe=[^%]]*%]__%d__", AMBER .. "%0" .. CLOSE))
end

-- Whether the text goes on in the same piece. Another tag or a key name ends it by itself.
local function goes_on(rest)
  return rest ~= "" and not rest:find("^%[") and not rest:find("^__CONTROL__")
end

local function particle_at(text, position)
  for _, particle in ipairs(PARTICLES) do
    if text:sub(position, position + #particle - 1) == particle then
      -- でもう一度 is not でも.
      local is_other_word = particle:find("も$") and text:find("^う", position + #particle)
      if not is_other_word then
        return particle
      end
    end
  end
  return ""
end

-- Puts a break behind the closing bracket and the particle at the start of a text.
local function break_after_particle(text)
  local bracket = text:match("^」") or text:match("^）") or ""
  local ending = bracket .. particle_at(text, #bracket + 1)
  local rest = text:sub(#ending + 1)
  local is_punctuated = rest:find("^、") or rest:find("^。") or rest:find("^」")
  if ending == "" or is_punctuated or not goes_on(rest) then
    return text
  end
  return ending .. BREAK .. rest
end

local function add_breaks(text)
  local function mark(line)
    if not (line:find("%[%a+=") or line:find("__CONTROL__", 1, true)) then
      return line
    end
    for _, sign in ipairs({ "、", "。" }) do
      line = line:gsub(sign .. "()", function(after)
        return goes_on(line:sub(after)) and sign .. BREAK or nil
      end)
    end
    for _, ending in ipairs({ "__%[/color%]", "__CONTROL__[%w-]+__", "%[img=[^%]]+%]" }) do
      line = line:gsub("(" .. ending .. ")([^%[_]+)", function(name, rest)
        return name .. break_after_particle(rest)
      end)
    end
    return line
  end
  local lines = {}
  for line in (text .. "\\n"):gmatch("(.-)\\n") do
    lines[#lines + 1] = mark(line)
  end
  return table.concat(lines, "\\n")
end

-- Replaces the usual dots, and a normal space, in front of the entries of a list.
local function mark_entries(text)
  for _, dot in ipairs({ "・", "• ?", "▸ " }) do
    text = text:gsub("^" .. dot, ENTRY):gsub("(\\n)" .. dot, "%1" .. ENTRY)
  end
  return text
end

local function copy(set)
  local result = {}
  for key in pairs(set) do
    result[key] = true
  end
  return result
end

local function intersection(sets)
  local result = copy(sets[1])
  for key in pairs(result) do
    for _, set in ipairs(sets) do
      if not set[key] then
        result[key] = nil
      end
    end
  end
  return result
end

--- Returns the texts with the markup that the rules ask for.
---@param texts table<string, string> the texts of a locale file by key
---@param language string the language code
---@return table<string, string>
function markup.format(texts, language)
  local result = {}
  local bodies = {}

  local function put(key, seen)
    local bare = strip(texts[key])
    assert(not bare:find(AMBER, 1, true), key .. " has a name that is written out")
    local text = color_recipes(color_names(bare, seen))
    result[key] = language == "ja" and add_breaks(text) or text
  end

  -- What was named by the end of the reason, and by the end of the how.
  local function body(prefix, step)
    local id = prefix .. step
    if not bodies[id] then
      local seen = {}
      if texts[prefix .. "reason-" .. step] then
        put(prefix .. "reason-" .. step, seen)
      end
      if texts[prefix .. "how-" .. step .. "-retry"] then
        put(prefix .. "how-" .. step .. "-retry", copy(seen))
      end
      if texts[prefix .. "how-" .. step] then
        put(prefix .. "how-" .. step, seen)
      end
      for _, section in ipairs(step == "done" and summary.SECTIONS[prefix:sub(1, -2)] or {}) do
        put(prefix .. "section-" .. section, seen)
      end
      bodies[id] = seen
    end
    return bodies[id]
  end

  for key in pairs(texts) do
    local chapter, body_step = key:match("^(.*%-)reason%-(.+)$")
    local place = key:match("^oil%-place%-(.+)$")
    if not is_marked_up(key) then
      result[key] = texts[key]
    elseif chapter then
      body(chapter, body_step)
    elseif place then
      -- Each place is a section of its own, since they are reached in any order.
      local seen = {}
      put(key, seen)
      local description = "oil-chapter1-how-tour-" .. place
      if texts[description] then
        put(description, seen)
      end
    elseif key:find("%-hint%-") then
      chapter = key:match("^(.*%-)hint%-")
      local seen = {}
      for index, hinted in ipairs(assert(HINT_STEPS[key], key .. " is not in HINT_STEPS")) do
        seen[index] = body(chapter, hinted)
      end
      put(key, intersection(seen))
    elseif not key:find("%-how%-") and not key:find("%-section%-") then
      put(key, {})
    end
  end
  for key in pairs(texts) do
    result[key] = mark_entries(assert(result[key], key .. " belongs to no window"))
  end
  return result
end

--- Splits a locale file into its lines and the texts by key.
---@param path string
---@return string[] lines
---@return table<string, string> texts of the mod's own section
function markup.read(path)
  local lines, texts = {}, {}
  local section
  for line in io.lines(path) do
    lines[#lines + 1] = line
    section = line:match("^%[([%w-]+)%]$") or section
    local key, text = line:match("^([%w-]+)=(.*)$")
    if key and section == "road-to-automation" then
      texts[key] = text
    end
  end
  return lines, texts
end

local function main(arguments)
  local is_writing = arguments[1] == "--write"
  local is_clean = true
  for index = is_writing and 2 or 1, #arguments do
    local path = arguments[index]
    local lines, texts = markup.read(path)
    local formatted = markup.format(texts, path:match("locale/([^/]+)/"))
    for number, line in ipairs(lines) do
      local key = line:match("^([%w-]+)=")
      if key and texts[key] and line == key .. "=" .. texts[key] and formatted[key] ~= texts[key] then
        lines[number] = key .. "=" .. formatted[key]
        if not is_writing then
          is_clean = false
          print(("%s:%d: %s"):format(path, number, key))
        end
      end
    end
    if is_writing then
      local file = assert(io.open(path, "w"))
      file:write(table.concat(lines, "\n"), "\n")
      file:close()
    end
  end
  os.exit(is_clean)
end

if arg and arg[0] and arg[0]:find("locale_markup%.lua$") then
  main(arg)
end

return markup
