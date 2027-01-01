local markup = require("tools.locale_markup")

local IRON = "[color=255,200,100][item=iron-plate]__ITEM__iron-plate__[/color]"
local BARE_IRON = "[color=255,200,100]__ITEM__iron-plate__[/color]"

local function format(texts, language)
  return markup.format(texts, language or "en")
end

describe("locale_markup.format", function()
  it("shows the icon at the first mention in the heading and in the body", function()
    local texts = format({
      ["chapter1-goal-plates"] = "Make __ITEM__iron-plate__",
      ["chapter1-reason-plates"] = "Use __ITEM__iron-plate__",
      ["chapter1-how-plates"] = "Take __ITEM__iron-plate__",
    })
    assert.are.equal("Make " .. IRON, texts["chapter1-goal-plates"])
    assert.are.equal("Use " .. IRON, texts["chapter1-reason-plates"])
    assert.are.equal("Take " .. BARE_IRON, texts["chapter1-how-plates"])
  end)

  it("replaces older markup", function()
    local texts = format({
      ["chapter1-goal-plates"] = "[color=white][item=iron-plate]__ITEM__iron-plate__[/color], "
        .. "[item=iron-plate]__ITEM__iron-plate__",
    })
    assert.are.equal(IRON .. ", " .. BARE_IRON, texts["chapter1-goal-plates"])
  end)

  it("tells crude oil in the ground from the fluid", function()
    local texts = format({
      ["chapter1-goal-plates"] = "__ENTITY__crude-oil__, __FLUID__crude-oil__, __ENTITY__crude-oil__",
    })
    assert.are.equal(
      "[color=255,200,100][entity=crude-oil]__ENTITY__crude-oil__[/color], "
        .. "[color=255,200,100][fluid=crude-oil]__FLUID__crude-oil__[/color], "
        .. "[color=255,200,100]__ENTITY__crude-oil__[/color]",
      texts["chapter1-goal-plates"]
    )
  end)

  it("colors the name of a recipe, which is a parameter with an icon", function()
    local colored = 'Choose "[color=255,200,100][recipe=basic-oil-processing]__1__[/color]", not "__2__"'
    local texts = format({
      ["chapter1-goal-plates"] = 'Choose "[recipe=basic-oil-processing]__1__", not "__2__"',
      ["chapter1-goal-again"] = colored,
    })
    assert.are.equal(colored, texts["chapter1-goal-plates"])
    assert.are.equal(colored, texts["chapter1-goal-again"])
  end)

  it("refuses a name that is written out", function()
    assert.has_error(function()
      format({ ["chapter1-goal-plates"] = "Make [color=255,200,100][item=iron-plate]iron plates[/color]" })
    end, "chapter1-goal-plates has a name that is written out")
  end)

  it("treats a retry as an alternative to the first text", function()
    local texts = format({
      ["chapter9-reason-walls"] = "Walls",
      ["chapter9-how-walls"] = "Take __ITEM__iron-plate__",
      ["chapter9-how-walls-retry"] = "Again __ITEM__iron-plate__",
    })
    assert.are.equal("Take " .. IRON, texts["chapter9-how-walls"])
    assert.are.equal("Again " .. IRON, texts["chapter9-how-walls-retry"])
  end)

  it("continues the body in a hint, unless a goal without the name can come before it", function()
    local texts = {
      ["oil-chapter7-hint-gas-full"] = "Take __ITEM__iron-plate__",
    }
    for _, step in ipairs({ "advanced-oil", "heavy-cracking", "light-cracking" }) do
      texts["oil-chapter7-reason-" .. step] = "Use __ITEM__iron-plate__"
    end
    assert.are.equal("Take " .. BARE_IRON, format(texts)["oil-chapter7-hint-gas-full"])
    texts["oil-chapter7-reason-heavy-cracking"] = "Nothing"
    assert.are.equal("Take " .. IRON, format(texts)["oil-chapter7-hint-gas-full"])
  end)

  it("takes the mark of a list entry as the icon", function()
    local texts = format({ ["oil-place-labs"] = "[item=lab] __ENTITY__lab__" })
    assert.are.equal("[item=lab] [color=255,200,100]__ENTITY__lab__[/color]", texts["oil-place-labs"])
  end)

  it("replaces the dots in front of list entries, but not those inside of a line", function()
    local entry = "▸\194\160"
    local texts = format({
      ["chapter1-reason-plates"] = "First:\\n・one\\n・two・three",
      ["chapter1-goal-plates"] = "• one\\n▸ two • three",
      ["limit-advice"] = "・one",
    })
    assert.are.equal("First:\\n" .. entry .. "one\\n" .. entry .. "two・three", texts["chapter1-reason-plates"])
    assert.are.equal(entry .. "one\\n" .. entry .. "two • three", texts["chapter1-goal-plates"])
    assert.are.equal(entry .. "one", texts["limit-advice"])
  end)

  it("lets Japanese lines with other tags break after punctuation", function()
    local texts = format({
      ["chapter1-goal-plates"] = "__ITEM__iron-plate__を作り、取り出す。\\n炉、箱",
    }, "ja")
    assert.are.equal(
      IRON .. "を[color=white][/color]作り、[color=white][/color]取り出す。\\n炉、箱",
      texts["chapter1-goal-plates"]
    )
  end)

  it("keeps a particle or a closing bracket on the line of the name", function()
    local BREAK = "[color=white][/color]"
    local cases = {
      { "__ITEM__iron-plate__を作る", "を" .. BREAK .. "作る" },
      { "__ITEM__iron-plate__には入れる", "には" .. BREAK .. "入れる" },
      { "__ITEM__iron-plate__でもう一度焼く", "で" .. BREAK .. "もう一度焼く" },
      { "__ITEM__iron-plate__」を選ぶ", "」を" .. BREAK .. "選ぶ" },
      { "__ITEM__iron-plate__」が終わる", "」が" .. BREAK .. "終わる" },
      { "__ITEM__iron-plate__です。", "です。" },
      { "__ITEM__iron-plate__は、作る", "は、" .. BREAK .. "作る" },
    }
    for _, case in ipairs(cases) do
      local texts = format({ ["chapter1-goal-plates"] = case[1] }, "ja")
      assert.are.equal(IRON .. case[2], texts["chapter1-goal-plates"])
    end
    local texts = format({ ["chapter1-goal-mine"] = "__CONTROL__mine__を押す" }, "ja")
    assert.are.equal("__CONTROL__mine__を" .. BREAK .. "押す", texts["chapter1-goal-mine"])
    texts = format({ ["chapter1-goal-mine"] = "印（[img=utility/x]）が出る" }, "ja")
    assert.are.equal("印（[img=utility/x]）が" .. BREAK .. "出る", texts["chapter1-goal-mine"])
  end)

  for _, language in ipairs({ "en", "ja" }) do
    it("finds nothing to change in the texts of the mod: " .. language, function()
      local _, texts = markup.read("locale/" .. language .. "/road-to-automation.cfg")
      assert.are.same(texts, format(texts, language))
    end)
  end
end)
