-- Default Position on Unit Frames: a unit tooltip owned by a unit frame keeps
-- its default anchor, while units hovered in the world follow the cursor.
return function(test)
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua",
        "Locale/Locale.lua", "Locale/English.lua", "UI/Options.lua", "Game/Game.lua", "Integration/Cursor.lua" },
        { enums = { TooltipDataType = { Object = 1, Spell = 2, Unit = 3 } } })
    InCombatLockdown = function() return false end
    GetCursorPosition = function() return 100, 200 end
    GameTooltip_SetDefaultAnchor = function(tooltip, parent)
        tooltip:SetOwner(parent, "ANCHOR_NONE")
        tooltip:ClearAllPoints()
        tooltip:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20, 30)
    end
    ns.ui = { shownPanel = function() end }
    ns.Cursor.register()
    local follower = world.objects[#world.objects]
    local raidFrame = CreateFrame("Button", nil, UIParent)
    local function show(parent, dataType)
        GameTooltip:GetScript("OnTooltipCleared")(GameTooltip)
        GameTooltip_SetDefaultAnchor(GameTooltip, parent)
        for _, callback in ipairs(world.postCalls[dataType or 3]) do callback(GameTooltip) end
        return follower:IsShown()
    end
    ns.setOption("cursorUnits", true)

    test.check("off by default, unit frames and world units both follow",
        { show(raidFrame), show(UIParent) }, { true, true })

    ns.setTooltipSetting("unit", "unitFramesDefaultPosition", true)
    test.check("on, a unit frame's tooltip keeps its default anchor", show(raidFrame), false)
    test.check("its anchor is the default one", { GameTooltip:GetPoint() },
        { "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20, 30 })
    test.check("on, a unit hovered in the world still follows", show(UIParent), true)
    test.check("other kinds from the same frame still follow", show(raidFrame, 1), true)
    test.check("an owner hidden from the addon counts as the world", show(world.secret), true)

    GameTooltip:SetOwner(raidFrame, "ANCHOR_RIGHT")
    test.check("a later default anchor to UIParent forgets the frame", show(UIParent), true)
    ns.setTooltipSetting("unit", "unitFramesDefaultPosition", nil)
end
