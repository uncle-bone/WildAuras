-- WildAuras - BiS Module: ranked BiS picks for each class and spec, owned and
-- missing tracking, leveling BiS bridge, Loot Browser helpers, item tooltip
-- lines and drop alerts.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local D = WA.BiSData or { specs = {}, sources = {} }

local BiS = { openSlot = nil, rev = 0, cache = {}, alertSeen = {} }
WA.BiS = BiS
local requested = {}
local requestedSpecs = {}

local function RequestItem(id)
    id = tonumber(id)
    if not id or requested[id] then return end
    requested[id] = true
    if C_Item and C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, id)
    end
end

local SLOT_ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist",
    [7] = "Legs", [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring 1",
    [12] = "Ring 2", [13] = "Trinket 1", [14] = "Trinket 2", [15] = "Back",
    [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged / Relic",
}
local SLOT_ORDER_INDEX = {}
for i, slot in ipairs(SLOT_ORDER) do SLOT_ORDER_INDEX[slot] = i end

local QUALITY_COLORS = {
    [0] = { 0.62, 0.62, 0.62 }, [1] = { 1.00, 1.00, 1.00 }, [2] = { 0.12, 1.00, 0.00 },
    [3] = { 0.00, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1.00, 0.50, 0.00 },
    [6] = { 0.90, 0.80, 0.50 }, [7] = { 0.00, 0.80, 0.80 },
}
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local byClass, byKey = {}, {}
for _, spec in ipairs(D.specs or {}) do
    local class = tostring(spec.class or ""):upper()
    if class ~= "" and spec.key then
        byClass[class] = byClass[class] or {}
        byClass[class][#byClass[class] + 1] = spec
        byKey[spec.key] = spec
    end
end

local function Prof()
    local prof = WA.profile
    if type(prof) ~= "table" then
        return { spec = "", picks = {}, tooltip = true, alert = true, alertSound = true, alertLeveling = true, mode = "", onlyMissing = false }
    end
    local b = prof.bis
    if type(b) ~= "table" then b = {}; prof.bis = b end
    if type(b.spec) ~= "string" then b.spec = "" end
    if type(b.picks) ~= "table" then b.picks = {} end
    if b.tooltip == nil then b.tooltip = true end
    if b.alert == nil then b.alert = true end
    if b.alertSound == nil then b.alertSound = true end
    if b.alertLeveling == nil then b.alertLeveling = true end
    if type(b.mode) ~= "string" then b.mode = "" end
    if b.onlyMissing == nil then b.onlyMissing = false end
    return b
end

local function CurrentClass()
    if UnitClass then
        local ok, _, token = pcall(UnitClass, "player")
        token = ok and U.Str(token) or nil
        if token then return token:upper() end
    end
    if WA.CurrentCharInfo then
        local ok, info = pcall(WA.CurrentCharInfo, WA)
        if ok and type(info) == "table" and info.class then return tostring(info.class):upper() end
    end
    return nil
end

local function CurrentSpecIndex()
    if WA.CurrentCharInfo then
        local ok, info = pcall(WA.CurrentCharInfo, WA)
        if ok and type(info) == "table" and U.Number(info.spec) then return U.Number(info.spec) end
    end
    if GetSpecialization then
        local ok, idx = pcall(GetSpecialization)
        if ok and U.Number(idx) then return U.Number(idx) end
    end
    return nil
end

local function AutoKeyForClass(classToken)
    local list = byClass[classToken]
    if not list or #list == 0 then return nil end
    if classToken == "DRUID" then
        local override
        if WA.module and WA.module.SpecOverrideKey then
            local ok, v = pcall(WA.module.SpecOverrideKey, WA.module)
            override = ok and U.Str(v) or nil
        end
        if override == "feralbear" then return "feral-tank-druid" end
        if override == "feralcat" then return "feral-dps-druid" end
        local idx = CurrentSpecIndex()
        if idx == 1 then return "balance-druid" end
        if idx == 2 then return "feral-dps-druid" end
        if idx == 3 then return "restoration-druid" end
        return list[1].key
    end
    local idx = CurrentSpecIndex()
    if idx and list[idx] then return list[idx].key end
    local info = WA.CurrentCharInfo and WA:CurrentCharInfo() or nil
    local name = type(info) == "table" and U.Str(info.specName) or nil
    if name then
        local norm = name:lower():gsub("[^%w]", "")
        if norm == "feralcombat" or norm == "feralcat" then norm = "feraldps" end
        if norm == "feralbear" then norm = "feraltank" end
        for _, spec in ipairs(list) do
            local base = tostring(spec.key or ""):gsub("%-" .. classToken:lower() .. "$", ""):gsub("[^%w]", "")
            if base == norm then return spec.key end
        end
    end
    return list[1].key
end

local function GetIndex(spec)
    if not spec or not spec.key then return { ranks = {}, bySlot = {} } end
    local cached = BiS.cache[spec.key]
    if cached then return cached end
    local ranks, bySlot = {}, {}
    for slot, list in pairs(spec.slots or {}) do
        local slotMap = {}
        for rank, rawID in ipairs(list) do
            local id = tonumber(rawID)
            if id then
                if not slotMap[id] then slotMap[id] = rank end
                local cur = ranks[id]
                if not cur or rank < cur.rank then ranks[id] = { slot = slot, rank = rank } end
            end
        end
        bySlot[slot] = slotMap
    end
    local idx = { ranks = ranks, bySlot = bySlot }
    BiS.cache[spec.key] = idx
    return idx
end

function BiS:RequestAll(spec)
    spec = spec or self:ActiveSpec()
    if not spec or not spec.key or requestedSpecs[spec.key] then return end
    requestedSpecs[spec.key] = true
    local idx = GetIndex(spec)
    for id in pairs(idx.ranks) do RequestItem(id) end
    for _, rawID in ipairs(spec.trinkets or {}) do RequestItem(rawID) end
end

local function BuildPickCache(spec)
    local p = Prof()
    local map, slotPick = {}, {}
    for _, slot in ipairs(SLOT_ORDER) do
        local list = spec.slots and spec.slots[slot]
        if list and #list > 0 then
            local want = tonumber(p.picks[tostring(slot)] or p.picks[slot])
            local valid = nil
            if want then
                for _, rawID in ipairs(list) do
                    if tonumber(rawID) == want then valid = want; break end
                end
            end
            if not valid then valid = tonumber(list[1]) end
            if valid then
                slotPick[slot] = valid
                map[valid] = map[valid] or slot
            end
        end
    end
    return { specKey = spec.key, picksRef = p.picks, rev = BiS.rev, map = map, slotPick = slotPick }
end

local function PickCache()
    local spec = BiS:ActiveSpec()
    if not spec then return nil, nil end
    local p = Prof()
    local c = BiS._pickCache
    if not c or c.specKey ~= spec.key or c.picksRef ~= p.picks or c.rev ~= BiS.rev then
        c = BuildPickCache(spec)
        BiS._pickCache = c
    end
    return c, spec
end

local function Shorten(text, maxChars)
    text = tostring(text or "")
    if #text <= maxChars then return text end
    return text:sub(1, math.max(1, maxChars - 3)) .. "..."
end

local function QualityColor(quality)
    return QUALITY_COLORS[tonumber(quality) or 4] or QUALITY_COLORS[4]
end

local function ItemQuality(id)
    local q
    if C_Item and C_Item.GetItemInfo then
        local ok, a, b, c = pcall(C_Item.GetItemInfo, id)
        if ok then
            if type(a) == "table" and U.Number(a.quality) then q = U.Number(a.quality)
            elseif U.Number(c) then q = U.Number(c) end
        end
    end
    if not q and GetItemInfo then
        local ok, _, _, quality = pcall(GetItemInfo, id)
        if ok then q = U.Number(quality) end
    end
    return q or 4
end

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

function BiS:SpecsForClass(classToken)
    return byClass[classToken] or {}
end

function BiS:SpecByKey(key)
    return key and byKey[key] or nil
end

function BiS:AutoKey()
    return AutoKeyForClass(CurrentClass())
end

function BiS:ActiveSpec()
    local class = CurrentClass()
    local list = byClass[class]
    if not list or #list == 0 then
        local first = (D.specs or {})[1]
        return first, false, first
    end
    local autoSpec = byKey[self:AutoKey()] or list[1]
    local p = Prof()
    local saved = p.spec ~= "" and byKey[p.spec] or nil
    if saved and tostring(saved.class or ""):upper() == tostring(class or "") then
        return saved, false, autoSpec
    end
    return autoSpec, true, autoSpec
end

function BiS:Invalidate()
    self.rev = (self.rev or 0) + 1
    self.equipped = nil
    self.statusCache = {}
end

function BiS:SlotName(slot)
    return SLOT_NAMES[slot] or ("Slot " .. tostring(slot))
end

function BiS:SlotOrder(slot)
    return SLOT_ORDER_INDEX[slot] or 99
end

function BiS:SetPick(slot, itemID)
    local spec = self:ActiveSpec()
    if not spec then return false end
    local list = spec.slots and spec.slots[slot]
    if not list or #list == 0 then return false end
    local p = Prof()
    local id = tonumber(itemID)
    if not id or id == tonumber(list[1]) then
        p.picks[tostring(slot)] = nil
        p.picks[slot] = nil
    else
        local found = false
        for _, rawID in ipairs(list) do
            if tonumber(rawID) == id then found = true; break end
        end
        if not found then return false end
        p.picks[tostring(slot)] = id
        p.picks[slot] = nil
    end
    self:Invalidate()
    return true
end

function BiS:ResetPicks()
    local p = Prof()
    p.picks = {}
    self:Invalidate()
end

function BiS:HasOverrides()
    local spec = self:ActiveSpec()
    if not spec then return false end
    local p = Prof()
    for _, slot in ipairs(SLOT_ORDER) do
        local list = spec.slots and spec.slots[slot]
        local want = tonumber(p.picks[tostring(slot)] or p.picks[slot])
        if want and list then
            local top = tonumber(list[1])
            if want ~= top then return true end
        end
    end
    return false
end

function BiS:PickForSlot(slot)
    local cache = PickCache()
    return cache and cache.slotPick[slot] or nil
end

function BiS:PickInfo(itemID)
    itemID = tonumber(itemID)
    if not itemID then return nil end
    local cache, spec = PickCache()
    if not cache or not spec then return nil end
    local slot = cache.map[itemID]
    if not slot then return nil end
    local idx = GetIndex(spec)
    local rank = idx.bySlot[slot] and idx.bySlot[slot][itemID] or 1
    return { slot = slot, rank = rank, pick = true }
end

function BiS:IsPick(itemID)
    local cache = PickCache()
    return cache ~= nil and cache.map[tonumber(itemID) or -1] ~= nil
end

function BiS:RankInfo(itemID)
    itemID = tonumber(itemID)
    if not itemID then return nil end
    local spec = self:ActiveSpec()
    if not spec then return nil end
    local info = GetIndex(spec).ranks[itemID]
    if not info then return nil end
    return { slot = info.slot, rank = info.rank }
end

function BiS:ItemStatus(itemID)
    itemID = tonumber(itemID)
    if not itemID then return { owned = false, equipped = false, count = 0 } end
    self.statusCache = self.statusCache or {}
    local cached = self.statusCache[itemID]
    if cached then return cached end
    if not self.equipped then
        local eq = {}
        for slot = 1, 19 do
            if GetInventoryItemID then
                local ok, v = pcall(GetInventoryItemID, "player", slot)
                v = ok and U.Number(v) or nil
                if v then eq[v] = true end
            end
        end
        self.equipped = eq
    end
    local equipped = self.equipped[itemID] == true
    local count = 0
    if not equipped then
        if C_Item and C_Item.GetItemCount then
            local ok, n = pcall(C_Item.GetItemCount, itemID, true, false, true)
            count = ok and U.Number(n) or 0
            if count == 0 then
                local ok2, n2 = pcall(C_Item.GetItemCount, itemID)
                count = ok2 and U.Number(n2) or 0
            end
        elseif GetItemCount then
            local ok, n = pcall(GetItemCount, itemID, true)
            count = ok and U.Number(n) or 0
        end
    end
    local st = { equipped = equipped, owned = equipped or (count or 0) > 0, count = count or 0 }
    self.statusCache[itemID] = st
    return st
end

function BiS:IsOwned(itemID)
    return self:ItemStatus(itemID).owned == true
end

function BiS:SourceFor(itemID)
    local src = D.sources and D.sources[tonumber(itemID) or -1]
    if type(src) == "string" and src ~= "" then return src end
    return "Source not listed"
end

function BiS:Stats()
    local spec = self:ActiveSpec()
    if not spec then return 0, 0, 0 end
    local cache = PickCache()
    if not cache then return 0, 0, 0 end
    local owned, total = 0, 0
    for _, slot in ipairs(SLOT_ORDER) do
        local id = cache.slotPick[slot]
        if id then
            total = total + 1
            if self:ItemStatus(id).owned then owned = owned + 1 end
        end
    end
    return owned, math.max(0, total - owned), total
end

function BiS:TierSetHasPick(set)
    if type(set) ~= "table" then return false end
    for _, list in ipairs({ set.pieces or {}, set.crafted or {} }) do
        for _, item in ipairs(list) do
            local id = tonumber(type(item) == "table" and item[1] or item)
            if id and self:IsPick(id) then return true end
        end
    end
    return false
end

function BiS:IDFromLink(link)
    link = U.Str(link)
    if not link then return nil end
    return tonumber(link:match("item:(%d+)"))
end

-- Item tooltips ---------------------------------------------------------------
function BiS:AppendTooltipLines(tip, itemID, skipSource)
    if not tip or not tip.AddLine then return end
    local p = Prof()
    if p.tooltip == false then return end
    local id = tonumber(itemID)
    if not id or tip._waBisId == id then return end
    RequestItem(id)
    local spec = self:ActiveSpec()
    local pickSlot, rankInfo, slot, rank
    if spec then
        local pickCache = PickCache()
        pickSlot = pickCache and pickCache.map[id]
        rankInfo = not pickSlot and self:RankInfo(id) or nil
        if pickSlot or rankInfo then
            slot = pickSlot or rankInfo.slot
            local idx = GetIndex(spec)
            rank = idx.bySlot[slot] and idx.bySlot[slot][id] or (rankInfo and rankInfo.rank) or 1
        end
    end
    local levelingOn = WA.Leveling ~= nil and WA.Leveling.Available() or false
    if not pickSlot and not rankInfo and not levelingOn then return end
    tip._waBisId = id
    if pickSlot or rankInfo then
        local slotName = self:SlotName(slot)
        if pickSlot then
            local st = self:ItemStatus(id)
            local mark = st.equipped and "equipped" or (st.owned and "owned" or "missing")
            tip:AddLine("BiS wishlist: " .. (spec and spec.name or "Spec") .. " - " .. slotName .. " (" .. mark .. ")", 0.96, 0.78, 0.42, true)
        else
            tip:AddLine("BiS list: " .. (spec and spec.name or "Spec") .. " - " .. slotName .. " #" .. tostring(rank), 0.62, 0.70, 0.80, true)
        end
        if not skipSource then
            local src = D.sources and D.sources[id]
            if type(src) == "string" and src ~= "" then
                tip:AddLine("BiS source: " .. src, 0.62, 0.70, 0.80, true)
            end
        end
    end
    if levelingOn and WA.Leveling.AppendTooltipLines then
        WA.Leveling.AppendTooltipLines(tip, id, skipSource or (pickSlot ~= nil or rankInfo ~= nil))
    end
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
        local name = U.ItemName(id) or ("Item " .. tostring(id))
        GameTooltip:SetText(name, 1, 1, 1)
    end
    BiS:AppendTooltipLines(GameTooltip, id)
    GameTooltip:Show()
end

local function OnItemTooltip(tip, itemID)
    if not WA.BiS or not tip then return end
    local id = tonumber(itemID)
    if not id then
        local ok, _, link = pcall(tip.GetItem, tip)
        link = ok and U.Str(link) or nil
        id = BiS:IDFromLink(link)
    end
    if id then BiS:AppendTooltipLines(tip, id) end
end

local function InstallTooltipHook()
    if not GameTooltip or GameTooltip._waBisHooked then return end
    local installed = false
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum
        and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        local ok = pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item,
            function(tip, data) OnItemTooltip(tip, data and data.id) end)
        installed = ok
    end
    if not installed and GameTooltip.HookScript then
        local ok = pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem",
            function(tip) OnItemTooltip(tip, nil) end)
        installed = ok
    end
    if not installed then return end
    GameTooltip._waBisHooked = true
    if GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnHide", function(tip)
            tip._waBisId = nil
        end)
    end
