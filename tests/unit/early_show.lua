-- Another addon can call Show in a refresh before the item's data arrives (#83).
-- That must not pass for plain text: the completed panel stays through the refill.
return function(test)
    local data = { type = 0, id = 1, lines = { { lineIndex = 1, leftText = "Reagent" } } }
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Core/TooltipPlacement.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua",
        "Panel/Layout.lua", "Panel/Render.lua", "Integration/Native.lua", "Integration/Placement.lua",
        "Integration/Hooks.lua" }, { enums = { TooltipDataType = { Item = 0 } }, data = data,
            lines = { { left = { text = "Reagent" } } } })
    local pending = {}
    C_Timer.After = function(_, callback) pending[#pending + 1] = callback end
    local function flush()
        local callbacks = pending
        pending = {}
        for _, callback in ipairs(callbacks) do callback() end
    end
    local tooltip, renders = world.main, 0
    ns.TooltipTypes[0] = {
        option = "itemPanels", key = function(_, item) return item.id end,
        read = function(native, item) return { id = item.id, rows = native:NumLines() } end,
        render = function(panel, _, model)
            renders = renders + 1
            panel:SetSize(200, model.rows * 50)
            panel:Show()
        end,
    }
    ns.Hooks.install()
    local post = world.postCalls[0][1]
    local base = { tooltip._lines[1], tooltip._left[1], tooltip._right[1] }
    local function fire(script)
        local handler = tooltip:GetScript(script)
        if handler then handler(tooltip) end
    end
    local function refill(hides, early)
        if hides then
            tooltip:Hide()
            fire("OnHide")
        else
            fire("OnTooltipCleared")
        end
        tooltip._lines, tooltip._left, tooltip._right = { base[1] }, { base[2] }, { base[3] }
        if early then tooltip:Show() end
        post(tooltip, data)
        tooltip:Show()
        tooltip:AddLine("Another addon's row", 1, 1, 1)
        tooltip:Show()
    end
    refill(false, false)
    flush()
    local panel = ns.ui.panels[tooltip]
    test.check("the first hover completes with the appended row", panel:GetHeight(), 100)
    for _, hides in ipairs({ false, true }) do
        local how = hides and "after a hide" or "after a clear"
        local drawn, before = {}, renders
        for index = 1, 4 do
            refill(hides, true)
            drawn[index] = panel:IsShown() and panel:GetHeight() or 0
            flush()
        end
        test.check("an early Show " .. how .. " keeps the completed panel", drawn, { 100, 100, 100, 100 })
        test.check("and draws nothing anew " .. how, renders, before)
        test.check("the native tooltip stays hidden " .. how, tooltip:GetAlpha(), 0)
    end
end
