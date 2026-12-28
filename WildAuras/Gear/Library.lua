-- WildAuras - native pages for the gear planner (BiS Manager), the loot codex and the journal.
-- These pages use the WildAuras widgets, colours and fonts and fill the WildAuras window's
-- content area. The gear and journal data tables come from the bundled WildAuras data layer.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media

local Lib = {}
WA.Library = Lib

local function DJ()
    local A = rawget(_G, "WildAurasNS")
    return A and A.DJ
end

local function Plan()
    local D = DJ()
    return D and D.Gear
end

local function clip(text, n)
    text = tostring(text or "")
    n = n or 30
    if #text > n then return text:sub(1, n - 1) .. "..." end
    return text
end
Lib.Clip = clip

local function redraw(key)
    if WA.Options and WA.Options.ShowPage then WA.Options:ShowPage(key or WA.Options.currentPage or "overview", 0) end
end
Lib.Redraw = redraw

local function say(text)
    if WA.Print then WA:Print(text) else DEFAULT_CHAT_FRAME:AddMessage("WildAuras: " .. tostring(text)) end
end

local function pct(num)
    return string.format("%.2f", num)
end

-- Item info -------------------------------------------------------------------
local function itemData(id)
    if not id then return nil end
    local name, link, quality, ilvl, req, equipLoc, icon
    if C_Item and C_Item.GetItemInfo then
        name, link, quality, ilvl, req, _, _, _, equipLoc, icon = C_Item.GetItemInfo(id)
    elseif GetItemInfo then
        name, link, quality, ilvl, req, _, _, _, equipLoc, icon = GetItemInfo(id)
    end
    if C_Item and C_Item.GetItemIconByID then
        local ok, ic = pcall(C_Item.GetItemIconByID, id)
        if ok and ic then icon = ic end
    end
    if not name and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    local slot
    local Cat = WA.Catalog
    if Cat and Cat.SlotText then
        local ok, s = pcall(Cat.SlotText, id)
        if ok then slot = s end
    end
    return name, quality, ilvl, req, slot, icon, link
end

local function qualityColor(q)
    local qc = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if qc then return { qc.r, qc.g, qc.b } end
    return nil
end

local function tip(owner, id)
    if not (id and GameTooltip) then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local name, quality, ilvl, req, slot = itemData(id)
    local shown = false
    if name and GameTooltip.SetHyperlink then
        shown = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. tostring(id) .. ":0:0:0:0:0:0:0")
    end
    if not shown then
        local col = qualityColor(quality) or C.text
        GameTooltip:AddLine(name or ("Item " .. tostring(id)), col[1], col[2], col[3])
        if ilvl and ilvl > 0 then GameTooltip:AddLine("Item level " .. tostring(ilvl), 0.8, 0.85, 0.92) end
        if req and req > 0 then GameTooltip:AddLine("Required level " .. tostring(req), 0.8, 0.85, 0.92) end
        if slot and slot ~= "" then GameTooltip:AddLine(slot, 0.7, 0.76, 0.84) end
        GameTooltip:AddLine("Right-click to preview", 0.5, 0.56, 0.64)
    end
    GameTooltip:Show()
end

local function previewItem(id)
    local D = DJ()
    if D and D.PreviewItem then pcall(D.PreviewItem, id) end
end
Lib.Tip = tip

-- Small building blocks -------------------------------------------------------
local function card(parent, x, y, w, h, soft)
    local f = W.Panel(parent, { texture = soft and M.cardSoft or M.card, margin = 14 })
    f:SetPoint("TOPLEFT", x or 0, y or 0)
    f:SetSize(w, h)
    return f
end

local function label(parent, font, size, color, text)
    return W.FS(parent, font, size, color, text)
end

local function pillTabs(parent, x, y, defs, currentKey, onPick, compact)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetPoint("TOPLEFT", x or 0, y or 0)
    holder:SetSize(10, 32)
    local gap = compact and 6 or 8
    local minW = compact and 62 or 84
    local pad = compact and 24 or 36
    local fontSize = compact and 12 or 12.5
    local prev
    local total = 0
    for _, def in ipairs(defs) do
        local b = W.Pill(holder, { button = true, soft = def.key ~= currentKey })
        local probe = W.FS(b, "bodySemi", fontSize, def.key == currentKey and C.text or C.dim, def.label or "")
        local tw = probe:GetStringWidth() or 0
        b.label = probe
        local w = math.max(minW, math.ceil(tw) + pad)
        b:SetSize(w, 32)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", gap, 0) else b:SetPoint("LEFT", 0, 0) end
        probe:ClearAllPoints()
        probe:SetPoint("CENTER")
        probe:Show()
        b:SetScript("OnClick", function()
            if def.key ~= currentKey then onPick(def.key) end
        end)
        prev = b
        total = total + w + gap
    end
    holder:SetWidth(math.max(10, total))
    return holder, total
end

local function clipLabel(text, n)
    text = tostring(text or "")
    if text:find("|", 1, true) then return text end
    return clip(text, n)
end

local function dropdownBtn(parent, x, y, w, text, items, menuW)
    local b = W.Button(parent, clipLabel(text, 30), { height = 30, width = w })
    b:SetPoint("TOPLEFT", x, y)
    b:SetScript("OnClick", function(self)
        Lib.Menu(self, items, menuW or math.max(w, 200))
    end)
    return b
end

-- Popup menu ------------------------------------------------------------------
local openMenu, openBlocker
local function closeMenu()
    if openMenu then openMenu:Hide() openMenu = nil end
    if openBlocker then openBlocker:Hide() openBlocker = nil end
end
Lib.CloseMenu = closeMenu

function Lib.Menu(anchor, items, width)
    closeMenu()
    width = width or 210
    local blocker = CreateFrame("Frame", nil, UIParent)
    blocker:SetAllPoints(UIParent)
    blocker:SetFrameStrata("FULLSCREEN")
    blocker:EnableMouse(true)
    blocker:SetScript("OnMouseDown", function() closeMenu() end)
    openBlocker = blocker
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:EnableMouse(true)
    f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
    local full = #items * 28
    local innerH = math.min(full, 392)
    local h = innerH + 8
    f:SetSize(width, h)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetColorTexture(0.043, 0.067, 0.098, 0.98)
    local top = f:CreateTexture(nil, "BORDER")
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    top:SetHeight(1)
    top:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.55)
    local bot = f:CreateTexture(nil, "BORDER")
    bot:SetPoint("BOTTOMLEFT")
    bot:SetPoint("BOTTOMRIGHT")
    bot:SetHeight(1)
    bot:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.55)
    local sf = CreateFrame("ScrollFrame", nil, f)
    sf:SetPoint("TOPLEFT", 4, -4)
    sf:SetPoint("BOTTOMRIGHT", -4, 4)
    sf:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(width - 8, math.max(full, 1))
    sf:SetScrollChild(content)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local maxS = math.max(0, full - innerH)
        local cur = (self:GetVerticalScroll() or 0) - delta * 44
        if cur < 0 then cur = 0 elseif cur > maxS then cur = maxS end
        self:SetVerticalScroll(cur)
    end)
    for i, item in ipairs(items) do
        local row = CreateFrame("Button", nil, content)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * 28)
        row:SetSize(width - 8, 28)
        local hl = row:CreateTexture(nil, "BACKGROUND")
        hl:SetAllPoints(row)
        hl:SetColorTexture(1, 1, 1, 0)
        local fs = label(row, "bodySemi", 12, item.on and C.accent or C.text, item.text or "")
        fs:SetPoint("LEFT", 10, 0)
        fs:SetPoint("RIGHT", item.tag and -74 or -8, 0)
        fs:SetJustifyH("LEFT")
        if item.tag then
            local tg = label(row, "body", 10.5, C.dim, item.tag)
            tg:SetPoint("RIGHT", -8, 0)
        end
        row:SetScript("OnEnter", function() hl:SetColorTexture(1, 1, 1, 0.07) end)
        row:SetScript("OnLeave", function() hl:SetColorTexture(1, 1, 1, 0) end)
        row:SetScript("OnClick", function()
            closeMenu()
            if item.onClick then item.onClick() end
        end)
    end
    openMenu = f
    return f
end

-- Scrollable list area --------------------------------------------------------
local function scrollArea(parent, x, y, w, h)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    sf:SetPoint("TOPLEFT", x or 0, y or 0)
    sf:SetSize(w, h)
    sf:EnableMouse(true)
    sf:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(w, 10)
    sf:SetScrollChild(content)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local maxS = math.max(0, (content:GetHeight() or 0) - (self:GetHeight() or 0))
        local cur = self:GetVerticalScroll() or 0
        cur = cur - delta * 44
        if cur < 0 then cur = 0 elseif cur > maxS then cur = maxS end
        self:SetVerticalScroll(cur)
    end)
    sf.content = content
    -- thin wheel track so the list shows that it can scroll
    local track = sf:CreateTexture(nil, "BORDER")
    track:SetPoint("TOPRIGHT", 0, 0)
    track:SetPoint("BOTTOMRIGHT", 0, 0)
    track:SetWidth(2)
    track:SetColorTexture(1, 1, 1, 0.05)
    return sf
end

