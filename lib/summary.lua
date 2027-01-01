-- The sections below the list of a summary page. Each is a text of its own, so that the
-- window decides about the space between them.
local summary = {}

--- The names of the sections in their order, by the key of the chapter.
---@type table<string, string[]>
summary.SECTIONS = {
  ["chapter6"] = { "further" },
  ["chapter8"] = { "further" },
  ["finish"] = { "freeplay", "stay" },
  ["chapter9"] = { "further" },
  ["oil-chapter1"] = { "further" },
  ["oil-chapter8"] = { "further" },
  ["oil-finish"] = { "growth", "stay", "freeplay" },
}

-- The buttons and options of the game that the sections name. Each section takes what it
-- needs and ignores the rest.
local WORDS = {
  { "gui-menu.mods" },
  { "gui-map-generator.no-enemies-mode-checkbox" },
  { "gui-map-generator.peaceful-mode-checkbox" },
}

--- Returns the texts of the sections of a chapter.
---@param chapter_key string
---@return LocalisedString[]
function summary.texts(chapter_key)
  local texts = {}
  for index, name in ipairs(summary.SECTIONS[chapter_key] or {}) do
    texts[index] = { "road-to-automation." .. chapter_key .. "-section-" .. name, table.unpack(WORDS) }
  end
  return texts
end

return summary
