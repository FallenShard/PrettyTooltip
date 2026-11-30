-- The item's rarity, in the game's own word, ends its subtitle while the
-- setting is on: "Plate · Chest · Epic". It is off by default.
return function(test)
    local FILES = { "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
        "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Stats.lua", "Panel/Layout.lua",
        "Panel/Render.lua", "Tooltips/Item.lua" }

    local function item(quality, lines)
        local capture = {
            enums = { TooltipDataType = { Item = 0 }, TooltipDataLineType = { None = 0, ItemName = 1, EquipSlot = 2 } },
            data = { type = 0, id = 2000, quality = quality, lines = {} }, lines = {},
        }
        for index, line in ipairs(lines) do
            capture.data.lines[index] = { type = index == 1 and 1 or (line[2] and 2 or 0), lineIndex = index,
                leftText = line[1], rightText = line[2] }
            capture.lines[index] = { left = { text = line[1] }, right = line[2] and { text = line[2] } }
        end
        local ns, world = test.load(FILES, capture)
        return ns.TooltipTypes[0].read(world.main, capture.data, ns.Game), ns
    end
    local function drawn(ns, model, word)
        local panel = ns.ui.renderPreview(CreateFrame("Frame", nil, UIParent), model, 0)
        for _, font in ipairs(panel.pool) do
            local text = font:IsShown() and font:GetText() or ""
            if ns.util.uncolored(text):find(word, 1, true) then return text end
        end
    end

    ITEM_QUALITY2_DESC, ITEM_QUALITY4_DESC = "Uncommon", "Epic"
    local axe, ns = item(4, { { "Test Axe" }, { "Two-Hand", "Axe" } })
    test.check("off by default", ns.option("itemRarity"), false)
    test.check("off: the subtitle is the type and slot", drawn(ns, axe, "Two-Hand"), "Axe \194\183 Two-Hand")
    ns.setOption("itemRarity", true)
    test.check("on: the rarity follows them", drawn(ns, axe, "Two-Hand"), "Axe \194\183 Two-Hand \194\183 Epic")
    -- Each item is read in a world of its own, with the settings at their defaults.
    local belt, beltNs = item(2, { { "Test Belt" }, { "Waist", "Mail" } })
    beltNs.setOption("itemRarity", true)
    beltNs.setOption("armorColors", true)
    belt.armorClass = "Mail"
    test.check("after a colored armor type", drawn(beltNs, belt, "Waist"),
        "|cff5EBFADMail|r \194\183 Waist \194\183 Uncommon")

    local plain, plainNs = item(4, { { "Test Stone" } })
    plainNs.setOption("itemRarity", true)
    test.check("an item without a subtitle gets none", drawn(plainNs, plain, "Epic"), nil)
    local unnamed, unnamedNs = item(6, { { "Test Relic" }, { "Neck" } })
    unnamedNs.setOption("itemRarity", true)
    test.check("a rarity the game has no word for adds nothing", drawn(unnamedNs, unnamed, "Neck"), "Neck")
    rawset(_G, "ITEM_QUALITY2_DESC", nil)
    rawset(_G, "ITEM_QUALITY4_DESC", nil)
end
