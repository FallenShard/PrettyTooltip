-- What an item disenchants into; the game has no API for it.
-- Forever only: retail's .toc leaves this file out.
local _, ns = ...
ns.provideData("disenchant")

local ARMOR, WEAPON = 4, 2
local UNCOMMON, RARE, EPIC = 2, 3, 4
local NEXUS = 20725
local NAMES = {
    [10940] = "Strange Dust", [11083] = "Soul Dust", [11137] = "Vision Dust", [11176] = "Dream Dust",
    [16204] = "Illusion Dust",
    [10938] = "Lesser Magic Essence", [10939] = "Greater Magic Essence",
    [10998] = "Lesser Astral Essence", [11082] = "Greater Astral Essence",
    [11134] = "Lesser Mystic Essence", [11135] = "Greater Mystic Essence",
    [11174] = "Lesser Nether Essence", [11175] = "Greater Nether Essence",
    [16202] = "Lesser Eternal Essence", [16203] = "Greater Eternal Essence",
    [10978] = "Small Glimmering Shard", [11084] = "Large Glimmering Shard",
    [11138] = "Small Glowing Shard", [11139] = "Large Glowing Shard",
    [11177] = "Small Radiant Shard", [11178] = "Large Radiant Shard",
    [14343] = "Small Brilliant Shard", [14344] = "Large Brilliant Shard",
    [NEXUS] = "Nexus Crystal",
}
-- For /ptip capture, which records each material's name and icon.
ns.disenchantMaterials = NAMES
-- { low, high, then chance, count, item for each outcome }. The last band
-- runs on to 99.
local RARE_BANDS = {
    { 11, 25, 100, 1, 10978 }, { 26, 30, 100, 1, 11084 }, { 31, 35, 100, 1, 11138 },
    { 36, 40, 100, 1, 11139 }, { 41, 45, 100, 1, 11177 }, { 46, 50, 100, 1, 11178 },
    { 51, 55, 100, 1, 14343 }, { 56, 99, 99.5, 1, 14344, .5, 1, NEXUS },
}
local THIRD = 33.333333333333
local EPIC_SHARDS = {
    { 40, 45, THIRD, 2, 11177, THIRD, 3, 11177, THIRD, 4, 11177 },
    { 46, 50, THIRD, 2, 11178, THIRD, 3, 11178, THIRD, 4, 11178 },
    { 51, 55, THIRD, 2, 14343, THIRD, 3, 14343, THIRD, 4, 14343 },
    { 56, 60, 100, 1, NEXUS },
}
local BANDS = {
    [ARMOR] = {
        [UNCOMMON] = {
            { 5, 15, 40, 1, 10940, 40, 2, 10940, 10, 1, 10938, 10, 2, 10938 },
            { 16, 20, 37.5, 2, 10940, 37.5, 3, 10940, 10, 1, 10939, 10, 2, 10939, 5, 1, 10978 },
            { 21, 25, 25, 4, 10940, 25, 5, 10940, 25, 6, 10940, 7.5, 1, 10998, 7.5, 2, 10998, 10, 1, 10978 },
            { 26, 30, 37.5, 1, 11083, 37.5, 2, 11083, 10, 1, 11082, 10, 2, 11082, 5, 1, 11084 },
            { 31, 35, 18.75, 2, 11083, 18.75, 3, 11083, 18.75, 4, 11083, 18.75, 5, 11083,
                10, 1, 11134, 10, 2, 11134, 5, 1, 11138 },
            { 36, 40, 37.5, 1, 11137, 37.5, 2, 11137, 10, 1, 11135, 10, 2, 11135, 5, 1, 11139 },
            { 41, 45, 18.75, 2, 11137, 18.75, 3, 11137, 18.75, 4, 11137, 18.75, 5, 11137,
                10, 1, 11174, 10, 2, 11174, 5, 1, 11177 },
            { 46, 50, 37.5, 1, 11176, 37.5, 2, 11176, 10, 1, 11175, 10, 2, 11175, 5, 1, 11178 },
            { 51, 55, 18.75, 2, 11176, 18.75, 3, 11176, 18.75, 4, 11176, 18.75, 5, 11176,
                10, 1, 16202, 10, 2, 16202, 5, 1, 14343 },
            { 56, 60, 37.5, 1, 16204, 37.5, 2, 16204, 10, 1, 16203, 10, 2, 16203, 5, 1, 14344 },
            { 61, 99, 18.75, 2, 16204, 18.75, 3, 16204, 18.75, 4, 16204, 18.75, 5, 16204,
                10, 2, 16203, 10, 3, 16203, 5, 1, 14344 },
        },
        [RARE] = RARE_BANDS,
        [EPIC] = { EPIC_SHARDS[1], EPIC_SHARDS[2], EPIC_SHARDS[3], EPIC_SHARDS[4],
            { 61, 99, 50, 1, NEXUS, 50, 2, NEXUS } },
    },
    [WEAPON] = {
        [UNCOMMON] = {
            { 6, 15, 10, 1, 10940, 10, 2, 10940, 40, 1, 10938, 40, 2, 10938 },
            { 16, 20, 10, 2, 10940, 10, 3, 10940, 37.5, 1, 10939, 37.5, 2, 10939, 5, 1, 10978 },
            { 21, 25, 5, 4, 10940, 5, 5, 10940, 5, 6, 10940, 37.5, 1, 10939, 37.5, 2, 10939, 10, 1, 10978 },
            { 26, 30, 10, 1, 11083, 10, 2, 11083, 37.5, 1, 10939, 37.5, 2, 10939, 5, 1, 11084 },
            { 31, 35, 5, 2, 11083, 5, 3, 11083, 5, 4, 11083, 5, 5, 11083, 37.5, 1, 11134, 37.5, 2, 11134, 5, 1, 11138 },
            { 36, 40, 10, 1, 11137, 10, 2, 11137, 37.5, 1, 11135, 37.5, 2, 11135, 5, 1, 11139 },
            { 41, 45, 5, 2, 11137, 5, 3, 11137, 5, 4, 11137, 5, 5, 11137, 37.5, 1, 11174, 37.5, 2, 11174, 5, 1, 11177 },
            { 46, 50, 10, 1, 11176, 10, 2, 11176, 37.5, 1, 11175, 37.5, 2, 11175, 5, 1, 11178 },
            { 51, 55, 5.5, 2, 11176, 5.5, 3, 11176, 5.5, 4, 11176, 5.5, 5, 11176,
                37.5, 1, 16202, 37.5, 2, 16202, 5, 1, 14343 },
            { 56, 60, 11, 1, 16204, 11, 2, 16204, 37.5, 1, 16203, 37.5, 2, 16203, 5, 1, 14344 },
            { 61, 99, 5.5, 2, 16204, 5.5, 3, 16204, 5.5, 4, 16204, 5.5, 5, 16204,
                37.5, 2, 16203, 37.5, 3, 16203, 5, 1, 14344 },
        },
        [RARE] = RARE_BANDS,
        [EPIC] = { EPIC_SHARDS[1], EPIC_SHARDS[2], EPIC_SHARDS[3], EPIC_SHARDS[4],
            { 61, 99, 33.3, 1, NEXUS, 66.6, 2, NEXUS } },
    },
}
local NOT_DISENCHANTABLE = { INVTYPE_BODY = true, INVTYPE_TABARD = true }
-- Wands enchanters make.
local CRAFTED_WANDS = { [11287] = true, [11288] = true, [11289] = true, [11290] = true }

