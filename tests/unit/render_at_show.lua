-- The game shows a tooltip once every post-call has run. Rows that post-calls
-- after ours add (item counts, quest notes) are in by then: a new item is read
-- and drawn once, at Show, instead of again on the next frame.
return function(test)
    local data = { type = 0, id = 1, lines = { { lineIndex = 1, leftText = "Ring" } } }
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua",
        "Core/TooltipPlacement.lua", "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua",
        "Game/TooltipData.lua", "Panel/Layout.lua", "Panel/Render.lua", "Integration/Native.lua",
        "Integration/Placement.lua", "Integration/Hooks.lua" }, {
        enums = { TooltipDataType = { Item = 0 } }, data = data,
        lines = { { left = { text = "Ring" } } },
    })
    local pending = {}
    C_Timer.After = function(_, callback) pending[#pending + 1] = callback end
    local function flush()
        local callbacks = pending
        pending = {}
        for _, callback in ipairs(callbacks) do callback() end
    end
    local tooltip = world.main
    local reads, renders = 0, 0
    ns.TooltipTypes[0] = {
        option = "itemPanels", key = function(_, item) return item.id end,
        read = function(native, item)
            reads = reads + 1
            return { rows = native:NumLines(), id = item.id }
        end,
        render = function(panel, native, model)
            renders = renders + 1
            panel:SetSize(260, model.rows * 40)
            panel.renderedID = model.id
            ns.ui.alignPanel(panel, native)
            panel:Show()
        end,
    }
    ns.Hooks.install()
    local processing
    tooltip.GetProcessingTooltipInfo = function() return processing end
    local readsBeforeShow, alphaBeforeShow
    -- As TooltipDataHandlerMixin:InternalProcessInfo: clear, lines, the
    -- post-calls in order (ours, then another addon's rows), then Show.
    local function fill(id, appended, shows)
        local item = { type = 0, id = id, lines = data.lines }
        processing = { tooltipData = item }
        local cleared = tooltip:GetScript("OnTooltipCleared")
        if cleared then cleared(tooltip) end
        tooltip._lines, tooltip._left, tooltip._right = {}, {}, {}
        tooltip:AddLine("Ring " .. id, 1, 1, 1)
        tooltip._data = item
        world.postCalls[0][1](tooltip, item)
        for index = 1, appended do tooltip:AddLine("Count " .. index, 1, 1, 1) end
        readsBeforeShow, alphaBeforeShow = reads, tooltip:GetAlpha()
        if shows ~= false then tooltip:Show() end
    end
    local panel

    fill(1, 2)
    panel = ns.ui.panels[tooltip]
    test.check("a new item waits for Show, with the game's tooltip hidden",
        { readsBeforeShow, alphaBeforeShow }, { 0, 0 })
    test.check("it is drawn once at Show, with the rows added after our post-call",
        { reads, renders, panel:IsShown(), panel:GetHeight(), tooltip:GetAlpha() }, { 1, 1, true, 120, 0 })
    flush()
    test.check("the next frame finds it unchanged and draws nothing", { reads, renders, panel.contentPending },
        { 1, 1, nil })

    local line = tooltip:GetLeftLine(1)
    local text, color = line._text, line._color
    local checks = { ns.Hooks.unchanged(tooltip) }
    for _, hidden in ipairs({ world.secret, world.secretTable }) do
        line._text = hidden
        checks[#checks + 1] = ns.Hooks.unchanged(tooltip)
    end
    line._text, line._color = text, { color[1], world.secret, color[3], color[4] }
    checks[#checks + 1] = ns.Hooks.unchanged(tooltip)
    line._color = color
    checks[#checks + 1] = ns.Hooks.unchanged(tooltip)
    test.check("the content check holds, and fails closed for hidden text, a locked table or a hidden color",
        checks, { true, false, false, false, true })

    fill(1, 2)
    flush()
    test.check("a refresh of the same item keeps its panel without a read", { reads, renders }, { 1, 1 })

    fill(2, 1)
    test.check("a different item while shown is drawn at Show too", { readsBeforeShow, reads, panel.renderedID,
        panel:GetHeight() }, { 1, 2, 2, 80 })
    flush()
    test.check("and not again next frame", reads, 2)

    fill(3, 1, false)
    test.check("without the game's Show the item waits", { reads, panel.contentPending }, { 2, "show" })
    flush()
    test.check("the next frame draws it, once", { reads, panel.renderedID, panel.contentPending }, { 3, 3, nil })

    -- A handover outside the game's fill sees its last, stale processing info.
    local hidden = tooltip:GetScript("OnHide")
    tooltip:Hide()
    if hidden then hidden(tooltip) end
    flush()
    tooltip:Show()
    ns.Hooks.handOver(tooltip)
    test.check("a handover outside a fill draws at once", { reads, panel:IsShown() }, { 4, true })
    flush()

    for _, hiddenInfo in ipairs({ world.secret, world.secretTable, { tooltipData = world.secret } }) do
        tooltip.GetProcessingTooltipInfo = function() return hiddenInfo end
        tooltip:Hide()
        if hidden then hidden(tooltip) end
        flush()
        local before = reads
        local item = { type = 0, id = 5, lines = data.lines }
        tooltip._data = item
        world.postCalls[0][1](tooltip, item)
        test.check("hidden processing info draws at once", { reads - before, panel.contentPending }, { 1, nil })
        tooltip:Show()
        flush()
    end
    tooltip.GetProcessingTooltipInfo = function() return processing end

    local timers = #pending
    for _ = 1, 3 do
        local cleared = tooltip:GetScript("OnTooltipCleared")
        cleared(tooltip)
    end
    test.check("clears in one frame share one restore timer", #pending - timers, 1)
    flush()
    test.check("which still gives the cleared tooltip back to the game", { panel:IsShown(), tooltip:GetAlpha() },
        { false, 1 })
end
