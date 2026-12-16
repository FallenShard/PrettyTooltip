-- A trainer's recipe nests the item it crafts; that item's binding shows in its
-- subtitle, as a vendor's recipe shows it. Lines as the trainer candle capture
-- (herbalism-candle-trainer) lays them out, for a leatherworking recipe.
return function(test)
    local SPELL, ITEM = 1, 0
    local LINE = test.enums.TooltipDataLineType
    local WHITE = { r = 1, g = 1, b = 1, a = 1 }
    local function load(binding)
        local lines = {
            { type = LINE.SpellName, leftText = "Leatherworking: Embossed Leather Gloves" },
            { type = LINE.None, leftText = "Reagents: Light Leather (3), Coarse Thread" },
            { type = LINE.SpellDescription, leftText = "Craft Embossed Leather Gloves." },
            { type = LINE.NestedBlock, leftText = "", tooltipType = ITEM, tooltipID = 4239 },
            { type = LINE.ItemName, leftText = "\nEmbossed Leather Gloves", quality = 1 },
            { type = LINE.ItemBinding, leftText = binding },
            { type = LINE.EquipSlot, leftText = "Hands", rightText = "Leather" },
            { type = LINE.None, leftText = "22 Armor" },
        }
        if not binding then table.remove(lines, 6) end
        local capture = { enums = { TooltipDataType = { Item = ITEM, Spell = SPELL }, TooltipDataLineType = LINE },
            data = { type = SPELL, id = 3756, lines = {} }, lines = {} }
        for index, line in ipairs(lines) do
            line.lineIndex, line.leftColor = index, WHITE
            capture.data.lines[index] = line
            capture.lines[index] = { left = { text = line.leftText }, right = line.rightText and { text = line.rightText } }
        end
        local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
            "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Stats.lua", "Panel/Layout.lua",
            "Panel/Render.lua", "Tooltips/Item.lua", "Tooltips/Spell.lua" }, capture)
        return ns.TooltipTypes[SPELL].read(world.main, capture.data, ns.Game), ns
    end

    local model, ns = load("Binds when equipped")
    test.check("a trainer recipe's crafted item names its binding",
        { model.created and model.created.name, model.created and model.created.binding },
        { "Embossed Leather Gloves", "Binds when equipped" })
    test.check("its panel draws", pcall(ns.ui.renderPreview, CreateFrame("Frame", nil, UIParent), model, SPELL), true)
    model = load(nil)
    test.check("an unbound crafted item names none", { model.created.name, model.created.binding },
        { "Embossed Leather Gloves", nil })
end