end

-- Drop alerts -----------------------------------------------------------------
local alertEvents = { "LOOT_OPENED", "START_LOOT_ROLL", "CHAT_MSG_LOOT" }
local toast, alertFrame, toastSerial = nil, nil, 0
local TOAST_SOUND = "Interface\\AddOns\\WildAuras\\Sounds\\Set1\\Info.ogg"

local function ToastFrame()
    if toast then return toast end
    toast = CreateFrame("Frame", "WildAurasBiSToast", UIParent)
    toast:SetSize(390, 54)
    toast:SetPoint("TOP", UIParent, "TOP", 0, -150)
    toast:SetFrameStrata("HIGH")
    local bg = toast:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(toast)
    bg:SetTexture(M.card)
    W.Slice(bg, 12)
    bg:SetVertexColor(0.04, 0.06, 0.09, 0.97)
    toast.icon = toast:CreateTexture(nil, "ARTWORK")
    toast.icon:SetSize(34, 34)
    toast.icon:SetPoint("LEFT", 12, 0)
    toast.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    toast.kicker = W.FS(toast, "bodySemi", 9.5, C.gold, "BIS UPGRADE DROPPED")
    toast.kicker:SetPoint("TOPLEFT", 56, -9)
    toast.name = W.FS(toast, "bodySemi", 13, C.text, "")
    toast.name:SetPoint("TOPLEFT", 56, -24)
    toast.name:SetWidth(320)
    toast.name:SetWordWrap(false)
    toast:Hide()
    return toast
