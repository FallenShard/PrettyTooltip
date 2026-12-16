-- A toy's tooltip is its item's lines under toy line types, drawn as the
-- item's panel. Piccolo of the Flaming Fire as the game shows it, from /ptip dump.
return function(test)
    local ITEM, TOY = 0, 19
    local LINE = { None = 0, ItemName = 22, UsageRequirement = 43, ItemSpellTriggerOnUse = 44, ToyName = 24,
        ToyEffect = 26 }
    local EPIC, GREEN, WHITE = { r = 0, g = .44, b = .87, a = 1 }, { r = 0, g = 1, b = 0, a = 1 },
        { r = 1, g = 1, b = 1, a = 1 }
    local EFFECT = "Use: Causes nearby players to dance. (1 |4Min:Min; Cooldown)"
    local lines = {
        { type = LINE.ToyName, lineIndex = 1, leftText = "Piccolo of the Flaming Fire", leftColor = EPIC },
        { type = LINE.ToyEffect, lineIndex = 2, leftText = EFFECT, leftColor = GREEN },
        { type = LINE.UsageRequirement, lineIndex = 3, leftText = "Requires Level 53", leftColor = WHITE },
    }
    local capture = {
        client = { locale = "enUS" },
        enums = { TooltipDataType = { Item = ITEM, Spell = 1, Toy = TOY }, TooltipDataLineType = LINE },
        calls = { UnitLevel = { player = { n = 1, 60 } } },
        data = { type = TOY, id = 13379, lines = lines },
        lines = { { left = { text = lines[1].leftText } }, { left = { text = EFFECT } },
            { left = { text = lines[3].leftText } } },
    }
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Stats.lua",
        "Panel/Layout.lua", "Panel/Render.lua", "Tooltips/Spell.lua", "Tooltips/Item.lua",
        "Tooltips/Collection.lua" }, capture)
    local tooltipType = ns.TooltipTypes[TOY]
    local model = tooltipType.read(world.main, capture.data, ns.Game)
    local effect = model.effects[1] or {}
    test.check("a toy reads as its item, badged", {
        model.name, model.slot, effect.left, effect.use, model.levelRequirement and model.levelRequirement.text,
        #model.extras, tooltipType.key(world.main, capture.data),
    }, {
        "Piccolo of the Flaming Fire", "Toy", "Causes nearby players to dance. (1 |4Min:Min; Cooldown)", true,
        "Requires Level 53", 0, 13379,
    })
    test.check("the game's lines keep their toy types", lines[1].type, LINE.ToyName)
    test.check("a toy's panel draws", pcall(ns.ui.renderPreview, CreateFrame("Frame", nil, UIParent), model, TOY), true)
end
