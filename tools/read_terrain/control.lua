-- luacheck: read globals script game helpers log
-- Writes the terrain of a map made in the editor as a module for lib/terrain/.
-- Load the map with this mod and `--test-arg NAME[:SHIFT][:plants]`; the result is
-- script-output/NAME.lua. SHIFT moves the trees east by that many tiles.
-- With "plants" the ground is left out, for a map that shares that of another.
-- See "地形の作り方" in doc/design.ja.md.

-- Water in smaller patches is a leftover: tiles under a fish cannot be painted.
local SMALLEST_LAKE = 20
local LETTERS = "abcdefghijklmnopqrstuvwxyz"

local function is_water(name)
  return name:find("water", 1, true) ~= nil
end

local function read_tiles(surface, half)
  local tiles = {}
  for y = -half, half - 1 do
    tiles[y] = {}
    for x = -half, half - 1 do
      tiles[y][x] = surface.get_tile(x, y).name
    end
  end
  return tiles
end

local function patch_at(tiles, x, y, seen)
  local patch, open = {}, { { x, y } }
  seen[y * 1000 + x] = true
  while #open > 0 do
    local spot = table.remove(open)
    patch[#patch + 1] = spot
    for _, step in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local nx, ny = spot[1] + step[1], spot[2] + step[2]
      local name = tiles[ny] and tiles[ny][nx]
      if name and is_water(name) and not seen[ny * 1000 + nx] then
        seen[ny * 1000 + nx] = true
        open[#open + 1] = { nx, ny }
      end
    end
  end
  return patch
end

local function nearest_land(tiles, x, y)
  for distance = 1, 20 do
    for dy = -distance, distance do
      for dx = -distance, distance do
        local name = tiles[y + dy] and tiles[y + dy][x + dx]
        if name and not is_water(name) then
          return name
        end
      end
    end
  end
end

local function fill_leftovers(tiles, half)
  local seen, fills = {}, {}
  for y = -half, half - 1 do
    for x = -half, half - 1 do
      if is_water(tiles[y][x]) and not seen[y * 1000 + x] then
        local patch = patch_at(tiles, x, y, seen)
        if #patch < SMALLEST_LAKE then
          for _, spot in ipairs(patch) do
            fills[#fills + 1] = { spot[1], spot[2], nearest_land(tiles, spot[1], spot[2]) }
          end
        end
      end
    end
  end
  for _, fill in ipairs(fills) do
    tiles[fill[2]][fill[1]] = fill[3]
  end
  return #fills
end

local function write_tiles(lines, tiles, half)
  local letter_of, legend = {}, {}
  local rows = {}
  for y = -half, half - 1 do
    local row, x = {}, -half
    while x < half do
      local name, start = tiles[y][x], x
      while x < half and tiles[y][x] == name do
        x = x + 1
      end
      if not letter_of[name] then
        local letter = LETTERS:sub(#legend + 1, #legend + 1)
        letter_of[name] = letter
        legend[#legend + 1] = ('    %s = "%s",'):format(letter, name)
      end
      row[#row + 1] = letter_of[name] .. (x - start)
    end
    rows[#rows + 1] = ('    "%s",'):format(table.concat(row))
  end
  lines[#lines + 1] = "  legend = {\n" .. table.concat(legend, "\n") .. "\n  },"
  lines[#lines + 1] = "  rows = {\n" .. table.concat(rows, "\n") .. "\n  },"
end

local function write_entities(lines, surface, shift)
  local cliffs, others = {}, {}
  for _, entity in ipairs(surface.find_entities_filtered({ type = { "tree", "cliff", "simple-entity" } })) do
    local x, y = entity.position.x, entity.position.y
    if entity.type == "cliff" then
      cliffs[#cliffs + 1] = ('    { "%s", %g, %g, "%s" },'):format(entity.name, x, y, entity.cliff_orientation)
    else
      others[entity.name] = others[entity.name] or {}
      local moved = entity.type == "tree" and x + shift or x
      table.insert(others[entity.name], ("%.1f,%.1f"):format(moved, y))
    end
  end
  lines[#lines + 1] = "  cliffs = {\n" .. table.concat(cliffs, "\n") .. "\n  },"
  lines[#lines + 1] = "  plants = {"
  for name, spots in pairs(others) do
    lines[#lines + 1] = ('    ["%s"] = {'):format(name)
    for first = 1, #spots, 10 do
      lines[#lines + 1] = ('      "%s",'):format(table.concat(spots, " ", first, math.min(first + 9, #spots)))
    end
    lines[#lines + 1] = "    },"
  end
  lines[#lines + 1] = "  },"
end

script.on_nth_tick(1, function()
  local name, shift, only = script.test_arg:match("^([%w_-]+):?(-?%d*):?(%a*)$")
  local surface = game.surfaces[1]
  local half = surface.map_gen_settings.width / 2
  local tiles = read_tiles(surface, half)
  local filled = fill_leftovers(tiles, half)
  local lines = {
    "-- Made in the map editor and written by tools/read_terrain. Do not edit.",
    "-- luacheck: no max line length",
    "-- stylua: ignore",
    "return {",
    ("  half = %d,"):format(half),
  }
  if only ~= "plants" then
    write_tiles(lines, tiles, half)
  end
  write_entities(lines, surface, tonumber(shift) or 0)
  lines[#lines + 1] = "}\n"
  helpers.write_file(name .. ".lua", table.concat(lines, "\n"))
  log("filled " .. filled .. " water tiles; decoratives: " .. #surface.find_decoratives_filtered({}))
  script.finish_test(true)
end)
