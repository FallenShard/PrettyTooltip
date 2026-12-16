-- Less chance to be dodged or parried reads as the enemy's dodge and parry
-- reduction, or, with its setting, as the character sheet's Expertise.
return function(test)
    local reduces = "Equip: Reduces chance to be Dodged or Parried by 1.0%."
    local capture = {
        enums = { TooltipDataType = { Item = 0, Spell = 1 }, TooltipDataLineType = { None = 0, ItemName = 1 } },
        data = { type = 0, quality = 3, lines = {
            { type = 1, lineIndex = 1, leftText = "Test Weapon" },
            { type = 0, lineIndex = 2, leftText = reduces },
        } },
        lines = { { left = { text = "Test Weapon" } }, { left = { text = reduces } } },
    }
    local ns = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
        "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Stats.lua" }, capture)
    local stats = ns.Stats

    test.check("a reduction by default", stats.rewrite(reduces), { "+1.0% Enemy Dodge/Parry Reduction" })
    test.check("expertise lost, a negative stat",
        stats.rewrite("Equip: Increases chance to be Dodged or Parried by 1.0%."), { "-1.0% Enemy Dodge/Parry Reduction" })
    test.check("the reduction colored as attack",
        select(2, stats.styleStat("+1.0% Enemy Dodge/Parry Reduction", true, false)),
        "|cffFAA365+1.0%|r |cffF7C5A5Enemy Dodge/Parry Reduction|r")
    test.check("as expertise", stats.rewrite(reduces, true), { "+1.0% Expertise" })
    test.check("expertise is read back as a stat", stats.read("+1.0% Expertise").key, "EXPERTISE")
    test.check("a set bonus as expertise", stats.rewriteEffect("Reduces chance to be Dodged or Parried by 2.0%.", true),
        { "+2.0% Expertise" })

    local function shown() return ns.util.uncolored(ns.TooltipData.itemWording(capture.data.lines[2]).display) end
    test.check("off by default", ns.option("itemExpertise"), false)
    test.check("the panel's wording by default", shown():find("Enemy Dodge/Parry Reduction", 1, true) ~= nil, true)
    ns.setOption("itemExpertise", true)
    test.check("turned on, the panel says Expertise", shown():find("+1.0% Expertise", 1, true) ~= nil, true)
    ns.setOption("itemExpertise", nil)
end
