-- A stack's sell price is its total, then the count and one item's price; Per-Item
-- Price turned off leaves the total alone.
return function(test)
    local FILES = { "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
        "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Stats.lua", "Panel/Layout.lua",
        "Panel/Render.lua", "Tooltips/Item.lua" }
    local capture = {
        enums = { TooltipDataType = { Item = 0 }, TooltipDataLineType = { None = 0, ItemName = 1, SellPrice = 11 } },
        data = { type = 0, id = 2589, quality = 1, lines = {
            { type = 1, lineIndex = 1, leftText = "Linen Cloth" },
            { type = 11, price = 200 },
        } },
        lines = { { left = { text = "Linen Cloth" } } },
    }
    local ns, world = test.load(FILES, capture)
    -- Twenty in the stack, at 10 copper each.
    local game = setmetatable({
        itemInfo = function() return { price = 10 } end,
        stackCount = function() return 20 end,
    }, { __index = ns.Game })
    local function price()
        local model = ns.TooltipTypes[0].read(world.main, capture.data, game)
        for _, row in ipairs(model.footerRight) do
            if row.sellPrice then return ns.util.plainText(row.left) end
        end
    end

    test.check("on by default", ns.option("sellPriceEach"), true)
    local each = price()
    test.check("on: the count and one item's price follow the total", each:find("(20 \195\151 ", 1, true) ~= nil, true)
    ns.setOption("sellPriceEach", false)
    local total = price()
    test.check("off: the total alone", total:find("\195\151", 1, true), nil)
    test.check("and it is the total", each:sub(1, #total), total)
end
