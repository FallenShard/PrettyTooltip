-- Guild Rank puts a player's rank before their guild, "Member of <Guild>",
-- worded in the client's language; it is off by default.
return function(test)
    local function load(locale)
        local files = { "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
            "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Panel/Layout.lua", "Panel/Render.lua",
            "Tooltips/Unit.lua" }
        if locale then table.insert(files, 6, "Locale/" .. locale .. ".lua") end
        return test.load(files, { client = locale and { locale = locale },
            enums = { TooltipDataType = { Item = 0, Unit = 2 }, TooltipDataLineType = { None = 0 } } })
    end
    local function guildLine(ns, fields)
        local model = { name = "Zul'jin", isPlayer = true, level = 80, race = "Troll", className = "Shaman",
            classFile = "SHAMAN", classID = 7, guild = "Dawnbreakers", guildRank = "Member", extras = {} }
        for key, value in pairs(fields or {}) do model[key] = value end
        local panel = ns.ui.renderPreview(CreateFrame("Frame", nil, UIParent), ns.ui.unitModel(model), 2)
        for _, font in ipairs(panel.pool) do
            local text = font._shown and font._text and ns.util.plainText(font._text)
            if text and text:find("Dawnbreakers", 1, true) then return text end
        end
    end

    local ns = load()
    test.check("off by default", ns.option("unitGuildRank"), false)
    test.check("off: the guild alone", guildLine(ns), "<Dawnbreakers>")
    ns.setOption("unitGuildRank", true)
    test.check("on: the rank before the guild", guildLine(ns), "Member of <Dawnbreakers>")
    test.check("a player without a rank shows the guild alone", guildLine(ns, { guildRank = "" }), "<Dawnbreakers>")

    local zh = load("zhCN")
    zh.setOption("unitGuildRank", true)
    test.check("Chinese names the guild first", guildLine(zh), "<Dawnbreakers>的Member")
end
