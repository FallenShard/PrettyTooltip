-- A bag button's .2 s refresh takes GameTooltip's owner again, which hides it
-- and its comparisons, and the client can refill those past the manager hooks.
-- The frame drawn after each refresh must still show their completed panels.
return function(test)
    local item = { type = 0, id = 1, lines = { { lineIndex = 1, leftText = "Equipped" } } }
    local capture = { data = item, lines = { { left = { text = "Equipped" } } } }
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Core/TooltipPlacement.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua",
        "Panel/Layout.lua", "Panel/Render.lua", "Integration/Native.lua", "Integration/Placement.lua",
        "Integration/Hooks.lua" }, { enums = { TooltipDataType = { Item = 0 } }, data = item, lines = capture.lines,
            comparisons = { capture, { data = item, lines = capture.lines } } })
    local pending = {}
    C_Timer.After = function(_, callback) pending[#pending + 1] = callback end
    local function flush()
        local callbacks = pending
        pending = {}
        for _, callback in ipairs(callbacks) do callback() end
    end
    local renders = 0
    ns.TooltipTypes[0] = {
        option = "itemPanels", key = function(_, data) return data.id end,
        read = function(tooltip, data) return { rows = tooltip:NumLines(), id = data.id } end,
        render = function(panel, _, model)
            renders = renders + 1
            panel.renderedID = model.id
            panel:SetSize(200, model.rows * 50)
            panel:Show()
        end,
    }
    local shopping = { ShoppingTooltip1, ShoppingTooltip2 }
    local base = {}
    for index, tooltip in ipairs(shopping) do
        base[index] = { tooltip._lines[1], tooltip._left[1], tooltip._right[1] }
    end
    local function fire(tooltip, script)
        local handler = tooltip:GetScript(script)
        if handler then handler(tooltip) end
    end
    local id, delta = 1, "+5 Strength"
    local manager = { tooltip = GameTooltip }
    function manager:SetItemTooltip(isPrimary)
        local index = isPrimary and 1 or 2
        local tooltip, first = shopping[index], base[index]
        tooltip._lines, tooltip._left, tooltip._right = { first[1] }, { first[2] }, { first[3] }
        local data = { type = 0, id = id, lines = item.lines }
        tooltip._data = data
        world.postCalls[0][1](tooltip, data)
        tooltip:Show()
        tooltip:AddLine(delta, 1, 1, 1)
        return true
    end
    function manager:AnchorShoppingTooltips()
        for _, tooltip in ipairs(shopping) do
            tooltip:SetShown(true)
            tooltip:SetPoint("TOP", GameTooltip, 0, 0)
            tooltip:SetPoint("LEFT", GameTooltip, "RIGHT")
        end
    end
    local original = { SetItemTooltip = manager.SetItemTooltip, AnchorShoppingTooltips = manager.AnchorShoppingTooltips }
    TooltipComparisonManager = manager
    GameTooltip.shoppingTooltips = shopping
    ns.Hooks.install()
    local main = ns.ui.getPanel(GameTooltip)
    main:SetSize(200, 100)
    main:Show()
    GameTooltip:SetSize(200, 100)
    GameTooltip:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 700)

    local function hide()
        for _, tooltip in ipairs(shopping) do
            tooltip:Hide()
            fire(tooltip, "OnHide")
        end
    end
    -- hooked: whether the client goes through the manager's hooked methods.
    local function compare(hooked)
        for _, tooltip in ipairs(shopping) do
            fire(tooltip, "OnTooltipCleared")
            tooltip:SetOwner(GameTooltip, "ANCHOR_NONE")
            tooltip:ClearAllPoints()
        end
        local methods = hooked and manager or original
        methods.SetItemTooltip(manager, true)
        methods.SetItemTooltip(manager, false)
        methods.AnchorShoppingTooltips(manager)
    end
    local function heights()
        local result = {}
        for index, tooltip in ipairs(shopping) do
            local panel = ns.ui.panels[tooltip]
            result[index] = panel:IsShown() and panel:GetHeight() or 0
        end
        return result
    end

    compare(true)
    flush()
    test.check("the first comparison completes with its deltas", heights(), { 100, 100 })
    for _, hooked in ipairs({ false, true }) do
        local how = hooked and "hooked" or "unhooked"
        local before, drawn = renders, {}
        for index = 1, 5 do
            hide()
            compare(hooked)
            compare(hooked)
            drawn[index] = heights()
            flush()
        end
        test.check(how .. " refreshes draw the completed comparisons every frame", drawn,
            { { 100, 100 }, { 100, 100 }, { 100, 100 }, { 100, 100 }, { 100, 100 } })
        test.check(how .. " refreshes leave unchanged comparisons as they are", renders, before)
        test.check(how .. " refreshes keep the native comparisons hidden",
            { shopping[1]:GetAlpha(), shopping[2]:GetAlpha() }, { 0, 0 })
    end

    delta = "+10 Strength"
    local before = renders
    hide()
    compare(false)
    flush()
    test.check("changed deltas are redrawn after the refill", renders, before + 2)

    id = 2
    hide()
    compare(false)
    test.check("another equipped item never shows the old panel", heights(), { 0, 0 })
    flush()
    test.check("it is drawn the next frame", { ns.ui.panels[shopping[1]].renderedID, heights() }, { 2, { 100, 100 } })

    hide()
    test.check("a hide dismisses the panels at once", heights(), { 0, 0 })
    flush()
    test.check("and releases the native comparisons", { shopping[1]:GetAlpha(), shopping[2]:GetAlpha() }, { 1, 1 })
    compare(false)
    test.check("the same item compared again later is not taken for a refill", heights(), { 0, 0 })
    flush()

    -- Filled again after the hide, but never shown.
    hide()
    for _, tooltip in ipairs(shopping) do world.postCalls[0][1](tooltip, tooltip._data) end
    flush()
    test.check("a refill that is never shown leaves no panel behind", heights(), { 0, 0 })
end
