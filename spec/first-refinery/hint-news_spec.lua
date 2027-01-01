local hint_news = require("lib.first-refinery.hint-news")

describe("hint_news.is_news", function()
  it("is silent about a hint that comes along with its goal", function()
    assert.is_false(hint_news.is_news(nil, "research"))
  end)

  it("tells about a hint that is added later", function()
    assert.is_true(hint_news.is_news({}, "bricks"))
    assert.is_true(hint_news.is_news({ ["gas-outlet"] = true }, "gas-full"))
  end)

  it("is silent about a hint that comes back", function()
    assert.is_false(hint_news.is_news({ ["gas-full"] = true }, "gas-full"))
  end)

  it("is silent without a hint", function()
    assert.is_false(hint_news.is_news(nil, nil))
    assert.is_false(hint_news.is_news({}, nil))
  end)
end)
