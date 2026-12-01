-- Forever unit specialization and talent-point row.
-- Forever only: talent trees and specialization display.
-- Forever unit details, using ChonkyCharacterSheet-compatible item-level reads and serialized Inspect.
local _, ns = ...
local UNIT = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
local descriptor = ns.TooltipTypes and ns.TooltipTypes[UNIT]
if not descriptor then return end

local CACHE_LIFETIME = 600
local INSPECT_TIMEOUT = 4.0
local INSPECT_RETRY_DELAY = 0.15
local INSPECT_REQUEST_INTERVAL = 0.15
local MAX_INSPECT_QUEUE = 24
local talentCache, inspectFailedAt = {}, {}
local inspectQueue, queuedInspect = {}, {}
local activeInspect, inspectPumpScheduled, lastInspectRequest = nil, false, 0
local refreshTooltipFor

local function IsProtectedValue(v)
    if v == nil then return false end
    if type(issecretvalue) == "function" then
        local ok, result = pcall(issecretvalue, v)
        if ok then return result end
    end
    return false
end

local function SafeString(v)
    if IsProtectedValue(v) or type(v) ~= "string" then return nil end
    return v
end

local function SafeNumber(v)
    if IsProtectedValue(v) or type(v) ~= "number" then return nil end
    return v
end

local ForeverSpecs = {
    WARRIOR = {
        { name = "武器", icon = "Interface\\Icons\\Ability_Rogue_Eviscerate" },
        { name = "狂怒", icon = "Interface\\Icons\\Ability_Warrior_InnerRage" },
        { name = "防护", icon = "Interface\\Icons\\INV_Shield_06" },
    },
    PALADIN = {
        { name = "神圣", icon = "Interface\\Icons\\Spell_Holy_HolyBolt" },
        { name = "防护", icon = "Interface\\Icons\\Spell_Holy_DevotionAura" },
        { name = "惩戒", icon = "Interface\\Icons\\Spell_Holy_AuraOfLight" },
    },
    HUNTER = {
        { name = "野兽控制", icon = "Interface\\Icons\\Ability_Hunter_BeastTaming" },
        { name = "射击", icon = "Interface\\Icons\\Ability_Marksmanship" },
        { name = "生存", icon = "Interface\\Icons\\Ability_Hunter_SwiftStrike" },
    },
    ROGUE = {
        { name = "刺杀", icon = "Interface\\Icons\\Ability_Rogue_Eviscerate" },
        { name = "战斗", icon = "Interface\\Icons\\Ability_BackStab" },
        { name = "敏锐", icon = "Interface\\Icons\\Ability_Stealth" },
    },
    PRIEST = {
        { name = "戒律", icon = "Interface\\Icons\\Spell_Holy_WordFortitude" },
        { name = "神圣", icon = "Interface\\Icons\\Spell_Holy_HolyBolt" },
        { name = "暗影", icon = "Interface\\Icons\\Spell_Shadow_ShadowWordPain" },
    },
    SHAMAN = {
        { name = "元素", icon = "Interface\\Icons\\Spell_Nature_Lightning" },
        { name = "增强", icon = "Interface\\Icons\\Spell_Nature_LightningShield" },
        { name = "恢复", icon = "Interface\\Icons\\Spell_Nature_MagicImmunity" },
    },
    MAGE = {
        { name = "奥术", icon = "Interface\\Icons\\Spell_Holy_MagicalSentry" },
        { name = "火焰", icon = "Interface\\Icons\\Spell_Fire_FlameBolt" },
        { name = "冰霜", icon = "Interface\\Icons\\Spell_Frost_FrostBolt02" },
    },
    WARLOCK = {
        { name = "痛苦", icon = "Interface\\Icons\\Spell_Shadow_DeathCoil" },
        { name = "恶魔学识", icon = "Interface\\Icons\\Spell_Shadow_Metamorphosis" },
        { name = "毁灭", icon = "Interface\\Icons\\Spell_Shadow_RainOfFire" },
    },
    DRUID = {
        { name = "平衡", icon = "Interface\\Icons\\Spell_Nature_StarFall" },
        { name = "野性战斗", icon = "Interface\\Icons\\Ability_Racial_BearForm" },
        { name = "恢复", icon = "Interface\\Icons\\Spell_Nature_HealingTouch" },
    },
    DEATHKNIGHT = {
        { name = "鲜血", icon = "Interface\\Icons\\Spell_Deathknight_BloodPresence" },
        { name = "冰霜", icon = "Interface\\Icons\\Spell_Deathknight_FrostPresence" },
        { name = "邪恶", icon = "Interface\\Icons\\Spell_Deathknight_UnholyPresence" },
    },
}

