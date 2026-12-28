-- WildAuras - Forever Leveling BiS bridge. Reads ForeverLevelingBiS_API at run
-- time when that add-on is installed (optional dependency). No data or code from
-- Forever Leveling BiS is copied into WildAuras.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util

local L = { rev = 0, gains = {}, scores = {}, sources = {}, MAX_SCAN = 2600 }
WA.Leveling = L

local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local QUALITY_COLORS = {
    [0] = { 0.62, 0.62, 0.62 }, [1] = { 1.00, 1.00, 1.00 }, [2] = { 0.12, 1.00, 0.00 },
    [3] = { 0.00, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1.00, 0.50, 0.00 },
    [6] = { 0.90, 0.80, 0.50 }, [7] = { 0.00, 0.80, 0.80 },
}
local SLOT_ORDER = {
    "Head", "Neck", "Shoulder", "Back", "Chest", "Wrist", "Hands", "Waist", "Legs", "Feet",
    "Finger", "Trinket", "One-Hand", "Two-Hand", "Main Hand", "Off Hand", "Shield",
    "Held In Off-hand", "Ranged", "Relic", "Thrown",
}
local SLOT_RANK, SLOT_SHORT = {}, {}
for i, name in ipairs(SLOT_ORDER) do SLOT_RANK[name] = i end
SLOT_SHORT["Held In Off-hand"] = "Held"
local INV_SLOT = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs",
    [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Finger", [12] = "Trinket",
    [13] = "One-Hand", [14] = "Off Hand", [15] = "Ranged", [16] = "Back", [17] = "Two-Hand",
    [20] = "Chest", [21] = "Main Hand", [22] = "Off Hand", [23] = "Held In Off-hand",
    [25] = "Thrown", [26] = "Ranged", [27] = "Relic",
}
local EQUIP_LOC_SLOT = {
    INVTYPE_HEAD = "Head", INVTYPE_NECK = "Neck", INVTYPE_SHOULDER = "Shoulder",
    INVTYPE_CLOAK = "Back", INVTYPE_CHEST = "Chest", INVTYPE_ROBE = "Chest",
    INVTYPE_WAIST = "Waist", INVTYPE_LEGS = "Legs", INVTYPE_FEET = "Feet",
    INVTYPE_WRIST = "Wrist", INVTYPE_HAND = "Hands", INVTYPE_FINGER = "Finger",
    INVTYPE_TRINKET = "Trinket", INVTYPE_WEAPON = "One-Hand", INVTYPE_2HWEAPON = "Two-Hand",
    INVTYPE_WEAPONMAINHAND = "Main Hand", INVTYPE_WEAPONOFFHAND = "Off Hand",
    INVTYPE_SHIELD = "Shield", INVTYPE_HOLDABLE = "Held In Off-hand",
    INVTYPE_RANGED = "Ranged", INVTYPE_RANGEDRIGHT = "Ranged", INVTYPE_THROWN = "Thrown",
    INVTYPE_RELIC = "Relic",
}
local SPEC_WORDS = {
    arms = "Arms", fury = "Fury", protection = "Protection", holy = "Holy",
    retribution = "Retribution", shockadin = "Shockadin", beastmastery = "Beast Mastery",
    marksmanship = "Marksmanship", survival = "Survival", survivalweave = "Melee Weave",
    survivalmelee = "Melee Survival", assassination = "Assassination", combat = "Combat",
    combatvenom = "Combat Venom", subtlety = "Subtlety", hemosealfate = "Hemo Seal Fate",
    discipline = "Discipline", shadow = "Shadow", elemental = "Elemental",
    enhancement = "Enhancement", restoration = "Restoration", arcane = "Arcane",
    arcanefire = "Arcane Fire", fire = "Fire", frostfire = "Frostfire", frost = "Frost",
    affliction = "Affliction", demonology = "Demonology", firebrand = "Fire Brand",
    destruction = "Destruction", balance = "Balance", feral = "Feral (Cat)", bear = "Bear",
}
local SETUP_NAMES = {
    twohand = "Two-Hand", dualwield = "Dual Wield", shield = "Shield",
    held = "Held Off-hand", onehand = "One-Hand",
}
local KIND_LABEL = { melee = "melee", white = "white swings", ranged = "ranged", spell = "spells" }
local CARD_SOURCE = { wowsims = "Level 60 preset", leveling = "Leveling order", pvp = "PvP build" }

local function RawAPI()
    local api = rawget(_G, "ForeverLevelingBiS_API")
    if type(api) ~= "table" then return nil end
    if type(api.GetSpec) ~= "function" or type(api.GetGain) ~= "function" then return nil end
    return api