end

local function ShowDropToast(id, slot, displayName, suffix, kickerText)
    RequestItem(id)
    local f = ToastFrame()
    f.icon:SetTexture(U.ItemIcon(id) or FALLBACK_ICON)
    local spec = BiS:ActiveSpec()
    if f.kicker and kickerText then f.kicker:SetText(kickerText) end
    local plainName = U.ItemName(id) or displayName or ("Item " .. tostring(id))
    local label = Shorten(plainName, 34)
    if slot then
        label = label .. "  -  " .. BiS:SlotName(slot)
    elseif suffix and suffix ~= "" then
        label = label .. "  " .. suffix
    end
    f.name:SetText(label)
    f:Show()
    toastSerial = toastSerial + 1
    local serial = toastSerial
    if C_Timer and C_Timer.After then
        C_Timer.After(5, function()
            if toast and serial == toastSerial then toast:Hide() end
        end)
    end
end

function BiS:ShouldAlert(itemID)
    itemID = tonumber(itemID)
    if not itemID then return false end
    local p = Prof()
    if p.alert == false then return false end
    local pick = self:PickInfo(itemID)
    local kind, slot, gain
    if pick then
        local st = self:ItemStatus(itemID)
        if st.owned or st.equipped then return false end
        slot, kind = pick.slot, "bis"
    elseif p.alertLeveling ~= false and WA.Leveling and WA.Leveling.Available() then
        local st = self:ItemStatus(itemID)
        if st.equipped then return false end
        gain = WA.Leveling.Gain(itemID)
        if not (gain and gain >= WA.Leveling.UpgradeGain()) then return false end
        slot, kind = WA.Leveling.SlotFor(itemID), "leveling"
    else
        return false
    end
    local now = GetTime()
    local seen = self.alertSeen
    if not seen then seen = {}; self.alertSeen = seen end
    if seen[itemID] and now - seen[itemID] < 20 then return false end
    for key, at in pairs(seen) do
        if now - at > 120 then seen[key] = nil end
    end
    seen[itemID] = now
    return true, slot, kind, gain