local function classColor(unit)
    if not unit then return end
    local ok, _, class = pcall(UnitClass, unit)
    if not ok or IsProtectedValue(class) or type(class) ~= "string" then return end
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if not color or IsProtectedValue(color.r) or IsProtectedValue(color.g) or IsProtectedValue(color.b) then
        return
    end
    return color
end

local function colorName(name, unit)
    local color = classColor(unit)
    if color then
        return string.format("|cff%02x%02x%02x%s|r",
            math.floor((color.r or 1) * 255 + .5),
            math.floor((color.g or 1) * 255 + .5),
            math.floor((color.b or 1) * 255 + .5), name)
    end
    return "|cff00ff00" .. name .. "|r"
end

local function GetTalentConfigID(isInspect)
    if isInspect then
        if not (C_Traits and C_Traits.HasValidInspectData
            and C_Traits.HasValidInspectData()) then
            return nil
        end
        return Constants and Constants.TraitConsts
            and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID
    end
    return C_ClassTalents and C_ClassTalents.GetActiveConfigID
        and C_ClassTalents.GetActiveConfigID()
end

local SpecIDsByClass = {
    WARRIOR = { 71, 72, 73 },
    PALADIN = { 65, 66, 70 },
    HUNTER = { 253, 254, 255 },
    ROGUE = { 259, 260, 261 },
    PRIEST = { 256, 257, 258 },
    SHAMAN = { 262, 263, 264 },
    MAGE = { 62, 63, 64 },
    WARLOCK = { 265, 266, 267 },
    DRUID = { 102, 103, 104, 105 },
    DEATHKNIGHT = { 250, 251, 252 },
}

local function GetUnitSpecialization(unit, isInspect, classFile)
    local specID, specIndex

    if unit == "player" then
        if type(GetSpecialization) == "function" then
            local ok, value = pcall(GetSpecialization)
            if ok then specIndex = SafeNumber(value) end
        end
        if specIndex and type(GetSpecializationInfo) == "function" then
            local ok, value = pcall(GetSpecializationInfo, specIndex)
            if ok then specID = SafeNumber(value) end
        end
    elseif isInspect and type(GetInspectSpecialization) == "function" then
        local ok, value = pcall(GetInspectSpecialization, unit)
        if ok then specID = SafeNumber(value) end
    end

    if not specIndex and specID and classFile then
        for index, id in ipairs(SpecIDsByClass[classFile] or {}) do
            if id == specID then specIndex = index; break end
        end
    end

    if not specID and specIndex and type(GetSpecializationInfo) == "function" then
        local ok, value = pcall(GetSpecializationInfo, specIndex)
        if ok then specID = SafeNumber(value) end
    end

    return specIndex, specID
end

local function GetDisplayGroups(treeID)
    if not (C_Traits and type(C_Traits.GetGroupDisplayInfoByTreeID) == "function") then
        return nil
    end
    local ok, groups = pcall(C_Traits.GetGroupDisplayInfoByTreeID, treeID)
    if ok and type(groups) == "table" then return groups end
end

local function HasGroupID(groupIDs, wanted)
    if type(groupIDs) ~= "table" or not wanted then return false end
    for _, groupID in ipairs(groupIDs) do
        if groupID == wanted then return true end
    end
    return false
end

