-- Appearance Collection: off by default, only the game's own "You haven't
-- collected this appearance" shows, in its light blue. On, an item the game
-- says nothing about is looked up and says whether its appearance is collected.
return function(test)
    local FILES = { "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
        "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Stats.lua", "Panel/Layout.lua",
        "Panel/Render.lua", "Tooltips/Item.lua" }
    local BLUE = { .53, .67, 1 }

    local function load(lines)
        local capture = {
            enums = { TooltipDataType = { Item = 0 }, TooltipDataLineType = { None = 0, ItemName = 1, EquipSlot = 2 } },
            data = { type = 0, id = 2000, quality = 3, lines = {} }, lines = {},
        }
        for index, line in ipairs(lines) do
            capture.data.lines[index] = { type = index == 1 and 1 or (line[2] and 2 or 0), lineIndex = index,
                leftText = line[1], rightText = line[2], leftColor = line.color }
            capture.lines[index] = { left = { text = line[1] }, right = line[2] and { text = line[2] } }
        end
        local ns, world = test.load(FILES, capture)
        local asked = 0
        local status
        local game = setmetatable({ appearanceStatus = function()
            asked = asked + 1
            return status
        end }, { __index = ns.Game })
        local function read(answer)
            status, asked = answer, 0
            return ns.TooltipTypes[0].read(world.main, capture.data, game), asked
        end
        return ns, read
    end
    local function appearanceRow(model)
        for _, row in ipairs(model.footerLeft) do
            if row.left:find("appearance", 1, true) then return row end
        end
    end
    local function rounded(color)
        if not color then return end
        return { math.floor(color[1] * 100 + .5) / 100, math.floor(color[2] * 100 + .5) / 100,
            math.floor(color[3] * 100 + .5) / 100 }
    end

    local ns, read = load({ { "Test Mantle" }, { "Shoulder", "Cloth" } })
    test.check("off by default", ns.option("appearanceStatus"), false)
    local model, asked = read("collected")
    test.check("off: the collection is not asked", { asked, appearanceRow(model) }, { 0, nil })

    ns.setOption("appearanceStatus", true)
    model = read("collected")
    local row = appearanceRow(model)
    test.check("on: a collected appearance says so, muted",
        { row and row.left, row and rounded(row.color) }, { "You've collected this appearance", rounded(ns.Palette.roles.caption) })
    model = read("otherSource")
    row = appearanceRow(model)
    test.check("on: one collected from another item says so, in the game's blue",
        { row and row.left, row and rounded(row.color) },
        { "You've collected this appearance, but not from this item", BLUE })
    model = read("missing")
    row = appearanceRow(model)
    test.check("on: a missing one the game left out gets the game's own line",
        { row and row.left, row and rounded(row.color) }, { TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN, BLUE })
    model = read(nil)
    test.check("on: an item without an appearance adds nothing", appearanceRow(model), nil)

    local gameNs, gameRead = load({ { "Test Mantle" }, { "Shoulder", "Cloth" },
        { TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN, color = { r = .53, g = .67, b = 1 } } })
    model, asked = gameRead("collected")
    row = appearanceRow(model)
    test.check("off: the game's own line keeps its blue",
        { row and row.left, row and rounded(row.color) }, { TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN, BLUE })
    gameNs.setOption("appearanceStatus", true)
    model, asked = gameRead("collected")
    local rows = 0
    for _, footer in ipairs(model.footerLeft) do
        if footer.left:find("appearance", 1, true) then rows = rows + 1 end
    end
    test.check("on: the game's own line is kept, and nothing asked", { asked, rows }, { 0, 1 })
end
