local Addon = WildAurasNS
if not (Addon and Addon.IsForever and Addon.ForeverModules ~= false and Addon.DJ and Addon.DJ.Gear and Addon.DJ.Gear.Advisor) then return end
local FDJ = Addon.DJ

local Kit, C, L = FDJ.Kit, FDJ.Colors, FDJ.L
local RGB = Kit.RGB
local Plan = FDJ.Gear
local Measure, Advisor = Plan.Measure, Plan.Advisor

L.PLAN_TAB_LEVELING = L.PLAN_TAB_LEVELING or "Leveling"
L.PLAN_LEVELING_HINT = L.PLAN_LEVELING_HINT or "Best items you can wear at level %d: %s · %s. Picks respect required level, armor type, weapon skills and dual wield."
L.PLAN_LEVELING_MY = L.PLAN_LEVELING_MY or "My character"
L.PLAN_LEVELING_CREATE = L.PLAN_LEVELING_CREATE or "Create plan"
L.PLAN_LEVELING_PLAN = L.PLAN_LEVELING_PLAN or "Leveling %d"
L.PLAN_LEVELING_MADE = L.PLAN_LEVELING_MADE or "Plan \"%s\" created with %d picks for level %d."
L.PLAN_LEVELING_NONE = L.PLAN_LEVELING_NONE or "No wearable upgrade found at this level."
L.PLAN_LEVELING_NEXT = L.PLAN_LEVELING_NEXT or "No wearable upgrade at this level · next at level %d."
L.PLAN_LEVELING_LOADING = L.PLAN_LEVELING_LOADING or "Loading items..."
L.PLAN_LEVELING_LEVEL = L.PLAN_LEVELING_LEVEL or "Level %d"
L.PLAN_LEVELING_BIS = L.PLAN_LEVELING_BIS or "BiS"
L.PLAN_LEVELING_EQUIPPED = L.PLAN_LEVELING_EQUIPPED or "Equipped"
L.PLAN_LEVELING_STORED = L.PLAN_LEVELING_STORED or "Stored"
L.PLAN_LEVELING_ILVL = L.PLAN_LEVELING_ILVL or "iLvl %s"
L.PLAN_LEVELING_REQ = L.PLAN_LEVELING_REQ or "Req %s"

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local SLOT_ART = {
    head = "HeadSlot", neck = "NeckSlot", shoulder = "ShoulderSlot", back = "BackSlot", chest = "ChestSlot",
    wrist = "WristSlot", hands = "HandsSlot", waist = "WaistSlot", legs = "LegsSlot", feet = "FeetSlot",
    rings = "Finger0Slot", trinkets = "Trinket0Slot", mainhand = "MainHandSlot", offhand = "SecondaryHandSlot", ranged = "RangedSlot",
}

local function maxLevel()
    local cap = GetMaxPlayerLevel and GetMaxPlayerLevel() or 60
    return (tonumber(cap) and cap > 0) and cap or 60
end

local function className(cls)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls]) or cls
end

local function classIcon(cls)
    local t = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[cls]
    if not t then return "" end
    return ("|TInterface\\WorldStateFrame\\Icons-Classes:14:14:0:0:256:256:%d:%d:%d:%d|t"):format(t[1] * 256, t[2] * 256, t[3] * 256, t[4] * 256)
end

local function itemSource(itemID)
    local ok, tier = pcall(Plan.TierSource, itemID)
    if ok and tier then return tier end
    local okb, boss, odds = pcall(Plan.Source, itemID)
    if okb and boss then
        local name = FDJ.DungeonTitle and FDJ.DungeonTitle(boss.dungeon) or ""
        local text = boss.n and (name ~= "" and (name .. " · " .. boss.n) or boss.n) or name
        if odds and FDJ.DropPercent then text = text .. " · " .. FDJ.DropPercent(odds) .. "%" end
        if text ~= "" then return text end
    end
    local okq, q = pcall(Plan.QuestFor, itemID)
    if okq and q then return L.PLAN_QUEST_SHORT:format(tostring(q.t or "?")) end
    local src = Plan.ItemSource and Plan.ItemSource[itemID]
    if src then
        local short = L["PLAN_SRC_SHORT_" .. tostring(src[1])]
        if short then
            local text = short:format(src[2] or "")
            local cost = (src[1] == "vendor" or src[1] == "pvp" or src[1] == "rep") and Plan.CostText and Plan.CostText(itemID, true)
            if cost then text = text .. " · " .. cost end
            if src[3] and src[3] ~= "" then text = text .. " · " .. src[3] end
            return text
        end
    end
    local okc, craft = pcall(Plan.Crafted)
    if okc and type(craft) == "table" and craft[itemID] then return Addon.Tr and Addon.Tr("Crafted") or "Crafted" end
    return nil
