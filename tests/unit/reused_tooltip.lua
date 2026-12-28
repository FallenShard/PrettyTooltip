-- Tooltips the game reuses without hiding them. A faded unit's stays shown, and
-- until the next Hide IsTooltipType and GetTooltipData answer for its old content.
return function(test)
    local FILES = { "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Core/TooltipPlacement.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Panel/Layout.lua",
        "Panel/Render.lua", "Integration/Native.lua", "Integration/Placement.lua", "Integration/Hooks.lua",
        "Integration/Cursor.lua" }

    local function load()
        local item = { type = 0, id = 1, lines = {} }
        local line = { { left = { text = "Equipped" } } }
        local ns, world = test.load(FILES, { enums = { TooltipDataType = { Item = 0, Unit = 2 } }, data = item, lines = line,
            comparisons = { { data = item, lines = line } }, shiftUp = true })
        local tooltip = world.main
        local sim = { ns = ns, world = world, tooltip = tooltip, renders = 0 }
        local pending = {}
        C_Timer.After = function(_, callback) pending[#pending + 1] = callback end
        function sim.frame()
            local due = pending
            pending = {}
            for _, callback in ipairs(due) do callback() end
        end
        IsAltKeyDown = function() return sim.alt end
        InCombatLockdown = function() return sim.combat end
        function sim.fire(frame, script)
            local handler = frame:GetScript(script)
            if handler then handler(frame) end
        end
        for dataType, option in pairs({ [0] = "itemPanels", [2] = "unitPanels" }) do
            ns.TooltipTypes[dataType] = {
                option = option, key = function(_, data) return data.id end,
                read = function(native, data)
                    if sim.unreadable == native then return nil end
                    return { rows = native:NumLines(), id = data.id }
                end,
                render = function(panel, native, model)
                    sim.renders = sim.renders + 1
                    panel:SetSize(260, 100)
                    panel.drawnID = model.id
                    ns.ui.alignPanel(panel, native)
                    panel:Show()
                end,
            }
        end
        -- Show starts at full opacity; SetOwner only clears; FadeOut leaves it shown.
        local function widget(native)
            native._shown = false
            native.Show = function(self)
                local was = self._shown
                self._shown, self._alpha = true, 1
                if not was then sim.fire(self, "OnShow") end
            end
            native.Hide = function(self)
                if not self._shown then return end
                self._shown = false
                sim.fire(self, "OnHide")
                sim.fire(self, "OnTooltipCleared")
            end
            native.SetOwner = function(self, owner)
                self._owner = owner
                sim.fire(self, "OnTooltipCleared")
            end
            native.GetOwner = function(self) return self._owner end
            native.FadeOut = function(self) self._alpha = .3 end
        end
        widget(tooltip)
        widget(world.comparisons[1])
        ns.Hooks.install()
        ns.Cursor.register()
        function sim.data(native, dataType, id)
            native:SetOwner(UIParent, "ANCHOR_NONE")
            native:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20, 80)
            native._data = { type = dataType, id = id, lines = {} }
            for _, call in ipairs(world.postCalls[dataType]) do call(native, native._data) end
            native:Show()
        end
        function sim.text()
            tooltip:SetOwner(UIParent, "ANCHOR_NONE")
            tooltip:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20, 80)
            tooltip:Show()
        end
        function sim.key(down)
            sim.alt = down
            world.fireEvent("MODIFIER_STATE_CHANGED", "LALT", down and 1 or 0)
        end
        function sim.combatEvent(inCombat)
            sim.combat = inCombat
            world.fireEvent(inCombat and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        end
        -- Whether the panel shows, and the opacity of the game's tooltip.
        function sim.seen(native)
            local panel = ns.ui.panels[native or tooltip]
            return { panel ~= nil and panel:IsShown(), (native or tooltip):GetAlpha() }
        end
        return sim
    end

    local sim = load()
    sim.data(sim.tooltip, 2, 7)
    sim.frame()
    test.check("a unit draws its panel", sim.seen(), { true, 0 })
    sim.tooltip:FadeOut()
    sim.frame()
    sim.text()
    test.check("plain text shows at once after a faded unit", sim.seen(), { false, 1 })
    sim.frame()
    sim.key(true)
    sim.key(false)
    test.check("the original-tooltip key does not draw the unit over it", sim.seen(), { false, 1 })

    sim = load()
    sim.data(sim.tooltip, 0, 1)
    sim.frame()
    sim.text()
    sim.frame()
    test.check("plain text replaces a shown item by the next frame", sim.seen(), { false, 1 })

    sim = load()
    sim.key(true)
    sim.data(sim.tooltip, 2, 7)
    sim.frame()
    sim.tooltip:FadeOut()
    sim.key(false)
    test.check("a unit fading as the game's tooltip is not drawn again", sim.seen()[1], false)

    sim = load()
    sim.ns.setOption("unitPanels", false)
    sim.data(sim.tooltip, 0, 1)
    sim.data(sim.tooltip, 2, 7)
    sim.tooltip:FadeOut()
    sim.data(sim.tooltip, 0, 1)
    sim.frame()
    sim.text()
    sim.frame()
    test.check("a faded opacity is not given to the next tooltip", sim.seen(), { false, 1 })

    for _, drawnBefore in ipairs({ true, false }) do
        sim = load()
        sim.ns.setOption("hideInCombat", true)
        if drawnBefore then sim.data(sim.tooltip, 0, 1) end
        sim.combatEvent(true)
        sim.data(sim.tooltip, 2, 7)
        sim.text()
        sim.combatEvent(false)
        sim.frame()
        test.check("combat's end does not draw a unit over plain text", sim.seen()[1], false)
    end

    sim = load()
    sim.ns.setOption("hideInCombat", true)
    sim.data(sim.tooltip, 2, 7)
    sim.frame()
    sim.tooltip:FadeOut()
    sim.combatEvent(true)
    sim.combatEvent(false)
    sim.frame()
    test.check("a unit already fading as combat starts stays gone", sim.seen()[1], false)

    -- Comparisons, filled past the comparison manager.
    TooltipComparisonManager = { SetItemTooltip = function() end, AnchorShoppingTooltips = function() end }
    sim = load()
    local comparison = sim.world.comparisons[1]
    sim.tooltip.shoppingTooltips = { comparison }
    TooltipComparisonManager.tooltip = sim.tooltip
    sim.unreadable = comparison
    sim.data(sim.tooltip, 0, 1)
    sim.data(comparison, 0, 2)
    sim.frame()
    test.check("a comparison that cannot be drawn stays the game's", sim.seen(comparison), { false, 1 })
    sim.data(comparison, 0, 2)
    test.check("and a refresh does not blank it", sim.seen(comparison), { false, 1 })
    sim.unreadable = nil
    sim.frame()
    test.check("until it can be drawn", sim.seen(comparison), { true, 0 })

    sim = load()
    comparison = sim.world.comparisons[1]
    sim.tooltip.shoppingTooltips = { comparison }
    TooltipComparisonManager.tooltip = sim.tooltip
    for _, native in ipairs({ sim.tooltip, comparison }) do
        native.GetScaledRect = function() return 800, 400, 200, 100 end
    end
    sim.unreadable = sim.tooltip
    sim.data(sim.tooltip, 0, 1)
    sim.data(comparison, 0, 2)
    sim.frame()
    local panel = sim.ns.ui.panels[comparison]
    local _, beside = panel:GetPoint(1)
    test.check("an item that cannot be drawn keeps its comparison beside it",
        { panel:IsShown(), panel:GetNumPoints(), beside == sim.tooltip }, { true, 2, true })
    TooltipComparisonManager = nil
end
