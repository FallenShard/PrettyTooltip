-- Holy Shock has a range for each side, a line each, the first with only a
-- right side: one range cell holds both, named by the game's words, and the
-- emptied line leaves no row. Rank 4 on the action bar, from /ptip dump.
return function(test)
    local SPELL, NAME, DESCRIPTION = 1, 13, 34

    local function read(locale, lines)
        local capture = { client = { locale = locale },
            enums = { TooltipDataType = { Item = 0, Spell = SPELL }, TooltipDataLineType = { None = 0, SpellName = NAME,
                SpellDescription = DESCRIPTION } },
            data = { type = SPELL, id = 20930, lines = {} }, lines = {} }
        for index, line in ipairs(lines) do
            capture.data.lines[index] = { type = index == 1 and NAME or index == #lines and DESCRIPTION or 0,
                lineIndex = index, leftText = line[1], rightText = line[2] }
            capture.lines[index] = { left = { text = line[1] }, right = line[2] and { text = line[2] } }
        end
        local files = { "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
            "Locale/English.lua" }
        if locale ~= "enUS" then files[#files + 1] = "Locale/" .. locale .. ".lua" end
        for _, file in ipairs({ "Game/Game.lua", "Game/TooltipData.lua", "Panel/Layout.lua", "Panel/Render.lua",
            "Tooltips/Spell.lua" }) do files[#files + 1] = file end
        local ns, world = test.load(files, capture)
        return ns.TooltipTypes[SPELL].read(world.main, capture.data, ns.Game), ns
    end

    local model, ns = read("enUS", {
        { "Holy Shock", "Rank 4" },
        { "   ", "Enemy: 20 yd range" },
        { "292 Mana", "Friendly: 40 yd range" },
        { "Instant", "10 sec cooldown" },
        { "Blasts the target with Holy energy, causing 441 to 470 Holy damage to an enemy, or 719 to 753 healing"
            .. " to an ally." },
    })
    test.check("both ranges in one cell", { model.range, model.cost, model.cooldown, #model.cells, #model.extras,
        #model.details }, {
        { "20 / 40 yd", "Enemy / Friendly" }, { "292", "Mana" }, { "10 sec", "Cooldown" }, 4, 0, 0,
    })
    test.check("its panel draws", pcall(ns.ui.renderPreview, CreateFrame("Frame", nil, UIParent), model, SPELL), true)

    model = read("enUS", { { "Flash of Light", "Rank 6" }, { "140 Mana", "40 yd range" }, { "1.5 sec cast" },
        { "Heals a friendly target for 343 to 386." } })
    test.check("a single range keeps its caption", model.range, { "40 yd", "Range" })

    -- Russian puts the side inside the wording: "Дальность действия (%1$s): %2$s м".
    model = read("ruRU", {
        { "Шок небес", "Уровень 4" },
        { "   ", "Дальность действия (Противник): 20 м" },
        { "Мана: 292", "Дальность действия (Союзник): 40 м" },
        { "Мгновенное", "Восстановление: 10 сек." },
        { "Поражает цель энергией Света." },
    })
    test.check("Russian: both ranges, by the game's words", { model.range[2], #model.extras },
        { "Противник / Союзник", 0 })
end
