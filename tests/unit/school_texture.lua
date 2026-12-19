-- A spell panel shows its school's element behind it, as an item panel its armor's material.
return function(test)
    local SPELL = 1
    local ns = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Schools.lua",
        "Panel/Layout.lua", "Panel/Render.lua", "Tooltips/Spell.lua" },
        { enums = { TooltipDataType = { Item = 0, Spell = SPELL } } })
    local function spell(name, description)
        return { name = name, rank = "Rank 1", icon = 135812, cast = { "3 sec", "Cast" }, cells = { { "3 sec", "Cast" } },
            details = {}, requirements = {}, description = { description }, extras = {} }
    end
    local anchor = CreateFrame("Frame", nil, UIParent)
    local function draw(name, description)
        local panel = ns.ui.renderPreview(anchor, spell(name, description), SPELL)
        local material = panel.material
        return material and material:IsShown() and material._texture or nil, material and material._color
    end

    local texture, color = draw("Frostbolt", "Launches a bolt of frost at the enemy, causing 20 Frost damage.")
    test.check("a frost spell shows frost", texture and texture:match("school%-frost%.png$") ~= nil, true)
    test.check("at the default opacity", color and color[4], .5)
    local frost = ns.Palette.schools.Frost
    test.check("tinted by the school's color", color and { color[1], color[2], color[3] }, { frost[1], frost[2], frost[3] })
    texture = draw("Shadow Bolt", "Sends a shadowy bolt at the enemy, causing 13 Shadow damage.")
    test.check("a shadow spell shows shadow", texture and texture:match("school%-shadow%.png$") ~= nil, true)
    test.check("a dual school shows none", draw("Frostfire Bolt", "Deals 40 Frostfire damage."), nil)
    test.check("a spell without a school shows none", draw("Hearthstone", "Returns you home."), nil)

    ns.setOption("schoolTextureAlpha", .25)
    texture, color = draw("Fireball", "Hurls a fiery ball that causes 20 Fire damage.")
    test.check("the opacity follows the setting", color and color[4], .25)
    ns.setOption("schoolColorFire", { 0, 1, 0 })
    texture, color = draw("Fireball", "Hurls a fiery ball that causes 20 Fire damage.")
    test.check("a changed school color tints it", color and { color[1], color[2], color[3] }, { 0, 1, 0 })
    ns.setOption("schoolColorFire", nil)
    ns.setOption("schoolTexture", false)
    test.check("off shows none", draw("Fireball", "Hurls a fiery ball that causes 20 Fire damage."), nil)
end
