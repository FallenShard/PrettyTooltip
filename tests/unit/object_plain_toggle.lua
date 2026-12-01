-- Name-Only Objects off: an object that is only its name, as a mailbox or a
-- sign, is not read, so the game's own tooltip shows; others still are.
return function(test)
    local OBJECT = 33
    local FILES = { "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
        "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Panel/Layout.lua", "Panel/Render.lua",
        "Tooltips/Object.lua" }
    local function read(lines)
        local capture = { enums = { TooltipDataType = { Item = 0, Object = OBJECT } },
            data = { type = OBJECT, id = 1, lines = {} }, lines = {} }
        for index, text in ipairs(lines) do
            capture.data.lines[index] = { type = 0, lineIndex = index, leftText = text }
            capture.lines[index] = { left = { text = text } }
        end
        local ns, world = test.load(FILES, capture)
        return ns, function() return ns.TooltipTypes[OBJECT].read(world.main, capture.data, ns.Game) end
    end

    local ns, mailbox = read({ "Mailbox" })
    test.check("on by default", ns.option("plainObjects"), true)
    test.check("on: a mailbox gets a panel", mailbox() ~= nil, true)
    ns.setOption("plainObjects", false)
    test.check("off: a mailbox keeps the game's tooltip", mailbox(), nil)

    local otherNs, sign = read({ "Stormwind Trade District", "Some other line" })
    otherNs.setOption("plainObjects", false)
    test.check("off: an object with more than a name still gets a panel", sign() ~= nil, true)
end
