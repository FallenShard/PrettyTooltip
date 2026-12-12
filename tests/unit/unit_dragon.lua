-- Elite, rare, and boss NPCs show the target frame's dragon, unless it is
-- turned off; their badges stay either way.
return function(test)
    local UNIT = 2
    local ns = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua",
        "Panel/Layout.lua", "Panel/Render.lua", "Tooltips/Unit.lua" },
        { enums = { TooltipDataType = { Item = 0, Unit = UNIT } } })
    local model = ns.ui.unitModel({ name = "Defias Pillager", level = 15, creature = "Humanoid",
        classification = "elite", reaction = 2, iconPath = "Interface\\Icons\\INV_Misc_Head_Human_01", quests = {} })
    local anchor = CreateFrame("Frame", nil, UIParent)
    local function dragon()
        local panel = ns.ui.renderPreview(anchor, model, UNIT)
        return panel.watermark ~= nil and panel.watermark:IsShown()
    end
    test.check("an elite shows its dragon", dragon(), true)
    ns.setOption("unitDragon", false)
    test.check("turned off, it shows none", dragon(), false)
    ns.setOption("unitDragon", nil)
    test.check("on by default", dragon(), true)
end