local function band(classID, quality, level)
    for _, entry in ipairs(BANDS[classID][quality] or {}) do
        if level >= entry[1] and level <= entry[2] then return entry end
    end
end

-- Each count is listed apart; a material's counts at one chance each read
-- as one row, "2-5 Soul Dust 75%".
local function outcomes(entry)
    local list = {}
    for index = 3, #entry, 3 do
        local chance, count, id = entry[index], entry[index + 1], entry[index + 2]
        local last = list[#list]
        if last and last.id == id and last.each == chance and last.count[2] + 1 == count then
            last.count[2], last.chance = count, last.chance + chance
        else
            list[#list + 1] = { id = id, count = { count, count }, chance = chance, each = chance }
        end
    end
    return list
end

-- Classic's Enchanting needed by item level.
local function skillFor(level, quality)
    if level <= 20 then return quality == RARE and 25 or 1 end
    if level <= 60 then return 25 + math.floor((level - 21) / 5) * 25 end
    return 225
end

-- { skill, player, value, rows = { { id, name, icon, count, chance } } }, or
-- nil for an item that cannot be disenchanted. game answers the player's
-- Enchanting, the results' names and icons, and their auction prices.
function ns.disenchantFor(classID, quality, level, equipLoc, itemID, game)
    if classID ~= ARMOR and classID ~= WEAPON or CRAFTED_WANDS[itemID] then return end
    if type(quality) ~= "number" or type(level) ~= "number" or NOT_DISENCHANTABLE[equipLoc] then return end
    local entry = band(classID, quality, level)
    if not entry then return end
    local result = { skill = skillFor(level, quality), player = game.skill("Enchanting"), rows = {} }
    for _, outcome in ipairs(outcomes(entry)) do
        result.rows[#result.rows + 1] = {
            id = outcome.id, name = game.itemName(outcome.id) or NAMES[outcome.id], icon = game.itemIcon(outcome.id),
            count = outcome.count, chance = outcome.chance,
        }
    end
    -- Unpriced materials are left out.
    local value = 0
    for index = 3, #entry, 3 do
        local price = game.auctionPrice(entry[index + 2])
        if price then value = value + entry[index] * entry[index + 1] * price end
    end
    value = math.floor(value / 100)
    if value > 0 then result.value = value end
    return result
end