end

local PER = 3
local ROW_H, HEAD_H, GAP = 38, 26, 10
local CARD_H = HEAD_H + ROW_H * PER + 8

function Plan.BuildLeveling(parent)
    local root = CreateFrame("Frame", nil, parent)
    root:SetAllPoints(parent)
    Kit.Fill(root, C.frame, 1)

    local _, ownClass = UnitClass("player")
    local cap = maxLevel()

    local function ownLevel()
        return math.max(1, math.min(maxLevel(), tonumber(FDJ.Level()) or 1))
    end
    local function ownSpec()
        local ok, spec = pcall(Plan.SpecOf)
        return (ok and type(spec) == "string") and spec or "any"
    end
    local function specsFor(cls)
        local key = (cls == ownClass) and nil or ("#browse:" .. tostring(cls))
        local ok, list = pcall(Plan.Specs, key)
        if ok and type(list) == "table" and #list > 0 then return list end
        return { { key = "any", name = "Any", icon = 134400 } }
    end
    local function specInfo(cls, key)
        for _, sp in ipairs(specsFor(cls)) do
            if sp.key == key then return sp.name or key, sp.icon or 134400 end
        end
        return tostring(key), 134400
    end

    local state = { class = ownClass or "WARRIOR", spec = ownSpec(), level = ownLevel() }
    local results, waiting, retries = {}, 0, 0

    local head = CreateFrame("Frame", nil, root)
    head:SetPoint("TOPLEFT", 0, 0)
    head:SetPoint("TOPRIGHT", 0, 0)
    head:SetHeight(30)

    local hint = Kit.Text(root, "tiny", C.muted)
    hint:SetPoint("TOPLEFT", 2, -35)
    hint:SetPoint("TOPRIGHT", -2, -35)

    local scroll = Kit.Scroller(root)
    scroll:SetPoint("TOPLEFT", 0, -54)
    scroll:SetPoint("BOTTOMRIGHT", 0, 0)

    local paintHeader, refresh, createPlan, hasPicks
    local function setLevel(value)
        value = math.max(1, math.min(maxLevel(), tonumber(value) or state.level))
        if value == state.level then return end
        state.level = value
        retries = 0
        if refresh then refresh() end
    end

    local classBtn = Kit.Button(head, "", 164, 28, nil, "dropdown")
    classBtn:SetPoint("LEFT", 0, 0)
    local specBtn = Kit.Button(head, "", 164, 28, nil, "dropdown")
    specBtn:SetPoint("LEFT", classBtn, "RIGHT", 6, 0)
    local minus = Kit.Button(head, "-", 28, 28, function()
        setLevel(state.level - 1)
    end)
    minus:SetPoint("LEFT", specBtn, "RIGHT", 10, 0)
    local levelBtn = Kit.Button(head, "", 88, 28, nil, "dropdown")
    levelBtn:SetPoint("LEFT", minus, "RIGHT", 4, 0)
    local plus = Kit.Button(head, "+", 28, 28, function()
        setLevel(state.level + 1)
    end)
    plus:SetPoint("LEFT", levelBtn, "RIGHT", 4, 0)

    createBtn = Kit.Button(head, L.PLAN_LEVELING_CREATE, nil, 28, function()
        if createPlan then createPlan() end
    end, "primary")
    createBtn:SetPoint("RIGHT", 0, 0)
    local meBtn = Kit.Button(head, L.PLAN_LEVELING_MY, nil, 28, function()
        state.class = ownClass or state.class
        state.spec = ownSpec()
        state.level = ownLevel()
        retries = 0
        if refresh then refresh() end
    end)
    meBtn:SetPoint("RIGHT", createBtn, "LEFT", -6, 0)

    local slotArt = {}
    local function artFor(g)
        if slotArt[g.key] == nil then
            local ok, _, tex = pcall(GetInventorySlotInfo, SLOT_ART[g.key] or "")
            slotArt[g.key] = ok and tex or false
        end
        return slotArt[g.key] or nil
    end

    local function makeRow(card)
        local row = CreateFrame("Frame", nil, card)
        row:SetHeight(ROW_H)
        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints()
        row.bg:SetColorTexture(RGB(C.accent, 0))
        row.icon = Kit.ItemIcon(row, 28)
        row.icon:SetPoint("LEFT", 6, 0)
        row.name = Kit.Text(row, "small", C.white)
        row.name:SetPoint("TOPLEFT", row.icon, "RIGHT", 7, 1)
        row.name:SetPoint("RIGHT", -62, 1)
        row.meta = Kit.Text(row, "tiny", C.muted)
        row.meta:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -1)
        row.meta:SetPoint("RIGHT", -8, 1)
        row.badge = Kit.Text(row, "tiny", C.accent, "RIGHT")
        row.badge:SetPoint("TOPRIGHT", row, "TOPRIGHT", -6, -7)
        row:EnableMouse(true)
        row:SetScript("OnEnter", function(self)
            if not self.itemID then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            FDJ.ItemTip(self.itemID)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:SetScript("OnMouseUp", function(self, button)
            if button == "RightButton" and self.itemID then FDJ.PreviewItem(self.itemID) end
        end)
        return row
    end

    local pool = Kit.Pool(function()
        local card = CreateFrame("Frame", nil, scroll.content)
        Kit.Fill(card, C.panel, 0.75)
        Kit.Edge(card, C.borderDim)
        card.top = card:CreateTexture(nil, "ARTWORK")
        card.top:SetPoint("TOPLEFT", 1, -1)
        card.top:SetPoint("TOPRIGHT", -1, -1)
        card.top:SetHeight(1)
        Kit.Paint(card.top, C.accent, 0.35)
        card.icon = card:CreateTexture(nil, "ARTWORK")
        card.icon:SetSize(18, 18)
        card.icon:SetPoint("TOPLEFT", 8, -5)
        card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        card.title = Kit.Text(card, "small", C.white)
        card.title:SetPoint("LEFT", card.icon, "RIGHT", 6, 0)
        card.count = Kit.Text(card, "tiny", C.muted, "RIGHT")
        card.count:SetPoint("TOPRIGHT", card, "TOPRIGHT", -8, -7)
        card.empty = Kit.Text(card, "tiny", C.dim)
        card.empty:SetPoint("TOPLEFT", 10, -HEAD_H - 10)
        card.empty:SetPoint("RIGHT", -8, 0)
        card.rows = {}
        for i = 1, PER do card.rows[i] = makeRow(card) end
        return card
    end)

    local function paintRow(row, g, e, rank)
        if not e or not e.id then
            row.itemID = nil
            row:Hide()
            return
        end
        local id = e.id
        local name, _, quality, ilvl, req = C_Item.GetItemInfo(id)
        if not name then name = Plan.ItemNames and Plan.ItemNames[id] or ("Item " .. tostring(id)) end
        row.itemID = id
        row.icon:SetItem(id)
        local qc = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
        local tone = qc and { qc.r, qc.g, qc.b } or nil
        row.name:SetText(name)
        row.name:SetTone((rank == 1 and tone) or (rank == 1 and C.white or C.text))
        local parts = {}
        if ilvl and ilvl > 0 then parts[#parts + 1] = L.PLAN_LEVELING_ILVL:format(ilvl) end
        if req and req > 0 then parts[#parts + 1] = L.PLAN_LEVELING_REQ:format(req) end
        local src = itemSource(id)
        if src then parts[#parts + 1] = src end
        row.meta:SetText(table.concat(parts, "  ·  "))
        local badge, color
        if state.class == ownClass then
            local ok, st = pcall(Plan.State, g, id)
            if ok and st == "equipped" then
                badge, color = L.PLAN_LEVELING_EQUIPPED, C.good
            elseif ok and st == "owned" then
                badge, color = L.PLAN_LEVELING_STORED, C.amber
            end
        end
        if not badge and rank == 1 then badge, color = L.PLAN_LEVELING_BIS, C.accent end
        row.badge:SetText(badge or "")
        row.badge:SetTone(color or C.accent)
        row.bg:SetColorTexture(RGB(C.accent, rank == 1 and 0.10 or 0))
        row:Show()
    end

    paintHeader = function()
        classBtn.label:SetText(classIcon(state.class) .. "  " .. FDJ.Paint(FDJ.Party.ClassColor(state.class), className(state.class)))
        local sname, sicon = specInfo(state.class, state.spec)
        specBtn.label:SetText("|T" .. tostring(sicon) .. ":14:14:0:0:64:64:5:59:5:59|t  " .. tostring(sname))
        levelBtn.label:SetText(L.PLAN_LEVELING_LEVEL:format(state.level))
        minus:SetEnabled(state.level > 1)
        plus:SetEnabled(state.level < maxLevel())
    end

    hasPicks = function()
        for _, g in ipairs(Plan.GROUPS) do
            local res = results[g.key]
            if res and res.list and res.list[1] then return true end
        end
        return false
    end

    refresh = function()
        if not root:IsShown() then return end
        paintHeader()
        local cls, spec, level = state.class, state.spec, state.level
        local okW, weights = pcall(Measure.StatValues, cls, spec)
        if not okW or type(weights) ~= "table" then weights = {} end
        results, waiting = {}, 0
        for _, g in ipairs(Plan.GROUPS) do
            if not g.optional then
                local ok, list, w, nextLevel = pcall(Advisor.Contenders, g, { class = cls, spec = spec, level = level, weights = weights })
                if ok and type(list) == "table" then
                    results[g.key] = { list = list, next = nextLevel }
                    waiting = waiting + (tonumber(w) or 0)
                else
                    results[g.key] = { list = {} }
                end
            end
        end

        local width = scroll:GetWidth()
        if not width or width < 100 then width = 640 end
        local contentW = math.max(300, width - 10)
        local cols = contentW >= 540 and 2 or 1
        local colW = math.floor((contentW - (cols - 1) * GAP) / cols)
        pool:Reset()
        local idx = 0
        for _, g in ipairs(Plan.GROUPS) do
            if not g.optional then
                idx = idx + 1
                local card = pool:Get()
                card:SetSize(colW, CARD_H)
                local col, rowIdx = (idx - 1) % cols, math.floor((idx - 1) / cols)
                card:ClearAllPoints()
                card:SetPoint("TOPLEFT", col * (colW + GAP), -rowIdx * (CARD_H + GAP))
                card.icon:SetTexture(artFor(g) or 134400)
                card.title:SetText(Plan.SlotName(g))
                local res = results[g.key] or {}
                local list = res.list or {}
                for r = 1, PER do
                    local row = card.rows[r]
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", 4, -(HEAD_H + 4 + (r - 1) * ROW_H))
                    row:SetPoint("RIGHT", -4, 0)
                    paintRow(row, g, list[r], r)
                end
                card.count:SetText(#list > PER and ("+%d"):format(#list - PER) or "")
                local none = #list == 0
                card.empty:SetShown(none)
                if none then
                    if waiting > 0 then
                        card.empty:SetText(L.PLAN_LEVELING_LOADING)
                    elseif res.next then
                        card.empty:SetText(L.PLAN_LEVELING_NEXT:format(res.next))
                    else
                        card.empty:SetText(L.PLAN_LEVELING_NONE)
                    end
                end
            end
        end
        local rowsN = math.ceil(idx / cols)
        scroll:SetContentHeight(rowsN * (CARD_H + GAP))
        createBtn:SetEnabled(hasPicks())
        hint:SetText(L.PLAN_LEVELING_HINT:format(level, className(cls), specInfo(cls, spec)))
        if waiting > 0 and retries < 8 then
            retries = retries + 1
            C_Timer.After(1.5, function()
                if root:IsShown() then refresh() end
            end)
        elseif waiting == 0 then
            retries = 0
        end
    end

    createPlan = function()
        if not hasPicks() then return end
        local cls, spec, level = state.class, state.spec, state.level
        local view = (cls ~= ownClass) and ("#browse:" .. cls) or nil
        local ok, err = pcall(function()
            if Plan.SpecOf(view) ~= spec then Plan.SetSpec(spec, view) end
            local name = Plan.UnusedName(L.PLAN_LEVELING_PLAN:format(level), view)
            Plan.NewList(name, false, view)
            local placed, twoHand = 0, false
            for _, g in ipairs(Plan.GROUPS) do
                if not g.optional then
                    local res = results[g.key]
                    local list = res and res.list
                    if list and list[1] and list[1].id then
                        if g.key == "mainhand" then
                            local loc = select(4, C_Item.GetItemInfoInstant(list[1].id))
                            twoHand = loc == "INVTYPE_2HWEAPON"
                        end
                        if not (g.key == "offhand" and twoHand) then
                            for i = 1, math.min(#list, Plan.SlotCount(g)) do
                                if list[i] and list[i].id then
                                    Plan.PutInSlot(g, i, list[i].id, view, true)
                                    placed = placed + 1
                                end
                            end
                        end
                    end
                end
            end
            if view == nil and Plan.MarkAuto then Plan.MarkAuto(false) end
            FDJ:Emit("FDJ_WISHES")
            FDJ.Print(L.PLAN_LEVELING_MADE:format(name, placed, level))
        end)
        if not ok then FDJ.Print(tostring(err)) end
    end

    classBtn:SetScript("OnClick", function(self)
        local items = {}
        for _, cls in ipairs(CLASSES) do
            items[#items + 1] = {
                text = classIcon(cls) .. "  " .. FDJ.Paint(FDJ.Party.ClassColor(cls), className(cls)),
                on = cls == state.class, action = true,
                fn = function()
                    if state.class == cls then return end
                    state.class = cls
                    local list = specsFor(cls)
                    local valid = false
                    for _, sp in ipairs(list) do if sp.key == state.spec then valid = true end end
                    if not valid then state.spec = list[1] and list[1].key or "any" end
                    retries = 0
                    refresh()
                end,
            }
        end
        Kit.Menu(self, items, 190)
    end)

    specBtn:SetScript("OnClick", function(self)
        local items = {}
        for _, sp in ipairs(specsFor(state.class)) do
            items[#items + 1] = {
                text = "|T" .. tostring(sp.icon or 134400) .. ":14:14:0:0:64:64:5:59:5:59|t  " .. tostring(sp.name or sp.key),
                on = sp.key == state.spec, action = true,
                fn = function()
                    if state.spec == sp.key then return end
                    state.spec = sp.key
                    retries = 0
                    refresh()
                end,
            }
        end
        Kit.Menu(self, items, 190)
    end)

    levelBtn:SetScript("OnClick", function(self)
        local items = {}
        local me = ownLevel()
        items[#items + 1] = { text = L.PLAN_LEVELING_LEVEL:format(me), tag = L.PLAN_LEVELING_MY, on = state.level == me, action = true,
            fn = function() setLevel(me) end }
        for lvl = 1, maxLevel() do
            items[#items + 1] = { text = L.PLAN_LEVELING_LEVEL:format(lvl), on = lvl == state.level, action = true,
                fn = function() setLevel(lvl) end }
        end
        Kit.Menu(self, items, 150)
    end)

    local function queue()
        FDJ.Debounce("levelingTab", 0.2, function()
            if root:IsShown() then refresh() end
        end)
    end
    root:SetScript("OnShow", queue)
    root:SetScript("OnSizeChanged", queue)
    FDJ:On("FDJ_GEAR_ITEMS", queue)
    FDJ:On("FDJ_GEAR_WEIGHTS", queue)
    FDJ:On("FDJ_WISHES", queue)
    FDJ:On("BAG_UPDATE_DELAYED", queue)
    FDJ:On("PLAYER_EQUIPMENT_CHANGED", queue)
    FDJ:On("PLAYER_LEVEL_UP", queue)

    root.Refresh = refresh
    return root
end
