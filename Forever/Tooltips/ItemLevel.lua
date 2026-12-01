-- Forever item-level tooltip row.
-- Uses the game's native APIs only; does not reproduce equipment-slot averaging.
local _, ns = ...
local UNIT = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
local descriptor = ns.TooltipTypes and ns.TooltipTypes[UNIT]
if not descriptor then return end

local CACHE_LIFETIME = 600
local itemLevelCache = {}

local function IsProtectedValue(v)
    if v == nil then return false end
    if type(issecretvalue) == "function" then
        local ok, result = pcall(issecretvalue, v)
        if ok then return result end
    end
    return false
end

local function SafeNumber(v)
    if IsProtectedValue(v) or type(v) ~= "number" then return nil end
    return v
end

local function safeGUID(unit)
    if not unit or not UnitGUID then return nil end
    local ok, guid = pcall(UnitGUID, unit)
    if ok and not IsProtectedValue(guid) and type(guid) == "string" then return guid end
end

local function readInspectItemLevel(unit)
    if not unit then return nil end
    if C_PaperDollInfo and type(C_PaperDollInfo.GetInspectItemLevel) == "function" then
        local ok, value = pcall(C_PaperDollInfo.GetInspectItemLevel, unit)
        value = ok and SafeNumber(value) or nil
        if value and value > 0 then return value end
    end
    if type(GetInspectItemLevel) == "function" then
        local ok, value = pcall(GetInspectItemLevel, unit)
        value = ok and SafeNumber(value) or nil
        if value and value > 0 then return value end
    end
    return nil
end

local function readUnitItemLevel(unit)
    if unit ~= "player" or type(GetAverageItemLevel) ~= "function" then return nil end
    local ok, _, equipped = pcall(GetAverageItemLevel)
    if not ok then return nil end
    equipped = SafeNumber(equipped)
    if equipped and equipped > 0 then return equipped end
end

local function itemLevelRow(value)
    value = SafeNumber(value)
    if not value or value <= 0 then return nil end
    local color = value <= 285 and "808080" or value <= 298 and "1eff00"
        or value <= 311 and "0070ff" or value <= 324 and "a335ee"
        or value <= 334 and "ff8000" or "e6cc80"
    local locale = GetLocale and GetLocale() or "enUS"
    local label = (locale == "zhCN" or locale == "zhTW") and "物品等级：" or "ItemLevel: "
    return { left = label .. "|cff" .. color .. string.format("%.2f", value) .. "|r", right = "" }
end

-- Called by TalentInfo.lua while its serialized Inspect request is active.
ns.ForeverItemLevelInspectReady = function(unit, guid)
    if not ns.option("unitItemLevelEnabled") then return true end
    local value = readInspectItemLevel(unit)
    if value and value > 0 then
        itemLevelCache[guid] = { value = value, time = GetTime() }
        return true
    end
    return false
end

local function afterRead(model)
    if not model.isPlayer or not ns.option("unitItemLevelEnabled") then return end
    local unit = model.unit

    if model.isPreview then
        if model._prettyTooltipItemLevelPreviewAdded then return end
        model._prettyTooltipItemLevelPreviewAdded = true
        local row = itemLevelRow(61)
        if row then
            row.styleKey = "unitItemLevel"
            model.extras[#model.extras + 1] = row
        end
        return
    end

    if not unit then return end
    local level = SafeNumber(model.level)
    if level and level < 10 then return end

    if unit == "player" then
        local value = readUnitItemLevel(unit)
        local row = itemLevelRow(value)
        if row then
            row.styleKey = "unitItemLevel"
            model.extras[#model.extras + 1] = row
        end
        return
    end

    local guid = model.guid
    if IsProtectedValue(guid) or type(guid) ~= "string" then guid = safeGUID(unit) end
    if not guid then return end

    local cached = itemLevelCache[guid]
    if cached and GetTime() - cached.time < CACHE_LIFETIME then
        local row = itemLevelRow(cached.value)
        if row then
            row.styleKey = "unitItemLevel"
            model.extras[#model.extras + 1] = row
        end
        return
    end

    if ns.RequestForeverTalentInspect then
        ns.RequestForeverTalentInspect(unit, guid, true)
    end
end


-- Register with the single dispatcher owned by TalentInfo.lua.
-- The dispatcher always runs ItemLevel before specialization for consistent row order.
if type(ns.RegisterForeverUnitAfterRead) == "function" then
    ns.RegisterForeverUnitAfterRead("itemLevel", afterRead)
end

local function cleanupItemLevelCache()
    local now = GetTime()
    for guid, entry in pairs(itemLevelCache) do
        if now - entry.time > 1800 then itemLevelCache[guid] = nil end
    end
end
if C_Timer and type(C_Timer.NewTicker) == "function" then
    C_Timer.NewTicker(300, cleanupItemLevelCache)
end
