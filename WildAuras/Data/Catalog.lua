-- WildAuras - native item catalog. Combines WildAuras loot, quest, tier set,
-- BiS and item stat data with item info from the game client. Powers the BiS
-- Manager, Loot Browser, Loot Finder and Boss Journal with no extra add-on.
local _, WA = ...
local U = WA.Util
local Cat = { items = {}, info = {}, requested = {}, rev = 0, built = false, sources = {}, slotCache = {} }
WA.Catalog = Cat

-- Equipment slot numbers used by the client (1 to 19).
local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist",
    [7] = "Legs", [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring 1",
    [12] = "Ring 2", [13] = "Trinket 1", [14] = "Trinket 2", [15] = "Back",
    [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged / Relic",
}
Cat.SLOT_NAMES = SLOT_NAMES

local EQUIP_INV = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 },
    INVTYPE_CLOAK = { 15 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HANDS = { 10 }, INVTYPE_WAIST = { 6 },
    INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_WEAPON = { 16, 17 },
    INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 },
    INVTYPE_2HWEAPON = { 16 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
    INVTYPE_RELIC = { 18 }, INVTYPE_WAND = { 18 },
}
-- ItemStats inventory type numbers to equipment slots.
local STATS_INV = {
    [1] = { 1 }, [2] = { 2 }, [3] = { 3 }, [5] = { 5 }, [6] = { 6 }, [7] = { 7 },
    [8] = { 8 }, [9] = { 9 }, [10] = { 10 }, [11] = { 11, 12 }, [12] = { 13, 14 },
    [13] = { 16, 17 }, [14] = { 17 }, [15] = { 18 }, [16] = { 15 }, [17] = { 16 },
    [20] = { 5 }, [21] = { 16 }, [22] = { 17 }, [23] = { 17 }, [25] = { 18 },
    [26] = { 18 }, [27] = { 18 },
}
-- Journal slot words to equipment slots.
local SLOT_WORDS = {
    Head = { 1 }, Neck = { 2 }, Shoulder = { 3 }, Back = { 15 }, Chest = { 5 },
    Wrist = { 9 }, Hands = { 10 }, Waist = { 6 }, Legs = { 7 }, Feet = { 8 },
    Finger = { 11, 12 }, Trinket = { 13, 14 }, ["One-Hand"] = { 16, 17 },
    ["Main Hand"] = { 16 }, ["Two-Hand"] = { 16 }, ["Off Hand"] = { 17 },
    Shield = { 17 }, ["Held In Off-hand"] = { 17 }, Ranged = { 18 }, Relic = { 18 },
    Thrown = { 18 }, Wand = { 18 },
}
-- BiS list slot numbers (same numbers as equipment slots) to slots.
local BIS_SLOT_INV = {
    [1] = { 1 }, [2] = { 2 }, [3] = { 3 }, [5] = { 5 }, [6] = { 6 }, [7] = { 7 },
    [8] = { 8 }, [9] = { 9 }, [10] = { 10 }, [11] = { 11, 12 }, [12] = { 11, 12 },
    [13] = { 13, 14 }, [14] = { 13, 14 }, [15] = { 15 }, [16] = { 16 }, [17] = { 17 },
    [18] = { 18 },
}
local ARMOR_RANK = { Cloth = 1, Leather = 2, Mail = 3, Plate = 4 }
local ARMOR_MAX = {
    WARRIOR = "Plate", PALADIN = "Plate", HUNTER = "Mail", SHAMAN = "Mail",
    ROGUE = "Leather", DRUID = "Leather", PRIEST = "Cloth", MAGE = "Cloth", WARLOCK = "Cloth",
}
local CLASS_STATS = {
    WARRIOR = { [4] = true }, PALADIN = { [4] = true, [5] = true },
    HUNTER = { [3] = true }, ROGUE = { [3] = true },
    PRIEST = { [5] = true }, SHAMAN = { [5] = true, [4] = true, [3] = true },
    MAGE = { [5] = true }, WARLOCK = { [5] = true },
    DRUID = { [5] = true, [3] = true, [4] = true },
}
local PRIMARY_STATS = { [3] = true, [4] = true, [5] = true }
Cat.ARMOR_MAX = ARMOR_MAX

