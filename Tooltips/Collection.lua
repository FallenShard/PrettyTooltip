-- Mounts and companion pets as the spell panel, as their tooltip is the spell
-- that summons them, and toys as their item's panel. The panel names what it is.
local _, ns = ...
local ui = ns.ui
local TYPES = Enum and Enum.TooltipDataType
local SPELL = TYPES and TYPES.Spell
if not (ui and SPELL and ui.renderView) then
    return
end

local tooltipData = ns.TooltipData
local util = ns.util
local isSecret = util.isSecret
local LABELS = { Mount = "Mount" }

local function collectionKey(_, data)
    if isSecret(data.lines) or type(data.lines) ~= "table" then return end
    local nested = tooltipData.nested(data)
    return nested and nested.type == SPELL and nested.id or nil
end

local function summonReader(label)
    return function(tooltip, data, game)
        if isSecret(data) or not data or isSecret(data.lines) or not data.lines then return end
        local nested = tooltipData.nested(data)
        if not nested or nested.type ~= SPELL then return end
        local model = ns.TooltipTypes[SPELL].read(tooltip, nested, game)
        if not model then return end
        model.tags = { { ns.L[label] } }
        return model
    end
end

local function renderSummon(panel, tooltip, model)
    ns.TooltipTypes[SPELL].render(panel, tooltip, model)
end

for typeName, label in pairs(LABELS) do
    if TYPES[typeName] then
        ui.defineTooltipType(TYPES[typeName], { read = summonReader(label), render = renderSummon,
            key = collectionKey, option = "collectionPanels" })
    end
end

-- A companion pet's tooltip is its summon spell's lines with no spell to
-- name, so the icon is the pet's, from the journal button the game passes it.
local COMPANION = TYPES.CompanionPet

local function companionName(data)
    if isSecret(data.lines) or type(data.lines) ~= "table" then return end
    local line = data.lines[1]
    if isSecret(line) or type(line) ~= "table" then return end
    return util.safeText(line.leftText)
end

local function journalPet(tooltip)
    local owner = util.call(tooltip.GetOwner, tooltip)
    if not util.canModify(owner) then return end
    local button = util.call(owner.GetParent, owner)
    if not util.canModify(button) then return end
    local petID = button.petID
    if not isSecret(petID) then return petID end
end

local function readCompanion(tooltip, data, game)
    if isSecret(data) or not data or not companionName(data) then return end
    local model = ns.TooltipTypes[SPELL].read(tooltip, { type = SPELL, lines = data.lines }, game)
    if not model then return end
    model.icon = model.icon or game.companionPetIcon(journalPet(tooltip))
    model.tags = { { ns.L["Pet"] } }
    return model
end

if COMPANION then
    ui.defineTooltipType(COMPANION, { read = readCompanion, render = renderSummon,
        key = function(_, data) return companionName(data) end, option = "collectionPanels" })
end

-- A toy's tooltip is its item's lines under the toy's own line types, which
-- the item reader reads once retyped. Copies: the game's data stays untouched.
local TOY, ITEM = TYPES.Toy, TYPES.Item
local LINE = Enum.TooltipDataLineType
if not (TOY and ITEM and LINE) then return end
local AS_ITEM = {}
if LINE.ToyName then AS_ITEM[LINE.ToyName] = LINE.ItemName end
if LINE.ToyEffect then AS_ITEM[LINE.ToyEffect] = LINE.ItemSpellTriggerOnUse end

local function toyKey(_, data)
    if isSecret(data.id) then return end
    return data.id
end

local function readToy(tooltip, data, game)
    if isSecret(data) or not data or isSecret(data.lines) or not data.lines or isSecret(data.id) then return end
    local lines = {}
    for index, line in ipairs(data.lines) do
        if isSecret(line) or type(line) ~= "table" or isSecret(line.type) then return end
        local copy = {}
        for field, value in pairs(line) do copy[field] = value end
        copy.type = AS_ITEM[line.type] or line.type
        lines[index] = copy
    end
    local model = ns.TooltipTypes[ITEM].read(tooltip, { type = ITEM, id = data.id, lines = lines }, game)
    if not model then return end
    model.slot = (model.slot and model.slot ~= "" and (model.slot .. " \194\183 ") or "") .. ns.L["Toy"]
    return model
end

local function renderToy(panel, tooltip, model)
    ns.TooltipTypes[ITEM].render(panel, tooltip, model)
end

ui.defineTooltipType(TOY, { read = readToy, render = renderToy, key = toyKey, option = "collectionPanels" })