end

function BiS:AnnounceDrop(itemID, slot, link, kind, gain)
    local name = U.ItemName(itemID) or ("Item " .. tostring(itemID))
    local display = link or name
    if kind == "leveling" then
        local suffix = gain and string.format("  (+%.2f)", gain) or ""
        WA:Print("Leveling BiS upgrade dropped: " .. display .. suffix .. ".")
        ShowDropToast(itemID, slot, name, suffix, "LEVELING BIS UPGRADE")
        if Prof().alertSound ~= false and PlaySoundFile then
            pcall(PlaySoundFile, TOAST_SOUND, "Master")
        end
        return
    end
    local spec = self:ActiveSpec()
    if not spec then return end
    WA:Print("BiS upgrade dropped: " .. display .. " - " .. spec.name .. " " .. self:SlotName(slot) .. ".")
    ShowDropToast(itemID, slot, name, nil, "BIS UPGRADE DROPPED")
    if Prof().alertSound ~= false and PlaySoundFile then
        pcall(PlaySoundFile, TOAST_SOUND, "Master")
    end
end

function BiS:HandleLootLink(link)
    local id = self:IDFromLink(link)
    if not id then return false end
    local should, slot, kind, gain = self:ShouldAlert(id)
    if should then
        self:AnnounceDrop(id, slot, U.Str(link), kind, gain)
        return true
    end
    return false
