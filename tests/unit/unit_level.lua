-- A unit's level goes on a plate under its portrait; with the plate off, or no
-- portrait, it stays in the info line.
return function(test)
    local UNIT = 2
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua",
        "Panel/Layout.lua", "Panel/Render.lua", "Tooltips/Unit.lua" },
        { enums = { TooltipDataType = { Item = 0, Unit = UNIT } } })
    local model = ns.ui.unitModel({ name = "Thrall", isPlayer = true, level = 60, race = "Orc",
        className = "Shaman", classFile = "SHAMAN", iconPath = "Interface\\Icons\\Spell_Nature_BloodLust",
        quests = {} })
    local anchor = CreateFrame("Frame", nil, UIParent)
    local function drawn()
        local panel = ns.ui.renderPreview(anchor, model, UNIT)
        local info
        for _, font in ipairs(panel.pool) do
            if font._shown and (font._text or ""):find("Orc Shaman", 1, true) then info = font._text end
        end
        return { plate = panel.badge._shown and panel.badgeText._text or false, info = info }
    end

    test.check("the level is on the plate", drawn(), { plate = "60", info = "Orc Shaman" })
    ns.setOption("unitLevelBadge", false)
    test.check("with the plate off, the info line has it", drawn(), { plate = false, info = "Level 60 Orc Shaman" })
    ns.setOption("unitLevelBadge", true)
    ns.setOption("iconUnits", false)
    test.check("without a portrait, the info line has it", drawn(), { plate = false, info = "Level 60 Orc Shaman" })
    ns.setOption("iconUnits", true)
    model.level = -1
    test.check("a skull level shows as ??", drawn().plate, "??")

    -- The color follows the game's target frame, not the ranges of quests.
    local secret = world.secret
    local attackable, difficulty = true, 1
    local colors = { [0] = { r = .5, g = .5, b = .5 }, { r = .25, g = .75, b = .25 }, { r = 1, g = .82, b = 0 } }
    UnitCanAttack = function(unit, target) return unit == "player" and target == "mouseover" and attackable end
    C_PlayerInfo = { GetContentDifficultyCreatureForPlayer = function() return difficulty end }
    GetDifficultyColor = function(value) return colors[value] end
    local color = ns.Game.unitLevelColor
    test.check("an attackable unit has its difficulty's color", color("mouseover"), { .25, .75, .25 })
    difficulty = 0
    test.check("a trivial unit is gray", color("mouseover"), { .5, .5, .5 })
    difficulty = secret
    test.check("a hidden difficulty has no color", color("mouseover"), nil)
    attackable = secret
    test.check("a hidden attackability has no color", color("mouseover"), nil)
    test.check("a hidden unit has no color", color(secret), nil)
    attackable, difficulty = false, 1
    test.check("a unit the player cannot attack is gold", color("mouseover"), { 1, .82, 0 })
    C_PlayerInfo, attackable = nil, true
    test.check("a client without the difficulty has no color", color("mouseover"), nil)

    GetQuestDifficultyColor = function() return { r = 1, g = .82, b = 0 } end
    model.level, model.levelColor = 13, { .25, .75, .25 }
    local function plateGreen()
        local panel = ns.ui.renderPreview(anchor, model, UNIT)
        local r, g = panel.badge:GetVertexColor()
        return g > r
    end
    test.check("the plate takes the unit's own color", plateGreen(), true)
    model.levelColor = nil
    test.check("without one, the plate takes the quest color", plateGreen(), false)
end
