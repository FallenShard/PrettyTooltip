-- Durability is the game's own line, its numbers colored from red when broken
-- through yellow at half to green when whole. Show Durability as Icon puts a
-- steel anvil in place of the word.
return function(test)
    local FILES = { "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
        "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Stats.lua", "Panel/Layout.lua",
        "Panel/Render.lua", "Tooltips/Item.lua" }
    local ns = test.load(FILES, { enums = { TooltipDataType = { Item = 0 } } })
    local function drawn(current, maximum)
        local model = ns.ui.itemModel({ name = "Test Helm", quality = 2,
            footerLeft = { { left = "", durability = { current, maximum } } } })
        local panel = ns.ui.renderPreview(CreateFrame("Frame", nil, UIParent), model, 0)
        for _, font in ipairs(panel.pool) do
            local text = font:IsShown() and font:GetText() or ""
            if text:find(" / " .. maximum, 1, true) then return text end
        end
    end
    test.check("off by default", ns.option("durabilityAsIcon"), false)
    test.check("whole is green", drawn(100, 100), "Durability |cff73CC66100 / 100|r")
    test.check("half is yellow", drawn(50, 100), "Durability |cffF2C24D50 / 100|r")
    test.check("broken is red", drawn(0, 100), "Durability |cffFF57470 / 100|r")
    test.check("a quarter is between red and yellow", drawn(25, 100), "Durability |cffF98C4A25 / 100|r")
    ns.setOption("durabilityAsIcon", true)
    test.check("on: an anvil in place of the word", drawn(50, 100),
        "|TInterface\\AddOns\\PrettyTooltip\\art\\marker-anvil:11:11:0:-1:32:32:0:32:0:32:200:210:225|t "
            .. "|cffF2C24D50 / 100|r")
end