local function GetTalentInfo(unit, isInspect)
    if not (C_Traits and type(C_Traits.GetConfigInfo) == "function"
        and type(C_Traits.GetTreeCurrencyInfo) == "function") then
        return nil
    end

    local ok, result = pcall(function()
        local configID
        if unit == "player" then
            configID = C_ClassTalents and type(C_ClassTalents.GetActiveConfigID) == "function"
                and C_ClassTalents.GetActiveConfigID()
        else
            configID = GetTalentConfigID(isInspect)
        end
        if not configID then return nil end

        local configInfo = C_Traits.GetConfigInfo(configID)
        if type(configInfo) ~= "table" or type(configInfo.treeIDs) ~= "table"
            or not configInfo.treeIDs[1] then
            return nil
        end

        local _, classFile = UnitClass(unit)
        classFile = SafeString(classFile)
        local specIndex, specID = GetUnitSpecialization(unit, isInspect, classFile)

        -- In Forever, one class tree contains multiple specialization display
        -- groups. They are not separate treeIDs.
        local treeID = configInfo.treeIDs[1]
        local groups = GetDisplayGroups(treeID)
        local groupPoints, totalSpent = {}, 0

        local currencies = C_Traits.GetTreeCurrencyInfo(configID, treeID, false)
        if type(currencies) == "table" then
            for _, currency in ipairs(currencies) do
                local spent = type(currency) == "table" and SafeNumber(currency.spent)
                if spent then totalSpent = totalSpent + spent end
            end
        end

        local groupByOrder = {}
        if groups then
            for _, group in ipairs(groups) do
                if type(group) == "table" then
                    local order = SafeNumber(group.orderIndex)
                    local groupID = SafeNumber(group.groupID)
                    if order and groupID then
                        groupByOrder[order + 1] = group
                        groupPoints[order + 1] = 0
                    end
                end
            end
        end

        if C_Traits.GetTreeNodes and C_Traits.GetNodeInfo and groups then
            local nodeIDs = C_Traits.GetTreeNodes(treeID)
            if type(nodeIDs) == "table" then
                for _, nodeID in ipairs(nodeIDs) do
                    local nodeInfo = C_Traits.GetNodeInfo(configID, nodeID)
                    if type(nodeInfo) == "table" then
                        local rank = SafeNumber(nodeInfo.currentRank) or 0
                        if rank > 0 and type(nodeInfo.groupIDs) == "table" then
                            for index, group in pairs(groupByOrder) do
                                if HasGroupID(nodeInfo.groupIDs, group.groupID) then
                                    groupPoints[index] = (groupPoints[index] or 0) + rank
                                end
                            end
                        end
                    end
                end
            end
        end

        local points, maxPoints, selectedIndex = {}, -1, nil
        for index = 1, #(groups or {}) do
            local group = groupByOrder[index]
            if group then
                local spent = SafeNumber(groupPoints[index]) or 0
                points[index] = spent
                if spent > maxPoints then
                    maxPoints, selectedIndex = spent, index
                end
            end
        end

        -- Prefer the actual player/inspect specialization. If that API is
        -- unavailable, infer it only when one display group has the most ranks.
        if specIndex and groupByOrder[specIndex] then
            selectedIndex = specIndex
        elseif maxPoints <= 0 then
            selectedIndex = nil
        end

        local selectedGroup = selectedIndex and groupByOrder[selectedIndex]
        local specName, specIcon
        if selectedGroup then
            specName = SafeString(selectedGroup.displayName)
            specIcon = selectedGroup.iconFileID or selectedGroup.icon
        end

        if (not specName or specName == "") and specID
            and type(GetSpecializationInfoByID) == "function" then
            local okSpec, _, name, _, icon = pcall(GetSpecializationInfoByID, specID)
            if okSpec then
                specName = SafeString(name)
                specIcon = specIcon or icon
            end
        end

        if not specName and classFile and ForeverSpecs[classFile] then
            local fallback = ForeverSpecs[classFile][selectedIndex or specIndex or 1]
            if fallback then
                specName = fallback.name
                specIcon = specIcon or fallback.icon
            end
        end

        if #points == 0 then
            -- Keep a truthful total rather than inventing three per-spec values
            -- when this client build does not expose group membership.
            if totalSpent <= 0 then return nil end
            points = { totalSpent }
        end

        local hasPoints = false
        for _, value in ipairs(points) do
            if (SafeNumber(value) or 0) > 0 then hasPoints = true; break end
        end
        if not hasPoints then
            if totalSpent <= 0 then return nil end
            points = { totalSpent }
        end

        return {
            name = specName,
            icon = specIcon,
            points = points,
        }
    end)

    if ok and type(result) == "table" then return result end