end

function L.API()
    return RawAPI()
end

function L.Version()
    local api = RawAPI()
    return api and (tonumber(api.version) or 1) or 0
end

function L.UpgradeGain()
    local api = RawAPI()
    local v = api and tonumber(api.UPGRADE_GAIN)
    return v or 0.05
end

function L.Level()
    if type(UnitLevel) == "function" then
        local ok, level = pcall(UnitLevel, "player")
        level = ok and U.Number(level) or nil
        if level and level > 0 then return level end
    end
    return 60
end

function L.PlayerSpec()
    local api = RawAPI()
    if not api or type(api.GetSpec) ~= "function" then return nil end
    local ok, spec, setup, classFile = pcall(api.GetSpec)
    if not ok or type(spec) ~= "string" or spec == "" then return nil end
    return spec, setup, classFile
end

function L.Available()
    return L.PlayerSpec() ~= nil
end

function L.SpecLabel(raw)
    raw = tostring(raw or "")
    local key = raw
    local pvp = false
    if #key > 3 and key:sub(-3) == "pvp" then
        pvp = true
        key = key:sub(1, -4)
    end
    local label = SPEC_WORDS[key] or (key ~= "" and (key:sub(1, 1):upper() .. key:sub(2)) or "Spec")
    if pvp then label = label .. " PvP" end
    return label
end

function L.SlotName(slot)
    return SLOT_SHORT[slot] or slot or "Slot"
end

function L.SlotFor(id)
    id = tonumber(id)
    if not id then return nil end
    local stats = WA.ItemStats and WA.ItemStats[id]
    if stats then
        local mapped = INV_SLOT[tonumber(stats[1]) or -1]
        if mapped then return mapped end
    end
    if C_Item and C_Item.GetItemInfoInstant then
        local ok, a, b, c, d = pcall(C_Item.GetItemInfoInstant, id)
        local equipLoc
        if ok then
            if type(a) == "table" then equipLoc = U.Str(a.equipLoc or a[4]) else equipLoc = U.Str(d) end
        end
        if equipLoc and EQUIP_LOC_SLOT[equipLoc] then return EQUIP_LOC_SLOT[equipLoc] end
    end
    return nil
end

function L.Invalidate()
    L.rev = (L.rev or 0) + 1
    L.gains = {}
    L.scores = {}
    L.upgradeCache = nil
    L.overviewCache = nil
    L._wishKey, L._wishSet = nil, nil
end

function L.Gain(id)
    id = tonumber(id)
    if not id then return nil end
    local api = RawAPI()
    if not api or type(api.GetGain) ~= "function" then return nil end
    local cached = L.gains[id]
    if cached ~= nil then return cached or nil end
    if not L.Available() then return nil end
    local ok, gain, loading = pcall(api.GetGain, id)
    if not ok then return nil end
    if loading then return nil end
    if type(gain) ~= "number" then
        L.gains[id] = false
        return nil
    end
    L.gains[id] = gain
    return gain
end

function L.Score(id)
    id = tonumber(id)
    if not id then return nil end
    local api = RawAPI()
    if not api or type(api.ScoreItem) ~= "function" then return nil end
    local cached = L.scores[id]
    if cached ~= nil then return cached or nil end
    if not L.Available() then return nil end
    local ok, score, loading = pcall(api.ScoreItem, id)
    if not ok then return nil end
    if loading then return nil end
    if type(score) ~= "number" then
        L.scores[id] = false
        return nil
    end
    L.scores[id] = score
    return score
end

function L.WishSet()
    local key = tostring(L.rev)
    if L._wishKey == key and L._wishSet then return L._wishSet end
    local set = {}
    local api = RawAPI()
    if api and type(api.GetWishLists) == "function" then
        local ok, lists = pcall(api.GetWishLists)
        if ok and type(lists) == "table" then
            for _, list in ipairs(lists) do
                for _, entry in ipairs(list.items or {}) do
                    local id = tonumber(entry.id)
                    if id then set[id] = true end
                end
            end
        end
    end
    L._wishKey, L._wishSet = key, set
    return set
end

function L.IsWished(id)
    return L.WishSet()[tonumber(id) or -1] == true
end