local function CopyInv(list)
    local set = {}
    for _, slot in ipairs(list or {}) do set[slot] = true end
    return next(set) and set or nil
end

local ARMOR_STEP = { HUNTER = { 40, "Mail" }, SHAMAN = { 40, "Mail" }, WARRIOR = { 40, "Plate" }, PALADIN = { 40, "Plate" } }

local function ReadTableItem(a)
    return {
        name = U.Str(a.itemName or a.name),
        quality = tonumber(a.quality),
        itemLevel = tonumber(a.itemLevel),
        requiredLevel = tonumber(a.requiredLevel or a.minLevel or a.reqLevel),
        itemType = U.Str(a.itemType),
        itemSubType = U.Str(a.itemSubType or a.subType),
        equipLoc = U.Str(a.itemEquipLoc or a.equipLoc),
    }
end

local function ReadClientItem(id)
    local info = { id = id }
    if C_Item and C_Item.GetItemInfo then
        local ok, a, b, c, d, e, f, g, h, i = pcall(C_Item.GetItemInfo, id)
        if ok then
            if type(a) == "table" then
                local t = ReadTableItem(a)
                info.name, info.quality, info.itemLevel = t.name, t.quality, t.itemLevel
                info.requiredLevel, info.itemType, info.itemSubType, info.equipLoc = t.requiredLevel, t.itemType, t.itemSubType, t.equipLoc
            else
                info.name = U.Str(a)
                info.quality = tonumber(c)
                info.itemLevel = tonumber(d)
                info.requiredLevel = tonumber(e)
                info.itemType = U.Str(f)
                info.itemSubType = U.Str(g)
                info.equipLoc = U.Str(i)
            end
        end
    end
    if (not info.name or info.itemLevel == nil or info.equipLoc == nil or info.requiredLevel == nil) and GetItemInfo then
        local ok, a, b, c, d, e, f, g, h, i = pcall(GetItemInfo, id)
        if ok then
            if type(a) == "table" then
                local t = ReadTableItem(a)
                info.name = info.name or t.name
                info.quality = info.quality or t.quality
                info.itemLevel = info.itemLevel or t.itemLevel
                info.requiredLevel = info.requiredLevel or t.requiredLevel
                info.itemType = info.itemType or t.itemType
                info.itemSubType = info.itemSubType or t.itemSubType
                info.equipLoc = info.equipLoc or t.equipLoc
            else
                info.name = info.name or U.Str(a)
                info.quality = info.quality or tonumber(c)
                info.itemLevel = info.itemLevel or tonumber(d)
                info.requiredLevel = info.requiredLevel or tonumber(e)
                info.itemType = info.itemType or U.Str(f)
                info.itemSubType = info.itemSubType or U.Str(g)
                info.equipLoc = info.equipLoc or U.Str(i)
            end
        end
    end
    if (info.itemType == nil or info.itemSubType == nil or info.equipLoc == nil)
        and C_Item and C_Item.GetItemInfoInstant then
        local ok, a, b, c, d = pcall(C_Item.GetItemInfoInstant, id)
        if ok then
            if type(a) == "table" then
                info.itemType = info.itemType or U.Str(a.itemType)
                info.itemSubType = info.itemSubType or U.Str(a.itemSubType)
                info.equipLoc = info.equipLoc or U.Str(a.itemEquipLoc or a.equipLoc)
            else
                info.itemType = info.itemType or U.Str(b)
                info.itemSubType = info.itemSubType or U.Str(c)
                info.equipLoc = info.equipLoc or U.Str(d)
            end
        end
    end
    info.loaded = info.name ~= nil
    return info
end

function Cat.Request(id)
    id = tonumber(id)
    if not id or Cat.requested[id] then return end
    Cat.requested[id] = true
    if C_Item and C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, id)
    end
end

function Cat.Invalidate()
    Cat.rev = (Cat.rev or 0) + 1
    Cat._levelCache = nil
    Cat._worn = nil
end

-- Build the item index from WildAuras data once.
local function JournalSlotInv(row)
    local id = tonumber(row and row[1])
    local text = type(row and row[3]) == "string" and row[3] or ""
    local first = text:match("^%s*([^,]+)")
    if first then first = first:match("^%s*(.-)%s*$") end
    if first and SLOT_WORDS[first] then return SLOT_WORDS[first] end
    local stats = WA.ItemStats and WA.ItemStats[id or -1]
    if stats then return STATS_INV[tonumber(stats[1]) or -1] end
    return nil
