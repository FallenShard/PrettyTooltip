-- A tooltip another addon anchors to the cursor (MouseTip's SetOwner, Forever
-- Mouse Tooltip's SetAnchorType) is moved by the engine every frame, past every
-- hook. Follow cursor leaves it alone, and the panel hangs from it, so the
-- engine carries both with no placement work.
return function(test)
    local data = { type = 0, id = 1, lines = { { lineIndex = 1, leftText = "Item" } } }
    local ns, world = test.load({ "Core/Util.lua", "Core/Palette.lua", "Core/Settings.lua", "Core/TooltipPlacement.lua",
        "Locale/Locale.lua", "Locale/English.lua", "Game/Game.lua", "Game/TooltipData.lua", "Panel/Layout.lua",
        "Panel/Render.lua", "Integration/Native.lua", "Integration/Placement.lua", "Integration/Hooks.lua",
        "Integration/Cursor.lua" }, { enums = { TooltipDataType = { Item = 0 } }, data = data,
        lines = { { left = { text = "Item" } } } })
    local function fractions(point)
        return point:find("LEFT") and 0 or point:find("RIGHT") and 1 or .5,
            point:find("BOTTOM") and 0 or point:find("TOP") and 1 or .5
    end
    local function box(frame)
        local width, height = frame:GetWidth(), frame:GetHeight()
        if frame == UIParent then return 0, height, width, height end
        local point, target, relative, x, y = frame:GetPoint(1)
        if not point then return end
        local left, top, w, h = box(target or UIParent)
        if not left then return end
        local fx, fy = fractions(point)
        local tx, ty = fractions(relative)
        return left + tx * w + x - fx * width, top - (1 - ty) * h + y + (1 - fy) * height, width, height
    end
    local function geometry(frame)
        frame.GetLeft = function(self) return box(self) end
        frame.GetTop = function(self) local _, y = box(self); return y end
        frame.GetRight = function(self) local x, _, w = box(self); return x and x + w end
        frame.GetBottom = function(self) local _, y, _, h = box(self); return y and y - h end
        local setPoint = frame.SetPoint
        frame.SetPoint = function(self, ...)
            self:ClearAllPoints()
            return setPoint(self, ...)
        end
    end
    for _, frame in ipairs(world.objects) do geometry(frame) end
    local pending = {}
    C_Timer.After = function(_, callback) pending[#pending + 1] = callback end
    local function flush()
        local callbacks = pending
        pending = {}
        for _, callback in ipairs(callbacks) do callback() end
    end

    local tooltip = world.main
    tooltip:SetSize(230, 70)
    local x, y = 500, 100
    GetCursorPosition = function() return x, y end
    local anchorType = "ANCHOR_NONE"
    tooltip.GetAnchorType = function() return anchorType end
    tooltip.SetOwner = function(self, _, anchor)
        anchorType = anchor or "ANCHOR_NONE"
        local clear = self:GetScript("OnTooltipCleared")
        if clear then clear(self) end
    end
    -- What the engine does each frame for a cursor anchor; no Lua call, so no hook sees it.
    local function engine()
        local corner = ({ ANCHOR_CURSOR = "BOTTOM", ANCHOR_CURSOR_LEFT = "BOTTOMRIGHT",
            ANCHOR_CURSOR_RIGHT = "BOTTOMLEFT" })[anchorType]
        if corner then tooltip._points = { { corner, UIParent, "BOTTOMLEFT", x, y } } end
    end
    local cursorAnchor = "ANCHOR_CURSOR_RIGHT"
    GameTooltip_SetDefaultAnchor = function(self, owner)
        self:SetOwner(owner, "ANCHOR_NONE")
        self:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20, 30)
        -- MouseTip's post-hook, which runs before ours: it loads first.
        self:SetOwner(owner, cursorAnchor)
        engine()
    end
    ns.TooltipTypes[0] = {
        option = "itemPanels", key = function(_, item) return item.id end,
        read = function(_, item) return { id = item.id } end,
        render = function(panel, native)
            geometry(panel)
            panel:SetSize(260, 100)
            ns.ui.alignPanel(panel, native)
            panel:Show()
        end,
    }
    ns.setOption("cursorItems", true)
    ns.Hooks.install()
    ns.Cursor.register()
    local tracker = world.objects[#world.objects]
    geometry(tracker)
    local function tick() tracker:GetScript("OnUpdate")() end
    local function show(id)
        GameTooltip_SetDefaultAnchor(tooltip, UIParent)
        data.id = id
        world.postCalls[0][1](tooltip, data)
        tooltip:Show()
        tick()
        flush()
    end

    show(1)
    local panel = ns.ui.panels[tooltip]
    test.check("follow cursor leaves a cursor-anchored tooltip to the engine",
        { tracker:IsShown() == true, select(2, tooltip:GetPoint(1)) == UIParent }, { false, true })
    test.check("the panel hangs from the tooltip's edge at the cursor",
        { (panel:GetPoint(1)), select(2, panel:GetPoint(1)) == tooltip, (select(3, panel:GetPoint(1))) },
        { "BOTTOMLEFT", true, "BOTTOMLEFT" })
    test.check("right of the cursor, the panel starts at it", { panel:GetLeft(), panel:GetBottom() }, { 500, 100 })

    ns.Profiler.reset()
    ns.Profiler.on = true
    x, y = 540, 130
    engine()
    tick()
    ns.Profiler.on = false
    test.check("the engine carries the panel with the cursor", { panel:GetLeft(), panel:GetBottom() }, { 540, 130 })
    test.check("cursor motion runs no placement", ns.Profiler.calls["placement plan"] or 0, 0)
    test.check("nor any follow cursor anchoring", tracker:IsShown() == true, false)

    cursorAnchor = "ANCHOR_CURSOR"
    show(2)
    test.check("plain ANCHOR_CURSOR centres the panel above the cursor",
        { (panel:GetPoint(1)), panel:GetLeft(), panel:GetBottom() }, { "BOTTOM", 540 - 130, 130 })

    -- Without another addon's anchor, follow cursor still takes the tooltip.
    cursorAnchor = "ANCHOR_NONE"
    show(3)
    test.check("a default anchor still follows the cursor", tracker:IsShown(), true)
end
