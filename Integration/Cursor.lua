-- Follow cursor. A tooltip type left off is never touched, so addons that place
-- tooltips themselves keep doing so.
local _, ns = ...
ns.Cursor = {}
local util = ns.util
local probe = ns.Profiler.probe
local registered = false

local OFFSET = 16
local placing = false
local wasClamped
-- A frame of the addon's that sits at the cursor; GameTooltip hangs from it
-- while following, so the game moves both in the same frame. Anchored to,
-- never parented: GameTooltip keeps its own parent, strata, and visibility.
local tracker
local trackedX, trackedY, anchoredPoint, anchoredHeight, anchoredX, anchoredY

-- Kept on screen, every resize of the larger hidden tooltip near an edge would
-- shift the panel; the panel keeps itself on screen instead.
local function unclamp()
    if wasClamped ~= nil then return end
    local clamped = util.call(GameTooltip.IsClampedToScreen, GameTooltip)
    if type(clamped) ~= "boolean" then return end
    if pcall(GameTooltip.SetClampedToScreen, GameTooltip, false) then wasClamped = clamped end
end

local function reclamp()
    if wasClamped == nil then return end
    if not util.canModify(GameTooltip) then return end
    if pcall(GameTooltip.SetClampedToScreen, GameTooltip, wasClamped) then wasClamped = nil end
end

local function snap(region, value)
    return ns.ui and ns.ui.snap and ns.ui.snap(region, value) or value
end

-- Moves the tracker to the cursor, on whole pixels, so the tooltip and the
-- panel hanging from it stay sharp; only when the cursor has moved.
local function moveTracker()
    local x, y = GetCursorPosition()
    local scale = util.number(UIParent:GetEffectiveScale())
    x, y = util.number(x), util.number(y)
    if not (x and y and scale and scale > 0) then return false end
    if x == trackedX and y == trackedY then return true end
    trackedX, trackedY = x, y
    tracker:ClearAllPoints()
    tracker:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", snap(UIParent, x / scale), snap(UIParent, y / scale))
    return true
end

-- Whether the tooltip grows right and up from the cursor: the chosen side, on
-- each axis, unless it would leave the screen there and the other side has
-- room. Sizes and offsets are in the tooltip's units; an unknown size keeps
-- the chosen side.
local function growth(width, height, offsetX, offsetY, scale)
    local anchor = ns.cursorAnchor()
    local right, up = anchor:find("RIGHT") ~= nil, anchor:find("TOP") ~= nil
    local uiScale = util.number(UIParent:GetEffectiveScale())
    local screenWidth, screenHeight = util.number(UIParent:GetWidth()), util.number(UIParent:GetHeight())
    if not (scale and scale > 0 and uiScale and screenWidth and screenHeight and trackedX and trackedY) then
        return right, up
    end
    -- In the cursor's coordinates, which UIParent spans at its effective scale.
    local function fits(cursor, forward, size, offset, screen)
        if forward then return cursor + (OFFSET + offset + size) * scale <= screen * uiScale end
        return cursor + (offset - OFFSET - size) * scale >= 0
    end
    if width and not fits(trackedX, right, width, offsetX, screenWidth)
        and fits(trackedX, not right, width, offsetX, screenWidth) then right = not right end
    if height and not fits(trackedY, up, height, offsetY, screenHeight)
        and fits(trackedY, not up, height, offsetY, screenHeight) then up = not up end
    return right, up
end