local function FormatSource(source)
    if type(source) ~= "table" then return nil end
    local kind = source.type
    if kind == "quest" then
        return "Quest: " .. tostring(source.name or "Quest")
    elseif kind == "drop" then
        local parts = { "Drop: " .. tostring(source.npc or "Boss") }
        if type(source.zone) == "string" and source.zone ~= "" then parts[#parts + 1] = source.zone end
        local text = table.concat(parts, ", ")
        if tonumber(source.pct) then text = text .. string.format(" (%.1f%%)", tonumber(source.pct)) end
        return text
    elseif kind == "boe" then
        if type(source.zone) == "string" and source.zone ~= "" then
            return "Auction House (" .. source.zone .. ")"
        end
        return "Auction House (world drop)"
    elseif kind == "vendor" then
        local parts = { "Vendor: " .. tostring(source.npc or "Merchant") }
        if type(source.zone) == "string" and source.zone ~= "" then parts[#parts + 1] = source.zone end
        return table.concat(parts, ", ")
    elseif kind == "crafted" then
        return "Crafted: " .. tostring(source.profession or "Crafting")
    end
    return nil
end

function L.SourceText(id)
    id = tonumber(id)
    if not id then return nil end
    local cached = L.sources[id]
    if cached ~= nil then return cached or nil end
    local api = RawAPI()
    if not api or type(api.GetSources) ~= "function" then return nil end
    local ok, list = pcall(api.GetSources, id)
    if not ok or type(list) ~= "table" then
        L.sources[id] = false
        return nil
    end
    local first, count = nil, 0
    for _, source in ipairs(list) do
        local text = FormatSource(source)
        if text then
            if not first then first = text end
            count = count + 1
        end
    end
    if not first then
        L.sources[id] = false
        return nil
    end
    if count > 1 then first = first .. " (+" .. tostring(count - 1) .. " more)" end
    L.sources[id] = first
    return first
end

local function ReadItemInfo(a, b, c, d, e)
    if type(a) == "table" then
        local name = a.itemName or a.name
        return U.Str(name), tonumber(a.quality) or tonumber(c), tonumber(a.requiredLevel) or tonumber(e)
    end
    return U.Str(a), tonumber(c), tonumber(e)
end

local function ItemBasic(id)
    id = tonumber(id)
    if not id then return nil end
    local name, quality, reqLevel
    if C_Item and C_Item.GetItemInfo then
        local ok, a, b, c, d, e = pcall(C_Item.GetItemInfo, id)
        if ok then name, quality, reqLevel = ReadItemInfo(a, b, c, d, e) end
    end
    if not name then name = U.ItemName(id) end
    if not quality and GetItemInfo then
        local ok, a, b, c, d, e = pcall(GetItemInfo, id)
        if ok then
            local n2, q2, r2 = ReadItemInfo(a, b, c, d, e)
            name = name or n2
            quality = quality or q2
            reqLevel = reqLevel or r2
        end
    end
    return { id = id, name = name, quality = quality, reqLevel = reqLevel }
end

local function JournalSlotForRow(row)
    local id = tonumber(row and row[1])
    local text = type(row and row[3]) == "string" and row[3] or ""
    local first = text:match("^%s*([^,]+)")
    if first then first = first:match("^%s*(.-)%s*$") end
    if first and SLOT_RANK[first] then return first end
    return L.SlotFor(id)
end

-- Candidate item pool: every drop, quest reward and level 60 BiS item already
-- stored in WildAuras. Forever Leveling BiS only scores these items.
function L.Pool()
    if L.pool then return L.pool end
    local pool, seen = {}, {}
    local function Add(rawID, slot, source, name, quality)
        local id = tonumber(rawID)
        if not id or seen[id] then return end
        seen[id] = true
        pool[#pool + 1] = {
            id = id, slot = slot or L.SlotFor(id), source = source or "",
            name = name, quality = tonumber(quality),
        }
    end
    local J = WA.JournalData or {}
    for _, pack in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
        local j = J[pack.key]
        if j then
            for _, boss in ipairs(j.bosses or {}) do
                for _, row in ipairs(boss.loot or {}) do
                    Add(row[1], JournalSlotForRow(row),
                        tostring(pack.name or j.name or "Instance") .. " \194\183 " .. tostring(boss.name or "Boss"),
                        row[2], row[4])
                end
            end
            for _, quest in ipairs(j.quests or {}) do
                local questName = tostring(quest.name or "Quest")
                for _, item in ipairs(quest.rewardItems or {}) do
                    Add(item[1], nil, "Quest: " .. questName, item[2], item[3])
                end
                if type(quest.startItem) == "table" then
                    Add(quest.startItem[1], nil, "Quest: " .. questName, quest.startItem[2], nil)
                end
            end
        end
    end
    local D = WA.BiSData or { specs = {}, sources = {} }
    local sources = D.sources or {}
    for _, spec in ipairs(D.specs or {}) do
        for slot, list in pairs(spec.slots or {}) do
            local slotName = INV_SLOT[tonumber(slot) or -1]
            for _, rawID in ipairs(list) do
                local id = tonumber(rawID)
                Add(rawID, slotName, (id and type(sources[id]) == "string" and sources[id]) or "Level 60 BiS list",
                    nil, nil)
            end
        end
        for _, rawID in ipairs(spec.trinkets or {}) do
            local id = tonumber(rawID)
            Add(rawID, "Trinket", (id and type(sources[id]) == "string" and sources[id]) or "Level 60 BiS list",
                nil, nil)
        end
    end
    L.pool = pool
    return pool
end

-- The best upgrades for the player right now, ranked by gain. Cached until gear,
-- level or spec changes (ForeverLevelingBiS_API fires OnChanged).
function L.Upgrades()
    local api = RawAPI()
    if not api or not L.Available() then return {} end
    local spec, setup = L.PlayerSpec()
    local level = L.Level()
    local key = table.concat({ tostring(spec), tostring(setup), tostring(level), tostring(L.rev) }, "|")
    if L.upgradeCache and L.upgradeCache.key == key then return L.upgradeCache.list end
    local list = {}
    local scanned = 0
    local maxScan = L.MAX_SCAN or 2600
    for _, item in ipairs(L.Pool()) do
        local info = ItemBasic(item.id)
        local usable = info.name ~= nil and (not info.reqLevel or info.reqLevel <= level)
            and (not info.quality or info.quality >= 2)
        if usable then
            scanned = scanned + 1
            if scanned <= maxScan then
                local gain = L.Gain(item.id)
                if type(gain) == "number" and gain > 0 then
                    list[#list + 1] = {
                        id = item.id, gain = gain,
                        slot = item.slot or L.SlotFor(item.id),
                        source = (item.source ~= "" and item.source) or L.SourceText(item.id) or "Source not listed",
                        name = info.name or item.name,
                        quality = info.quality or item.quality or 4,
                    }
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.gain ~= b.gain then return a.gain > b.gain end
        return tostring(a.name or "") < tostring(b.name or "")
    end)
    L.upgradeCache = { key = key, list = list }
    return list
end

function L.Overview()
    local api = RawAPI()
    if not api then return nil end
    local spec, setup, classFile = L.PlayerSpec()
    if not spec then return nil end
    local level = L.Level()
    local key = table.concat({ tostring(spec), tostring(setup), tostring(level), tostring(L.rev) }, "|")
    if L.overviewCache and L.overviewCache.key == key then return L.overviewCache.data end
    local data = { spec = spec, setup = setup, classFile = classFile, level = level }
    if type(api.GetWeights) == "function" then
        local ok, weights, infoW = pcall(api.GetWeights)
        if ok then data.weights, data.info = weights, infoW end
    end
    if type(api.GetBuildCard) == "function" then
        local ok, card = pcall(api.GetBuildCard, classFile, spec, level, setup)
        if ok then data.card = card end
    end
    if type(api.GetHit) == "function" then
        local ok, hit = pcall(api.GetHit)
        if ok then data.hit = hit end
    end
    if type(api.GetExpertise) == "function" then
        local ok, exp = pcall(api.GetExpertise)
        if ok then data.expertise = exp end
    end
    if type(api.GetDefense) == "function" then
        local ok, def = pcall(api.GetDefense)
        if ok then data.defense = def end
    end
    if type(api.GetTotals) == "function" then
        local ok, totals = pcall(api.GetTotals)
        if ok then data.totals = totals end
    end
    L.overviewCache = { key = key, data = data }
    return data
end

function L.AppendTooltipLines(tip, id, skipSource)
    if not tip or not tip.AddLine then return end
    id = tonumber(id)
    if not id then return end
    local api = RawAPI()
    if not api then return end
    local gain = L.Gain(id)
    if type(gain) == "number" then
        if gain >= L.UpgradeGain() then
            tip:AddLine("Leveling BiS: upgrade +" .. string.format("%.2f", gain), 0.40, 0.87, 0.62, true)
        elseif gain > 0 then
            tip:AddLine("Leveling BiS: +" .. string.format("%.2f", gain), 0.62, 0.70, 0.80, true)
        elseif gain == 0 then
            tip:AddLine("Leveling BiS: in your gear", 0.62, 0.70, 0.80, true)
        else
            tip:AddLine("Leveling BiS: " .. string.format("%.2f", gain), 0.96, 0.42, 0.42, true)
        end
    else
        local score = L.Score(id)
        if type(score) == "number" then
            tip:AddLine("Leveling BiS score: " .. string.format("%.2f", score), 0.62, 0.70, 0.80, true)
        end
    end
    if not skipSource then
        local text = L.SourceText(id)
        if text then tip:AddLine("Leveling BiS source: " .. text, 0.62, 0.70, 0.80, true) end
    end
end

-- Page rendering -------------------------------------------------------------
local function Card(parent, y, height, texture, width)
    local f = W.Panel(parent, { texture = texture or M.card, margin = 14 })
    f:SetPoint("TOPLEFT", 0, -y)
    f:SetSize(width or 800, height)
    return f
end

local function Heading(parent, y, kicker, title, desc, width)
    width = width or 800
    if kicker and kicker ~= "" then
        local k = W.FS(parent, "bodySemi", 10, C.accent, string.upper(kicker))
        k:SetPoint("TOPLEFT", 2, -y)
        y = y + 18
    end
    local t = W.FS(parent, "displaySemi", 19, C.text, title or "")
    t:SetPoint("TOPLEFT", 0, -y)
    y = y + 26
    if desc and desc ~= "" then
        local d = W.FS(parent, "body", 12.5, C.dim, desc)
        d:SetPoint("TOPLEFT", 2, -y)
        d:SetWidth(width - 6)
        d:SetWordWrap(true)
        d:SetJustifyH("LEFT")
        y = y + (d:GetHeight() or 16) + 12
    else
        y = y + 10
    end
    return y, t
end

local function InfoCard(parent, y, text, width)
    width = width or 800
    local card = Card(parent, y, 52, M.cardSoft, width)
    local dot = card:CreateTexture(nil, "ARTWORK")
    dot:SetTexture(M.white)
    dot:SetSize(7, 7)
    dot:SetPoint("TOPLEFT", 18, -18)
    dot:SetVertexColor(0.31, 0.71, 1, 1)
    local fs = W.FS(card, "body", 11.5, C.dim, text)
    fs:SetPoint("TOPLEFT", 34, -13)
    fs:SetWidth(width - 62)
    fs:SetWordWrap(true)
    fs:SetJustifyH("LEFT")
    return y + 52 + 16
end

local function ShowItemTip(owner, id)
    if not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip._waBisId = nil
    local shown = false
    if GameTooltip.SetItemByID then
        local ok, res = pcall(GameTooltip.SetItemByID, GameTooltip, id)
        shown = ok and res ~= false
    end
    if not shown then
        GameTooltip:SetText(U.ItemName(id) or ("Item " .. tostring(id)), 1, 1, 1)
    end
    if WA.BiS and WA.BiS.AppendTooltipLines then WA.BiS:AppendTooltipLines(GameTooltip, id) end
    GameTooltip:Show()
end

local function OpenInLootBrowser(name)
    if WA.BossInfo then
        WA.BossInfo.lootBrowser = {
            query = name or "", queryDraft = name or "", kind = "all", quality = "all",
            bis = false, upgrades = false, setIndex = nil,
        }
    end
    if WA.Options and WA.Options.ShowPage then WA.Options:ShowPage("boss-loot") end
end

local function WeightsSummary(data)
    local api = RawAPI()
    local weights = type(data.weights) == "table" and data.weights or nil
    if not weights then return nil end
    local labels = {}
    if api and type(api.GetStatKeys) == "function" then
        local ok, keys = pcall(api.GetStatKeys)
        if ok and type(keys) == "table" then
            for _, stat in ipairs(keys) do
                if stat.key then labels[stat.key] = stat.label or stat.key end
            end
        end
    end
    local list = {}
    for key, rawValue in pairs(weights) do
        local value = tonumber(rawValue)
        if value and value > 0 and not tostring(key):find("Ref", 1, true) then
            list[#list + 1] = { key = key, value = value }
        end
    end
    table.sort(list, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        return tostring(a.key) < tostring(b.key)
    end)
    local parts = {}
    for i = 1, math.min(#list, 6) do
        parts[#parts + 1] = string.format("%s %.2f", labels[list[i].key] or tostring(list[i].key), list[i].value)
    end
    if #parts == 0 then return nil end
    return "Weights: " .. table.concat(parts, "  \194\183  ")
end

local function CapsSummary(data)
    local parts = {}
    if type(data.hit) == "table" then
        local bits = {}
        for _, entry in ipairs(data.hit) do
            local cap = tonumber(entry.cap)
            if cap then
                bits[#bits + 1] = string.format("%s %g/%g%%", KIND_LABEL[entry.kind] or tostring(entry.kind or "hit"),
                    tonumber(entry.hit) or 0, cap)
            end
        end
        if #bits > 0 then parts[#parts + 1] = "Hit: " .. table.concat(bits, ", ") end
    end
    if type(data.expertise) == "table" then
        local cap = data.expertise.caps and data.expertise.caps[1] and tonumber(data.expertise.caps[1].cap)
        parts[#parts + 1] = string.format("Expertise: %g%s%%", tonumber(data.expertise.expertise) or 0,
            cap and ("/" .. string.format("%g", cap)) or "")
    end
    if type(data.defense) == "table" then
        parts[#parts + 1] = string.format("Defense: %g/%g", tonumber(data.defense.defense) or 0,
            tonumber(data.defense.cap) or 0)
    end
    return #parts > 0 and table.concat(parts, "  \194\183  ") or nil
end

local function TotalsSummary(data)
    local totals = type(data.totals) == "table" and data.totals or nil
    if not totals or type(totals.worn) ~= "number" then return nil end
    local text = string.format("Gear score: %.1f worn", totals.worn)
    if type(totals.best) == "number" and totals.best > 0 then
        text = text .. string.format("  \194\183  best list %.1f", totals.best)
            .. string.format("  \194\183  %.0f%% of best list", math.min(999, totals.worn / totals.best * 100))
    else
        text = text .. "  \194\183  no best list total yet"
    end
    return text
end

local function BuildCardLines(card)
    if type(card) ~= "table" then return nil, nil end
    local titleBits = {}
    if card.name and card.name ~= "" then titleBits[#titleBits + 1] = tostring(card.name) end
    if card.preset and card.preset ~= "" then titleBits[#titleBits + 1] = tostring(card.preset) end
    local sourceLabel = CARD_SOURCE[card.source or ""]
    if sourceLabel then titleBits[#titleBits + 1] = sourceLabel end
    local title = #titleBits > 0 and table.concat(titleBits, "  \194\183  ") or "Talent build"
    local lines = {}
    if card.talentString and card.talentString ~= "" then
        lines[#lines + 1] = "Talents: " .. tostring(card.talentString)
    end
    if type(card.points) == "table" then
        local points = {}
        for i, value in ipairs(card.points) do points[#points + 1] = "Tree " .. tostring(i) .. " " .. tostring(value) end
        if #points > 0 then lines[#lines + 1] = "Points: " .. table.concat(points, "  \194\183  ") end
    end
    if type(card.nextTalent) == "table" then
        local nextTalent = card.nextTalent
        local spellName = U.SpellName(nextTalent.spellID) or ("Talent " .. tostring(nextTalent.spellID or "?"))
        lines[#lines + 1] = "Next point at level " .. tostring(nextTalent.level or "?") .. ": " .. spellName
    end
    return title, lines
end

function L.RenderPage(bis, page, y, width)
    width = width or 800
    local api = RawAPI()
    if not L.Available() then
        local text
        if not api then
            text = "Leveling BiS needs the Forever Leveling BiS add-on. It is not installed, so leveling sets, weights and upgrades cannot be shown here. Install it as an optional add-on: WildAuras reads its public API and does not copy its data."
        else
            text = "Forever Leveling BiS is still loading. Log in fully as your character and open this page again."
        end
        return InfoCard(page, y, text, width)
    end
    local spec, setup, classFile = L.PlayerSpec()
    local data = L.Overview()
    local level = data and data.level or L.Level()
    local infoW = data and data.info or nil
    local specName = L.SpecLabel(spec)
    local setupName = SETUP_NAMES[setup] or tostring(setup or "")

    -- Overview card
    local cardH = 174
    local card = Card(page, y, cardH, M.card, width)
    local kicker = W.FS(card, "bodySemi", 9.5, C.accent, "LEVELING BIS  \194\183  LEVEL " .. tostring(level))
    kicker:SetPoint("TOPLEFT", 18, -12)
    local title = W.FS(card, "displaySemi", 17, C.text, specName .. (setupName ~= "" and ("  \194\183  " .. setupName) or ""))
    title:SetPoint("TOPLEFT", 18, -26)
    local metaBits = {}
    if setupName ~= "" then metaBits[#metaBits + 1] = "Weapon setup: " .. setupName end
    if infoW then
        if infoW.source then metaBits[#metaBits + 1] = "Weights: " .. tostring(infoW.source) end
        if infoW.fromLevel and infoW.toLevel then
            metaBits[#metaBits + 1] = "level " .. tostring(infoW.fromLevel) .. "-" .. tostring(infoW.toLevel)
        end
    end
    local meta = W.FS(card, "bodySemi", 10.5, C.accent, table.concat(metaBits, "  \194\183  "))
    meta:SetPoint("TOPLEFT", 18, -52)
    meta:SetWidth(width - 36 - 168)
    meta:SetWordWrap(false)
    local weightLine = WeightsSummary(data or {})
    if weightLine then
        local fs = W.FS(card, "body", 10.5, C.dim, weightLine)
        fs:SetPoint("TOPLEFT", 18, -70)
        fs:SetWidth(width - 36)
        fs:SetWordWrap(false)
    end
    local capsLine = CapsSummary(data or {})
    if capsLine then
        local fs = W.FS(card, "body", 10.5, C.gold, capsLine)
        fs:SetPoint("TOPLEFT", 18, -88)
        fs:SetWidth(width - 36)
        fs:SetWordWrap(false)
    end
    local totalsLine = TotalsSummary(data or {})
    if totalsLine then
        local fs = W.FS(card, "body", 10.5, C.dim, totalsLine)
        fs:SetPoint("TOPLEFT", 18, -106)
        fs:SetWidth(width - 36)
        fs:SetWordWrap(false)
    end
    local note = W.FS(card, "body", 10, C.faint,
        "Read from the Forever Leveling BiS add-on for your spec, level and setup. No data is copied.")
    note:SetPoint("TOPLEFT", 18, -126)
    note:SetWidth(width - 36)
    note:SetWordWrap(false)
    local findBtn = W.Button(card, "Find upgrades", {
        height = 28, width = 150, fontSize = 11.5, primary = true,
        onClick = function()
            if WA.BossInfo then
                local b = WA.BossInfo.lootBrowser
                if type(b) ~= "table" then b = {}; WA.BossInfo.lootBrowser = b end
                b.bis = false
                b.upgrades = true
                b.kind = "all"
                b.query = ""
                b.queryDraft = ""
                b.quality = "all"
                b.setIndex = nil
            end
            if WA.Options and WA.Options.ShowPage then WA.Options:ShowPage("boss-loot") end
        end,
    })
    findBtn:SetPoint("TOPRIGHT", -18, -14)
    y = y + cardH + 10

    -- Talent build card
    local buildTitle, buildLines = BuildCardLines(data and data.card)
    if buildTitle then
        local lines = buildLines or {}
        local height = #lines == 0 and 62 or (74 + (#lines - 1) * 18)
        local buildCard = Card(page, y, height, M.cardSoft, width)
        local bk = W.FS(buildCard, "bodySemi", 9.5, C.accent, "TALENT BUILD")
        bk:SetPoint("TOPLEFT", 18, -12)
        local bt = W.FS(buildCard, "bodySemi", 13, C.text, buildTitle)
        bt:SetPoint("TOPLEFT", 18, -28)
        bt:SetWidth(width - 36)
        bt:SetWordWrap(false)
        for i, line in ipairs(lines) do
            local fs = W.FS(buildCard, "body", 10.5, i == #lines and C.gold or C.dim, line)
            fs:SetPoint("TOPLEFT", 18, -(50 + (i - 1) * 18))
            fs:SetWidth(width - 36)
            fs:SetWordWrap(false)
        end
        y = y + height + 10
    end

    -- Live upgrades card
    if W._capture then
        return InfoCard(page, y, "Upgrades for your level are listed here.", width)
    end
    local upgrades = L.Upgrades()
    local maxRows = 14
    if #upgrades == 0 then
        y = InfoCard(page, y,
            "No upgrades found in WildAuras loot data for level " .. tostring(level)
            .. ". Your worn gear is already ahead of the listed drops, or item data is still loading.",
            width)
    else
        local showN = math.min(#upgrades, maxRows)
        local listH = 42 + showN * 24 + 8
        local listCard = Card(page, y, listH, M.card, width)
        local hd = W.FS(listCard, "bodySemi", 9.5, C.accent,
            "UPGRADES FOR YOU NOW (" .. tostring(#upgrades) .. ")  \194\183  " .. string.upper(specName)
            .. "  \194\183  LEVEL " .. tostring(level))
        hd:SetPoint("TOPLEFT", 18, -12)
        local sub = W.FS(listCard, "body", 10.5, C.dim, "Best gain first  \194\183  click a row to search the Loot Browser")
        sub:SetPoint("TOPRIGHT", -18, -12)
        sub:SetJustifyH("RIGHT")
        local rowW = width - 36
        local gainW, slotW, nameW = 58, 74, 232
        local srcW = math.max(100, rowW - 26 - slotW - nameW - gainW - 14)
        local wished = L.WishSet()
        local threshold = L.UpgradeGain()
        for i = 1, showN do
            local entry = upgrades[i]
            local row = CreateFrame("Button", nil, listCard)
            row:SetSize(rowW, 22)
            row:SetPoint("TOPLEFT", 18, -(42 + (i - 1) * 24))
            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints(row)
            bg:SetTexture(M.white)
            W.SetColor(bg, C.white, 0.0)
            local ic = row:CreateTexture(nil, "ARTWORK")
            ic:SetSize(16, 16)
            ic:SetPoint("LEFT", 2, 0)
            ic:SetTexture(U.ItemIcon(entry.id) or FALLBACK_ICON)
            ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local slotFS = W.FS(row, "bodySemi", 9.5, C.dim, L.SlotName(entry.slot or L.SlotFor(entry.id)))
            slotFS:SetPoint("LEFT", 24, 0)
            slotFS:SetWidth(slotW)
            slotFS:SetWordWrap(false)
            local name = (wished[entry.id] and "\226\152\133 " or "") .. tostring(entry.name or ("Item " .. entry.id))
            local nameText = #name > 34 and (name:sub(1, 31) .. "...") or name
            local nameColor = QUALITY_COLORS[tonumber(entry.quality) or 4] or QUALITY_COLORS[4]
            local nameFS = W.FS(row, "body", 11.5, nameColor, nameText)
            nameFS:SetPoint("LEFT", 24 + slotW, 0)
            nameFS:SetWidth(nameW)
            nameFS:SetWordWrap(false)
            local srcText = tostring(entry.source or "")
            if #srcText > 44 then srcText = srcText:sub(1, 41) .. "..." end
            local gainFS = W.FS(row, "bodySemi", 10, entry.gain >= threshold and C.green or C.accent,
                string.format("+%.2f", entry.gain))
            gainFS:SetPoint("RIGHT", -4, 0)
            gainFS:SetWidth(gainW)
            gainFS:SetJustifyH("RIGHT")
            local sourceFS = W.FS(row, "body", 9.5, C.faint, srcText)
            sourceFS:SetPoint("RIGHT", -(gainW + 8), 0)
            sourceFS:SetWidth(srcW)
            sourceFS:SetJustifyH("RIGHT")
            sourceFS:SetWordWrap(false)
            row:SetScript("OnClick", function() OpenInLootBrowser(entry.name) end)
            row:SetScript("OnEnter", function(self)
                W.SetColor(bg, C.white, 0.07)
                ShowItemTip(self, entry.id)
            end)
            row:SetScript("OnLeave", function()
                W.SetColor(bg, C.white, 0.0)
                if GameTooltip then GameTooltip:Hide() end
            end)
        end
        y = y + listH + 10
    end
    y = InfoCard(page, y,
        "Upgrades compare each item with what you wear now at level " .. tostring(level)
        .. ". The list scans loot data in this add-on: dungeon and raid drops, quest rewards and level 60 BiS items, scored by Forever Leveling BiS.",
        width)
    return y
end

-- Change hooks ---------------------------------------------------------------
local function RefreshBiSPage()
    if WA.BiS and WA.BiS.RefreshPage then WA.BiS:RefreshPage() end
end

local pendingRefresh
local function QueueRefresh()
    if pendingRefresh then return end
    if C_Timer and C_Timer.After then
        pendingRefresh = true
        C_Timer.After(0.25, function()
            pendingRefresh = nil
            RefreshBiSPage()
        end)
    else
        RefreshBiSPage()
    end
end

function L.HandleChanged()
    L.Invalidate()
    QueueRefresh()
end

local hooked = false
local function Hook()
    if hooked then return end
    local api = RawAPI()
    if not api then return end
    hooked = true
    if type(api.OnChanged) == "function" then
        pcall(api.OnChanged, function() L.HandleChanged() end)
    end
    if type(api.OnWishListChanged) == "function" then
        pcall(api.OnWishListChanged, function() L.HandleChanged() end)
    end
end

Hook()

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD",
    "ACTIVE_TALENT_GROUP_CHANGED", "GET_ITEM_INFO_RECEIVED",
}) do
    events:RegisterEvent(event)
end
local itemDirty
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        Hook()
        L.Invalidate()
        QueueRefresh()
        return
    end
    if event == "GET_ITEM_INFO_RECEIVED" then
        if itemDirty then return end
        itemDirty = true
        if C_Timer and C_Timer.After then
            C_Timer.After(0.8, function()
                itemDirty = nil
                L.Invalidate()
                QueueRefresh()
            end)
        else
            itemDirty = nil
        end
        return
    end
    L.Invalidate()
    QueueRefresh()
end)