end

function BiS:OnLootEvent(event, arg1)
    local p = Prof()
    if p.alert == false then return end
    if event == "START_LOOT_ROLL" then
        if GetLootRollItemLink and arg1 ~= nil then
            local ok, link = pcall(GetLootRollItemLink, arg1)
            if ok then self:HandleLootLink(link) end
        end
        return
    end
    if event == "CHAT_MSG_LOOT" then
        local msg = U.Str(arg1)
        if not msg or not msg:find("item:", 1, true) then return end
        local count = 0
        for idText in msg:gmatch("item:(%d+)") do
            local id = tonumber(idText)
            local should, slot, kind, gain = self:ShouldAlert(id)
            if should then
                self:AnnounceDrop(id, slot, nil, kind, gain)
                count = count + 1
                if count >= 3 then break end
            end
        end
        return
    end
    -- Loot window opened: scan every item shown in it.
    if GetNumLootItems and GetLootSlotLink then
        local ok, num = pcall(GetNumLootItems)
        num = ok and U.Number(num) or 0
        for i = 1, math.min(num or 0, 100) do
            local okLink, link = pcall(GetLootSlotLink, i)
            if okLink then self:HandleLootLink(link) end
        end
    end
end

function BiS:RefreshAlerts()
    local p = Prof()
    local on = p.alert ~= false and WA.profile ~= nil
    if not alertFrame then
        if not on then return end
        alertFrame = CreateFrame("Frame")
        alertFrame:SetScript("OnEvent", function(_, event, arg1) BiS:OnLootEvent(event, arg1) end)
    end
    for _, event in ipairs(alertEvents) do alertFrame:UnregisterEvent(event) end
    if not on then return end
    for _, event in ipairs(alertEvents) do alertFrame:RegisterEvent(event) end
end

-- Options page ----------------------------------------------------------------
local function RefreshPage()
    if WA.Options and WA.Options.IsOpen and WA.Options:IsOpen() and WA.Options.RefreshPage then
        WA.Options:RefreshPage()
    end
end

function BiS:RefreshPage()
    RefreshPage()
end

function BiS:OpenLootBrowser()
    self:RequestAll()
    if WA.BossInfo then
        local b = WA.BossInfo.lootBrowser
        if type(b) ~= "table" then b = {}; WA.BossInfo.lootBrowser = b end
        b.bis = true
        b.upgrades = false
        b.kind = "all"
        b.query = ""
        b.queryDraft = ""
        b.quality = "all"
        b.setIndex = nil
    end
    if WA.Options then
        if WA.Options.Open then WA.Options:Open("boss-loot") else WA.Options:ShowPage("boss-loot") end
    end
end

local function MiniToggle(card, x, y, label, value, onChange)
    local title = W.FS(card, "bodySemi", 12, C.text, label)
    title:SetPoint("TOPLEFT", x, -y)
    local sw = W.Toggle(card, { on = value == true, width = 54, height = 26, onChange = onChange })
    sw:SetPoint("TOPLEFT", x + 145, -(y - 1))
    return sw
end