-- Shared item row -------------------------------------------------------------
local function newItemRow(parent, width, height, rightPad)
    height = height or 34
    rightPad = rightPad or 74
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, height)
    local hl = row:CreateTexture(nil, "BACKGROUND")
    hl:SetAllPoints(row)
    hl:SetColorTexture(1, 1, 1, 0)
    row.hl = hl
    local isz = height - 8
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(isz, isz)
    row.icon:SetPoint("LEFT", 4, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.name = label(row, "bodySemi", 11.5, C.text, "")
    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 0)
    row.name:SetPoint("RIGHT", -rightPad, 0)
    row.name:SetJustifyH("LEFT")
    row.meta = label(row, "body", 10, C.dim, "")
    row.meta:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -1)
    row.meta:SetPoint("RIGHT", -rightPad, 0)
    row.meta:SetJustifyH("LEFT")
    row.right = label(row, "bodySemi", 11, C.accent, "RIGHT")
    row.right:SetPoint("RIGHT", -8, 0)
    row:SetScript("OnEnter", function(self)
        hl:SetColorTexture(1, 1, 1, 0.06)
        if self.itemID then tip(self, self.itemID) end
    end)
    row:SetScript("OnLeave", function(self)
        hl:SetColorTexture(1, 1, 1, 0)
        if GameTooltip then GameTooltip:Hide() end
    end)
    row:SetScript("OnMouseUp", function(self, button)
        if button == "RightButton" and self.itemID then previewItem(self.itemID) end
    end)
    function row:Paint(id, metaText, rightText, nameColor, rightColor)
        self.itemID = id
        local name, quality, _, _, _, icon = itemData(id)
        self.icon:SetTexture(icon or 134400)
        self.name:SetText(name or ("Item " .. tostring(id)))
        local qc = qualityColor(quality)
        self.name:SetTextColor((nameColor or qc or C.text)[1], (nameColor or qc or C.text)[2], (nameColor or qc or C.text)[3])
        self.meta:SetText(metaText or "")
        self.right:SetText(rightText or "")
        local rc = rightColor or C.accent
        self.right:SetTextColor(rc[1], rc[2], rc[3])
    end
    return row
end

-- The item row is 2 lines tall: name sits on top, meta under it
local ITEM_ROW_H = 38

local function paintItemRow(row, id, meta, right, nameColor, rightColor)
    row:Paint(id, meta, right, nameColor, rightColor)
end

-- Repaint item rows when their item data arrives. This updates the rows in place
-- and never rebuilds the page, so the list keeps its scroll position.
local function rowPinger(pageKey)
    local pending, scheduled = {}, false
    local function run(tries)
        scheduled = false
        if not (WA.Options and WA.Options.IsOpen and WA.Options:IsOpen() and WA.Options.currentPage == pageKey) then
            pending = {}
            return
        end
        local left = {}
        for _, fn in ipairs(pending) do
            if fn() then left[#left + 1] = fn end
        end
        pending = left
        if #left > 0 and tries < 4 then
            scheduled = true
            C_Timer.After(1.0, function() run(tries + 1) end)
        end
    end
    local function ping(fn)
        pending[#pending + 1] = fn
        if not scheduled then
            scheduled = true
            C_Timer.After(0.7, function() run(1) end)
        end
    end
    local function reset() pending = {} end
    return ping, reset
end
local pingCodex, resetCodexPings = rowPinger("boss-loot")
local pingJournal, resetJournalPings = rowPinger("boss-journal")

-- ============================================================================
-- BiS Manager page
-- ============================================================================
local bis = { tab = "plan", class = nil, spec = nil, level = nil, open = nil }

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

local function className(cls)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls]) or cls
end

local function classColour(cls)
    local c = (C_RAID_CLASS_COLORS or RAID_CLASS_COLORS) and (C_RAID_CLASS_COLORS or RAID_CLASS_COLORS)[cls]
    if c then return { c.r, c.g, c.b } end
    return C.text
end

local function classIconMarkup(cls)
    local t = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[cls]
    if not t then return "" end
    return ("|TInterface\\WorldStateFrame\\Icons-Classes:14:14:0:0:256:256:%d:%d:%d:%d|t "):format(t[1] * 256, t[2] * 256, t[3] * 256, t[4] * 256)
end

local function ownLevel()
    local D = DJ()
    local lv
    if D and D.Level then
        local ok, v = pcall(D.Level)
        if ok then lv = tonumber(v) end
    end
    lv = lv or tonumber(UnitLevel and UnitLevel("player")) or 1
    return math.max(1, math.min(60, lv))
end

local function maxLevel()
    local cap = GetMaxPlayerLevel and GetMaxPlayerLevel() or 60
    return (tonumber(cap) and cap > 0) and cap or 60
end

local function specsFor(P, cls, myClass)
    local key = (cls == myClass) and nil or ("#browse:" .. tostring(cls))
    local ok, list = pcall(P.Specs, key)
    if ok and type(list) == "table" and #list > 0 then return list end
    return { { key = "any", name = "Any", icon = 134400 } }
end

local function specInfo(P, cls, myClass, specKey)
    for _, sp in ipairs(specsFor(P, cls, myClass)) do
        if sp.key == specKey then return sp.name or specKey, sp.icon or 134400 end
    end
    return tostring(specKey or "any"), 134400
end

local function resolveBis(P)
    local _, myClass = UnitClass("player")
    myClass = myClass or "WARRIOR"
    local validClass = false
    for _, c in ipairs(CLASSES) do if c == bis.class then validClass = true end end
    if not validClass then bis.class = myClass end
    local list = specsFor(P, bis.class, myClass)
    local valid = false
    for _, sp in ipairs(list) do if sp.key == bis.spec then valid = true end end
    if not valid then
        if bis.class == myClass then
            local ok, s = pcall(P.SpecOf)
            if ok and type(s) == "string" then bis.spec = s end
        end
        if not bis.spec or bis.spec == "" then bis.spec = list[1] and list[1].key or "any" end
        local still = false
        for _, sp in ipairs(list) do if sp.key == bis.spec then still = true end end
        if not still then bis.spec = list[1] and list[1].key or "any" end
    end
    if not bis.level then bis.level = ownLevel() end
    bis.level = math.max(1, math.min(maxLevel(), tonumber(bis.level) or ownLevel()))
    return myClass, bis.class, bis.spec, bis.level
end

local function sourceText(id)
    local P, D = Plan(), DJ()
    if not P then return nil end
    local ok, tier = pcall(P.TierSource, id)
    if ok and tier then return tier end
    local okb, boss = pcall(P.Source, id)
    if okb and type(boss) == "table" then
        local dn = D and D.DungeonTitle and boss.dungeon and D.DungeonTitle(boss.dungeon) or ""
        local text = boss.n and (dn ~= "" and (dn .. " · " .. boss.n) or boss.n) or dn
        if text ~= "" then return text end
    end
    local okq, q = pcall(P.QuestFor, id)
    if okq and q and q.t then return "Quest: " .. tostring(q.t) end
    return nil
end

local function weightsFor(P, cls, spec)
    local w = {}
    if P.Measure and P.Measure.StatValues then
        local ok, list = pcall(P.Measure.StatValues, cls, spec)
        if ok and type(list) == "table" then w = list end
    end
    return w
end