end

local function BuildTalentLine(info, unit)
    if not info or type(info.points) ~= "table" then return nil end
    local parts = {}
    for _, value in ipairs(info.points) do
        local point = SafeNumber(value)
        if point then parts[#parts + 1] = tostring(point) end
    end
    if #parts == 0 then return nil end

    local name = SafeString(info.name)
    if not name then name = "未知" end
    local icon = info.icon
    local iconText = ""
    if icon and not IsProtectedValue(icon) then
        iconText = " |T" .. tostring(icon) .. ":12:12:0:0:10:10:0:10:0:10|t"
    end
    return "|cffffd200专精：|r" .. colorName(name, unit) .. iconText
        .. " |cffD1C7B5(" .. table.concat(parts, "/") .. ")|r"
end

local function safeGUID(unit)
    if not unit or not UnitGUID then return nil end
    local ok, guid = pcall(UnitGUID, unit)
    if ok and not IsProtectedValue(guid) and type(guid) == "string" then return guid end
end

-- Read inspected units through the client's native inspect item-level API.
-- Do not reproduce another addon's equipment-slot averaging formula here:
-- its slot denominator and weapon rules may differ from the game client.

local scheduleInspectPump
local pumpInspectQueue

scheduleInspectPump = function(delay)
    if inspectPumpScheduled or not (C_Timer and type(C_Timer.After) == "function") then return end
    inspectPumpScheduled = true
    C_Timer.After(delay or 0, function()
        inspectPumpScheduled = false
        if pumpInspectQueue then pumpInspectQueue() end
    end)
end

pumpInspectQueue = function()
    if activeInspect then
        if GetTime() - activeInspect.time <= INSPECT_TIMEOUT then
            scheduleInspectPump(0.1)
            return
        end
        local timedOutGUID = activeInspect.guid
        inspectFailedAt[timedOutGUID] = GetTime()
        if type(ClearInspectPlayer) == "function" then pcall(ClearInspectPlayer) end
        activeInspect = nil
        if refreshTooltipFor then refreshTooltipFor(timedOutGUID) end
    end

    if #inspectQueue == 0 then return end
    if InCombatLockdown and InCombatLockdown() then return end

    local now = GetTime()
    local wait = INSPECT_REQUEST_INTERVAL - (now - lastInspectRequest)
    if wait > 0 then
        scheduleInspectPump(wait)
        return
    end

    local index = #inspectQueue
    for i = #inspectQueue, 1, -1 do
        if inspectQueue[i].priority then
            index = i
            break
        end
    end

    local entry = table.remove(inspectQueue, index)
    if not entry then return end
    if queuedInspect[entry.guid] == entry then queuedInspect[entry.guid] = nil end

    if safeGUID(entry.unit) ~= entry.guid then
        inspectFailedAt[entry.guid] = GetTime()
        if refreshTooltipFor then refreshTooltipFor(entry.guid) end
        scheduleInspectPump(0)
        return
    end

    local canOK, allowed = pcall(CanInspect, entry.unit)
    if not canOK or allowed ~= true then
        inspectFailedAt[entry.guid] = GetTime()
        if refreshTooltipFor then refreshTooltipFor(entry.guid) end
        scheduleInspectPump(0)
        return
    end

    if type(ClearInspectPlayer) == "function" then pcall(ClearInspectPlayer) end
    local notifyOK = pcall(NotifyInspect, entry.unit)
    if not notifyOK then
        inspectFailedAt[entry.guid] = GetTime()
        if refreshTooltipFor then refreshTooltipFor(entry.guid) end
        scheduleInspectPump(0)
        return
    end

    lastInspectRequest = now
    entry.time = now
    activeInspect = entry
    scheduleInspectPump(0.1)
end

local function queueInspect(unit, guid, priority)
    if not (unit and guid and type(CanInspect) == "function"
        and type(NotifyInspect) == "function") then return false end

    -- Without a timer there is no safe way to serialize Inspect requests.
    if not (C_Timer and type(C_Timer.After) == "function") then return false end

    if activeInspect and activeInspect.guid == guid then
        if priority then activeInspect.priority = true end
        scheduleInspectPump(0.1)
        return true
    end

    local existing = queuedInspect[guid]
    if existing then
        existing.unit = unit
        if priority then existing.priority = true end
        scheduleInspectPump(0)
        return true
    end

    if #inspectQueue >= MAX_INSPECT_QUEUE then
        local removed = table.remove(inspectQueue, 1)
        if removed and queuedInspect[removed.guid] == removed then
            queuedInspect[removed.guid] = nil
        end
    end

    local entry = {
        unit = unit,
        guid = guid,
        priority = priority and true or false,
        time = GetTime(),
    }
    queuedInspect[guid] = entry
    inspectQueue[#inspectQueue + 1] = entry

    -- A newly hovered unit takes priority over an older background request.
    if priority and activeInspect and activeInspect.guid ~= guid then
        local previous = activeInspect
        activeInspect = nil
        if type(ClearInspectPlayer) == "function" then pcall(ClearInspectPlayer) end
        previous.priority = false
        previous.time = GetTime()
        if not queuedInspect[previous.guid] then
            queuedInspect[previous.guid] = previous
            inspectQueue[#inspectQueue + 1] = previous
        end
    end

    scheduleInspectPump(0)
    return true
end

refreshTooltipFor = function(guid)
    if not (GameTooltip and GameTooltip.IsShown and GameTooltip.GetUnit) then return end
    local shownOK, isShown = pcall(GameTooltip.IsShown, GameTooltip)
    if not shownOK or not isShown then return end
    local ok, _, unit = pcall(GameTooltip.GetUnit, GameTooltip)
    if not ok or not unit or safeGUID(unit) ~= guid then return end
    if type(GameTooltip.RefreshData) == "function" then
        pcall(GameTooltip.RefreshData, GameTooltip)
    else
        pcall(GameTooltip.Show, GameTooltip)
    end
end


local function afterRead(model)
    if not model.isPlayer or not ns.option("unitTalentEnabled") then return end
    local unit = model.unit

    if model.isPreview then
        if model._prettyTooltipTalentPreviewAdded then return end
        model._prettyTooltipTalentPreviewAdded = true
        local classFile = SafeString(model.classFile) or "WARRIOR"
        local fallback = ForeverSpecs[classFile] and ForeverSpecs[classFile][1]
        local name = fallback and fallback.name or "武器"
        local color = classColor(unit) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile])
        local colorCode = color and string.format("%02x%02x%02x",
            math.floor((color.r or 1) * 255 + .5),
            math.floor((color.g or 1) * 255 + .5),
            math.floor((color.b or 1) * 255 + .5)) or "ffffff"
        model.extras[#model.extras + 1] = {
            left = "|cffffd200专精：|r|cff" .. colorCode .. name .. "|r"
                .. " |T" .. (fallback and fallback.icon or "Interface\\Icons\\Ability_Rogue_Eviscerate")
                .. ":12:12:0:0:10:10:0:10:0:10|t |cffD1C7B5(31/0/0)|r",
            right = "",
            styleKey = "unitSpecialization",
        }
        return
    end

    if not unit then return end
    local level = SafeNumber(model.level)
    if level and level < 10 then return end
    local guid = model.guid
    if IsProtectedValue(guid) or type(guid) ~= "string" then guid = safeGUID(unit) end

    if unit == "player" then
        local info = GetTalentInfo("player", false)
        local line = BuildTalentLine(info, "player")
        if line then
            model.extras[#model.extras + 1] = {
                left = line, right = "", styleKey = "unitSpecialization",
            }
        end
    elseif guid then
        local cached = talentCache[guid]
        if cached and GetTime() - cached.time < CACHE_LIFETIME then
            model.extras[#model.extras + 1] = {
                left = cached.line, right = "", styleKey = "unitSpecialization",
            }
        else
            local failedAt = inspectFailedAt[guid]
            local waitingText = "加载中..."
            if failedAt and GetTime() - failedAt < 6 then
                waitingText = "暂不可用"
            end
            model.extras[#model.extras + 1] = {
                left = "|cffffd200专精：|r|cff888888" .. waitingText .. "|r", right = "",
                styleKey = "unitSpecialization",
            }
            if not failedAt or GetTime() - failedAt >= 6 then
                queueInspect(unit, guid, true)
            end
        end
    end
end


-- Shared dispatcher for Forever unit-tooltip callbacks.
-- This function is defined in TalentInfo.lua (loaded before ItemLevel.lua in the
-- Forever TOC), so callback registration and execution order have one owner.
local UNIT_AFTER_READ_ORDER = { "itemLevel", "talent" }

ns.RegisterForeverUnitAfterRead = function(key, callback)
    if type(key) ~= "string" or type(callback) ~= "function" then return false end

    ns.ForeverUnitAfterReadCallbacks = ns.ForeverUnitAfterReadCallbacks or {}
    ns.ForeverUnitAfterReadCallbacks[key] = callback

    if ns.ForeverUnitAfterReadDispatcherInstalled then return true end

    descriptor.extension = descriptor.extension or {}
    local previousAfterRead = descriptor.extension.afterRead
    descriptor.extension.afterRead = function(model)
        if type(previousAfterRead) == "function" then
            pcall(previousAfterRead, model)
        end

        local callbacks = ns.ForeverUnitAfterReadCallbacks
        if not callbacks then return end

        for _, callbackKey in ipairs(UNIT_AFTER_READ_ORDER) do
            local registered = callbacks[callbackKey]
            if type(registered) == "function" then
                pcall(registered, model)
            end
        end
    end

    ns.ForeverUnitAfterReadDispatcherInstalled = true
    return true
end

ns.RegisterForeverUnitAfterRead("talent", afterRead)

local function readTalentInspect(entry, attempts)
    if activeInspect ~= entry then return end
    local guid, unit = entry.guid, entry.unit
    if safeGUID(unit) ~= guid then
        activeInspect = nil
        inspectFailedAt[guid] = GetTime()
        refreshTooltipFor(guid)
        scheduleInspectPump(0)
        return
    end

    local ready = true
    if ns.option("unitTalentEnabled") then
        local info = GetTalentInfo(unit, true)
        local line = BuildTalentLine(info, unit)
        if line then
            talentCache[guid] = { time = GetTime(), line = line }
        else
            ready = false
        end
    end

    -- ItemLevel.lua participates in this same serialized Inspect transaction.
    if ns.ForeverItemLevelInspectReady then
        local itemReady = ns.ForeverItemLevelInspectReady(unit, guid)
        if itemReady == false then ready = false end
    end

    if attempts > 0 and not ready then
        C_Timer.After(INSPECT_RETRY_DELAY, function()
            readTalentInspect(entry, attempts - 1)
        end)
        return
    end

    activeInspect = nil
    if ready then inspectFailedAt[guid] = nil else inspectFailedAt[guid] = GetTime() end
    refreshTooltipFor(guid)
    scheduleInspectPump(0)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("INSPECT_READY")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, event, guid)
    if event == "PLAYER_REGEN_ENABLED" then
        -- Requests queued during combat are resumed as soon as Inspect is safe.
        scheduleInspectPump(0)
        return
    end

    if IsProtectedValue(guid) or type(guid) ~= "string" then return end
    local entry = activeInspect
    if not entry or entry.guid ~= guid then return end
    readTalentInspect(entry, 24)
end)

-- Public bridge used by ItemLevel.lua; all Inspect requests remain serialized.
ns.RequestForeverTalentInspect = function(unit, guid, priority)
    if not unit or not guid then return false end
    local failedAt = inspectFailedAt[guid]
    if failedAt and GetTime() - failedAt < 6 then return false end
    return queueInspect(unit, guid, priority)
end

local function cleanupTalentCache()
    local now = GetTime()
    for guid, entry in pairs(talentCache) do
        if now - entry.time > 1800 then talentCache[guid] = nil end
    end
    for guid, failedAt in pairs(inspectFailedAt) do
        if now - failedAt > 120 then inspectFailedAt[guid] = nil end
    end
end
if C_Timer and type(C_Timer.NewTicker) == "function" then
    C_Timer.NewTicker(300, cleanupTalentCache)
end
