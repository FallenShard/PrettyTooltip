-- A bag item's .2 s refresh as the 1.60.1 client runs it, for refresh.py, with
-- every addon file loaded: FinalizeItemTooltip's comparison fill inside
-- SetBagItem, the main post-calls and Show, then the button's OnUpdate fill.
return function(makeWorld, sources, files, fixture, enums, options)
    local comparisonCount = options.comparisons or 1
    if comparisonCount >= 2 and fixture.comparisons[1] and not fixture.comparisons[2] then
        local first = fixture.comparisons[1]
        fixture.comparisons[2] = { tooltip = "ShoppingTooltip2", data = first.data, lines = first.lines }
    end
    local world = makeWorld(fixture, enums, function() end, false)
    -- The harness answers a missing key by scanning verb names on every read,
    -- most of a refresh's time here; the game answers in C. The answer depends
    -- on the key alone.
    local meta = getmetatable(UIParent)
    local index, answers = meta.__index, {}
    meta.__index = function(object, key)
        if world.counts then return index(object, key) end
        local answer = answers[key]
        if answer == nil then
            answer = index(object, key) or false
            answers[key] = answer
        end
        return answer or nil
    end
    local ns = {}
    for _, file in ipairs(files) do
        assert(loadstring(sources[file], "@" .. file))("PrettyTooltip", ns)
    end
    PrettyTooltipDB = {}
    local pending = {}
    C_Timer.After = function(_, callback) pending[#pending + 1] = callback end
    GetScreenWidth = function() return 1920 end

    local main = world.main
    local shopping = { ShoppingTooltip1, ShoppingTooltip2 }
    main.shoppingTooltips = shopping
    main.GetAnchorType = function() return "ANCHOR_RIGHT" end
    local base = {}
    for slot, tooltip in ipairs(shopping) do
        base[tooltip] = tooltip._lines and #tooltip._lines or 0
        tooltip.CompareHeader = CreateFrame("Frame", nil, tooltip)
        tooltip.CompareHeader.Label = tooltip.CompareHeader:CreateFontString()
        tooltip._data = tooltip._data or (fixture.comparisons[slot] and fixture.comparisons[slot].data)
    end
    local mainCount = #main._lines

    local function cleared(tooltip, count)
        for line = #tooltip._lines, count + 1, -1 do
            tooltip._lines[line], tooltip._left[line], tooltip._right[line] = nil, nil, nil
        end
        local script = tooltip:GetScript("OnTooltipCleared")
        if script then script(tooltip) end
    end
    local function postCalls(tooltip, data)
        for _, postCall in ipairs(world.postCalls[data.type] or {}) do postCall(tooltip, data) end
    end

    local deltas = {}
    local manager = {}
    TooltipComparisonManager = manager
    function manager:Initialize(tooltip)
        self.tooltip = tooltip
        for _, shoppingTooltip in ipairs(tooltip.shoppingTooltips) do
            shoppingTooltip:SetOwner(tooltip, "ANCHOR_NONE", 0, 0)
            shoppingTooltip:ClearAllPoints()
        end
    end
    function manager:SetItemTooltip(isPrimary)
        local tooltip = self.tooltip.shoppingTooltips[isPrimary and 1 or 2]
        local data = tooltip._data
        if comparisonCount < (isPrimary and 1 or 2) or not data then return end
        cleared(tooltip, base[tooltip])
        tooltip.CompareHeader:Show()
        tooltip.CompareHeader.Label:SetText("Equipped")
        postCalls(tooltip, data)
        tooltip:Show()
        if not isPrimary then return true end
        -- The stat changes, appended after Show; the game reuses its font strings.
        local rows = deltas[tooltip]
        if not rows then
            tooltip:AddLine(" ")
            tooltip:AddLine(ITEM_DELTA_DESCRIPTION)
            tooltip:AddLine("+6 Intellect", 0, 1, 0)
            tooltip:AddLine("-5 Stamina", 1, 0, 0)
            rows = {}
            for line = base[tooltip] + 1, #tooltip._lines do
                rows[#rows + 1] = { tooltip._lines[line], tooltip._left[line], tooltip._right[line] }
            end
            deltas[tooltip] = rows
        else
            for _, row in ipairs(rows) do
                local line = #tooltip._lines + 1
                tooltip._lines[line], tooltip._left[line], tooltip._right[line] = row[1], row[2], row[3]
                row[2]:SetText(row[2]._text)
            end
        end
        return true
    end
    function manager:AnchorShoppingTooltips(primaryShown, secondaryShown)
        local tooltip = self.tooltip
        local primary, secondary = tooltip.shoppingTooltips[1], tooltip.shoppingTooltips[2]
        primary:SetShown(primaryShown)
        secondary:SetShown(secondaryShown)
        primary:SetPoint("TOP", tooltip, 0, 0)
        if secondaryShown then
            secondary:SetPoint("TOP", tooltip, 0, 0)
            secondary:SetPoint("LEFT", tooltip, "RIGHT")
            primary:SetPoint("TOPLEFT", secondary, "TOPRIGHT")
        else
            primary:SetPoint("LEFT", tooltip, "RIGHT")
        end
    end
    local function compare(tooltip)
        if comparisonCount < 1 then return end
        manager:Initialize(tooltip)
        local primaryShown = manager:SetItemTooltip(true)
        local secondaryShown = manager:SetItemTooltip(false)
        manager:AnchorShoppingTooltips(primaryShown, secondaryShown)
    end

    world.fireEvent("ADDON_LOADED", "PrettyTooltip")
    local owner = CreateFrame("Button", "ContainerFrame1Item1", UIParent)
    main:SetOwner(owner, "ANCHOR_RIGHT")
    main:SetPoint("BOTTOMLEFT", owner, "TOPRIGHT", 0, 0)

    -- The game's fill, which shows the tooltip once every post-call has run.
    local processing = {}
    main.GetProcessingTooltipInfo = function() return processing end
    -- --appended: rows a later addon's post-call adds, as item counts are.
    local appended
    local function addRows(tooltip)
        if not appended then
            appended = {}
            for row = 1, options.appended or 0 do
                tooltip:AddLine("Addon row " .. row, 1, 1, 1)
                local line = #tooltip._lines
                appended[row] = { tooltip._lines[line], tooltip._left[line], tooltip._right[line] }
            end
            return
        end
        for _, row in ipairs(appended) do
            local line = #tooltip._lines + 1
            tooltip._lines[line], tooltip._left[line], tooltip._right[line] = row[1], row[2], row[3]
            row[2]:SetText(row[2]._text)
        end
    end

    -- --switch: another bag slot each refresh, its lines never read before. A
    -- color code the reader strips makes each text new.
    local switches, texts = 0, {}
    local function refresh()
        local panel = ns.ui.panels[main]
        if options.switch and panel then
            panel.key = {}
            switches = switches + 1
            for line, data in ipairs(main._data.lines) do
                texts[line] = texts[line] or data.leftText or ""
                data.leftText = texts[line] .. ("|c%08x|r"):format(switches)
            end
        end
        cleared(main, mainCount)
        compare(main)
        processing.tooltipData = main._data
        postCalls(main, main._data)
        addRows(main)
        main:Show()
        compare(main)
    end

    local updaters = {}
    local function frame(elapsed)
        local callbacks = pending
        pending = {}
        for _, callback in ipairs(callbacks) do callback() end
        for _, object in ipairs(updaters) do
            local script = object._scripts.OnUpdate
            if script and object._shown and (not object._parent or object._parent._shown) then script(object, elapsed) end
        end
    end

    local framesPerRefresh = options.framesPerRefresh or 12
    local worker = {}
    debugprofilestop = options.clock
    -- After warm-up, when every panel exists: the frames that update each frame.
    function worker.prepare()
        updaters = {}
        for _, object in ipairs(world.objects) do
            if object._scripts.OnUpdate then updaters[#updaters + 1] = object end
        end
    end
    function worker.cycle(count)
        for _ = 1, count do
            refresh()
            for _ = 1, framesPerRefresh do frame(.2 / framesPerRefresh) end
        end
    end
    function worker.frames(count)
        for _ = 1, count do frame(.2 / framesPerRefresh) end
    end
    function worker.allocation(run, count)
        collectgarbage("collect")
        collectgarbage("stop")
        local before = collectgarbage("count")
        run(count)
        local used = collectgarbage("count") - before
        collectgarbage("restart")
        return used / count
    end
    function worker.suspend(suspended) ns.Hooks.setSuspended(suspended) end
    function worker.shown()
        local panel, comparison = ns.ui.panels[main], ns.ui.panels[ShoppingTooltip1]
        return panel ~= nil and panel:IsShown() and main:GetAlpha() == 0
            and (comparisonCount < 1 or (comparison ~= nil and comparison:IsShown()))
    end

    -- Each scope's calls, own and total time per cycle, most own time first.
    -- With collection paused and the clock reading memory, times become KB.
    function worker.scopes(count, memory)
        local profiler, clock = ns.Profiler, debugprofilestop
        if memory then
            collectgarbage("collect")
            collectgarbage("stop")
            debugprofilestop = function() return collectgarbage("count") end
        end
        profiler.reset()
        profiler.on = true
        worker.cycle(count)
        profiler.on = false
        debugprofilestop = clock
        if memory then collectgarbage("restart") end
        local rows = {}
        for name, calls in pairs(profiler.calls) do
            if profiler.total[name] then
                rows[#rows + 1] = { name, calls / count, profiler.self[name] / count, profiler.total[name] / count }
            end
        end
        table.sort(rows, function(a, b) return a[3] > b[3] end)
        local out = {}
        for _, row in ipairs(rows) do out[#out + 1] = ("  %-32s %7.1f %10.4f %10.4f"):format(unpack(row)) end
        return table.concat(out, "\n")
    end

    -- Every period VM instructions, the running function and its callers.
    -- Time inside C functions, as string matching, is not sampled.
    function worker.sample(count, period)
        local own, inclusive, total = {}, {}, 0
        local function name(info)
            return info.short_src:gsub("^.*PrettyTooltip/", "") .. ":" .. (info.linedefined or 0)
                .. " " .. (info.name or "?")
        end
        debug.sethook(function()
            local info = debug.getinfo(2, "Sn")
            if not info then return end
            total = total + 1
            local key = name(info)
            own[key] = (own[key] or 0) + 1
            local seen = { [key] = true }
            inclusive[key] = (inclusive[key] or 0) + 1
            for level = 3, 16 do
                local outer = debug.getinfo(level, "Sn")
                if not outer then break end
                local outerKey = name(outer)
                if not seen[outerKey] then
                    seen[outerKey] = true
                    inclusive[outerKey] = (inclusive[outerKey] or 0) + 1
                end
            end
        end, "", period)
        worker.cycle(count)
        debug.sethook()
        local function top(counts, limit)
            local rows = {}
            for key, hits in pairs(counts) do rows[#rows + 1] = { key, hits } end
            table.sort(rows, function(a, b) return a[2] > b[2] end)
            local out = {}
            for row = 1, math.min(limit, #rows) do
                out[#out + 1] = ("  %5.1f%%  %s"):format(rows[row][2] / total * 100, rows[row][1])
            end
            return table.concat(out, "\n")
        end
        return "own:\n" .. top(own, 25) .. "\nwith what they call:\n" .. top(inclusive, 30)
    end
    return worker
end
