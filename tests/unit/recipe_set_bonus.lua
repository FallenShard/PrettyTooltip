-- A recipe whose item is part of a set: "(2) Set: +10 Shadow Resistance."
-- has a count in parentheses, as a reagent list does, but stays with the set,
-- and the reagents are the line after "Teaches". Plans: Blessed Plate Bracers
-- as the game shows them, from /ptip dump.
return function(test)
    local LINE = { None = 0, ItemName = 1, ItemBinding = 2, NestedBlock = 3, EquipSlot = 4, Blank = 5,
        DisabledLine = 6, UsageRequirement = 7, ItemSpellTriggerLearn = 8, SellPrice = 9 }
    local WHITE, GOLD, GREY = { r = 1, g = 1, b = 1, a = 1 }, { r = 1, g = .82, b = 0, a = 1 }, { r = .5, g = .5, b = .5, a = 1 }
    local GREEN, RED, APPEARANCE = { r = .12, g = 1, b = 0, a = 1 }, { r = 1, g = .13, b = .13, a = 1 },
        { r = .53, g = .67, b = 1, a = 1 }
    -- Each { count, as the game words it, as the panel words it when it differs }.
    local BONUSES = {
        { 2, "+10 Shadow Resistance." },
        { 3, "+20 Strength." },
        { 4, "All party members within 30 yds are blessed, restoring 20 health every 5 sec." },
        { 5, "Improves your chance to hit by 2.0%.", "+2.0% Hit Chance" },
        { 6, "Increases damage done by Holy spells and effects by up to 29.", "+29 Holy Spell Damage Power" },
    }
    local lines = {
        { type = LINE.ItemName, leftText = "Plans: Blessed Plate Bracers", leftColor = GREEN },
        { type = LINE.ItemBinding, leftText = "Binds when picked up", leftColor = WHITE },
        { type = LINE.NestedBlock, leftText = "", tooltipType = 0, tooltipID = 250590 },
        { type = LINE.ItemName, leftText = "\nBlessed Plate Bracers", leftColor = GREEN },
        { type = LINE.ItemBinding, leftText = "Binds when equipped", leftColor = WHITE },
        { type = LINE.EquipSlot, leftText = "Wrist", rightText = "Plate", leftColor = WHITE, rightColor = WHITE },
        { type = LINE.None, leftText = "237 Armor", leftColor = WHITE },
        { type = LINE.None, leftText = "+11 Strength", leftColor = WHITE },
        { type = LINE.None, leftText = "+6 Stamina", leftColor = WHITE },
        { type = LINE.None, leftText = "Equip: Increases damage and healing done by magical spells and effects by up to 4.",
            leftColor = { r = 0, g = 1, b = 0, a = 1 } },
        { type = LINE.Blank, leftText = " ", leftColor = GOLD },
        { type = LINE.None, leftText = "Blessed Plate (0/8)", leftColor = GOLD },
    }
    for _, piece in ipairs({ "Chest", "Helm", "Belt", "Leggings", "Bracers", "Gauntlet", "Boots", "Pauldrons" }) do
        lines[#lines + 1] = { type = LINE.DisabledLine, leftText = "  Blessed Plate " .. piece, leftColor = GREY }
    end
    lines[#lines + 1] = { type = LINE.Blank, leftText = " ", leftColor = GOLD }
    for _, bonus in ipairs(BONUSES) do
        lines[#lines + 1] = { type = LINE.DisabledLine, leftText = "(" .. bonus[1] .. ") Set: " .. bonus[2], leftColor = GREY }
    end
    for _, line in ipairs({
        { type = LINE.Blank, leftText = " ", leftColor = GOLD },
        { type = LINE.UsageRequirement, leftText = "Requires Level 52", leftColor = WHITE },
        { type = LINE.None, leftText = "You haven't collected this appearance", leftColor = APPEARANCE },
        { type = LINE.ItemSpellTriggerLearn, leftText = "Use: Teaches you how to craft Blessed Plate Bracers.",
            leftColor = WHITE },
        { type = LINE.None, leftText = "Thorium Bar (16), Blue Sapphire", leftColor = WHITE },
        { type = LINE.UsageRequirement, leftText = "Requires Blacksmithing (255)", leftColor = RED },
        { type = LINE.SellPrice, leftText = "", price = 4000 },
    }) do lines[#lines + 1] = line end

    local capture = { client = { locale = "enUS" },
        enums = { TooltipDataType = { Item = 0 }, TooltipDataLineType = LINE },
        calls = { UnitLevel = { player = { n = 1, 60 } } },
        data = { type = 0, id = 251442, quality = 2, lines = {} }, lines = {} }
    local shown = 0
    for index, line in ipairs(lines) do
        capture.data.lines[index] = line
        if line.type ~= LINE.NestedBlock and line.type ~= LINE.SellPrice then
            shown = shown + 1
            line.lineIndex = shown
            capture.lines[shown] = { left = { text = line.leftText }, right = line.rightText and { text = line.rightText } }
        end
    end
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
        "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Stats.lua", "Panel/Layout.lua",
        "Panel/Render.lua", "Tooltips/Item.lua" }, capture)
    local model = ns.TooltipTypes[0].read(world.main, capture.data, ns.Game)
    local created = model.created or { setBonuses = {}, extras = {} }

    local bonuses = {}
    for index, bonus in ipairs(created.setBonuses) do
        bonuses[index] = { bonus.pieces or false, ns.util.plainText(bonus.text or ""), bonus.active }
    end
    local expected = {}
    for index, bonus in ipairs(BONUSES) do expected[index] = { bonus[1], bonus[3] or bonus[2], false } end
    test.check("every set bonus stays with the crafted item's set", bonuses, expected)

    local reagents = {}
    for index, reagent in ipairs(model.reagents or {}) do reagents[index] = { reagent.name, reagent.count } end
    test.check("the reagents are the line after Teaches", reagents, { { "Thorium Bar", 16 }, { "Blue Sapphire", 1 } })
    test.check("nothing of the set or the reagents spills into other rows", { #model.extras, #created.extras }, { 0, 0 })
end
