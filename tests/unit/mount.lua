-- A mount's tooltip nests the spell that summons it, and is drawn as that
-- spell's panel. Cerulean Prideclaw and Swift White Steed as the game shows
-- them, from /ptip dump.
return function(test)
    local SPELL, MOUNT = 1, 10
    local LINE = { None = 0, NestedBlock = 3, SpellName = 13, SpellDescription = 34 }
    local GOLD, WHITE, GREY = { r = 1, g = .82, b = 0, a = 1 }, { r = 1, g = 1, b = 1, a = 1 },
        { r = .5, g = .5, b = .5, a = 1 }

    local function read(id, spellID, name, description)
        local shown = { name, "3 sec cast", description }
        local capture = {
            enums = { TooltipDataType = { Item = 0, Spell = SPELL, Mount = MOUNT }, TooltipDataLineType = LINE },
            data = { type = MOUNT, id = id, lines = {
                { type = LINE.NestedBlock, lineIndex = 0, leftText = "", leftColor = GOLD, tooltipID = spellID,
                    tooltipType = SPELL },
                { type = LINE.SpellName, lineIndex = 1, leftText = name, leftColor = WHITE, rightText = "",
                    rightColor = GREY },
                { type = LINE.None, lineIndex = 1, leftText = "", leftColor = WHITE, rightText = "", rightColor = WHITE },
                { type = LINE.None, lineIndex = 2, leftText = "3 sec cast", leftColor = WHITE },
                { type = LINE.SpellDescription, lineIndex = 3, leftText = description, leftColor = GOLD },
            } },
            lines = {},
        }
        for index, text in ipairs(shown) do capture.lines[index] = { left = { text = text } } end
        local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua",
            "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua",
            "Panel/Layout.lua", "Panel/Render.lua", "Tooltips/Spell.lua", "Tooltips/Collection.lua" }, capture)
        local tooltipType = ns.TooltipTypes[MOUNT]
        return tooltipType.read(world.main, capture.data, ns.Game), tooltipType.key(world.main, capture.data), ns
    end

    local model, key, ns = read(3111, 1309208, "Cerulean Prideclaw", "Summons and dismisses a rideable prideclaw.")
    test.check("a mount reads as its summon spell, badged", {
        model.name, model.spellID, model.cast, model.description, model.tags, #model.extras, key,
    }, {
        "Cerulean Prideclaw", 1309208, { "3 sec", "Cast" }, { "Summons and dismisses a rideable prideclaw." },
        { { "Mount" } }, 0, 1309208,
    })

    test.check("a mount's panel draws", pcall(ns.ui.renderPreview, CreateFrame("Frame", nil, UIParent), model, MOUNT),
        true)

    model = read(92, 23228, "Swift White Steed",
        "Summons and dismisses a rideable Swift White Steed.  This is a very fast mount.")
    test.check("another mount, from the mount journal", { model.name, model.spellID, model.description }, {
        "Swift White Steed", 23228, { "Summons and dismisses a rideable Swift White Steed.  This is a very fast mount." },
    })
end
