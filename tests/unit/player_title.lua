-- Player Titles off shows a player's name without their title, before or
-- after it, keeping the realm the name line writes.
return function(test)
    local ns = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
        "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Panel/Layout.lua", "Panel/Render.lua",
        "Tooltips/Unit.lua" }, { enums = { TooltipDataType = { Item = 0, Unit = 2 }, TooltipDataLineType = { None = 0 } } })
    local function nameLine(name, plainName, realm, isPlayer)
        local model = ns.ui.unitModel({ name = name, plainName = plainName, realm = realm,
            isPlayer = isPlayer ~= false, level = 60, race = "Human", className = "Warrior", classFile = "WARRIOR",
            creature = isPlayer == false and "Humanoid" or nil, reaction = 4, extras = {} })
        local panel = ns.ui.renderPreview(CreateFrame("Frame", nil, UIParent), model, 2)
        for _, font in ipairs(panel.pool) do
            local text = font._shown and font._text and ns.util.plainText(font._text)
            if text and text:find((plainName or name):upper(), 1, true) then return text end
        end
    end
    -- The name style is upper case by default.
    local function check(label, got, want) test.check(label, got, want:upper()) end

    test.check("on by default", ns.option("unitPlayerTitle"), true)
    check("on: the title shows", nameLine("Somebody the Explorer", "Somebody"), "Somebody the Explorer")
    ns.setOption("unitPlayerTitle", false)
    check("a title after the name", nameLine("Somebody the Explorer", "Somebody"), "Somebody")
    check("a title before the name", nameLine("Private Somebody", "Somebody"), "Somebody")
    check("a title with a comma", nameLine("Somebody, Hand of A'dal", "Somebody"), "Somebody")
    check("not inside a title's word", nameLine("Sergeant Ser", "Ser"), "Ser")
    check("Forever's realm after the name", nameLine("Somebody Lollo", "Somebody", "Lollo"), "Somebody Lollo")
    check("a realm after a title", nameLine("Private Somebody-ArgentDawn", "Somebody", "Argent Dawn"),
        "Somebody-ArgentDawn")
    check("a realm after a suffix title", nameLine("Somebody the Explorer-Lollo", "Somebody", "Lollo"),
        "Somebody-Lollo")
    check("a connected realm", nameLine("Somebody the Explorer (*)", "Somebody"), "Somebody (*)")
    check("a Chinese title", nameLine("探索者某人", "某人"), "某人")
    check("without a plain name, the line", nameLine("Somebody the Explorer"), "Somebody the Explorer")
    check("NPCs keep their name", nameLine("Captain Somebody", "Somebody", nil, false), "Captain Somebody")
end
