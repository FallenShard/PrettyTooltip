-- An item or spell drawn again keeps its styles: building them asks every
-- setting of every part, and fonts of LibSharedMedia. They are built again
-- when a setting changes, when another addon changes the game's tooltip font,
-- and when LibSharedMedia appears or registers a font.
return function(test)
    local FILES = { "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Locale/Locale.lua",
        "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Data/Stats.lua", "Panel/Layout.lua",
        "Panel/Render.lua", "Tooltips/Item.lua" }
    local capture = {
        enums = { TooltipDataType = { Item = 0 }, TooltipDataLineType = { None = 0, ItemName = 1 } },
        data = { type = 0, id = 2000, quality = 2, lines = { { type = 1, lineIndex = 1, leftText = "Test Ring" } } },
        lines = { { left = { text = "Test Ring" } } },
    }
    local ns, world = test.load(FILES, capture)
    local model = ns.TooltipTypes[0].read(world.main, capture.data, ns.Game)
    local style, built = ns.style, 0
    ns.style = function(...)
        built = built + 1
        return style(...)
    end
    local anchor = CreateFrame("Frame", nil, UIParent)
    local function draw()
        local before = built
        ns.ui.renderPreview(anchor, model, 0)
        return built - before
    end
    local function title()
        local panel = ns.ui.renderPreview(anchor, model, 0)
        for _, hit in ipairs(panel.hits) do
            if hit.key == "title" then return (hit.region:GetFont()) end
        end
    end

    test.check("the first draw builds the styles", draw() > 0, true)
    test.check("drawing again keeps them", draw(), 0)
    ns.setOption("fontScale", 1.1)
    test.check("a setting builds them again", draw() > 0, true)

    ns.setOption("titleFont", nil)
    draw()
    GameTooltipHeaderText:SetFont("Fonts\\MORPHEUS.TTF", 14, "")
    test.check("another addon's change to the game's tooltip font is drawn", title(), "Fonts\\MORPHEUS.TTF")

    -- LibSharedMedia, loaded by another addon after the first draws.
    local fonts, registered = {}, {}
    local media = {
        IsValid = function(_, kind, name) return kind == "font" and fonts[name] ~= nil end,
        Fetch = function(_, _, name) return fonts[name] end,
        List = function() return {} end,
        RegisterCallback = function(_, event, callback) registered[event] = callback end,
    }
    LibStub = { GetLibrary = function(_, name) return name == "LibSharedMedia-3.0" and media or nil end }
    test.check("LibSharedMedia appearing builds them again", draw() > 0, true)
    test.check("and they are kept after that", draw(), 0)
    ns.setElementSetting("title", "font", "Late Font")
    test.check("a part's font not registered yet falls back", title(), "Fonts\\MORPHEUS.TTF")
    fonts["Late Font"] = "Interface\\AddOns\\Late\\Late.ttf"
    registered.LibSharedMedia_Registered("LibSharedMedia_Registered", "statusbar", "Bar")
    test.check("other media registered keep them", draw(), 0)
    registered.LibSharedMedia_Registered("LibSharedMedia_Registered", "font", "Late Font")
    test.check("a font registered later is drawn", title(), "Interface\\AddOns\\Late\\Late.ttf")
    rawset(_G, "LibStub", nil)
end
