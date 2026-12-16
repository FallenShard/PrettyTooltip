-- Hide in Combat: in combat the game's tooltip and its panel go out of sight,
-- the tooltip parked off the screen rather than hidden, which would run the
-- game's OnHide under the addon's taint. Both come back when combat ends.
return function(test)
    local item = { type = 0, id = 1, lines = { { lineIndex = 1, leftText = "First item" } } }
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Core/TooltipPlacement.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua",
        "Panel/Layout.lua", "Panel/Render.lua", "Integration/Native.lua", "Integration/Placement.lua", "Integration/Hooks.lua",
        "Integration/Cursor.lua" }, {
        enums = { TooltipDataType = { Item = 0 } }, data = item,
        lines = { { left = { text = "First item" } } },
    })
    local tooltip = world.main
    local pending = {}
    C_Timer.After = function(_, callback) pending[#pending + 1] = callback end
    local function flush()
        local callbacks = pending
        pending = {}
        for _, callback in ipairs(callbacks) do callback() end
    end
    local combat = false
    InCombatLockdown = function() return combat end
    local function fire(event)
        local handler = tooltip:GetScript(event)
        if handler then handler(tooltip) end
    end
    local gameHiding, addonHides = false, 0
    tooltip.Show = function(self)
        local hidden = not self._shown
        self._shown = true
        if hidden then fire("OnShow") end
    end
    tooltip.Hide = function(self)
        if not gameHiding then addonHides = addonHides + 1 end
        self._shown = false
        fire("OnTooltipCleared")
        fire("OnHide")
    end
    tooltip.SetOwner = function() fire("OnTooltipCleared") end
    tooltip.FadeOut = function() end
    tooltip.GetTooltipData = function(self) return self._data end
    GameTooltip_SetDefaultAnchor = function(self, owner)
        self:SetOwner(owner, "ANCHOR_NONE")
        self:ClearAllPoints()
        self:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20, 30)
    end
    ns.TooltipTypes[0] = {
        option = "itemPanels", key = function(_, data) return data.id end,
        read = function(_, data) return { id = data.id } end,
        render = function(panel, native)
            panel:SetSize(270, 196)
            ns.ui.alignPanel(panel, native)
            panel:Show()
        end,
    }
    tooltip:SetClampedToScreen(true)
    ns.Hooks.install()
    ns.Cursor.register()
    local panel = ns.ui.getPanel(tooltip)

    local function show(id)
        GameTooltip_SetDefaultAnchor(tooltip, UIParent)
        tooltip._data = { type = 0, id = id, lines = item.lines }
        world.postCalls[0][1](tooltip, tooltip._data)
        tooltip:Show()
    end
    local function gameHide()
        gameHiding = true
        tooltip:Hide()
        gameHiding = false
    end
    local function beginCombat()
        combat = true
        world.fireEvent("PLAYER_REGEN_DISABLED")
    end
    local function endCombat()
        combat = false
        world.fireEvent("PLAYER_REGEN_ENABLED")
    end
    local function parked()
        local _, _, _, x, y = tooltip:GetPoint(1)
        return tooltip:GetNumPoints() == 1 and x < -5000 and y < -5000
    end
    local function atDefaultAnchor()
        local point, _, _, x, y = tooltip:GetPoint(1)
        return tooltip:GetNumPoints() == 1 and point == "BOTTOMRIGHT" and x == -20 and y == 30
    end

    test.check("off by default", ns.option("hideInCombat"), false)
    beginCombat()
    show(1)
    flush()
    test.check("off: tooltips show in combat", { panel:IsShown(), atDefaultAnchor() }, { true, true })
    endCombat()
    gameHide()

    ns.setOption("hideInCombat", true)
    show(1)
    flush()
    test.check("on: tooltips show out of combat", { panel:IsShown(), atDefaultAnchor() }, { true, true })
    beginCombat()
    test.check("on: a tooltip open when combat begins leaves the screen, still shown",
        { tooltip:IsShown(), parked(), panel:IsShown(), tooltip:IsClampedToScreen() }, { true, true, false, false })

    gameHide()
    show(2)
    flush()
    test.check("on: none shows during combat", { parked(), panel:IsShown() }, { true, false })
    GameTooltip_SetDefaultAnchor(tooltip, UIParent)
    test.check("on: the game's refresh anchor is parked again", parked(), true)
    world.postCalls[0][1](tooltip, tooltip._data)
    flush()
    test.check("on: the refill draws no panel", panel:IsShown(), false)

    endCombat()
    flush()
    test.check("on: a tooltip still shown returns with its panel when combat ends",
        { atDefaultAnchor(), panel:IsShown(), tooltip:IsClampedToScreen() }, { true, true, true })
    gameHide()
    show(1)
    flush()
    test.check("on: they show again after combat", { atDefaultAnchor(), panel:IsShown() }, { true, true })

    -- A world unit's tooltip fades out and stays shown; brought back, it would show stale.
    beginCombat()
    tooltip:FadeOut()
    endCombat()
    test.check("on: a tooltip that faded in combat stays off the screen", { parked(), panel:IsShown() }, { true, false })
    show(2)
    flush()
    test.check("on: the next tooltip after it shows", { atDefaultAnchor(), panel:IsShown() }, { true, true })

    test.check("the addon never hides the game's tooltip", addonHides, 0)
    ns.setOption("hideInCombat", nil)
end