end

function Cat.Ensure()
    if Cat.built then return Cat end
    Cat.built = true
    local function EnsureItem(rawID)
        local id = tonumber(rawID)
        if not id then return nil end
        local e = Cat.items[id]
        if not e then e = { id = id, sources = {} }; Cat.items[id] = e end
        return e
    end
    local function AddSource(e, src)
        for _, s in ipairs(e.sources) do
            if s.kind == src.kind and s.text == src.text and s.packKey == src.packKey
                and s.bossName == src.bossName and s.questName == src.questName then return end
        end
        e.sources[#e.sources + 1] = src
    end
    local J = WA.JournalData or {}
    for _, pack in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
        local j = J[pack.key]
        if j then
            local packName = pack.name or j.name or "Instance"
            for bi, boss in ipairs(j.bosses or {}) do
                local bossName = boss.name or "Boss"
                for _, row in ipairs(boss.loot or {}) do
                    local e = EnsureItem(row[1])
                    if e then
                        e.name = e.name or row[2]
                        e.quality = e.quality or tonumber(row[4])
                        e.slotText = e.slotText or row[3]
                        e.slotInvList = e.slotInvList or JournalSlotInv(row)
                        AddSource(e, {
                            kind = "drop", packKey = pack.key, packName = packName,
                            bossIndex = bi, bossName = bossName,
                            chance = tonumber(row[6]), chanceSource = row[8],
                            text = bossName .. ", " .. packName,
                        })
                    end
                end
            end
            for _, quest in ipairs(j.quests or {}) do
                local questName = tostring(quest.name or "Quest")
                for _, item in ipairs(quest.rewardItems or {}) do
                    local e = EnsureItem(item[1])
                    if e then
                        e.name = e.name or item[2]
                        e.quality = e.quality or tonumber(item[3])
                        AddSource(e, {
                            kind = "quest", packKey = pack.key, packName = packName,
                            questName = questName, questId = quest.id,
                            text = "Quest: " .. questName,
                        })
                    end
                end
                if type(quest.startItem) == "table" then
                    local e = EnsureItem(quest.startItem[1])
                    if e then
                        e.name = e.name or quest.startItem[2]
                        AddSource(e, {
                            kind = "quest", packKey = pack.key, packName = packName,
                            questName = questName, questId = quest.id,
                            text = "Quest: " .. questName,
                        })
                    end
                end
            end
        end
    end
    for _, set in ipairs(WA.JournalTierSets or {}) do
        for _, item in ipairs(set.pieces or {}) do
            local e = EnsureItem(item[1])
            if e then
                e.name = e.name or item[2]
                e.quality = e.quality or tonumber(item[4]) or 4
                e.slotText = e.slotText or item[3]
                AddSource(e, { kind = "set", setName = set.name, text = "Tier set: " .. tostring(set.name or "Tier set") })
            end
        end
        for _, item in ipairs(set.crafted or {}) do
            local e = EnsureItem(item[1])
            if e then
                e.name = e.name or item[2]
                e.quality = e.quality or tonumber(item[4]) or 4
                e.slotText = e.slotText or item[3]
                AddSource(e, { kind = "crafted", setName = set.name, text = "Crafted, " .. tostring(set.name or "tier set") })
            end
        end
    end
    local D = WA.BiSData or {}
    local bisSources = D.sources or {}
    for _, spec in ipairs(D.specs or {}) do
        for slot, list in pairs(spec.slots or {}) do
            local invs = BIS_SLOT_INV[tonumber(slot) or -1]
            for _, rawID in ipairs(list) do
                local e = EnsureItem(rawID)
                if e then
                    if not e.slotInvList and invs then e.slotInvList = CopyInv(invs) end
                    local source = bisSources[tonumber(rawID) or -1]
                    if type(source) == "string" and source ~= "" then e.bisSource = e.bisSource or source end
                end
            end
        end
        for _, rawID in ipairs(spec.trinkets or {}) do
            local e = EnsureItem(rawID)
            if e then
                e.slotInvList = e.slotInvList or CopyInv({ 13, 14 })
                local source = bisSources[tonumber(rawID) or -1]
                if type(source) == "string" and source ~= "" then e.bisSource = e.bisSource or source end
            end
        end
    end
    return Cat
end

function Cat.Info(id)
    id = tonumber(id)
    if not id then return nil end
    Cat.Ensure()
    local cached = Cat.info[id]
    if cached then return cached end
    local info = ReadClientItem(id)
    local e = Cat.items[id]
    if e then
        info.name = info.name or e.name
        info.quality = info.quality or tonumber(e.quality)
        info.slotText = info.slotText or e.slotText
    end
    if info.loaded then
        Cat.info[id] = info
    end
    return info
end

function Cat.Name(id)
    local info = Cat.Info(id)
    if info and info.name then return info.name end
    local e = Cat.items[tonumber(id) or -1]
    return e and e.name or ("Item " .. tostring(id))
end

function Cat.Quality(id)
    local info = Cat.Info(id)
    local e = Cat.items[tonumber(id) or -1]
    return tonumber(info and info.quality) or tonumber(e and e.quality) or 4
end

function Cat.ItemLevel(id)
    local info = Cat.Info(id)
    return info and tonumber(info.itemLevel) or nil
end

function Cat.RequiredLevel(id)
    local info = Cat.Info(id)
    return info and tonumber(info.requiredLevel) or nil
end

function Cat.Slots(id)
    id = tonumber(id)
    if not id then return nil end
    local cached = Cat.slotCache[id]
    if cached ~= nil then return cached or nil end
    Cat.Ensure()
    local set = {}
    local info = Cat.Info(id)
    local equip = info and info.equipLoc
    if equip and EQUIP_INV[equip] then
        for _, slot in ipairs(EQUIP_INV[equip]) do set[slot] = true end
    end
    if not next(set) then
        local e = Cat.items[id]
        if e and e.slotInvList then
            for slot in pairs(e.slotInvList) do set[slot] = true end
        end
    end
    if not next(set) then
        local stats = WA.ItemStats and WA.ItemStats[id]
        if stats then
            local list = STATS_INV[tonumber(stats[1]) or -1]
            for _, slot in ipairs(list or {}) do set[slot] = true end
        end
    end
    local result = next(set) and set or false
    Cat.slotCache[id] = result
    return result or nil
end

function Cat.FitsSlot(id, invSlot)
    local slots = Cat.Slots(id)
    return slots ~= nil and slots[tonumber(invSlot) or -1] == true
end

function Cat.SlotText(id)
    local info = Cat.Info(id)
    if info and type(info.slotText) == "string" and info.slotText ~= "" then return info.slotText end
    local slots = Cat.Slots(id)
    if not slots then return "" end
    for slot = 1, 19 do
        if slots[slot] then return SLOT_NAMES[slot] or "" end
    end
    return ""
end

-- Sources ---------------------------------------------------------------------
function Cat.BestSource(id)
    id = tonumber(id)
    if not id then return "Source not listed" end
    local e = Cat.Ensure().items[id]
    if not e then return "Source not listed" end
    local first
    local order = { quest = true, crafted = true, drop = true, set = true }
    for _, src in ipairs(e.sources) do
        if src.kind == "quest" then first = src.text; break end
    end
    if not first then
        for _, src in ipairs(e.sources) do
            if src.kind == "crafted" then first = src.text; break end
        end
    end
    if not first then
        for _, src in ipairs(e.sources) do
            if src.kind == "drop" then first = src.text; break end
        end
    end
    if not first then
        for _, src in ipairs(e.sources) do
            if order[src.kind] then first = src.text; break end
        end
    end
    return first or e.bisSource or "Source not listed"
end

function Cat.SourceLines(id)
    id = tonumber(id)
    local lines = {}
    if not id then return lines end
    local e = Cat.Ensure().items[id]
    if not e then return lines end
    for _, src in ipairs(e.sources) do
        lines[#lines + 1] = src.text
    end
    if #lines == 0 and type(e.bisSource) == "string" and e.bisSource ~= "" then
        lines[1] = e.bisSource
    end
    return lines
end

function Cat.DropSource(id)
    local e = Cat.Ensure().items[tonumber(id) or -1]
    if not e then return nil end
    for _, src in ipairs(e.sources) do
        if src.kind == "drop" then return src end
    end
    return nil
end

-- Player and class helpers -----------------------------------------------------
function Cat.PlayerClass()
    if UnitClass then
        local ok, _, token = pcall(UnitClass, "player")
        token = ok and U.Str(token) or nil
        if token then return token:upper() end
    end
    return nil
end

function Cat.Level()
    if type(UnitLevel) == "function" then
        local ok, level = pcall(UnitLevel, "player")
        level = ok and U.Number(level) or nil
        if level and level > 0 then return level end
    end
    return 60
end

function Cat.ArmorForClass(classToken)
    return classToken and ARMOR_MAX[classToken] or nil
end

function Cat.Allowed(id, classToken, level)
    id = tonumber(id)
    if not id then return false end
    classToken = classToken or Cat.PlayerClass()
    local info = Cat.Info(id)
    if classToken and ARMOR_MAX[classToken] and info and info.itemSubType then
        local subRank, maxRank = ARMOR_RANK[info.itemSubType], ARMOR_RANK[ARMOR_MAX[classToken]]
        local step = ARMOR_STEP[classToken]
        if maxRank and step and (level or Cat.Level()) < step[1] then maxRank = maxRank - 1 end
        if subRank and maxRank and subRank > maxRank then return false end
    end
    local stats = WA.ItemStats and WA.ItemStats[id]
    if stats and classToken and CLASS_STATS[classToken] then
        local hasPrimary, hasAllowed = false, false
        for i = 2, #stats do
            local statID = stats[i]
            if PRIMARY_STATS[statID] then
                hasPrimary = true
                if CLASS_STATS[classToken][statID] then hasAllowed = true end
            end
        end
        if hasPrimary and not hasAllowed then return false end
    end
    return true
end

-- Worn gear -------------------------------------------------------------------
function Cat.Worn()
    if Cat._worn then return Cat._worn end
    local worn = {}
    for slot = 1, 19 do
        local id
        if GetInventoryItemID then
            local ok, value = pcall(GetInventoryItemID, "player", slot)
            id = ok and tonumber(value) or nil
        end
        if id then
            Cat.Request(id)
            local info = Cat.Info(id)
            worn[slot] = {
                id = id, ilvl = info and tonumber(info.itemLevel) or 0,
                name = (info and info.name) or Cat.Name(id),
                quality = info and info.quality or Cat.Quality(id),
            }
        end
    end
    Cat._worn = worn
    return worn
end

function Cat.WornItem(slot)
    return Cat.Worn()[tonumber(slot) or -1]
end

local function WornIlvlForSlot(slot, worn)
    if slot == 11 or slot == 12 then
        return math.max((worn[11] and worn[11].ilvl) or 0, (worn[12] and worn[12].ilvl) or 0)
    elseif slot == 13 or slot == 14 then
        return math.max((worn[13] and worn[13].ilvl) or 0, (worn[14] and worn[14].ilvl) or 0)
    end
    return (worn[slot] and worn[slot].ilvl) or 0
end

-- Upgrade over worn gear: item level gain and the best slot, or nil.
function Cat.Upgrade(id)
    id = tonumber(id)
    if not id then return nil end
    Cat.Ensure()
    local info = Cat.Info(id)
    if not info or not info.loaded then
        Cat.Request(id)
        return nil
    end
    local ilvl = tonumber(info.itemLevel)
    if not ilvl or ilvl <= 0 then return nil end
    if not info.name then return nil end
    local level = Cat.Level()
    if info.requiredLevel and info.requiredLevel > level then return nil end
    local classToken = Cat.PlayerClass()
    if not Cat.Allowed(id, classToken, level) then return nil end
    local slots = Cat.Slots(id)
    if not slots then return nil end
    local worn = Cat.Worn()
    local bestGain, bestSlot
    for slot in pairs(slots) do
        local gain = ilvl - WornIlvlForSlot(slot, worn)
        if gain > 0 and (not bestGain or gain > bestGain) then
            bestGain, bestSlot = gain, slot
        end
    end
    if not bestGain then return nil end
    return bestGain, bestSlot
end

-- Leveling candidates per slot: items usable at or below the level, filtered by
-- class armor and primary stats, sorted by item level then quality.
function Cat.LevelCandidates(invSlot, classToken, level)
    Cat.Ensure()
    classToken = classToken or Cat.PlayerClass()
    level = level or Cat.Level()
    local key = tostring(classToken) .. "|" .. tostring(level) .. "|" .. tostring(Cat.rev)
    if not Cat._levelCache or Cat._levelCache.key ~= key then
        local bySlot = {}
        for id, e in pairs(Cat.items) do
            local info = Cat.Info(id)
            if info and info.loaded and info.name then
                local ilvl = tonumber(info.itemLevel)
                local req = tonumber(info.requiredLevel)
                if ilvl and ilvl > 0 and req ~= nil and req <= level and Cat.Allowed(id, classToken, level) then
                    local slots = Cat.Slots(id)
                    if slots then
                        local quality = tonumber(info.quality) or tonumber(e.quality) or 1
                        local entry = { id = id, ilvl = ilvl, quality = quality, req = req, info = info }
                        for slot in pairs(slots) do
                            bySlot[slot] = bySlot[slot] or {}
                            local list = bySlot[slot]
                            list[#list + 1] = entry
                        end
                    end
                end
            end
        end
        for _, list in pairs(bySlot) do
            table.sort(list, function(a, b)
                if a.ilvl ~= b.ilvl then return a.ilvl > b.ilvl end
                if a.quality ~= b.quality then return a.quality > b.quality end
                if (a.req or 0) ~= (b.req or 0) then return (a.req or 0) > (b.req or 0) end
                return tostring(a.info.name or "") < tostring(b.info.name or "")
            end)
        end
        Cat._levelCache = { key = key, bySlot = bySlot }
    end
    return Cat._levelCache.bySlot[tonumber(invSlot) or -1] or {}
end

-- Best leveling pick for each of the 18 slots.
function Cat.LevelingPicks(classToken, level, pinned)
    classToken = classToken or Cat.PlayerClass()
    level = level or Cat.Level()
    local out = {}
    for slot = 1, 18 do
        if slot ~= 4 and slot ~= 19 then
            local pinnedID = pinned and tonumber(pinned[tostring(slot)] or pinned[slot]) or nil
            local pick
            if pinnedID then
                local info = Cat.Info(pinnedID)
                local preq = info and tonumber(info.requiredLevel)
                if info and info.loaded and info.name and Cat.FitsSlot(pinnedID, slot)
                    and (preq == nil or preq <= level) and Cat.Allowed(pinnedID, classToken, level) then
                    pick = { id = pinnedID, ilvl = tonumber(info.itemLevel) or 0, quality = tonumber(info.quality) or 4,
                        req = tonumber(info.requiredLevel), info = info }
                end
            end
            if not pick then pick = Cat.LevelCandidates(slot, classToken, level)[1] end
            out[slot] = pick
        end
    end
    return out
end

-- Request item data for catalog items not loaded yet, a few per tick.
local pumping
function Cat.PumpRequests(budget)
    budget = budget or 120
    Cat.Ensure()
    if pumping then return end
    local sent = 0
    for id in pairs(Cat.items) do
        if not Cat.info[id] and not Cat.requested[id] then
            Cat.Request(id)
            sent = sent + 1
            if sent >= budget then break end
        end
    end
    if sent >= budget then
        pumping = true
        if C_Timer and C_Timer.After then
            C_Timer.After(0.35, function()
                pumping = nil
                Cat.PumpRequests(budget)
            end)
        else
            pumping = nil
        end
    end
end

-- Events ----------------------------------------------------------------------
local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "GET_ITEM_INFO_RECEIVED",
}) do
    events:RegisterEvent(event)
end
local itemDirty
events:SetScript("OnEvent", function(_, event)
    if event == "GET_ITEM_INFO_RECEIVED" then
        if itemDirty then return end
        itemDirty = true
        if C_Timer and C_Timer.After then
            C_Timer.After(0.8, function()
                itemDirty = nil
                Cat.Invalidate()
                if WA.BiS and WA.BiS.RefreshPage then WA.BiS:RefreshPage() end
                if WA.BossInfo and WA.Options and WA.Options.IsOpen and WA.Options:IsOpen()
                    and WA.Options.RefreshPage then
                    -- Boss pages refresh through their own state when the page is open.
                end
            end)
        else
            itemDirty = nil
        end
        return
    end
    Cat.Invalidate()
end)