local function RenderSpecCard(page, y, width, spec, autoSpec)
    local card = Card(page, y, 200, M.card, width)
    local p = Prof()
    local class = CurrentClass()
    local kicker = W.FS(card, "bodySemi", 9.5, C.accent, "SPEC")
    kicker:SetPoint("TOPLEFT", 18, -12)
    local autoBtn = W.Button(card, "Auto: " .. tostring(autoSpec and autoSpec.name or "Detect"), {
        height = 28, width = 186, fontSize = 11.5, primary = (p.spec == ""),
        onClick = function()
            p.spec = ""
            BiS:Invalidate()
            RefreshPage()
        end,
    })
    autoBtn:SetPoint("TOPLEFT", 18, -28)
    local bx = 18 + 186 + 8
    for _, sp in ipairs(BiS:SpecsForClass(class)) do
        local label = sp.name or sp.key
        local w = math.max(84, math.min(170, #label * 7 + 28))
        local btn = W.Button(card, label, {
            height = 28, width = w, fontSize = 11.5, primary = (p.spec == sp.key),
            onClick = function()
                p.spec = sp.key
                BiS:Invalidate()
                RefreshPage()
            end,
        })
        btn:SetPoint("TOPLEFT", bx, -28)
        bx = bx + w + 6
    end
    local owned, missing, total = BiS:Stats()
    local meta = tostring(spec.name or "Spec") .. "  \194\183  Updated " .. tostring(spec.updated or "unknown")
        .. "  \194\183  " .. tostring(owned) .. "/" .. tostring(total) .. " picks owned, " .. tostring(missing) .. " missing"
    if p.spec == "" then
        meta = meta .. "  \194\183  Auto-detected"
    elseif autoSpec and autoSpec.key ~= spec.key then
        meta = meta .. "  \194\183  Pinned (auto: " .. tostring(autoSpec.name) .. ")"
    end
    local metaFS = W.FS(card, "body", 11, C.dim, meta)
    metaFS:SetPoint("TOPLEFT", 18, -62)
    metaFS:SetWidth(width - 36)
    metaFS:SetWordWrap(false)
    local bar = CreateFrame("Frame", nil, card)
    bar:SetSize(width - 36, 14)
    bar:SetPoint("TOPLEFT", 18, -86)
    local barBG = bar:CreateTexture(nil, "BACKGROUND")
    barBG:SetAllPoints(bar)
    barBG:SetTexture(M.pill)
    W.Slice(barBG, 8)
    W.SetColor(barBG, C.white, 0.8)
    local ratio = total > 0 and (owned / total) or 0
    local fill = bar:CreateTexture(nil, "ARTWORK")
    fill:SetTexture(M.white)
    fill:SetPoint("TOPLEFT", 2, -2)
    fill:SetHeight(10)
    fill:SetWidth(math.max(0, (width - 40) * ratio))
    W.SetColor(fill, C.green, 0.85)
    local barFS = W.FS(bar, "bodySemi", 9.5, C.text,
        tostring(owned) .. " of " .. tostring(total) .. " picks owned  \194\183  " .. tostring(math.floor(ratio * 100 + 0.5)) .. "%")
    barFS:SetPoint("CENTER", 0, 0)
    MiniToggle(card, 18, 116, "Drop alerts", p.alert ~= false, function(on)
        p.alert = on
        BiS:RefreshAlerts()
        RefreshPage()
    end)
    MiniToggle(card, 270, 116, "Item tooltips", p.tooltip ~= false, function(on)
        p.tooltip = on
        RefreshPage()
    end)
    MiniToggle(card, 540, 116, "Missing only", p.onlyMissing == true, function(on)
        p.onlyMissing = on
        RefreshPage()
    end)
    local lootBtn = W.Button(card, "Open Loot Browser: My BiS", {
        height = 30, width = 206, fontSize = 12, primary = true,
        onClick = function() BiS:OpenLootBrowser() end,
    })
    lootBtn:SetPoint("TOPLEFT", 18, -152)
    local resetBtn = W.Button(card, "Use top picks", {
        height = 30, width = 128, fontSize = 12,
        onClick = function()
            BiS:ResetPicks()
            RefreshPage()
        end,
    })
    resetBtn:SetPoint("TOPLEFT", 232, -152)
    local hint = W.FS(card, "body", 11, C.faint,
        "Choose one pick per slot below. Missing picks trigger drop alerts and show first in the Loot Browser.")
    hint:SetPoint("LEFT", resetBtn, "RIGHT", 14, 0)
    hint:SetWidth(width - 232 - 128 - 14 - 18)
    hint:SetWordWrap(false)
    return y + 200 + 12
end

local function RenderCandidateRows(card, width, spec, slot, list)
    local header = W.FS(card, "bodySemi", 9.5, C.dim,
        "RANKED PICKS (" .. tostring(#list) .. ")  \194\183  Click a row to choose. Hover for the item tooltip.")
    header:SetPoint("TOPLEFT", 18, -72)
    local rowW = width - 36
    local nameW = math.max(120, math.floor(rowW * 0.32))
    local levelingOn = WA.Leveling ~= nil and WA.Leveling.Available() or false
    local gainW = levelingOn and 54 or 0
    local sourceW = math.max(100, rowW - 378 - 68 - (levelingOn and (gainW + 8) or 0))
    local idx = GetIndex(spec)
    for i, rawID in ipairs(list) do
        local id = tonumber(rawID)
        if id then
            local rank = idx.bySlot[slot] and idx.bySlot[slot][id] or i
            local current = BiS:PickForSlot(slot) == id
            local st = BiS:ItemStatus(id)
            local row = CreateFrame("Button", nil, card)
            row:SetSize(rowW, 22)
            row:SetPoint("TOPLEFT", 18, -(90 + (i - 1) * 24))
            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints(row)
            bg:SetTexture(M.white)
            W.SetColor(bg, C.gold, current and 0.14 or 0.0)
            local ic = row:CreateTexture(nil, "ARTWORK")
            ic:SetSize(16, 16)
            ic:SetPoint("LEFT", 4, 0)
            ic:SetTexture(U.ItemIcon(id) or FALLBACK_ICON)
            ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local rankFS = W.FS(row, "bodySemi", 10, current and C.gold or C.dim, "#" .. tostring(rank))
            rankFS:SetPoint("LEFT", 24, 0)
            rankFS:SetWidth(28)
            local nameFS = W.FS(row, "body", 11.5, QualityColor(ItemQuality(id)), Shorten(U.ItemName(id) or ("Item " .. id), math.floor(nameW / 6.2)))
            nameFS:SetPoint("LEFT", 54, 0)
            nameFS:SetWidth(nameW)
            nameFS:SetWordWrap(false)
            local stFS = W.FS(row, "bodySemi", 10, st.equipped and C.green or (st.owned and C.accent or C.gold),
                st.equipped and "Equipped" or (st.owned and "Owned" or "Missing"))
            stFS:SetPoint("LEFT", 54 + nameW + 10, 0)
            stFS:SetWidth(64)
            local srcRight = 68 + (levelingOn and (gainW + 8) or 0)
            local srcFS = W.FS(row, "body", 9.5, C.faint, Shorten(BiS:SourceFor(id), math.floor(sourceW / 5.6)))
            srcFS:SetPoint("RIGHT", -srcRight, 0)
            srcFS:SetWidth(sourceW)
            srcFS:SetJustifyH("RIGHT")
            srcFS:SetWordWrap(false)
            if levelingOn then
                local gain = WA.Leveling.Gain(id)
                if type(gain) == "number" then
                    local gainText = gain > 0 and string.format("+%.2f", gain) or string.format("%.2f", gain)
                    local gainColor = gain >= WA.Leveling.UpgradeGain() and C.green or (gain > 0 and C.dim or C.red)
                    local gainFS = W.FS(row, "bodySemi", 10, gainColor, gainText)
                    gainFS:SetPoint("RIGHT", -68, 0)
                    gainFS:SetWidth(gainW)
                    gainFS:SetJustifyH("RIGHT")
                end
            end
            local actFS = W.FS(row, "bodySemi", 10, current and C.green or C.accent, current and "Picked" or "Pick")
            actFS:SetPoint("RIGHT", -4, 0)
            actFS:SetWidth(58)
            actFS:SetJustifyH("RIGHT")
            row:SetScript("OnClick", function()
                BiS:SetPick(slot, id)
                RefreshPage()
            end)
            row:SetScript("OnEnter", function(self)
                W.SetColor(bg, C.gold, 0.20)
                ShowItemTip(self, id)
            end)
            row:SetScript("OnLeave", function()
                W.SetColor(bg, C.gold, current and 0.14 or 0.0)
                if GameTooltip then GameTooltip:Hide() end
            end)
        end
    end
    return 24 + #list * 24
end

local function RenderSlotCard(page, y, width, spec, slot)
    local list = spec.slots and spec.slots[slot] or {}
    local open = BiS.openSlot == slot
    local pickID = BiS:PickForSlot(slot)
    local extra = (open and #list > 0) and (24 + #list * 24) or 0
    local height = 70 + extra
    local card = Card(page, y, height, M.cardSoft, width)
    if not pickID or #list == 0 then
        local label = W.FS(card, "bodySemi", 9.5, C.accent, string.upper(BiS:SlotName(slot)))
        label:SetPoint("TOPLEFT", 18, -12)
        local none = W.FS(card, "body", 12, C.faint, "No ranked items for this slot.")
        none:SetPoint("TOPLEFT", 18, -34)
        return y + height + 8
    end
    local st = BiS:ItemStatus(pickID)
    local idx = GetIndex(spec)
    local rank = idx.bySlot[slot] and idx.bySlot[slot][pickID] or 1
    local iconBox = CreateFrame("Frame", nil, card)
    iconBox:SetSize(34, 34)
    iconBox:SetPoint("TOPLEFT", 18, -10)
    iconBox:EnableMouse(true)
    local iconBG = iconBox:CreateTexture(nil, "BACKGROUND")
    iconBG:SetAllPoints(iconBox)
    iconBG:SetTexture(M.white)
    iconBG:SetVertexColor(0.03, 0.05, 0.08, 1)
    local icon = iconBox:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture(U.ItemIcon(pickID) or FALLBACK_ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    iconBox:SetScript("OnEnter", function(self) ShowItemTip(self, pickID) end)
    iconBox:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    local slotFS = W.FS(card, "bodySemi", 9.5, C.accent, string.upper(BiS:SlotName(slot)))
    slotFS:SetPoint("TOPLEFT", 62, -9)
    local name = U.ItemName(pickID) or ("Item " .. tostring(pickID))
    local nameFS = W.FS(card, "bodySemi", 13, QualityColor(ItemQuality(pickID)), Shorten(name, 56))
    nameFS:SetPoint("TOPLEFT", 62, -24)
    nameFS:SetWidth(500)
    nameFS:SetWordWrap(false)
    local source = BiS:SourceFor(pickID) .. "  \194\183  Rank #" .. tostring(rank)
        .. ((tonumber(list[1]) == pickID) and " top pick" or " your pick")
    local srcFS = W.FS(card, "body", 10.5, C.dim, Shorten(source, 88))
    srcFS:SetPoint("TOPLEFT", 62, -46)
    srcFS:SetWidth(math.max(200, width - 62 - 172))
    srcFS:SetWordWrap(false)
    local stFS = W.FS(card, "bodySemi", 10.5, st.equipped and C.green or (st.owned and C.accent or C.gold),
        st.equipped and "Equipped" or (st.owned and "Owned" or "Missing"))
    stFS:SetPoint("TOPRIGHT", -18, -47)
    stFS:SetWidth(140)
    stFS:SetJustifyH("RIGHT")
    local toggleBtn = W.Button(card, open and "Hide picks" or "Choose", {
        height = 26, width = 94, fontSize = 11,
        onClick = function()
            BiS.openSlot = open and nil or slot
            RefreshPage()
        end,
    })
    toggleBtn:SetPoint("TOPRIGHT", -18, -16)
    if rank > 1 or (Prof().picks[tostring(slot)] ~= nil) then
        local topBtn = W.Button(card, "Top pick", {
            height = 26, width = 76, fontSize = 11,
            onClick = function()
                BiS:SetPick(slot, tonumber(list[1]))
                RefreshPage()
            end,
        })
        topBtn:SetPoint("TOPRIGHT", -118, -16)
    end
    if open and #list > 0 then RenderCandidateRows(card, width, spec, slot, list) end
    return y + height + 8
end

local function RenderModeCard(page, y, width, p, mode, levelingReady)
    local card = Card(page, y, 62, M.cardSoft, width)
    local kicker = W.FS(card, "bodySemi", 9.5, C.accent, "STAGE")
    kicker:SetPoint("TOPLEFT", 18, -10)
    local btn60 = W.Button(card, "Level 60 BiS", {
        height = 28, width = 120, fontSize = 11.5, primary = (mode == "endgame"),
        onClick = function()
            p.mode = "endgame"
            RefreshPage()
        end,
    })
    btn60:SetPoint("TOPLEFT", 18, -24)
    local btnLvl = W.Button(card, "Leveling BiS", {
        height = 28, width = 120, fontSize = 11.5, primary = (mode == "leveling"),
        onClick = function()
            p.mode = "leveling"
            RefreshPage()
        end,
    })
    btnLvl:SetPoint("TOPLEFT", 146, -24)
    local auto = p.mode ~= "endgame" and p.mode ~= "leveling"
    local note
    if auto then
        note = "Auto: follows your level. Leveling BiS uses Forever Leveling BiS"
            .. (levelingReady and " (installed)." or " (not installed).")
    else
        note = "Pinned to " .. (mode == "leveling" and "Leveling BiS" or "Level 60 BiS") .. ". Click the other stage to change."
    end
    local fs = W.FS(card, "body", 10.5, C.dim, note)
    fs:SetPoint("TOPLEFT", 280, -22)
    fs:SetWidth(width - 280 - 18)
    fs:SetWordWrap(true)
    fs:SetJustifyH("LEFT")
    return y + 62 + 10
end

function BiS:RenderPage(page, width)
    width = width or 800
    local y = 2
    local spec, _, autoSpec = self:ActiveSpec()
    local p = Prof()
    local levelingReady = WA.Leveling ~= nil and WA.Leveling.Available() or false
    local mode
    if p.mode == "endgame" or p.mode == "leveling" then
        mode = p.mode
    else
        local level = WA.Leveling and WA.Leveling.Level() or 60
        mode = (levelingReady and level < 60) and "leveling" or "endgame"
    end
    y = Heading(page, y, "BiS Module", "Best in slot picks for your class and spec",
        "Pick the item you want for each slot. The wishlist tracks what you own and what is missing, marks your picks in item tooltips, alerts you when a missing pick drops, and works with the Loot Browser and Loot Finder. Leveling BiS reads the Forever Leveling BiS add-on when it is installed.", width)
    y = RenderModeCard(page, y, width, p, mode, levelingReady)
    if mode == "leveling" and WA.Leveling then
        return WA.Leveling.RenderPage(self, page, y, width)
    end
    if not spec then
        return InfoCard(page, y, "No BiS data is available for this class.", width)
    end
    self:RequestAll(spec)
    y = RenderSpecCard(page, y, width, spec, autoSpec)
    local hiddenOwned = 0
    for _, slot in ipairs(SLOT_ORDER) do
        local pickID = self:PickForSlot(slot)
        if p.onlyMissing and pickID and self:ItemStatus(pickID).owned then
            hiddenOwned = hiddenOwned + 1
        else
            y = RenderSlotCard(page, y, width, spec, slot)
        end
    end
    if hiddenOwned > 0 then
        y = InfoCard(page, y, tostring(hiddenOwned) .. " slots are hidden because you own their pick. Turn off Missing only to show every slot.", width)
    end
    y = InfoCard(page, y,
        "Drop alerts watch dropped loot for missing wishlist picks and for leveling upgrades when Forever Leveling BiS is installed. Item tooltips show your BiS rank, pick status and leveling upgrade gain.", width)
    return y
end

-- Profile changes, boot and slash commands -----------------------------------
function BiS:OnProfileChanged()
    self:Invalidate()
    self.openSlot = nil
    self.alertSeen = {}
    self:RefreshAlerts()
end

function BiS:OnProfileReset()
    self:OnProfileChanged()
end

function BiS:Slash(msg)
    msg = tostring(msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "open" then
        if WA.Options and WA.Options.Open then WA.Options:Open("boss-bis") end
    elseif msg == "loot" or msg == "browser" then
        self:OpenLootBrowser()
    elseif msg == "leveling" or msg == "level" then
        Prof().mode = "leveling"
        if WA.Options and WA.Options.Open then WA.Options:Open("boss-bis") end
        WA:Print("BiS Module: Leveling BiS page.")
    elseif msg == "endgame" or msg == "60" then
        Prof().mode = "endgame"
        if WA.Options and WA.Options.Open then WA.Options:Open("boss-bis") end
        WA:Print("BiS Module: Level 60 BiS page.")
    else
        local spec = self:ActiveSpec()
        local owned, missing, total = self:Stats()
        local mode = Prof().mode
        if mode ~= "endgame" and mode ~= "leveling" then mode = "auto" end
        local leveling = WA.Leveling and WA.Leveling.Available() and "on" or "off"
        WA:Print("BiS Module: " .. tostring(spec and spec.name or "no spec") .. ", " .. tostring(owned) .. "/"
            .. tostring(total) .. " picks owned, " .. tostring(missing) .. " missing. Stage: " .. mode
            .. ". Forever Leveling BiS: " .. leveling .. ". Commands: /wa bis open, /wa bis loot, /wa bis leveling, /wa bis endgame")
    end
end

InstallTooltipHook()
BiS:RefreshAlerts()

local statusFrame = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "LOOT_CLOSED", "PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED" }) do
    statusFrame:RegisterEvent(event)
end
statusFrame:SetScript("OnEvent", function(_, event, arg1)
    if not WA.BiS then return end
    WA.BiS:Invalidate()
    if event == "GET_ITEM_INFO_RECEIVED" then
        local id = tonumber(arg1)
        if id and requested[id] and not BiS.refreshQueued and C_Timer and C_Timer.After then
            BiS.refreshQueued = true
            C_Timer.After(0.15, function()
                BiS.refreshQueued = nil
                if WA.BiS then WA.BiS:RefreshPage() end
            end)
        end
    end
end)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
    InstallTooltipHook()
    if WA.BiS then WA.BiS:OnProfileChanged() end
end)