-- The panel hangs from the hidden tooltip's top, and refreshes briefly resize
-- that tooltip; anchoring its top (the panel's height above the cursor when it
-- grows up) keeps the panel still. Anchored again only when that height
-- changes. The game's own tooltip is placed by its corner nearest the cursor
-- instead, as its height can be hidden from addons (a secret value) when its
-- text is.
local function place()
    if not util.canModify(GameTooltip) then return false end
    local panel = ns.ui and ns.ui.shownPanel(GameTooltip)
    local scale = util.number(GameTooltip:GetEffectiveScale())
    local width, height, panelScale
    if panel then
        local panelWidth, panelHeight = util.number(panel:GetWidth()), util.number(panel:GetHeight())
        panelScale = util.number(panel:GetEffectiveScale())
        if not (scale and scale > 0 and panelHeight and panelScale and panelScale > 0) then return false end
        width, height = panelWidth and panelWidth * panelScale / scale, panelHeight * panelScale / scale
        unclamp()
    else
        reclamp()
        -- Unknown while hidden; clamping keeps the game's tooltip on screen then.
        width = util.number((util.call(GameTooltip.GetWidth, GameTooltip)))
        height = util.number((util.call(GameTooltip.GetHeight, GameTooltip)))
    end
    local offsetX, offsetY = ns.cursorOffset()
    local pixel = ns.ui and ns.ui.pixel and ns.ui.pixel(GameTooltip) or 1
    offsetX, offsetY = offsetX * pixel, offsetY * pixel
    local right, up = growth(width, height, offsetX, offsetY, scale)
    local held = panel and height or 0
    local point = ((panel or not up) and "TOP" or "BOTTOM") .. (right and "LEFT" or "RIGHT")
    local x = snap(GameTooltip, (right and OFFSET or -OFFSET) + offsetX)
    local y = snap(GameTooltip, (up and OFFSET + held or -OFFSET) + offsetY)
    if anchoredPoint == point and anchoredHeight and math.abs(held - anchoredHeight) < .01
        and x == anchoredX and y == anchoredY then
        return true
    end
    placing = true
    local ok = pcall(function()
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint(point, tracker, "BOTTOMLEFT", x, y)
    end)
    placing = false
    if not ok then
        anchoredPoint, anchoredHeight = nil, nil
        return false
    end
    anchoredPoint, anchoredHeight, anchoredX, anchoredY = point, held, x, y
    -- Cursor placement replaces the default anchor. Release the old panel
    -- hold's geometry immediately, while Native can still defer its size fit.
    if panel then
        local aligned, moved = pcall(ns.ui.alignPanel, panel, GameTooltip, true)
        -- Placement waits a frame for a pending comparison; until then the panel
        -- would keep its last pin, a shorter tooltip's top. It hangs where the
        -- tooltip does, as placement will put it.
        if not (aligned and moved) then
            local ratio = scale / panelScale
            pcall(function()
                panel:ClearAllPoints()
                panel:SetPoint(point, tracker, "BOTTOMLEFT", snap(panel, x * ratio), snap(panel, y * ratio))
            end)
        end
    end
    return true
end

