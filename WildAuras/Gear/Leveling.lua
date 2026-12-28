-- WildAuras - Leveling BiS page. Builds a leveling plan for your class and
-- level from the native WildAuras item catalog. No other add-on is needed.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util

local L = { _upKey = nil, _upList = {} }
WA.Leveling = L

local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local QUALITY_COLORS = {
    [0] = { 0.62, 0.62, 0.62 }, [1] = { 1.00, 1.00, 1.00 }, [2] = { 0.12, 1.00, 0.00 },
    [3] = { 0.00, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1.00, 0.50, 0.00 },
    [6] = { 0.90, 0.80, 0.50 }, [7] = { 0.00, 0.80, 0.80 },
}
local SLOT_ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist",
    [7] = "Legs", [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring 1",
    [12] = "Ring 2", [13] = "Trinket 1", [14] = "Trinket 2", [15] = "Back",
    [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged / Relic",
}
local SLOT_SHORT = { [18] = "Ranged" }
local PRIMARY_LABEL = {
    WARRIOR = "Strength", PALADIN = "Strength / Intellect", HUNTER = "Agility",
    ROGUE = "Agility", PRIEST = "Intellect", SHAMAN = "Intellect / Strength / Agility",
    MAGE = "Intellect", WARLOCK = "Intellect", DRUID = "Intellect / Agility / Strength",
}

local function Cat()
    return WA.Catalog
end

local function QualityColor(quality)
    return QUALITY_COLORS[tonumber(quality) or 4] or QUALITY_COLORS[4]
end

local function Shorten(text, maxChars)
    text = tostring(text or "")
    if #text <= maxChars then return text end
    return text:sub(1, math.max(1, maxChars - 3)) .. "..."
end

local function ClassName(classToken)
    if UnitClass then
        local ok, name = pcall(UnitClass, "player")
        name = ok and U.Str(name) or nil
        if name and name ~= "" then return name end
    end
    if not classToken then return "Adventurer" end
    return classToken:sub(1, 1) .. classToken:sub(2):lower()
end

function L.Level()
    return Cat() and Cat().Level() or 60
end

function L.SlotName(slot)
    return SLOT_SHORT[slot] or SLOT_NAMES[slot] or ("Slot " .. tostring(slot))
end

function L.Invalidate()
    L._upKey, L._upList = nil, nil
end

local function Card(parent, y, height, texture, width)
    local f = W.Panel(parent, { texture = texture or M.card, margin = 14 })
    f:SetPoint("TOPLEFT", 0, -y)
    f:SetSize(width or 800, height)
    return f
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
        local name = Cat() and Cat().Name(id) or U.ItemName(id) or ("Item " .. tostring(id))
        GameTooltip:SetText(name, 1, 1, 1)
    end
    if WA.BiS and WA.BiS.AppendTooltipLines then WA.BiS:AppendTooltipLines(GameTooltip, id) end
    GameTooltip:Show()
end

local function OpenInLootBrowser(query, upgrades)
    if WA.BossInfo then
        WA.BossInfo.lootBrowser = {
            query = query or "", queryDraft = query or "", kind = "all", quality = "all",
            bis = false, upgrades = upgrades == true, setIndex = nil,
        }
    end
    if WA.Options and WA.Options.ShowPage then WA.Options:ShowPage("boss-loot") end
end

local function WornIlvl(slot)
    local catalog = Cat()
    if not catalog then return nil end
    local worn = catalog.Worn()
    if slot == 11 or slot == 12 then
        local a, b = worn[11], worn[12]
        local best = (a and a.ilvl or 0) > (b and b.ilvl or 0) and a or b
        return best and best.ilvl or 0
    elseif slot == 13 or slot == 14 then
        local a, b = worn[13], worn[14]
        local best = (a and a.ilvl or 0) > (b and b.ilvl or 0) and a or b
        return best and best.ilvl or 0
    end
    return (worn[slot] and worn[slot].ilvl) or 0
end

-- Best upgrades over worn gear for the player level.
function L.Upgrades(classToken, level)
    local catalog = Cat()
    if not catalog then return {} end
    classToken = classToken or catalog.PlayerClass()
    level = level or catalog.Level()
    local bisRev = WA.BiS and WA.BiS.rev or 0
    local key = tostring(classToken) .. "|" .. tostring(level) .. "|" .. tostring(catalog.rev)
        .. "|" .. tostring(bisRev)
    if L._upKey == key then return L._upList end
    local list = {}
    for id, e in pairs(catalog.Ensure().items) do
        local info = catalog.Info(id)
        if info and info.loaded and info.name then
            local gain, slot = catalog.Upgrade(id)
            if gain and gain >= 1 then
                list[#list + 1] = {
                    id = id, gain = gain, slot = slot, name = info.name,
                    quality = tonumber(info.quality) or tonumber(e.quality) or 4,
                    ilvl = tonumber(info.itemLevel) or 0,
                    source = catalog.BestSource(id),
                }
            end
        end
    end
    table.sort(list, function(a, b)
        if a.gain ~= b.gain then return a.gain > b.gain end
        if a.ilvl ~= b.ilvl then return a.ilvl > b.ilvl end
        return tostring(a.name or "") < tostring(b.name or "")
    end)
    L._upKey, L._upList = key, list
    return list
end

local function DrawPlanTile(card, x, y, w, h, slot, pick)
    local bis = WA.BiS
    local catalog = Cat()
    local open = bis and bis.openSlot == slot
    local row = CreateFrame("Button", nil, card)
    row:SetSize(w, h)
    row:SetPoint("TOPLEFT", x, -y)
    row:EnableMouse(true)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    bg:SetTexture(M.white)
    local function paint(hover)
        if open then W.SetColor(bg, C.accent, hover and 0.24 or 0.18)
        else W.SetColor(bg, C.white, hover and 0.08 or 0.035) end
    end
    paint(false)
    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(32, 32)
    icon:SetPoint("LEFT", 6, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local slotFS = W.FS(row, "bodySemi", 9.5, C.accent, string.upper(SLOT_NAMES[slot] or ("Slot " .. slot)))
    slotFS:SetPoint("TOPLEFT", 46, -5)
    if pick then
        icon:SetTexture(U.ItemIcon(pick.id) or FALLBACK_ICON)
        local ilvl = tonumber(pick.ilvl) or 0
        local worn = WornIlvl(slot)
        local diff = ilvl - (worn or 0)
        local diffText, diffColor
        if worn and worn > 0 then
            if diff > 0 then diffText, diffColor = "+" .. tostring(diff) .. " iLvl", C.green
            elseif diff < 0 then diffText, diffColor = tostring(diff) .. " iLvl", C.red
            else diffText, diffColor = "Same iLvl", C.dim end
        else
            diffText, diffColor = "iLvl " .. tostring(ilvl), C.dim
        end
        local df = W.FS(row, "bodySemi", 9, diffColor, diffText)
        df:SetPoint("TOPRIGHT", -8, -6)
        df:SetJustifyH("RIGHT")
        local pinnedID = bis and bis:Prof().levelPicks and tonumber(bis:Prof().levelPicks[tostring(slot)])
        local name = catalog and catalog.Name(pick.id) or ("Item " .. pick.id)
        local nameFS = W.FS(row, "bodySemi", 11.5, QualityColor(pick.quality), Shorten(name, math.floor((w - 52) / 5.9)))
        nameFS:SetPoint("TOPLEFT", 46, -19)
        nameFS:SetWidth(w - 52)
        nameFS:SetWordWrap(false)
        local srcText = catalog and catalog.BestSource(pick.id) or ""
        if pinnedID then srcText = "Pinned  \194\183  " .. srcText end
        local srcFS = W.FS(row, "body", 9, C.faint, Shorten(srcText, math.floor((w - 52) / 5.0)))
        srcFS:SetPoint("TOPLEFT", 46, -34)
        srcFS:SetWidth(w - 52)
        srcFS:SetWordWrap(false)
        row:SetScript("OnEnter", function(self)
            paint(true)
            ShowItemTip(self, pick.id)
        end)
        row:SetScript("OnLeave", function()
            paint(false)
            if GameTooltip then GameTooltip:Hide() end
        end)
    else
        icon:SetTexture(FALLBACK_ICON)
        icon:SetVertexColor(0.5, 0.5, 0.5, 1)
        local none = W.FS(row, "body", 11, C.faint, "No item data yet")
        none:SetPoint("TOPLEFT", 46, -19)
        local hint = W.FS(row, "body", 9, C.faint, "Click to see items for this slot")
        hint:SetPoint("TOPLEFT", 46, -34)
        row:SetScript("OnEnter", function() paint(true) end)
        row:SetScript("OnLeave", function() paint(false) end)
    end
    row:SetScript("OnClick", function()
        local b = WA.BiS
        if not b then return end
        b.openSlot = (b.openSlot == slot) and nil or slot
        b.levelPicker = false
        b.levelQueryDraft = ""
        if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
    end)
    return row
end

local function RenderLevelEditor(bis, page, y, width, slot, classToken, level)
    local catalog = Cat()
    local p = bis:Prof()
    local pinnedID = tonumber((p.levelPicks and (p.levelPicks[tostring(slot)] or p.levelPicks[slot])))
    local candidates = catalog.LevelCandidates(slot, classToken, level)
    local picker = bis.levelPicker == true
    local card
    if W._capture then
        return InfoCard(page, y, "Best items for this slot at your level are listed here.", width)
    end
    local shown, pickerTotal, pickerList = 0, 0, nil
    if picker then
        local query = tostring(bis.levelQuery or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
        pickerList = {}
        for id, e in pairs(catalog.Ensure().items) do
            if catalog.FitsSlot(id, slot) and catalog.Allowed(id, classToken) then
                local info = catalog.Info(id)
                if info and info.loaded and info.name then
                    if query == "" or info.name:lower():find(query, 1, true) then
                        pickerList[#pickerList + 1] = { id = id, info = info }
                    end
                end
            end
        end
        table.sort(pickerList, function(a, b)
            local ai, bi = tonumber(a.info.itemLevel) or 0, tonumber(b.info.itemLevel) or 0
            if ai ~= bi then return ai > bi end
            local aq, bq = tonumber(a.info.quality) or 0, tonumber(b.info.quality) or 0
            if aq ~= bq then return aq > bq end
            return tostring(a.info.name or "") < tostring(b.info.name or "")
        end)
        pickerTotal = #pickerList
        shown = math.min(pickerTotal, 8)
    else
        shown = math.min(#candidates, 10)
    end
    local contentY = 88
    local bodyH
    if picker then
        bodyH = 36 + math.max(1, shown) * 26 + 6
    elseif #candidates > 0 then
        bodyH = 22 + shown * 24 + 8
    else
        bodyH = 50
    end
    local height = contentY + bodyH
    card = Card(page, y, height, M.cardSoft, width)
    local kicker = W.FS(card, "bodySemi", 9.5, C.accent, "LEVELING SLOT  \194\183  LEVEL " .. tostring(level))
    kicker:SetPoint("TOPLEFT", 18, -10)
    local title = W.FS(card, "bodySemi", 14, C.text, SLOT_NAMES[slot] or ("Slot " .. tostring(slot)))
    title:SetPoint("TOPLEFT", 18, -24)
    local best = candidates[1]
    local pickID = best and best.id or nil
    local iconBox = CreateFrame("Frame", nil, card)
    iconBox:SetSize(32, 32)
    iconBox:SetPoint("TOPLEFT", 18, -44)
    local iconBG = iconBox:CreateTexture(nil, "BACKGROUND")
    iconBG:SetAllPoints(iconBox)
    iconBG:SetTexture(M.white)
    iconBG:SetVertexColor(0.03, 0.05, 0.08, 1)
    local icon = iconBox:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture((pickID and U.ItemIcon(pickID)) or FALLBACK_ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if pickID then
        iconBox:EnableMouse(true)
        iconBox:SetScript("OnEnter", function(self) ShowItemTip(self, pickID) end)
        iconBox:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    local nameText = best and Shorten(catalog.Name(best.id), 44) or "No item data loaded for this slot yet"
    local nameFS = W.FS(card, "bodySemi", 12.5, best and QualityColor(best.quality) or C.faint, nameText)
    nameFS:SetPoint("TOPLEFT", 58, -42)
    nameFS:SetWidth(width - 58 - 200)
    nameFS:SetWordWrap(false)
    local srcText = best and (catalog.BestSource(best.id) .. (best.ilvl and ("  \194\183  iLvl " .. tostring(best.ilvl)) or "")) or ""
    local srcFS = W.FS(card, "body", 9.5, C.dim, Shorten(srcText, 68))
    srcFS:SetPoint("TOPLEFT", 58, -58)
    srcFS:SetWidth(width - 58 - 200)
    srcFS:SetWordWrap(false)
    local worn = catalog.WornItem(slot)
    local wornText = worn and ("Worn: " .. tostring(worn.name) .. " (iLvl " .. tostring(worn.ilvl or 0) .. ")"
        .. (pinnedID and pinnedID == (pickID or -1) and "" or "")) or "Worn: empty"
    local wornFS = W.FS(card, "body", 9, C.faint, Shorten(wornText, 80))
    wornFS:SetPoint("TOPLEFT", 58, -72)
    wornFS:SetWidth(width - 58 - 200)
    wornFS:SetWordWrap(false)
    -- Buttons
    local closeBtn = W.Button(card, "Close", { height = 26, width = 64, fontSize = 11, onClick = function()
        bis.openSlot = nil
        bis.levelPicker = false
        if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
    end })
    closeBtn:SetPoint("TOPRIGHT", -18, -12)
    local addBtn = W.Button(card, picker and "Best list" or "Add item", { height = 26, width = 86, fontSize = 11, primary = picker, onClick = function()
        bis.levelPicker = not picker
        bis.levelQueryDraft = ""
        bis.levelQuery = ""
        if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
    end })
    addBtn:SetPoint("TOPRIGHT", -88, -12)
    if pinnedID then
        local resetBtn = W.Button(card, "Use best", { height = 26, width = 78, fontSize = 11, onClick = function()
            local prof = bis:Prof()
            prof.levelPicks = prof.levelPicks or {}
            prof.levelPicks[tostring(slot)] = nil
            prof.levelPicks[slot] = nil
            L.Invalidate()
            bis:Invalidate()
            if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
        end })
        resetBtn:SetPoint("TOPRIGHT", -180, -12)
    end
    if picker and not W._capture then
        local searchW = width - 36 - 86 - 66 - 18
        local box = W.EditBox(card, {
            width = searchW, height = 28, hint = "Search items for this slot...",
            text = tostring(bis.levelQueryDraft or ""),
            onChange = function(text) bis.levelQueryDraft = text end,
            onEnter = function(text)
                bis.levelQuery = text
                if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
            end,
        })
        box:SetPoint("TOPLEFT", 18, -contentY)
        local searchBtn = W.Button(card, "Search", { primary = true, height = 28, width = 80, fontSize = 11.5, onClick = function()
            bis.levelQuery = box:GetText() or ""
            if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
        end })
        searchBtn:SetPoint("TOPLEFT", 18 + searchW + 6, -contentY)
        local clearBtn = W.Button(card, "Clear", { height = 28, width = 64, fontSize = 11.5, onClick = function()
            bis.levelQuery = ""
            bis.levelQueryDraft = ""
            if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
        end })
        clearBtn:SetPoint("TOPLEFT", 18 + searchW + 6 + 86, -contentY)
        local listY = contentY + 36
        if pickerTotal == 0 then
            local none = W.FS(card, "body", 11, C.faint,
                "No loaded item matches. Item data loads while the page is open; try again in a moment.")
            none:SetPoint("TOPLEFT", 18, -(listY + 4))
            none:SetWidth(width - 36)
            none:SetWordWrap(false)
        else
            local rowW = width - 36
            for i = 1, shown do
                local entry = pickerList[i]
                local id, info = entry.id, entry.info
                local isPick = pickID == id
                local row = CreateFrame("Button", nil, card)
                row:SetSize(rowW, 24)
                row:SetPoint("TOPLEFT", 18, -(listY + (i - 1) * 26))
                row:EnableMouse(true)
                local bg = row:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints(row)
                bg:SetTexture(M.white)
                W.SetColor(bg, C.gold, isPick and 0.14 or 0.0)
                local ic = row:CreateTexture(nil, "ARTWORK")
                ic:SetSize(16, 16)
                ic:SetPoint("LEFT", 2, 0)
                ic:SetTexture(U.ItemIcon(id) or FALLBACK_ICON)
                ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                local q = tonumber(info.quality) or 4
                local nfs = W.FS(row, "body", 11.5, QualityColor(q), Shorten(info.name or ("Item " .. id), 34))
                nfs:SetPoint("LEFT", 24, 0)
                nfs:SetWidth(250)
                nfs:SetWordWrap(false)
                local ilvl = tonumber(info.itemLevel) or 0
                local ifs = W.FS(row, "bodySemi", 10, C.dim, "iLvl " .. tostring(ilvl))
                ifs:SetPoint("LEFT", 280, 0)
                ifs:SetWidth(60)
                local req = tonumber(info.requiredLevel)
                local rfs = W.FS(row, "body", 9.5, C.faint, req and ("Level " .. tostring(req)) or "")
                rfs:SetPoint("LEFT", 344, 0)
                rfs:SetWidth(64)
                local sourceW = math.max(100, rowW - 414 - 70)
                local sfs = W.FS(row, "body", 9.5, C.faint, Shorten(catalog.BestSource(id), math.floor(sourceW / 5.4)))
                sfs:SetPoint("LEFT", 414, 0)
                sfs:SetWidth(sourceW)
                sfs:SetWordWrap(false)
                local afs = W.FS(row, "bodySemi", 10, isPick and C.green or C.accent, isPick and "Picked" or "Choose")
                afs:SetPoint("RIGHT", -4, 0)
                afs:SetWidth(64)
                afs:SetJustifyH("RIGHT")
                row:SetScript("OnClick", function()
                    local prof = bis:Prof()
                    prof.levelPicks = prof.levelPicks or {}
                    if isPick then
                        prof.levelPicks[tostring(slot)] = nil
                        prof.levelPicks[slot] = nil
                    else
                        prof.levelPicks[tostring(slot)] = id
                        prof.levelPicks[slot] = nil
                    end
                    bis.levelPicker = false
                    bis.levelQuery = ""
                    bis.levelQueryDraft = ""
                    L.Invalidate()
                    bis:Invalidate()
                    if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
                end)
                row:SetScript("OnEnter", function(self)
                    W.SetColor(bg, C.gold, 0.20)
                    ShowItemTip(self, id)
                end)
                row:SetScript("OnLeave", function()
                    W.SetColor(bg, C.gold, isPick and 0.14 or 0.0)
                    if GameTooltip then GameTooltip:Hide() end
                end)
            end
        end
    elseif #candidates > 0 then
        local header = W.FS(card, "bodySemi", 9.5, C.dim,
            "BEST AT YOUR LEVEL (" .. tostring(#candidates) .. ")  \194\183  Click a row to pin it. Hover for the item tooltip.")
        header:SetPoint("TOPLEFT", 18, -(contentY + 2))
        local rowW = width - 36
        local listY = contentY + 22
        for i = 1, shown do
            local entry = candidates[i]
            local id = entry.id
            local isPick = pickID == id
            local row = CreateFrame("Button", nil, card)
            row:SetSize(rowW, 22)
            row:SetPoint("TOPLEFT", 18, -(listY + (i - 1) * 24))
            row:EnableMouse(true)
            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints(row)
            bg:SetTexture(M.white)
            W.SetColor(bg, C.gold, isPick and 0.14 or 0.0)
            local ic = row:CreateTexture(nil, "ARTWORK")
            ic:SetSize(16, 16)
            ic:SetPoint("LEFT", 4, 0)
            ic:SetTexture(U.ItemIcon(id) or FALLBACK_ICON)
            ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local rfs = W.FS(row, "bodySemi", 10, isPick and C.gold or C.dim, "#" .. tostring(i))
            rfs:SetPoint("LEFT", 24, 0)
            rfs:SetWidth(28)
            local nfs = W.FS(row, "body", 11.5, QualityColor(entry.quality), Shorten(entry.info.name or ("Item " .. id), 36))
            nfs:SetPoint("LEFT", 52, 0)
            nfs:SetWidth(248)
            nfs:SetWordWrap(false)
            local ifs = W.FS(row, "bodySemi", 10, C.dim, "iLvl " .. tostring(entry.ilvl or 0))
            ifs:SetPoint("LEFT", 306, 0)
            ifs:SetWidth(58)
            local reqText = entry.req and ("Lv " .. tostring(entry.req)) or ""
            local qfs = W.FS(row, "body", 9.5, C.faint, reqText)
            qfs:SetPoint("LEFT", 366, 0)
            qfs:SetWidth(54)
            local sourceW = math.max(100, rowW - 424 - 72)
            local sfs = W.FS(row, "body", 9.5, C.faint, Shorten(catalog.BestSource(id), math.floor(sourceW / 5.4)))
            sfs:SetPoint("LEFT", 424, 0)
            sfs:SetWidth(sourceW)
            sfs:SetWordWrap(false)
            local pinned = pinnedID == id
            local afs = W.FS(row, "bodySemi", 10, pinned and C.green or C.accent, pinned and "Pinned" or (isPick and "Best" or "Pin"))
            afs:SetPoint("RIGHT", -4, 0)
            afs:SetWidth(64)
            afs:SetJustifyH("RIGHT")
            row:SetScript("OnClick", function()
                local prof = bis:Prof()
                prof.levelPicks = prof.levelPicks or {}
                if pinned or isPick then
                    prof.levelPicks[tostring(slot)] = nil
                    prof.levelPicks[slot] = nil
                else
                    prof.levelPicks[tostring(slot)] = id
                    prof.levelPicks[slot] = nil
                end
                L.Invalidate()
                bis:Invalidate()
                if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
            end)
            row:SetScript("OnEnter", function(self)
                W.SetColor(bg, C.gold, 0.20)
                ShowItemTip(self, id)
            end)
            row:SetScript("OnLeave", function()
                W.SetColor(bg, C.gold, isPick and 0.14 or 0.0)
                if GameTooltip then GameTooltip:Hide() end
            end)
        end
    else
        local none = W.FS(card, "body", 11, C.faint,
            "No item data is loaded for this slot yet at level " .. tostring(level)
            .. ". Item data loads while the page is open; try again in a moment.")
        none:SetPoint("TOPLEFT", 18, -(contentY + 4))
        none:SetWidth(width - 36)
        none:SetWordWrap(true)
    end
    return y + height + 10
end

function L.RenderPage(bis, page, y, width)
    width = width or 800
    local catalog = Cat()
    if not catalog then
        return InfoCard(page, y, "The item catalog is not loaded.", width)
    end
    local classToken = catalog.PlayerClass()
    local level = catalog.Level()
    local className = ClassName(classToken)
    local armor = catalog.ArmorForClass(classToken)
    local primary = classToken and PRIMARY_LABEL[classToken] or nil
    catalog.PumpRequests(120)

    local cardH = 72
    local card = Card(page, y, cardH, M.card, width)
    local kicker = W.FS(card, "bodySemi", 9.5, C.accent, "LEVELING BIS  \194\183  LEVEL " .. tostring(level))
    kicker:SetPoint("TOPLEFT", 18, -12)
    local title = W.FS(card, "displaySemi", 16, C.text, className .. (armor and ("  \194\183  " .. armor .. " armor") or ""))
    title:SetPoint("TOPLEFT", 18, -26)
    local bits = { "Level " .. tostring(level) }
    if primary then bits[#bits + 1] = "Primary stat: " .. primary end
    bits[#bits + 1] = "Best items at or below your level"
    local meta = W.FS(card, "body", 10.5, C.dim, table.concat(bits, "  \194\183  "))
    meta:SetPoint("TOPLEFT", 18, -48)
    meta:SetWidth(width - 36 - 160)
    meta:SetWordWrap(false)
    local findBtn = W.Button(card, "Find upgrades", {
        height = 28, width = 146, fontSize = 11.5, primary = true,
        onClick = function() OpenInLootBrowser("", true) end,
    })
    findBtn:SetPoint("TOPRIGHT", -18, -20)
    y = y + cardH + 10

    if W._capture then
        return InfoCard(page, y, "The leveling plan, slot picks and upgrades for your level are listed here.", width)
    end

    local p = bis:Prof()
    local picks = catalog.LevelingPicks(classToken, level, p.levelPicks)
    local innerW = width - 36
    local gap = 12
    local colW = math.floor((innerW - gap) / 2)
    local tileH = 48
    local rows = math.ceil(#SLOT_ORDER / 2)
    local planH = 40 + rows * (tileH + 6) + 4
    local planCard = Card(page, y, planH, M.card, width)
    local hd = W.FS(planCard, "bodySemi", 9.5, C.accent, "LEVELING PLAN  \194\183  " .. string.upper(className) .. "  \194\183  LEVEL " .. tostring(level))
    hd:SetPoint("TOPLEFT", 18, -12)
    local sub = W.FS(planCard, "body", 10, C.dim, "Click a slot to see the best items near your level")
    sub:SetPoint("TOPRIGHT", -18, -12)
    sub:SetJustifyH("RIGHT")
    for i, slot in ipairs(SLOT_ORDER) do
        local col = (i - 1) % 2
        local r = math.floor((i - 1) / 2)
        DrawPlanTile(planCard, 18 + col * (colW + gap), 34 + r * (tileH + 6), colW, tileH, slot, picks[slot])
    end
    y = y + planH + 10

    if bis.openSlot then
        local valid = false
        for _, slot in ipairs(SLOT_ORDER) do if slot == bis.openSlot then valid = true; break end end
        if valid then
            y = RenderLevelEditor(bis, page, y, width, bis.openSlot, classToken, level)
        else
            bis.openSlot = nil
        end
    end

    local upgrades = L.Upgrades(classToken, level)
    local maxRows = 14
    if #upgrades == 0 then
        y = InfoCard(page, y,
            "No upgrades over your worn gear are in the loaded item data at level " .. tostring(level)
            .. ". Item data loads while the page is open, and the list updates when it arrives.",
            width)
    else
        local showN = math.min(#upgrades, maxRows)
        local listH = 42 + showN * 24 + 8
        local listCard = Card(page, y, listH, M.card, width)
        local lh = W.FS(listCard, "bodySemi", 9.5, C.accent,
            "UPGRADES FOR YOU NOW (" .. tostring(#upgrades) .. ")  \194\183  " .. string.upper(className)
            .. "  \194\183  LEVEL " .. tostring(level))
        lh:SetPoint("TOPLEFT", 18, -12)
        local lsub = W.FS(listCard, "body", 10.5, C.dim, "Item level gain over worn gear  \194\183  click a row to search the Loot Browser")
        lsub:SetPoint("TOPRIGHT", -18, -12)
        lsub:SetJustifyH("RIGHT")
        local rowW = width - 36
        local gainW, slotW, nameW = 76, 64, 232
        local srcW = math.max(100, rowW - 26 - slotW - nameW - gainW - 14)
        for i = 1, showN do
            local entry = upgrades[i]
            local wished = bis and bis:IsPick(entry.id)
            local row = CreateFrame("Button", nil, listCard)
            row:SetSize(rowW, 22)
            row:SetPoint("TOPLEFT", 18, -(42 + (i - 1) * 24))
            row:EnableMouse(true)
            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints(row)
            bg:SetTexture(M.white)
            W.SetColor(bg, C.white, 0.0)
            local ic = row:CreateTexture(nil, "ARTWORK")
            ic:SetSize(16, 16)
            ic:SetPoint("LEFT", 2, 0)
            ic:SetTexture(U.ItemIcon(entry.id) or FALLBACK_ICON)
            ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local slotFS = W.FS(row, "bodySemi", 9.5, C.dim, L.SlotName(entry.slot))
            slotFS:SetPoint("LEFT", 24, 0)
            slotFS:SetWidth(slotW)
            slotFS:SetWordWrap(false)
            local name = (wished and "\226\152\133 " or "") .. tostring(entry.name or ("Item " .. entry.id))
            local nameFS = W.FS(row, "body", 11.5, QualityColor(entry.quality), Shorten(name, math.floor(nameW / 6.0)))
            nameFS:SetPoint("LEFT", 24 + slotW, 0)
            nameFS:SetWidth(nameW)
            nameFS:SetWordWrap(false)
            local srcFS = W.FS(row, "body", 9.5, C.faint, Shorten(entry.source or "", math.floor(srcW / 5.6)))
            srcFS:SetPoint("RIGHT", -(gainW + 8), 0)
            srcFS:SetWidth(srcW)
            srcFS:SetJustifyH("RIGHT")
            srcFS:SetWordWrap(false)
            local gainFS = W.FS(row, "bodySemi", 10, C.green, "+" .. tostring(entry.gain) .. " iLvl")
            gainFS:SetPoint("RIGHT", -4, 0)
            gainFS:SetWidth(gainW)
            gainFS:SetJustifyH("RIGHT")
            row:SetScript("OnClick", function() OpenInLootBrowser(entry.name, false) end)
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
        "Leveling BiS uses drops, quest rewards, tier sets and the BiS list already stored in this add-on. "
        .. "It picks the best item your class can use at or below level " .. tostring(level)
        .. ". Upgrades compare item level with what you wear now. No extra add-on is needed.",
        width)
    return y
end
