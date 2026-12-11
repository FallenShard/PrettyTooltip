-- A companion pet's tooltip is its summon spell's lines, with no spell id, and
-- is drawn as a spell panel with the pet's journal icon. Cockatiel as the pet
-- journal shows it, from /ptip dump.
return function(test)
    local COMPANION = 9
    local LINE = { None = 0, NestedBlock = 3, SpellName = 13, SpellDescription = 34 }
    local GOLD, WHITE = { r = 1, g = .82, b = 0, a = 1 }, { r = 1, g = 1, b = 1, a = 1 }
    local PET_ID = "BattlePet-0-000000000001"
    local lines = {
        { type = LINE.None, lineIndex = 1, leftText = "Cockatiel", leftColor = WHITE },
        { type = LINE.None, lineIndex = 2, leftText = "Instant", leftColor = WHITE },
        { type = LINE.None, lineIndex = 3, leftText = "Summons and dismisses your Cockatiel.", leftColor = GOLD,
            wrapText = true },
    }
    local capture = {
        enums = { TooltipDataType = { Item = 0, Spell = 1, Mount = 10, CompanionPet = COMPANION },
            TooltipDataLineType = LINE },
        calls = { ["C_PetJournal.GetPetInfoByPetID"] = {
            [PET_ID] = { n = 10, 7390, nil, 1, 0, 0, 5207, false, "Cockatiel", 136050, 6 },
        } },
        data = { type = COMPANION, dataInstanceID = 78702, lines = lines },
        lines = {},
    }
    for index, line in ipairs(lines) do capture.lines[index] = { left = { text = line.leftText } } end
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua",
        "Panel/Layout.lua", "Panel/Render.lua", "Tooltips/Spell.lua", "Tooltips/Collection.lua" }, capture)
    local listButton = CreateFrame("Button", nil, UIParent)
    listButton.petID = PET_ID
    local dragButton = CreateFrame("Button", nil, listButton)
    world.main.GetOwner = function() return dragButton end

    local tooltipType = ns.TooltipTypes[COMPANION]
    local model = tooltipType.read(world.main, capture.data, ns.Game)
    test.check("a companion pet reads as its summon spell, badged", {
        model.name, model.cast, model.description, model.tags, model.icon, #model.extras,
        tooltipType.key(world.main, capture.data),
    }, {
        "Cockatiel", { "Instant", "Cast" }, { "Summons and dismisses your Cockatiel." }, { { "Pet" } }, 136050, 0,
        "Cockatiel",
    })
    test.check("a companion pet's panel draws",
        pcall(ns.ui.renderPreview, CreateFrame("Frame", nil, UIParent), model, COMPANION), true)

    world.main.GetOwner = function() return UIParent end
    model = tooltipType.read(world.main, capture.data, ns.Game)
    test.check("a pet shown away from the journal has no icon", { model.name, model.icon }, { "Cockatiel", nil })
end