local function contenders(P, A, g, cls, spec, level, weights)
    local list, waiting, nextLevel
    if A and A.Contenders then
        local ok, l, w, nxt = pcall(A.Contenders, g, { class = cls, spec = spec, level = level, weights = weights or {} })
        if ok and type(l) == "table" then list, waiting, nextLevel = l, w, nxt end
    end
    if not list and P.ItemsIn then
        local ok, ids = pcall(P.ItemsIn, g, nil)
        if ok and type(ids) == "table" then
            list = {}
            for _, id in ipairs(ids) do list[#list + 1] = { id = id } end
        end
    end
    return list or {}, tonumber(waiting) or 0, nextLevel
end

local function itemIdOf(e)
    if type(e) == "table" then return e.id or e[1] end
    return e
end

local function bisTabs(page, P, myClass, cls, width)
    local D = DJ()
    local view = (cls == myClass) and nil or ("#browse:" .. cls)
    local prev
    local y = 0
    -- top tabs
    pillTabs(page, 0, 0, {
        { key = "plan", label = "Plan" },
        { key = "leveling", label = "Leveling" },
        { key = "settings", label = "Settings" },
    }, bis.tab, function(key)
        bis.tab = key
        bis.open = nil
        redraw("boss-bis")
    end)
    y = 42
    -- selector card
    local bar = card(page, 0, -y, width, 54, true)
    local classList = {}
    for _, c in ipairs(CLASSES) do
        classList[#classList + 1] = {
            text = classIconMarkup(c) .. "  " .. className(c),
            on = c == cls,
            onClick = function()
                if c == cls then return end
                bis.class = c
                bis.spec = nil
                bis.open = nil
                resolveBis(P)
                redraw("boss-bis")
            end,
        }
    end
    local classBtn = dropdownBtn(bar, 14, -12, 170, classIconMarkup(cls) .. "  " .. className(cls), classList, 200)
    local specList = {}
    for _, sp in ipairs(specsFor(P, cls, myClass)) do
        specList[#specList + 1] = {
            text = "|T" .. tostring(sp.icon or 134400) .. ":14:14:0:0:64:64:5:59:5:59|t  " .. tostring(sp.name or sp.key),
            on = sp.key == bis.spec,
            onClick = function()
                if sp.key == bis.spec then return end
                bis.spec = sp.key
                bis.open = nil
                redraw("boss-bis")
            end,
        }
    end
    local sname, sicon = specInfo(P, cls, myClass, bis.spec)
    local specBtn = dropdownBtn(bar, 192, -12, 170, "|T" .. tostring(sicon) .. ":14:14:0:0:64:64:5:59:5:59|t  " .. tostring(sname), specList, 200)

    if bis.tab == "plan" then
        local planName, activeIdx, count
        local okN, n, idx, total = pcall(P.ActiveName, view)
        if okN then planName, activeIdx, count = n, idx, total end
        planName = planName or "Plan"
        local planItems = {}
        local okL, lists = pcall(P.SpecLists, view)
        if okL and type(lists) == "table" then
            for _, l in ipairs(lists) do
                planItems[#planItems + 1] = {
                    text = clip(l.name, 26),
                    on = l.active,
                    tag = l.active and "Active" or nil,
                    onClick = function() pcall(P.SetActive, l.index, view) redraw("boss-bis") end,
                }
            end
        end
        local planBtn = dropdownBtn(bar, 378, -12, 190, planName, planItems, 220)
        local newBtn = W.Button(bar, "New", { height = 30, width = 62, onClick = function()
            local newName = "New plan"
            if P.UnusedName then
                local okN2, n2 = pcall(P.UnusedName, "New plan", view)
                if okN2 and type(n2) == "string" and n2 ~= "" then newName = n2 end
            end
            pcall(P.NewList, newName, false, view)
            bis.open = nil
            redraw("boss-bis")
        end })
        newBtn:SetPoint("LEFT", planBtn, "RIGHT", 8, 0)
        local closeDel
        if (tonumber(count) or 1) > 1 then
            local delBtn = W.Button(bar, "Delete", { height = 30, width = 70, danger = true, onClick = function()
                pcall(P.DeleteList, view)
                bis.open = nil
                redraw("boss-bis")
            end })
            delBtn:SetPoint("LEFT", newBtn, "RIGHT", 8, 0)
            closeDel = delBtn
        end
        local autoBtn = W.Button(bar, "Auto-plan", { height = 30, width = 104, primary = true, onClick = function()
            local A = P.Advisor
            if not (A and A.Assemble) then return end
            if view ~= nil then say("Auto-plan works on your own character's plans.") return end
            local target = ownLevel()
            local ok = pcall(A.Assemble, false, function() end, { level = target })
            if ok then say("Plan filled for your character.") else say("Could not build the plan right now.") end
            redraw("boss-bis")
        end })
        autoBtn:SetPoint("RIGHT", -14, 0)
    elseif bis.tab == "leveling" then
        local D = DJ()
        local minus = W.Button(bar, "-", { height = 30, width = 30, onClick = function()
            bis.level = math.max(1, bis.level - 1)
            redraw("boss-bis")
        end })
        minus:SetPoint("LEFT", specBtn, "RIGHT", 12, 0)
        minus:SetButtonEnabled(bis.level > 1)
        local lvlItems = {}
        lvlItems[#lvlItems + 1] = { text = "Level " .. ownLevel(), tag = "My level", on = bis.level == ownLevel(), onClick = function() bis.level = ownLevel() redraw("boss-bis") end }
        for lv = 1, maxLevel() do
            lvlItems[#lvlItems + 1] = { text = "Level " .. lv, on = lv == bis.level, onClick = function() bis.level = lv redraw("boss-bis") end }
        end
        local lvlBtn = dropdownBtn(bar, 0, 0, 88, "Level " .. bis.level, lvlItems, 150)
        lvlBtn:ClearAllPoints()
        lvlBtn:SetPoint("LEFT", minus, "RIGHT", 4, 0)
        local plus = W.Button(bar, "+", { height = 30, width = 30, onClick = function()
            bis.level = math.min(maxLevel(), bis.level + 1)
            redraw("boss-bis")
        end })
        plus:SetPoint("LEFT", lvlBtn, "RIGHT", 4, 0)
        plus:SetButtonEnabled(bis.level < maxLevel())
        local meBtn = W.Button(bar, "My character", { height = 30, width = 116, onClick = function()
            bis.class = myClass
            bis.spec = nil
            bis.level = ownLevel()
            resolveBis(P)
            redraw("boss-bis")
        end })
        meBtn:SetPoint("RIGHT", -14, 0)
        local makeBtn = W.Button(bar, "Create plan", { height = 30, width = 112, primary = true, onClick = function()
            if bis.makePlan then bis.makePlan() end
        end })
        makeBtn:SetPoint("RIGHT", meBtn, "LEFT", -8, 0)
    end
    return y + 54
end

local BIS_SLOT_ART = {
    head = "HeadSlot", neck = "NeckSlot", shoulder = "ShoulderSlot", back = "BackSlot", chest = "ChestSlot",
    wrist = "WristSlot", hands = "HandsSlot", waist = "WaistSlot", legs = "LegsSlot", feet = "FeetSlot",
    rings = "Finger0Slot", trinkets = "Trinket0Slot", mainhand = "MainHandSlot", offhand = "SecondaryHandSlot", ranged = "RangedSlot",
}

local function slotTex(g)
    local icons = WA.Icons
    if icons then return icons.user or icons.sliders or icons.info or icons.check end
    return nil
end

local function bisSlotList(P)
    local slots = {}
    for _, g in ipairs(P.GROUPS) do
        if not g.optional then
            for i = 1, P.SlotCount(g) do
                slots[#slots + 1] = { g = g, i = i, name = P.SlotNameOne(g, i), key = g.key .. ":" .. i }
            end
        end
    end
    return slots
end

local function stateBadge(P, g, id)
    local ok, st = pcall(P.State, g, id)
    if not ok then return nil end
    if st == "equipped" then return "Equipped", C.green end
    if st == "owned" then return "Stored", C.gold end
    return "Missing", C.dim
end

local function renderBisPlan(page, y, width, P, A, myClass, cls, spec)
    local view = (cls == myClass) and nil or ("#browse:" .. cls)
    local slots = bisSlotList(P)
    local cols = 2
    local gap = 10
    local colW = math.floor((width - gap) / cols)
    local cardH = 50
    local rowH = cardH + 8
    local gridH = math.ceil(#slots / cols) * rowH - 8

    local weights = weightsFor(P, cls, spec)
    local target = ownLevel()
    if view ~= nil then target = maxLevel() end

    local selected
    for _, s in ipairs(slots) do
        if s.key == bis.open then selected = s end
    end

    local grid = CreateFrame("Frame", nil, page)
    grid:SetPoint("TOPLEFT", 0, -y)
    grid:SetSize(width, gridH)
    for idx, s in ipairs(slots) do
        local col = (idx - 1) % cols
        local row = math.floor((idx - 1) / cols)
        local f = card(grid, col * (colW + gap), -row * rowH, colW, cardH, true)
        local isSel = bis.open == s.key
        if isSel then
            local accent = f:CreateTexture(nil, "ARTWORK")
            accent:SetPoint("TOPLEFT", 8, 8)
            accent:SetPoint("BOTTOMLEFT", 8, -8)
            accent:SetWidth(3)
            accent:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.95)
        end
        local slotLabel = label(f, "bodySemi", 10.5, isSel and C.accent or C.dim, s.name)
        slotLabel:SetPoint("LEFT", isSel and 18 or 14, 0)
        slotLabel:SetWidth(72)
        slotLabel:SetJustifyH("LEFT")
        local id = nil
        local okP, picked = pcall(P.SlotPick, s.g, s.i, view)
        if okP then id = picked end
        local icon = f:CreateTexture(nil, "ARTWORK")
        icon:SetSize(30, 30)
        icon:SetPoint("LEFT", 92, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local name = label(f, "bodySemi", 11.5, C.text, "Choose item")
        name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -4)
        name:SetWidth(colW - 92 - 38 - 46)
        name:SetJustifyH("LEFT")
        local sub = label(f, "body", 10, C.dim, "")
        sub:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -1)
        sub:SetWidth(colW - 92 - 38 - 46)
        sub:SetJustifyH("LEFT")
        if id then
            local iname, iquality, ilvl, req, _, iicon = itemData(id)
            icon:SetTexture(iicon or 134400)
            icon:SetVertexColor(1, 1, 1, 1)
            name:SetText(iname or ("Item " .. tostring(id)))
            local qc = qualityColor(iquality)
            local nc = qc or C.text
            name:SetTextColor(nc[1], nc[2], nc[3])
            local src = sourceText(id)
            local bits = {}
            if ilvl and ilvl > 0 then bits[#bits + 1] = "iLvl " .. ilvl end
            if req and req > 0 then bits[#bits + 1] = "Req " .. req end
            if src then bits[#bits + 1] = src end
            sub:SetText(clip(table.concat(bits, " · "), 46))
            local badge, bcol = stateBadge(P, s.g, id)
            local bl = label(f, "bodySemi", 10, bcol or C.dim, badge or "")
            bl:SetPoint("RIGHT", -12, 0)
            if badge then
                bl:SetText(badge)
                bl:SetTextColor((bcol or C.dim)[1], (bcol or C.dim)[2], (bcol or C.dim)[3])
            else
                bl:SetText("")
            end
        else
            icon:SetTexture(slotTex(s.g))
            icon:SetVertexColor(C.dim[1], C.dim[2], C.dim[3], 0.45)
            name:SetText("Choose item")
            name:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
            sub:SetText("Click to pick gear for this slot")
        end
        local btn = CreateFrame("Button", nil, f)
        btn:SetAllPoints(f)
        btn:SetScript("OnEnter", function(self)
            W.SetPanelTexture(f, M.card, 14)
            if id then tip(self, id) end
        end)
        btn:SetScript("OnLeave", function()
            W.SetPanelTexture(f, isSel and M.card or M.cardSoft, 14)
            if GameTooltip then GameTooltip:Hide() end
        end)
        btn:SetScript("OnClick", function()
            if bis.open == s.key then bis.open = nil else bis.open = s.key end
            redraw("boss-bis")
        end)
        if isSel then W.SetPanelTexture(f, M.card, 14) end
    end
    y = y + gridH + 14

    local function drawChooser(sel)
        local g, slotIndex = sel.g, sel.i
        local list = contenders(P, A, g, cls, spec, target, weights)
        local shown = 0
        local rows = {}
        for _, e in ipairs(list) do
            local id = itemIdOf(e)
            if id then rows[#rows + 1] = id end
            if #rows >= 24 then break end
        end
        local visible = math.min(#rows, 8)
        local listH = visible * ITEM_ROW_H
        local h = 54 + (visible > 0 and listH or 34) + 8
        local panel = card(page, 0, -y, width, h, false)
        local head = label(panel, "bodySemi", 13, C.text, "Choose item for " .. sel.name)
        head:SetPoint("TOPLEFT", 16, -14)
        local note = label(panel, "body", 10.5, C.dim, tostring(#g.slots > 1 and ("Slot " .. slotIndex .. " of " .. #g.slots) or "Click an item to place it in this slot"))
        note:SetPoint("TOPLEFT", 16, -34)
        local clear = W.Button(panel, "Clear slot", { height = 26, width = 88, onClick = function()
            pcall(P.ClearSlot, g, slotIndex, view, true)
            redraw("boss-bis")
        end })
        clear:SetPoint("TOPRIGHT", -12, -8)
        if #rows == 0 then
            local empty = label(panel, "body", 11.5, C.dim, "No items found for this slot yet.")
            empty:SetPoint("TOPLEFT", 16, -58)
        else
            local sc = scrollArea(panel, 10, -52, width - 20, listH)
            for i, id in ipairs(rows) do
                local row = newItemRow(sc.content, width - 34, ITEM_ROW_H, 96)
                row:SetPoint("TOPLEFT", 0, -(i - 1) * ITEM_ROW_H)
                local iname, iquality, ilvl, req = itemData(id)
                local bits = {}
                if ilvl and ilvl > 0 then bits[#bits + 1] = "iLvl " .. ilvl end
                if req and req > 0 then bits[#bits + 1] = "Req " .. req end
                local src = sourceText(id)
                if src then bits[#bits + 1] = src end
                local badge, bcol = stateBadge(P, g, id)
                paintItemRow(row, id, table.concat(bits, " · "), badge or "", nil, bcol)
                row:SetScript("OnClick", function()
                    local ok, err = pcall(P.PutInSlot, g, slotIndex, id, view, true)
                    if not ok then say("Could not change the slot.") end
                    redraw("boss-bis")
                end)
            end
            sc.content:SetHeight(#rows * ITEM_ROW_H)
        end
        return y + h
    end

    if selected then
        y = drawChooser(selected)
    else
        local note = card(page, 0, -y, width, 46, true)
        local txt = label(note, "body", 11.5, C.dim, "Click a slot to see the best items for it. Hover an item for its tooltip, right-click to preview it.")
        txt:SetPoint("LEFT", 16, 0)
        y = y + 46
    end
    return y
end

local function renderBisLeveling(page, y, width, P, A, myClass, cls, spec, level)
    local view = (cls == myClass) and nil or ("#browse:" .. cls)
    local weights = weightsFor(P, cls, spec)
    local groups = {}
    for _, g in ipairs(P.GROUPS) do
        if not g.optional then groups[#groups + 1] = g end
    end
    local sname = specInfo(P, cls, myClass, spec)
    local hintText = ("Best items you can wear at level %d as %s (%s). Level, armor and weapon rules apply."):format(level, className(cls), tostring(sname))
    local hint = label(page, "body", 11.5, C.dim, hintText)
    hint:SetPoint("TOPLEFT", 2, -y)
    y = y + 26

    local cols, gap, colW = 2, 10, math.floor((width - 10) / 2)
    local rowH, headH = 38, 30
    local per = 3
    local cardH = headH + per * rowH + 4
    local results = {}
    local waiting = 0
    local resultsOrder = {}
    for i, g in ipairs(groups) do
        local list, w, nextLevel = contenders(P, A, g, cls, spec, level, weights)
        results[g.key] = { list = list, next = nextLevel }
        resultsOrder[i] = g
        waiting = waiting + (tonumber(w) or 0)
    end
    -- refresh when late item data arrives: one pending check at most, never a loop
    bis.waiting = waiting
    local waitKey = tostring(cls) .. ":" .. tostring(spec) .. ":" .. tostring(level)
    if bis.waitKey ~= waitKey then
        bis.waitKey = waitKey
        bis.retries = 0
        bis.retryPending = nil
    end
    if waiting > 0 and (bis.retries or 0) < 2 and not bis.retryPending then
        bis.retries = (bis.retries or 0) + 1
        bis.retryPending = true
        C_Timer.After(1.6, function()
            bis.retryPending = nil
            if bis.tab == "leveling" and bis.waiting and bis.waiting > 0
                and WA.Options and WA.Options.IsOpen and WA.Options:IsOpen() and WA.Options.currentPage == "boss-bis" then
                WA.Options:ShowPage("boss-bis", 0)
            end
        end)
    elseif waiting == 0 then
        bis.retries = 0
    end
    -- remember the top picks for "Create plan"
    bis.picks = {}
    for _, g in ipairs(groups) do
        local ids = {}
        for _, e in ipairs(results[g.key] and results[g.key].list or {}) do
            local id = itemIdOf(e)
            if id then ids[#ids + 1] = id end
            if #ids >= P.SlotCount(g) then break end
        end
        bis.picks[g.key] = ids
    end

    local grid = CreateFrame("Frame", nil, page)
    grid:SetPoint("TOPLEFT", 0, -y)
    grid:SetSize(width, math.ceil(#groups / cols) * (cardH + 8) - 8)
    for idx, g in ipairs(groups) do
        local col = (idx - 1) % cols
        local r = math.floor((idx - 1) / cols)
        local f = card(grid, col * (colW + gap), -r * (cardH + 8), colW, cardH, true)
        local icon = f:CreateTexture(nil, "ARTWORK")
        icon:SetSize(18, 18)
        icon:SetPoint("TOPLEFT", 12, -8)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:SetTexture(slotTex(g))
        icon:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.85)
        local title = label(f, "bodySemi", 12, C.text, P.SlotName(g))
        title:SetPoint("LEFT", icon, "RIGHT", 7, 0)
        local res = results[g.key] or {}
        local list = res.list or {}
        if #list == 0 then
            local empty = label(f, "body", 11, C.dim, "")
            empty:SetPoint("TOPLEFT", 14, -headH - 12)
            empty:SetWidth(colW - 28)
            empty:SetWordWrap(true)
            empty:SetJustifyH("LEFT")
            if waiting > 0 then
                empty:SetText("Loading items...")
            elseif res.next then
                empty:SetText("No wearable item at this level. Next at level " .. tostring(res.next) .. ".")
            else
                empty:SetText("No wearable item at this level.")
            end
        else
            for ri = 1, per do
                local id = itemIdOf(list[ri])
                local ry = -(headH + (ri - 1) * rowH)
                if id then
                    local ico = f:CreateTexture(nil, "ARTWORK")
                    ico:SetSize(28, 28)
                    ico:SetPoint("TOPLEFT", 10, ry - 3)
                    ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                    local iname, iquality, ilvl, req, _, iicon = itemData(id)
                    ico:SetTexture(iicon or 134400)
                    local nm = label(f, "bodySemi", 11.5, C.text, clip(iname or ("Item " .. tostring(id)), 30))
                    nm:SetPoint("TOPLEFT", ico, "RIGHT", 8, 0)
                    nm:SetWidth(colW - 10 - 36 - 86)
                    local qc = qualityColor(iquality)
                    if qc then nm:SetTextColor(qc[1], qc[2], qc[3]) end
                    local bits = {}
                    if ilvl and ilvl > 0 then bits[#bits + 1] = "iLvl " .. ilvl end
                    if req and req > 0 then bits[#bits + 1] = "Req " .. req end
                    local src = sourceText(id)
                    if src then bits[#bits + 1] = src end
                    local meta = label(f, "body", 10, C.dim, clip(table.concat(bits, " · "), 44))
                    meta:SetPoint("TOPLEFT", nm, "BOTTOMLEFT", 0, -2)
                    meta:SetWidth(colW - 10 - 36 - 86)
                    local badge, bcol
                    if cls == myClass then
                        local okS, st = pcall(P.State, g, id)
                        if okS and st == "equipped" then badge, bcol = "Equipped", C.green
                        elseif okS and st == "owned" then badge, bcol = "Stored", C.gold end
                    end
                    if not badge and ri == 1 then badge, bcol = "Top pick", C.accent end
                    if badge then
                        local bl = label(f, "bodySemi", 10, bcol, badge)
                        bl:SetPoint("TOPRIGHT", -10, ry - 8)
                    end
                    local hit = CreateFrame("Button", nil, f)
                    hit:SetPoint("TOPLEFT", 4, ry)
                    hit:SetSize(colW - 8, rowH - 2)
                    hit.itemID = id
                    hit:SetScript("OnEnter", function(self) tip(self, id) end)
                    hit:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
                    hit:SetScript("OnMouseUp", function(_, button)
                        if button == "RightButton" then previewItem(id) end
                    end)
                end
            end
        end
    end
    return y + grid:GetHeight() + 12
end

local function renderBisSettings(page, y, width, P)
    local rows = {
        { key = "alerts", title = "Drop alerts", desc = "Show an alert when a boss or quest drops an item in your plan.", on = P.Options().alerts ~= false },
        { key = "tooltip", title = "Item tooltips", desc = "Add plan and upgrade lines to item tooltips.", on = P.Options().tooltip ~= false },
        { key = "altClick", title = "Alt-click to plan", desc = "Alt-click a loot row or item link to add it to your plan.", on = P.Options().altClick },
    }
    local panel = card(page, 0, -y, width, #rows * 58 + 12, false)
    for i, row in ipairs(rows) do
        local r = W.ToggleRow(panel, {
            width = width - 28, height = 58,
            title = row.title, desc = row.desc, on = row.on == true,
            onChange = function(on)
                pcall(P.SetOption, row.key, on)
            end,
        })
        r:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 58)
    end
    return y + #rows * 58 + 12 + 12
end

function Lib.RenderBiS(page, width)
    width = width or 800
    local P = Plan()
    if not (P and P.GROUPS) then
        local note = label(page, "body", 12, C.dim, "The gear planner data is not ready.")
        note:SetPoint("TOPLEFT", 4, -4)
        return 40
    end
    if not bis.hooked then
        bis.hooked = true
        local D = DJ()
        if D and D.On then
            pcall(function()
                D:On("FDJ_GEAR_ITEMS", function()
                    if bis.tab ~= "leveling" then return end
                    if not (bis.waiting and bis.waiting > 0) then return end
                    if bis.refreshQueued then return end
                    if not (WA.Options and WA.Options.IsOpen and WA.Options:IsOpen() and WA.Options.currentPage == "boss-bis") then return end
                    bis.refreshQueued = true
                    local function run()
                        bis.refreshQueued = false
                        if bis.tab == "leveling" and bis.waiting and bis.waiting > 0
                            and WA.Options and WA.Options.IsOpen and WA.Options:IsOpen() and WA.Options.currentPage == "boss-bis" then
                            WA.Options:ShowPage("boss-bis", 0)
                        end
                    end
                    local D2 = DJ()
                    if D2 and D2.Debounce then D2.Debounce("waBisLevelRefresh", 0.6, run) else run() end
                end)
            end)
        end
    end
    local myClass, cls, spec, level = resolveBis(P)
    local y = bisTabs(page, P, myClass, cls, width)
    local A = P.Advisor
    if bis.tab == "plan" then
        y = renderBisPlan(page, y, width, P, A, myClass, cls, spec)
    elseif bis.tab == "leveling" then
        bis.makePlan = function()
            local view = (cls == myClass) and nil or ("#browse:" .. cls)
            local picks = bis.picks or {}
            local placed, twoHand = 0, false
            local okAll, err = pcall(function()
                local okSpec, curSpec = pcall(P.SpecOf, view)
                if (not okSpec) or curSpec ~= spec then pcall(P.SetSpec, spec, view) end
                local name = "Leveling " .. tostring(level)
                if P.UnusedName then name = P.UnusedName(name, view) end
                P.NewList(name, false, view)
                for _, g in ipairs(P.GROUPS) do
                    if not g.optional then
                        local ids = picks[g.key]
                        if ids and ids[1] then
                            if g.key == "mainhand" then
                                local loc
                                if C_Item and C_Item.GetItemInfoInstant then loc = select(4, C_Item.GetItemInfoInstant(ids[1])) end
                                if not loc and GetItemInfoInstant then loc = select(4, GetItemInfoInstant(ids[1])) end
                                twoHand = loc == "INVTYPE_2HWEAPON"
                            end
                            if not (g.key == "offhand" and twoHand) then
                                for i = 1, math.min(#ids, P.SlotCount(g)) do
                                    pcall(P.PutInSlot, g, i, ids[i], view, true)
                                    placed = placed + 1
                                end
                            end
                        end
                    end
                end
                if view == nil and P.MarkAuto then pcall(P.MarkAuto, false) end
                local D = DJ()
                if D and D.Emit then pcall(D.Emit, D, "FDJ_WISHES") end
            end)
            if okAll then
                say(('Plan "%s" created with %d picks for level %d.'):format("Leveling " .. tostring(level), placed, level))
                bis.tab = "plan"
                bis.open = nil
                redraw("boss-bis")
            else
                say("Could not create the plan: " .. tostring(err))
            end
        end
        y = renderBisLeveling(page, y, width, P, A, myClass, cls, spec, level)
    else
        bis.makePlan = nil
        y = renderBisSettings(page, y, width, P)
    end
    return y
end

-- ============================================================================
-- Loot Codex page: dungeons, raids, reputations, PvP, vendors, world bosses, item sets and wishlist
-- ============================================================================
local codex = { cat = "dungeons", key = nil, sec = nil, query = "", listScroll = 0 }
local CODEX_TABS = {
    { key = "dungeons", label = "Dungeons" },
    { key = "raids", label = "Raids" },
    { key = "rep", label = "Reputations" },
    { key = "pvp", label = "PvP" },
    { key = "vendors", label = "Vendors" },
    { key = "world", label = "World bosses" },
    { key = "sets", label = "Item sets" },
    { key = "wish", label = "Wishlist" },
}

local function instanceLists(D, cat)
    if cat == "raids" then return D.Raids or {} end
    return D.Dungeons or {}
end

local function findInstance(D, cat, key)
    if not key then return nil end
    for _, d in ipairs(instanceLists(D, cat)) do
        if d.key == key then return d end
    end
    return nil
end

local function instTitle(D, d)
    if D.DungeonTitle then
        local ok, t = pcall(D.DungeonTitle, d)
        if ok and t then return t end
    end
    return d.name or d.key or "?"
end

local function instMeta(D, d)
    local bits = {}
    if d.raid then
        bits[#bits + 1] = "Raid"
        if d.size then bits[#bits + 1] = tostring(d.size) .. " players" end
    else
        if d.zone and d.zone ~= "" then bits[#bits + 1] = d.zone end
        if d.range then bits[#bits + 1] = "Levels " .. tostring(d.range[1]) .. "-" .. tostring(d.range[2]) end
    end
    local n = d.lootRows and #d.lootRows or #(d.bosses or {})
    if n > 0 then bits[#bits + 1] = n .. (n == 1 and " boss" or " bosses") end
    return table.concat(bits, " · ")
end

local function lootRows(d)
    if d.lootRows and #d.lootRows > 0 then return d.lootRows end
    return d.bosses or {}
end

local function rowOdds(row, i, bossRow)
    if row.odds and row.odds[i] ~= nil then return row.odds[i] end
    if bossRow and bossRow.odds and bossRow.odds[i] ~= nil then return bossRow.odds[i] end
    return nil
end

local function percentText(D, odds)
    if type(odds) ~= "number" or odds <= 0 then return "" end
    local text = D.DropPercent and D.DropPercent(odds) or pct(odds)
    if text == "" then return "" end
    return tostring(text) .. "%"
end

local function percentAny(D, odds)
    if type(odds) ~= "number" or odds <= 0 then return "" end
    if odds > 1 then return ("%g"):format(odds) .. "%" end
    return percentText(D, odds)
end

local function codexItemsFor(D, cat, inst, bossIdx)
    -- returns a list of { id = itemID, boss = bossName, odds = number|null, order = n }
    local out = {}
    if not inst then return out end
    local rows = lootRows(inst)
    for ri, row in ipairs(rows) do
        if bossIdx == nil or bossIdx == 0 or bossIdx == ri then
            local bossName = row.under and row.under.n or row.n or ""
            for i, id in ipairs(row.loot or {}) do
                if type(id) == "number" then
                    out[#out + 1] = { id = id, boss = bossName, odds = rowOdds(row, i), order = ri }
                end
            end
        end
    end
    return out
end

local function codexCdx()
    local A = rawget(_G, "WildAurasNS")
    return A and A.Codex
end

local function wishIsSet(id)
    local D = DJ()
    if D and D.Runs and D.Runs.IsWished and D.char then
        local ok, w = pcall(D.Runs.IsWished, id)
        if ok then return w and true or false end
    end
    local P = Plan()
    if not (P and P.HasItem) then return false end
    local ok, w = pcall(P.HasItem, id, nil)
    return ok and w and true or false
end

local function wishToggle(id)
    local D = DJ()
    if D and D.Runs and D.Runs.ToggleWish and D.char then
        local ok = pcall(D.Runs.ToggleWish, id)
        if ok then return end
    end
    local P = Plan()
    if P and P.ToggleItem then pcall(P.ToggleItem, id, nil) end
end

local function wishSet()
    local out = {}
    local D = DJ()
    if D and D.Runs and D.char then
        if type(D.char.wishes) == "table" then
            for id in pairs(D.char.wishes) do out[id] = true end
        end
        return out
    end
    local P = Plan()
    if P and P.Wanted then
        local ok, w = pcall(P.Wanted)
        if ok and type(w) == "table" then
            for id in pairs(w) do out[id] = true end
        end
    end
    return out
end

local STANDING_NAMES = { [4] = "Neutral", [5] = "Friendly", [6] = "Honored", [7] = "Revered", [8] = "Exalted" }
local function standingText(e)
    local lvl = type(e) == "table" and e[2] or nil
    if type(lvl) ~= "number" or lvl <= 0 then return nil end
    local Cdx = codexCdx()
    if Cdx and Cdx.StandingLabel then
        local ok, s = pcall(Cdx.StandingLabel, lvl + 1)
        if ok and type(s) == "string" and s ~= "" then return s end
    end
    return STANDING_NAMES[lvl + 1] or ("Standing " .. lvl)
end

local function makeDungeonCollections(D, cat)
    local out = {}
    for _, inst in ipairs(instanceLists(D, cat)) do
        local secs = {}
        for _, row in ipairs(lootRows(inst)) do
            local items, odds = {}, {}
            for i, id in ipairs(row.loot or {}) do
                if type(id) == "number" then
                    items[#items + 1] = id
                    odds[id] = rowOdds(row, i)
                end
            end
            if #items > 0 then
                secs[#secs + 1] = { title = row.n or "Boss", items = items, odds = odds }
            end
        end
        if #secs > 0 then
            out[#out + 1] = { key = inst.key, name = instTitle(D, inst), meta = instMeta(D, inst), range = inst.range, sections = secs }
        end
    end
    return out
end

local function dataCategory(Cdx, key)
    for _, c in ipairs(Cdx and Cdx.Data or {}) do
        if c.key == key then return c end
    end
    return nil
end

local function listSections(Cdx, list)
    local secs
    if Cdx and Cdx.SectionsOf then
        local ok, s = pcall(Cdx.SectionsOf, list)
        if ok and type(s) == "table" then secs = s end
    end
    if not secs or #secs == 0 then
        local items = {}
        for _, e in ipairs(list.items or {}) do
            local id = type(e) == "table" and e[1] or e
            if type(id) == "number" then items[#items + 1] = id end
        end
        if list.sets then
            secs = {}
            for _, set in ipairs(list.sets) do
                secs[#secs + 1] = { title = set[1], items = set[3] }
            end
        else
            secs = { { items = items, odds = list.odds } }
        end
    end
    return secs
end


local function makeDataCollections(Cdx, catKey)
    local data = dataCategory(Cdx, catKey)
    if not data then return {} end
    local out = {}
    if catKey == "world" then
        local secs = {}
        for _, l in ipairs(data.lists or {}) do
            local body = listSections(Cdx, l)[1] or {}
            secs[#secs + 1] = { title = l.name, items = body.items or l.items or {}, odds = body.odds or l.odds, info = body.info, live = body.live }
        end
        if #secs > 0 then
            out[1] = { key = "world", name = "World bosses", meta = #secs .. (#secs == 1 and " boss" or " bosses"), sections = secs }
        end
        return out
    end
    local me = UnitFactionGroup and UnitFactionGroup("player") or nil
    for _, l in ipairs(data.lists or {}) do
        if not l.side or l.side == me then
            local secs = listSections(Cdx, l)
            if #secs > 0 then
                local meta = ""
                if catKey == "rep" then
                    local standing
                    if Cdx and Cdx.StandingOf then
                        local ok, r = pcall(Cdx.StandingOf, l)
                        if ok and type(r) == "table" and type(r.level) == "number" then
                            standing = STANDING_NAMES[r.level]
                        end
                    end
                    meta = "Reputation" .. (standing and ("  ·  " .. standing) or "")
                elseif catKey == "pvp" then
                    meta = "Honour rewards"
                elseif catKey == "vendors" then
                    meta = "Vendor"
                elseif catKey == "sets" then
                    meta = #secs .. (#secs == 1 and " set" or " sets")
                end
                out[#out + 1] = { key = l.key, name = l.name or l.key, meta = meta, sections = secs }
            end
        end
    end
    return out
end

local function mergedEntry(sec, id)
    local info = sec.info and sec.info[id]
    local live = sec.live and sec.live[id]
    if type(info) == "table" and type(live) == "table" then
        local e = { info[1] or live[1], info[2] or live[2], info[3] or live[3], info[4], info[5], info[6] }
        if type(live[4]) == "number" and live[4] > 0 then e[4] = live[4] end
        if type(live[5]) == "table" and #live[5] > 0 then e[5] = live[5] end
        if type(live[6]) == "table" and #live[6] > 0 then e[6] = live[6] end
        return e
    end
    return info or live
end

local function buildRows(D, Cdx, coll, secIdx, q, flat)
    local rows = {}
    local total = #coll.sections
    for si, sec in ipairs(coll.sections) do
        if not secIdx or secIdx == 0 or secIdx == si then
            local items = {}
            for _, id in ipairs(sec.items or {}) do
                if q then
                    local nm = itemData(id)
                    if (nm and tostring(nm):lower():find(q, 1, true)) or tostring(id) == q then items[#items + 1] = id end
                else
                    items[#items + 1] = id
                end
            end
            if #items > 0 then
                if not flat and (not secIdx or secIdx == 0) and total > 1 then
                    rows[#rows + 1] = { header = true, title = sec.title or "Items", count = #items }
                end
                for _, id in ipairs(items) do
                    rows[#rows + 1] = {
                        id = id,
                        odds = sec.odds and sec.odds[id],
                        data = mergedEntry(sec, id),
                        where = q and (coll.name .. (sec.title and (" · " .. tostring(sec.title)) or "")) or nil,
                    }
                end
            end
        end
    end
    return rows
end

local function renderCodexRows(parent, x, y, w, h, D, Cdx, cat, rows, emptyText)
    local panel = card(parent, x, y, w, h, false)
    local innerW = w - 24
    resetCodexPings()
    local sc = scrollArea(panel, 8, -8, innerW, h - 16)
    sc:SetScript("OnMouseWheel", function(self, delta)
        local maxS = math.max(0, (self.content:GetHeight() or 0) - (self:GetHeight() or 0))
        local cur = (self:GetVerticalScroll() or 0) - delta * 44
        if cur < 0 then cur = 0 elseif cur > maxS then cur = maxS end
        self:SetVerticalScroll(cur)
        codex.listScroll = cur
    end)
    if #rows == 0 then
        codex.listScroll = 0
        sc.content:SetHeight(h - 16)
        local empty = label(panel, "body", 11.5, C.dim, emptyText or "No items here.")
        empty:SetPoint("TOPLEFT", 18, -18)
        return panel
    end
    local cy = 0
    for _, row in ipairs(rows) do
        if row.header then
            local hf = CreateFrame("Frame", nil, sc.content)
            hf:SetPoint("TOPLEFT", 0, -cy)
            hf:SetSize(innerW, 30)
            local bar = hf:CreateTexture(nil, "ARTWORK")
            bar:SetPoint("LEFT", 2, 0)
            bar:SetSize(3, 14)
            bar:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.9)
            local title = label(hf, "bodySemi", 11.5, C.text, clip(tostring(row.title or ""), 34))
            title:SetPoint("LEFT", 12, 0)
            title:SetPoint("RIGHT", -60, 0)
            title:SetJustifyH("LEFT")
            local cnt = label(hf, "body", 10.5, C.dim, tostring(row.count or 0))
            cnt:SetPoint("RIGHT", -8, 0)
            local line = hf:CreateTexture(nil, "ARTWORK")
            line:SetPoint("BOTTOMLEFT", 0, 0)
            line:SetPoint("BOTTOMRIGHT", 0, 0)
            line:SetHeight(1)
            line:SetColorTexture(1, 1, 1, 0.06)
            cy = cy + 30
        else
            local erow = newItemRow(sc.content, innerW, ITEM_ROW_H, 128)
            erow:SetPoint("TOPLEFT", 0, -cy)
            local id = row.id
            local e = row.data
            local where = row.where
            local function paint()
                local name, quality, ilvl, req, slot = itemData(id)
                local bits = {}
                if slot and slot ~= "" then bits[#bits + 1] = slot end
                if ilvl and ilvl > 0 then bits[#bits + 1] = "iLvl " .. ilvl end
                if req and req > 0 then bits[#bits + 1] = "Req " .. req end
                if where and where ~= "" then bits[#bits + 1] = where end
                if type(e) == "table" then
                    local st = standingText(e)
                    if st then bits[#bits + 1] = st end
                    if type(e[3]) == "number" and e[3] > 0 then bits[#bits + 1] = "Rank " .. e[3] end
                end
                local meta = table.concat(bits, " · ")
                if type(e) == "table" and Cdx and Cdx.CostText then
                    local okC, cost = pcall(Cdx.CostText, e)
                    if okC and type(cost) == "string" and cost ~= "" then
                        meta = meta ~= "" and (meta .. " · " .. cost) or cost
                    end
                end
                local pc = percentAny(D, row.odds)
                local starred = wishIsSet(id)
                local mark = starred and "Wishlist" or "Add"
                local rcol = starred and C.gold or C.accent
                local right = pc ~= "" and (pc .. "   " .. mark) or mark
                paintItemRow(erow, id, meta, right, nil, rcol)
                return name == nil
            end
            if paint() then pingCodex(paint) end
            erow:SetScript("OnClick", function()
                wishToggle(id)
                redraw("boss-loot")
            end)
            cy = cy + ITEM_ROW_H
        end
    end
    sc.content:SetHeight(math.max(cy, h - 16))
    if (codex.listScroll or 0) > 0 then
        local maxS = math.max(0, (sc.content:GetHeight() or 0) - (sc:GetHeight() or 0))
        local pos = math.min(codex.listScroll, maxS)
        sc:SetVerticalScroll(pos)
        codex.listScroll = pos
    end
    return panel
end

local function codexRail(parent, x, y, w, h, coll, secIdx, cat, onPick)
    local panel = card(parent, x, y, w, h, false)
    local sc = scrollArea(panel, 6, -6, w - 12, h - 12)
    local rows = coll.sections
    local total = 0
    for _, sec in ipairs(rows) do total = total + #(sec.items or {}) end
    local defs = { { idx = 0, n = cat == "dungeons" and "All bosses" or "All items", count = total } }
    for i, sec in ipairs(rows) do
        defs[#defs + 1] = { idx = i, n = sec.title or ("Group " .. i), count = #(sec.items or {}) }
    end
    sc.content:SetHeight(math.max(#defs * 32, h - 12))
    local prev
    for i, def in ipairs(defs) do
        local b = CreateFrame("Button", nil, sc.content)
        b:SetSize(w - 20, 30)
        if prev then b:SetPoint("TOPLEFT", 0, -(i - 1) * 32) else b:SetPoint("TOPLEFT", 0, 0) end
        prev = b
        local active = (secIdx or 0) == def.idx
        local bg = b:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], active and 0.18 or (i % 2 == 0 and 0.03 or 0))
        if active then
            local bar2 = b:CreateTexture(nil, "ARTWORK")
            bar2:SetPoint("TOPLEFT", 4, 6)
            bar2:SetPoint("BOTTOMLEFT", 4, -6)
            bar2:SetWidth(2)
            bar2:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.95)
        end
        local name = label(b, "bodySemi", 11.5, active and C.text or C.dim, clip(def.n, 22))
        name:SetPoint("LEFT", 12, 0)
        name:SetPoint("RIGHT", -34, 0)
        name:SetJustifyH("LEFT")
        local cnt = label(b, "body", 10.5, active and C.accent or C.dim, tostring(def.count))
        cnt:SetPoint("RIGHT", -8, 0)
        b:SetScript("OnEnter", function() if not active then bg:SetColorTexture(1, 1, 1, 0.06) end end)
        b:SetScript("OnLeave", function() if not active then bg:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], i % 2 == 0 and 0.03 or 0) end end)
        b:SetScript("OnClick", function()
            codex.sec = def.idx ~= 0 and def.idx or nil
            codex.listScroll = 0
            onPick()
        end)
    end
    return panel
end

function Lib.RenderCodex(page, width)
    width = width or 800
    local D = DJ()
    if not (D and D.Dungeons) then
        local note = label(page, "body", 12, C.dim, "The loot data is not ready.")
        note:SetPoint("TOPLEFT", 4, -4)
        return 40
    end
    local Cdx = codexCdx()
    local cat = codex.cat
    local validCat = false
    for _, t in ipairs(CODEX_TABS) do
        if t.key == cat then validCat = true end
    end
    if not validCat then cat = "dungeons" codex.cat = cat end
    pillTabs(page, 0, 0, CODEX_TABS, cat, function(key)
        if key == codex.cat then return end
        codex.cat = key
        codex.key = nil
        codex.sec = nil
        codex.query = ""
        codex.listScroll = 0
        redraw("boss-loot")
    end, true)
    local y = 42
    local isWish = cat == "wish"
    local colls = {}
    if not isWish then
        if cat == "dungeons" or cat == "raids" then
            colls = makeDungeonCollections(D, cat)
        else
            colls = makeDataCollections(Cdx, cat)
        end
    end
    local bar = card(page, 0, -y, width, 48, true)
    local search = W.EditBox(bar, {
        width = 196, height = 30, text = codex.query, hint = "Search items (Enter)",
        onEnter = function(text)
            codex.query = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
            codex.listScroll = 0
            redraw("boss-loot")
        end,
        onEscape = function()
            if codex.query ~= "" then codex.query = "" codex.listScroll = 0 redraw("boss-loot") end
        end,
    })
    search:SetPoint("TOPRIGHT", -12, -9)
    local coll
    if isWish then
        local n = 0
        for _ in pairs(wishSet()) do n = n + 1 end
        local hint = label(bar, "body", 11.5, C.dim, n == 0 and "Your wishlist is empty. Click Add on any loot row to add an item." or ("Items on your wishlist: " .. n .. ". Click an item to remove it."))
        hint:SetPoint("LEFT", 16, 0)
        hint:SetPoint("RIGHT", search, "LEFT", -10, 0)
        hint:SetJustifyH("LEFT")
    else
        for _, c in ipairs(colls) do
            if c.key == codex.key then coll = c break end
        end
        if not coll then
            if cat == "dungeons" then
                local lvl = UnitLevel and tonumber(UnitLevel("player")) or 1
                for _, c in ipairs(colls) do
                    if c.range and lvl >= c.range[1] and lvl <= c.range[2] then coll = c break end
                end
            end
            coll = coll or colls[1]
            if coll then
                codex.key = coll.key
                codex.sec = cat == "sets" and 1 or nil
            end
        end
        if coll then
            local itemsMenu = {}
            for _, c in ipairs(colls) do
                itemsMenu[#itemsMenu + 1] = {
                    text = clip(c.name, 30),
                    on = c.key == coll.key,
                    tag = c.range and (tostring(c.range[1]) .. "-" .. tostring(c.range[2])) or (c.meta ~= "" and clip(c.meta, 18) or nil),
                    onClick = function()
                        codex.key = c.key
                        codex.sec = cat == "sets" and 1 or nil
                        codex.listScroll = 0
                        redraw("boss-loot")
                    end,
                }
            end
            local pickBtn = dropdownBtn(bar, 14, -9, 280, clip(coll.name, 30), itemsMenu, 330)
            local meta = label(bar, "body", 11, C.dim, coll.meta or "")
            meta:SetPoint("LEFT", pickBtn, "RIGHT", 12, 0)
            meta:SetPoint("RIGHT", search, "LEFT", -10, 0)
            meta:SetJustifyH("LEFT")
        end
    end
    y = y + 48 + 10

    if codex.query ~= "" then
        local q = codex.query:lower()
        local all = {}
        if isWish then
            local wanted = wishSet()
            local ids = {}
            for id in pairs(wanted) do
                local nm = itemData(id)
                if (nm and tostring(nm):lower():find(q, 1, true)) or tostring(id) == q then ids[#ids + 1] = id end
            end
            table.sort(ids, function(a, b)
                local na, nb = itemData(a), itemData(b)
                return tostring(na or a) < tostring(nb or b)
            end)
            for _, id in ipairs(ids) do all[#all + 1] = { id = id } end
        else
            for _, c in ipairs(colls) do
                for _, r in ipairs(buildRows(D, Cdx, c, nil, q, true)) do
                    all[#all + 1] = r
                end
            end
        end
        local cap = 150
        local shown = all
        if #all > cap then
            shown = {}
            for i = 1, cap do shown[i] = all[i] end
        end
        local bar2 = card(page, 0, -y, width, 42, true)
        local t = label(bar2, "body", 11.5, C.dim, ('Search "%s": %d item%s found%s'):format(codex.query, #all, #all == 1 and "" or "s", #all > cap and (" (first " .. cap .. " shown)") or ""))
        t:SetPoint("LEFT", 16, 0)
        t:SetPoint("RIGHT", -118, 0)
        t:SetJustifyH("LEFT")
        local clear = W.Button(bar2, "Clear search", { height = 26, width = 100, onClick = function()
            codex.query = ""
            codex.listScroll = 0
            redraw("boss-loot")
        end })
        clear:SetPoint("RIGHT", -12, 0)
        y = y + 42 + 10
        renderCodexRows(page, 0, -y, width, 398, D, Cdx, cat, shown, "No item names match your search.")
        return y + 398 + 12
    end

    if isWish then
        local wanted = wishSet()
        local ids = {}
        for id in pairs(wanted) do ids[#ids + 1] = id end
        table.sort(ids, function(a, b)
            local na, nb = itemData(a), itemData(b)
            return tostring(na or a) < tostring(nb or b)
        end)
        local rows = {}
        for _, id in ipairs(ids) do rows[#rows + 1] = { id = id } end
        renderCodexRows(page, 0, -y, width, 398, D, Cdx, cat, rows, "No wishlist items yet.")
        return y + 398 + 12
    end

    if not coll then
        local empty = card(page, 0, -y, width, 60, true)
        local t = label(empty, "body", 11.5, C.dim, "No lists in this category yet.")
        t:SetPoint("LEFT", 16, 0)
        return y + 60 + 12
    end
    local secIdx = codex.sec
    if secIdx and not coll.sections[secIdx] then secIdx = nil codex.sec = nil end
    if cat == "sets" and not secIdx and #coll.sections > 0 then secIdx = 1 codex.sec = 1 end
    local leftW = 196
    local rightW = width - leftW - 10
    local listH = 398
    codexRail(page, 0, -y, leftW, listH, coll, secIdx, cat, function() redraw("boss-loot") end)
    local rows = buildRows(D, Cdx, coll, secIdx, nil)
    local emptyText = (cat == "dungeons" or cat == "raids") and "No items for this boss yet." or "No items here yet."
    renderCodexRows(page, leftW + 10, -y, rightW, listH, D, Cdx, cat, rows, emptyText)
    return y + listH + 12
end

-- ============================================================================
-- Journal page (instances, bosses, abilities, drops and quests)
-- ============================================================================
local journal = { cat = "dungeons", key = nil, tab = "bosses", boss = 1, missingAt = 0 }

local function spellName(id)
    if not id then return nil end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        if ok and info and info.name and info.name ~= "" then return info.name end
    end
    local ok, name = pcall(GetSpellInfo, id)
    if ok and name and name ~= "" then return name end
    return nil
end

local function questBook(D)
    return D and D.QuestBook or {}
end

local function questTitle(D, qid)
    local q = questBook(D)[qid]
    if q and q.t then return q.t end
    return "Quest " .. tostring(qid)
end

local function journalMeta(D, inst)
    local bits = {}
    if inst.raid then
        bits[#bits + 1] = "Raid"
        if inst.size then bits[#bits + 1] = tostring(inst.size) .. " players" end
    else
        if inst.zone and inst.zone ~= "" then bits[#bits + 1] = inst.zone end
        if inst.range then bits[#bits + 1] = "Levels " .. tostring(inst.range[1]) .. "-" .. tostring(inst.range[2]) end
    end
    local n = #(inst.bosses or {})
    bits[#bits + 1] = n .. (n == 1 and " boss" or " bosses")
    return table.concat(bits, " · ")
end

local function journalBosses(inst)
    local out = {}
    for _, b in ipairs(inst.bosses or {}) do
        if b.n then out[#out + 1] = b end
    end
    return out
end

local function renderJournalBosses(page, y, width, D, inst)
    local bosses = journalBosses(inst)
    if #bosses == 0 then
        local empty = card(page, 0, -y, width, 50, true)
        local t = label(empty, "body", 11.5, C.dim, "No bosses listed for this instance yet.")
        t:SetPoint("LEFT", 16, 0)
        return y + 50
    end
    if not journal.boss or not bosses[journal.boss] then journal.boss = 1 end
    local leftW, rightW = 196, width - 206
    local listH = 430
    local lp = card(page, 0, -y, leftW, listH, false)
    local sc = scrollArea(lp, 6, -6, leftW - 12, listH - 12)
    sc.content:SetHeight(math.max(#bosses * 32, listH - 12))
    for i, b in ipairs(bosses) do
        local btn = CreateFrame("Button", nil, sc.content)
        btn:SetPoint("TOPLEFT", 0, -(i - 1) * 32)
        btn:SetSize(leftW - 20, 30)
        local active = i == journal.boss
        local bg = btn:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], active and 0.18 or (i % 2 == 0 and 0.03 or 0))
        if active then
            local bar2 = btn:CreateTexture(nil, "ARTWORK")
            bar2:SetPoint("TOPLEFT", 4, 6)
            bar2:SetPoint("BOTTOMLEFT", 4, -6)
            bar2:SetWidth(2)
            bar2:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.95)
        end
        local nm = label(btn, "bodySemi", 11.5, active and C.text or C.dim, clip(b.n, 22))
        nm:SetPoint("LEFT", 12, 0)
        nm:SetPoint("RIGHT", -30, 0)
        nm:SetJustifyH("LEFT")
        if b.lv then
            local lv = label(btn, "body", 10.5, active and C.accent or C.dim, tostring(b.lv))
            lv:SetPoint("RIGHT", -8, 0)
        end
        btn:SetScript("OnEnter", function() if not active then bg:SetColorTexture(1, 1, 1, 0.06) end end)
        btn:SetScript("OnLeave", function() if not active then bg:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], i % 2 == 0 and 0.03 or 0) end end)
        btn:SetScript("OnClick", function()
            journal.boss = i
            redraw("boss-journal")
        end)
    end
    local b = bosses[journal.boss]
    local dp = card(page, leftW + 10, -y, rightW, listH, false)
    local iname = label(dp, "displaySemi", 18, C.text, b.n or "Boss")
    iname:SetPoint("TOPLEFT", 16, -12)
    local lvl = label(dp, "bodySemi", 11, C.accent, "Level " .. tostring(b.lv or "?"))
    lvl:SetPoint("TOPLEFT", iname, "BOTTOMLEFT", 2, -2)
    local top = -52
    if b.tip and b.tip ~= "" then
        local tipText = label(dp, "body", 11.5, C.dim, b.tip)
        tipText:SetPoint("TOPLEFT", 16, top)
        tipText:SetWidth(rightW - 32)
        tipText:SetWordWrap(true)
        tipText:SetJustifyH("LEFT")
        local estimate = math.ceil((#b.tip / math.max(20, (rightW - 32) / 6.2))) * 15
        top = top - math.max(18, estimate) - 10
    end
    local abilities = {}
    for _, sid in ipairs(b.spells or {}) do
        local name = spellName(sid)
        if name then abilities[#abilities + 1] = name end
    end
    if #abilities > 0 then
        local ah = label(dp, "bodySemi", 10, C.accent, "ABILITIES")
        ah:SetPoint("TOPLEFT", 16, top)
        top = top - 16
        local listText = table.concat(abilities, "  ·  ")
        local at = label(dp, "body", 11, C.text, listText)
        at:SetPoint("TOPLEFT", 16, top)
        at:SetWidth(rightW - 32)
        at:SetWordWrap(true)
        at:SetJustifyH("LEFT")
        local lines = math.ceil(#listText / math.max(24, (rightW - 32) / 5.9))
        top = top - math.max(16, lines * 15) - 10
    end
    local dh = label(dp, "bodySemi", 10, C.accent, "DROPS")
    dh:SetPoint("TOPLEFT", 16, top)
    top = top - 14
    local drops = {}
    for i, id in ipairs(b.loot or {}) do
        local odds = b.odds and b.odds[i]
        if type(id) == "number" then
            drops[#drops + 1] = { id = id, odds = odds }
        end
    end
    local dscH = math.max(40, listH + top - 16)
    if #drops == 0 then
        local none = label(dp, "body", 11, C.dim, "No drops listed.")
        none:SetPoint("TOPLEFT", 16, top)
    else
        local dsc = scrollArea(dp, 8, top, rightW - 16, dscH)
        dsc.content:SetHeight(math.max(#drops * ITEM_ROW_H, dscH))
        resetJournalPings()
        for i, e in ipairs(drops) do
            local row = newItemRow(dsc.content, rightW - 24, ITEM_ROW_H, 66)
            row:SetPoint("TOPLEFT", 0, -(i - 1) * ITEM_ROW_H)
            local id, odds = e.id, e.odds
            local function paint()
                local name, quality, ilvl, req, slot = itemData(id)
                local bits = {}
                if slot and slot ~= "" then bits[#bits + 1] = slot end
                if ilvl and ilvl > 0 then bits[#bits + 1] = "iLvl " .. ilvl end
                paintItemRow(row, id, table.concat(bits, " · "), percentText(D, odds), nil, C.accent)
                return name == nil
            end
            if paint() then pingJournal(paint) end
        end
    end
    return y + listH
end

local function renderJournalLoot(page, y, width, D, inst)
    local items = codexItemsFor(D, "dungeons", inst, nil)
    local panel = card(page, 0, -y, width, 430, false)
    local sc = scrollArea(panel, 8, -8, width - 24, 414)
    sc.content:SetHeight(math.max(1, #items) * ITEM_ROW_H)
    if #items == 0 then
        local none = label(panel, "body", 11.5, C.dim, "No loot listed for this instance yet.")
        none:SetPoint("TOPLEFT", 18, -18)
    else
        resetJournalPings()
        for i, e in ipairs(items) do
            local row = newItemRow(sc.content, width - 34, ITEM_ROW_H, 76)
            row:SetPoint("TOPLEFT", 0, -(i - 1) * ITEM_ROW_H)
            local id, odds, boss = e.id, e.odds, e.boss
            local function paint()
                local name, quality, ilvl, req, slot = itemData(id)
                local bits = {}
                if slot and slot ~= "" then bits[#bits + 1] = slot end
                if ilvl and ilvl > 0 then bits[#bits + 1] = "iLvl " .. ilvl end
                if req and req > 0 then bits[#bits + 1] = "Req " .. req end
                if boss and boss ~= "" then bits[#bits + 1] = boss end
                paintItemRow(row, id, table.concat(bits, " · "), percentText(D, odds), nil, C.accent)
                return name == nil
            end
            if paint() then pingJournal(paint) end
        end
    end
    return y + 430
end

local function renderJournalQuests(page, y, width, D, inst)
    local qids = inst.quests or {}
    local panel = card(page, 0, -y, width, 430, false)
    local sc = scrollArea(panel, 8, -8, width - 24, 414)
    sc.content:SetHeight(math.max(1, #qids) * 44)
    if #qids == 0 then
        local none = label(panel, "body", 11.5, C.dim, "No quests listed for this instance yet.")
        none:SetPoint("TOPLEFT", 18, -18)
    else
        local book = questBook(D)
        for i, qid in ipairs(qids) do
            local q = book[qid]
            local row = CreateFrame("Frame", nil, sc.content)
            row:SetPoint("TOPLEFT", 0, -(i - 1) * 44)
            row:SetSize(width - 34, 42)
            row:EnableMouse(true)
            if i % 2 == 0 then
                local bg = row:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints()
                bg:SetColorTexture(1, 1, 1, 0.025)
            end
            local title = label(row, "bodySemi", 12, C.text, clip(q and q.t or ("Quest " .. tostring(qid)), 60))
            title:SetPoint("TOPLEFT", 10, -6)
            local bits = {}
            if q then
                if q.req then bits[#bits + 1] = "Req level " .. q.req end
                if q.lv then bits[#bits + 1] = "Quest level " .. q.lv end
                if q.side then bits[#bits + 1] = q.side end
                if q.by then bits[#bits + 1] = "From " .. q.by end
                if q.at then bits[#bits + 1] = q.at end
            end
            local meta = label(row, "body", 10.5, C.dim, table.concat(bits, " · "))
            meta:SetPoint("BOTTOMLEFT", 10, 6)
            meta:SetPoint("RIGHT", -10, 0)
            meta:SetJustifyH("LEFT")
            row:SetScript("OnEnter", function(self)
                if not GameTooltip then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(q and q.t or ("Quest " .. tostring(qid)), 1, 1, 1, true)
                if q then
                    if q.req then GameTooltip:AddLine("Required level " .. q.req, 0.8, 0.85, 0.92) end
                    if q.by then GameTooltip:AddLine("Starts from " .. q.by .. (q.at and (" in " .. q.at) or ""), 0.8, 0.85, 0.92, true) end
                    if q.need and #q.need > 0 then
                        local names = {}
                        for _, id in ipairs(q.need) do names[#names + 1] = (itemData(id) or ("Item " .. id)) end
                        GameTooltip:AddLine("Needs: " .. table.concat(names, ", "), 0.7, 0.76, 0.84, true)
                    end
                end
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        end
    end
    return y + 430
end

function Lib.RenderJournal(page, width)
    width = width or 800
    local D = DJ()
    if not (D and D.Dungeons) then
        local note = label(page, "body", 12, C.dim, "The journal data is not ready.")
        note:SetPoint("TOPLEFT", 4, -4)
        return 40
    end
    local y = 0
    pillTabs(page, 0, 0, {
        { key = "dungeons", label = "Dungeons" },
        { key = "raids", label = "Raids" },
    }, journal.cat, function(key)
        journal.cat = key
        journal.key = nil
        journal.boss = 1
        journal.missingAt = 0
        redraw("boss-journal")
    end)
    y = 42
    local cat = journal.cat
    local lists = instanceLists(D, cat)
    local inst = findInstance(D, cat, journal.key)
    if not inst then
        inst = lists[1]
        journal.key = inst and inst.key or nil
        journal.boss = 1
    end
    local bar = card(page, 0, -y, width, 48, true)
    local itemsDropdown = {}
    for _, d in ipairs(lists) do
        itemsDropdown[#itemsDropdown + 1] = {
            text = instTitle(D, d),
            on = inst and d.key == inst.key,
            tag = (not d.raid and d.range) and (tostring(d.range[1]) .. "-" .. tostring(d.range[2])) or nil,
            onClick = function()
                journal.key = d.key
                journal.boss = 1
                journal.missingAt = 0
                redraw("boss-journal")
            end,
        }
    end
    local instBtn = dropdownBtn(bar, 14, -9, 300, inst and instTitle(D, inst) or "Choose instance", itemsDropdown, 300)
    local meta = label(bar, "body", 11.5, C.dim, inst and journalMeta(D, inst) or "")
    meta:SetPoint("LEFT", instBtn, "RIGHT", 14, 0)
    y = y + 48 + 8
    pillTabs(page, 0, -y, {
        { key = "bosses", label = "Bosses" },
        { key = "loot", label = "Loot" },
        { key = "quests", label = "Quests" },
    }, journal.tab, function(key)
        journal.tab = key
        journal.missingAt = 0
        redraw("boss-journal")
    end)
    y = y + 40
    if not inst then
        local empty = card(page, 0, -y, width, 60, true)
        local t = label(empty, "body", 11.5, C.dim, "No instances in this category.")
        t:SetPoint("LEFT", 16, 0)
        return y + 60 + 12
    end
    if journal.tab == "bosses" then
        y = renderJournalBosses(page, y, width, D, inst)
    elseif journal.tab == "loot" then
        y = renderJournalLoot(page, y, width, D, inst)
    else
        y = renderJournalQuests(page, y, width, D, inst)
    end
    return y + 12
end

return Lib
