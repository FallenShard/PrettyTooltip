-- A paladin's Reverence keeps 15% of Spirit's regeneration going while casting
-- per rank: 0.125 mana a second a point, so an item's Spirit shows what it
-- restores then, under the item's rule.
return function(test)
    local LINE = { None = 0, ItemName = 1, ItemBinding = 2, EquipSlot = 3 }
    local WHITE, GREEN = { r = 1, g = 1, b = 1, a = 1 }, { r = 0, g = 1, b = 0, a = 1 }
    local function capture(stat)
        local lines = {
            { LINE.ItemName, "Robe of the Dawn", GREEN },
            { LINE.ItemBinding, "Binds when equipped", WHITE },
            { LINE.EquipSlot, "Chest", WHITE, "Cloth" },
            { LINE.None, "+10 Intellect", WHITE },
            { LINE.None, stat, WHITE },
        }
        local result = { client = { locale = "enUS" }, shiftUp = true,
            enums = { TooltipDataType = { Item = 0 }, TooltipDataLineType = LINE },
            data = { type = 0, id = 90001, quality = 2, lines = {} }, lines = {} }
        for index, line in ipairs(lines) do
            result.data.lines[index] = { type = line[1], lineIndex = index, leftText = line[2], leftColor = line[3],
                rightText = line[4], rightColor = line[4] and WHITE }
            result.lines[index] = { left = { text = line[2] }, right = line[4] and { text = line[4] } }
        end
        return result
    end
    local item = capture("+12 Spirit")
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Core/TooltipPlacement.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua",
        "Game/TooltipData.lua", "Data/Stats.lua", "Panel/Layout.lua", "Panel/Render.lua", "Tooltips/Item.lua",
        "Integration/Native.lua", "Integration/Placement.lua" }, item)
    ns.setOption("spiritRegen", true)

    -- known: passive spells; auras: by spell, the effect's value, or true when hidden.
    local function paladin(rank, class, known, auras)
        return setmetatable({ unitClass = function() return "Paladin", class or "PALADIN", 2 end,
            talentRank = function(node) return node == 110871 and rank or 0 end,
            knowsSpell = function(id) return known ~= nil and known[id] == true end,
            auraPoints = function(id)
                local points = auras and auras[id]
                if points == nil then return false end
                return true, points ~= true and points or nil
            end }, { __index = ns.Game })
    end
    local function read(game, data) return ns.TooltipTypes[0].read(world.main, data or item.data, game) end
    -- The row's text, while casting (2) or not (1).
    local function regen(game, data, index)
        local rows = read(game, data).spiritRegen
        local row = rows and rows[index or 2]
        return row and row.text
    end
    -- 12 Spirit: 12 x 0.125 x 30% x 5 = 2.25.
    test.check("the item's Spirit while casting", regen(paladin(2)), "+2.25 mana per 5 sec while casting")
    -- 12 x 0.125 x 15% x 5 = 1.125.
    test.check("half at rank 1", regen(paladin(1)), "+1.13 mana per 5 sec while casting")
    test.check("rounded to two decimals", regen(paladin(2), capture("+10 Spirit").data),
        "+1.88 mana per 5 sec while casting")
    test.check("no trailing zeros", regen(paladin(2), capture("+16 Spirit").data), "+3 mana per 5 sec while casting")
    -- 12 x 1.1 x 0.125 x 30% x 5 = 2.475.
    test.check("a human's 10% more Spirit", regen(paladin(2, nil, { [20598] = true })),
        "+2.48 mana per 5 sec while casting")
    -- Each multiplies the rest: 12 x 1.1 x 1.1 x 0.125 x 30% x 5 = 2.7225.
    test.check("Kings on top of it", regen(paladin(2, nil, { [20598] = true }, { [20217] = 10 })),
        "+2.72 mana per 5 sec while casting")
    test.check("a hidden value read from the data", regen(paladin(2, nil, nil, { [20217] = true })),
        "+2.48 mana per 5 sec while casting")
    test.check("the aura's own value", regen(paladin(2, nil, nil, { [20217] = 20 })),
        "+2.7 mana per 5 sec while casting")
    -- 12 x 0.125 x 5 = 7.5.
    test.check("out of casting", regen(paladin(2), nil, 1), "+7.5 mana per 5 sec while not casting")
    test.check("out of casting without Reverence", regen(paladin(0), nil, 1), "+7.5 mana per 5 sec while not casting")
    test.check("none while casting without Reverence", regen(paladin(0)), nil)
    test.check("none for another class", regen(paladin(2, "PRIEST"), nil, 1), nil)
    test.check("none on an item without Spirit", regen(paladin(2), capture("+12 Stamina").data), nil)
    test.check("not among the extras", #read(paladin(2)).extras, 0)
    ns.setOption("spiritRegen", nil)
    test.check("off by default", regen(paladin(2), nil, 1), nil)
    ns.setOption("spiritRegen", true)

    -- A detail: drawn while details show, as the disenchant results are.
    local model = read(paladin(2))
    local panel = ns.ui.getPanel(world.main)
    local function drawn()
        ns.TooltipTypes[0].render(panel, world.main, model)
        for _, font in ipairs(panel.pool) do
            if font._shown and type(font._text) == "string" and font._text:find("while casting", 1, true) then
                return font._text
            end
        end
        return false
    end
    test.check("hidden until the details key is held", drawn(), false)
    panel.allDetails = true
    -- In the colors of the stat rows' Mana per 5 sec.
    local value, name = ns.Stats.categoryColors("Mana")
    test.check("drawn with the details, in the mana colors", drawn(),
        "|cff" .. value .. "+2.25|r |cff" .. name .. "mana per 5 sec while casting|r")
    ns.setOption("statColors", false)
    test.check("plain without stat colors", drawn(), "+2.25 mana per 5 sec while casting")
    ns.setOption("statColors", nil)
    panel.allDetails = nil
    ns.setOption("spiritRegen", nil)
end