function ns.Cursor.register()
    if registered then return end
    local TYPES = Enum and Enum.TooltipDataType
    if not (ns.Processor.available() and TYPES and ns.TOOLTIP_TYPES) then return end
    registered = true
    tracker = CreateFrame("Frame", nil, UIParent)
    tracker:SetRoundLayoutToNearestPixel(true)
    tracker:SetSize(1, 1)
    tracker:Hide()
    local follower = tracker
    local function forgetPlacement()
        trackedX, trackedY, anchoredPoint, anchoredHeight, anchoredX, anchoredY = nil, nil, nil, nil, nil, nil
    end

    -- Only default-anchored tooltips follow, as with EllesmereUI; bags re-anchor
    -- theirs on every refresh.
    local defaultAnchored, onUnitFrame = false, false
    local cursorKey, originalPoints
    local function stop()
        follower:Hide()
        forgetPlacement()
        reclamp()
        cursorKey, originalPoints = nil, nil
    end
    -- A fading tooltip moved off the screen (Integration/Native.lua) stays
    -- there, shown, after its fade; moving or clamping it would bring it back
    -- into view. Native restores its saved anchors when it is reused.
    local function parked()
        return ns.Native ~= nil and (ns.Native.isParked(GameTooltip) or ns.Native.isStowed(GameTooltip))
    end
    -- Another addon (Forever Mouse Tooltip, MouseTip) or the game's own world
    -- cursor setting can anchor the tooltip to the cursor; the engine then
    -- moves it every frame, and following too would fight it.
    local function cursorAnchored()
        return ns.Placement ~= nil and ns.Placement.cursorPoint(GameTooltip) ~= nil
    end
    local function restoreAnchor(keepPanel)
        follower:Hide()
        forgetPlacement()
        if not util.canModify(GameTooltip) then return end
        if parked() then
            originalPoints = nil
            return
        end
        reclamp()
        if not originalPoints then return end
        -- A tooltip being hidden keeps its panel for a frame; it stays where it
        -- stands rather than following the tooltip back to its own anchor.
        local panel = ns.ui and ns.ui.shownPanel(GameTooltip)
        local hiding = not util.call(GameTooltip.IsShown, GameTooltip)
        local pin = panel and (hiding or keepPanel)
        -- Read before the restore: a shown tooltip's SetPoint moves its panel
        -- to the restored anchor (Integration/Hooks.lua), so pin afterwards.
        local left, top
        if pin then left, top = util.number(panel:GetLeft()), util.number(panel:GetTop()) end
        -- Restore without SetOwner, which can clear the tooltip's content.
        local points = originalPoints
        local ok = pcall(function()
            GameTooltip:ClearAllPoints()
            for _, point in ipairs(points) do GameTooltip:SetPoint(unpack(point)) end
        end)
        if pin then pcall(ns.ui.pinPanel, panel, left, top) end
        if not ok then return end
        originalPoints = nil
        if panel and not hiding and not keepPanel then pcall(ns.ui.alignPanel, panel, GameTooltip) end
    end
    local function refresh(allowHidden)
        if not util.canModify(GameTooltip) or parked() then follower:Hide(); return end
        local follows = not ns.suspended and (allowHidden or util.call(GameTooltip.IsShown, GameTooltip))
            and defaultAnchored and cursorKey and ns.option(cursorKey)
            and not (ns.option("cursorDisableInCombat") and InCombatLockdown())
            and not (onUnitFrame and cursorKey == "cursorUnits" and ns.option("unitFramesDefaultPosition", "unit"))
            and not cursorAnchored()
        if follows then
            if not follower:IsShown() and not originalPoints then
                originalPoints = util.framePoints(GameTooltip)
                if not originalPoints or #originalPoints == 0 then return end
            end
            -- Shown and placed at the cursor before the tooltip hangs from it.
            follower:Show()
            if not (moveTracker() and place()) then restoreAnchor() end
        elseif follower:IsShown() then
            -- Keep the cursor preference for combat ending.
            restoreAnchor()
        end
    end
    follower:SetScript("OnUpdate", probe("cursor follow", function() refresh() end))
    -- An item panel drawn when the game shows the tooltip, after this stage.
    function ns.Cursor.drawn(tooltip)
        if tooltip == GameTooltip and cursorKey then refresh() end
    end

    -- Hide in Combat parks the game's tooltip and its comparisons off the
    -- screen, again on every anchor, show, and fill (Integration/Native.lua).
    -- Kept from the events: InCombatLockdown is still false while
    -- PLAYER_REGEN_DISABLED runs.
    local native = ns.Native
    local inCombat = InCombatLockdown() and true or false
    local stowing, managerHooked = false, false
    -- A tooltip that faded out stays shown; brought back, it would show stale.
    local faded = false
    -- Plain text is not drawn; the game would still answer with the data before it.
    local holdsData = false
    local function stowAll()
        if stowing then return end
        stowing = true
        native.stow(GameTooltip)
        for _, comparison in ipairs(native.comparisonsOf(GameTooltip)) do native.stow(comparison) end
        stowing = false
    end
    -- Combat's end draws a tooltip still shown; any other release comes before
    -- the game fills it anew.
    local function release(redraw)
        if not native.isStowed(GameTooltip) then return end
        if faded and util.call(GameTooltip.IsShown, GameTooltip) then return end
        faded = false
        local tooltips = { GameTooltip }
        for _, comparison in ipairs(native.comparisonsOf(GameTooltip)) do tooltips[#tooltips + 1] = comparison end
        for _, tooltip in ipairs(tooltips) do native.unstow(tooltip) end
        if redraw and ns.Hooks then
            for _, tooltip in ipairs(tooltips) do
                if tooltip ~= GameTooltip or holdsData then ns.Hooks.handOver(tooltip) end
            end
        end
    end
    local function hideForCombat(redraw)
        if not native or stowing then return end
        native.hidingInCombat = inCombat and ns.option("hideInCombat") and true or false
        if not native.hidingInCombat then return release(redraw) end
        -- Saved for combat's end, the tracker's anchor would be stale.
        if follower:IsShown() then restoreAnchor() end
        local manager = util.readable(_G.TooltipComparisonManager)
        if not managerHooked and type(manager) == "table" and type(manager.AnchorShoppingTooltips) == "function" then
            managerHooked = true
            hooksecurefunc(manager, "AnchorShoppingTooltips", probe("combat comparisons", function(self)
                if native.hidingInCombat and self.tooltip == GameTooltip then stowAll() end
            end))
        end
        stowAll()
    end
    GameTooltip:HookScript("OnShow", probe("combat OnShow", function() hideForCombat() end))

    follower:RegisterEvent("PLAYER_REGEN_DISABLED")
    follower:RegisterEvent("PLAYER_REGEN_ENABLED")
    follower:SetScript("OnEvent", probe("cursor combat", function(_, event)
        inCombat = event == "PLAYER_REGEN_DISABLED"
        hideForCombat(true)
        refresh()
    end))

    hooksecurefunc(GameTooltip, "SetOwner", probe("cursor SetOwner", function()
        defaultAnchored, onUnitFrame = false, false
        stop()
        faded = false
        hideForCombat()
    end))
    -- A unit hovered in the world is anchored to UIParent; any other owner of a
    -- unit tooltip is a unit frame: raid, party, player, or target.
    hooksecurefunc("GameTooltip_SetDefaultAnchor", probe("cursor SetDefaultAnchor", function(tooltip, parent)
        if tooltip ~= GameTooltip then return end
        defaultAnchored = true
        local owner = util.readable(parent)
        onUnitFrame = owner ~= nil and owner ~= UIParent
    end))

    -- The game re-places a default tooltip when it refreshes; undone at once.
    hooksecurefunc(GameTooltip, "SetPoint", probe("cursor SetPoint", function()
        if native and native.hidingInCombat then hideForCombat() end
        if follower:IsShown() and not placing then
            anchoredHeight = nil
            refresh()
        end
    end))

    -- Return to the real anchor before Native saves it for parking. Saving
    -- our tracker instead would lose the default position on the next hover.
    if GameTooltip.FadeOut then
        hooksecurefunc(GameTooltip, "FadeOut", probe("cursor FadeOut", function(self)
            faded = true
            if util.canModify(self) and follower:IsShown() then restoreAnchor(true) end
        end))
    end

    -- Cleared before every new content, so a tooltip type left off is not dragged along.
    GameTooltip:HookScript("OnTooltipCleared", probe("cursor OnTooltipCleared", function()
        -- A refresh can reuse the same owner and anchor. Restore before
        -- forgetting it, so its next handover cannot save our cursor position.
        -- The panel stays where it stands: an action button refills its item
        -- every .2 s, and the panel cannot follow it back to the cursor until
        -- its comparisons finish, a frame or two later.
        restoreAnchor(true)
        stop()
        holdsData = false
    end))
    GameTooltip:HookScript("OnHide", probe("cursor OnHide", function()
        stop()
        faded = false
        hideForCombat()
    end))

    for _, tooltipType in ipairs(ns.TOOLTIP_TYPES) do
        for _, typeName in ipairs(tooltipType.types) do
            local dataType = TYPES[typeName]
            if dataType then
                ns.Processor.onData("cursor", dataType, function(tooltip)
                    if tooltip == GameTooltip then
                        holdsData = true
                        hideForCombat()
                        cursorKey = tooltipType.cursor
                        refresh(true)
                    end
                end)
            end
        end
    end
end
