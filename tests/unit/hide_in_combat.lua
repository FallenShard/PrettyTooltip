-- Hide in Combat: the game's tooltip hides when combat begins and cannot show
-- until it ends. Off, combat changes nothing.
return function(test)
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua",
        "Locale/Locale.lua", "Locale/English.lua", "UI/Options.lua", "Game/Game.lua", "Integration/Cursor.lua" },
        { enums = { TooltipDataType = { Object = 1, Spell = 2, Unit = 3 } } })
    local combat = false
    InCombatLockdown = function() return combat end
    ns.ui = { shownPanel = function() end, alignPanel = function() end, pinPanel = function() end }
    ns.Cursor.register()
    local function beginCombat()
        combat = true
        world.fireEvent("PLAYER_REGEN_DISABLED")
    end
    local function endCombat()
        combat = false
        world.fireEvent("PLAYER_REGEN_ENABLED")
    end
    -- The game runs OnShow as the tooltip shows; the harness's Show does not.
    local function shows()
        GameTooltip:Hide()
        GameTooltip:Show()
        local onShow = GameTooltip:GetScript("OnShow")
        if onShow then onShow(GameTooltip) end
        return GameTooltip:IsShown()
    end

    test.check("off by default", ns.option("hideInCombat"), false)
    beginCombat()
    test.check("off: tooltips show in combat", shows(), true)
    endCombat()

    ns.setOption("hideInCombat", true)
    test.check("on: tooltips show out of combat", shows(), true)
    beginCombat()
    test.check("on: a tooltip open when combat begins hides", GameTooltip:IsShown(), false)
    test.check("on: none shows during combat", shows(), false)
    endCombat()
    test.check("on: they show again after combat", shows(), true)
    ns.setOption("hideInCombat", nil)
end
