-- WildAuras - Gear Finder: Pre-BiS, Phase 1 and leveling gear for all classes.
local _, WA = ...
local W, C, M, U = WA.Widgets, WA.Colors, WA.Media, WA.Util

local gear = {
    id = "gearfinder",
    secondary = true,
    title = "Gear Finder",
    enabled = false,
}
WA.GearFinder = gear

local G = WA.GearData or { items = {}, builds = {}, leveling = {} }
local FALLBACK_ICON = 134400

local CLASSES = {
    { key = "WARRIOR", label = "Warrior" },
    { key = "PALADIN", label = "Paladin" },
    { key = "HUNTER", label = "Hunter" },
    { key = "ROGUE", label = "Rogue" },
    { key = "PRIEST", label = "Priest" },
    { key = "SHAMAN", label = "Shaman" },
    { key = "MAGE", label = "Mage" },
    { key = "WARLOCK", label = "Warlock" },
    { key = "DRUID", label = "Druid" },
}
local CLASS_LABEL = {}
for _, c in ipairs(CLASSES) do CLASS_LABEL[c.key] = c.label end

-- Build picked for each spec index (1, 2, 3) when a class is selected.
local DEFAULT_BUILD = {
    WARRIOR = { "warrior-arms", "warrior-fury", "warrior-prot-bal" },
    PALADIN = { "paladin-holy", "paladin-prot", "paladin-ret-uw" },
    HUNTER = { "hunter-bm", "hunter-mm", "hunter-sv" },
    ROGUE = { "rogue-asn", "rogue-combat-ss", "rogue-sub" },
    PRIEST = { "priest-disc", "priest-holy", "priest-shadow" },
    SHAMAN = { "shaman-ele", "shaman-enh", "shaman-restoration" },
    MAGE = { "mage-arcane", "mage-fire", "mage-frost" },
    WARLOCK = { "warlock-aff", "warlock-demo-shadow", "warlock-destro" },
    DRUID = { "druid-balance", "druid-cat", "druid-restoration" },
}

local QUALITY = {
    [1] = { 0.72, 0.72, 0.72 },
    [2] = { 0.40, 0.87, 0.62 },
    [3] = { 0.31, 0.706, 1.0 },
    [4] = { 0.73, 0.49, 1.0 },
    [5] = { 0.96, 0.784, 0.42 },
}

local state = { tab = nil, cls = nil, build = nil, level = nil }
gear.state = state

local function GearQualityColor(quality)
    quality = tonumber(quality) or 1
    if quality < 1 then quality = 1 end
    return QUALITY[quality] or QUALITY[1]
end

local function WrappedLines(text, width, size)
    local chars = math.max(12, math.floor(width / (size * 0.56)))
    local lines = 0
    for line in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do
        lines = lines + math.max(1, math.ceil(#line / chars))
    end
    return math.max(1, lines)
end

local function FindBuild(cls, key)
    for _, b in ipairs(G.builds or {}) do
        if b.cls == cls and b.key == key then return b end
    end
end

local function BuildsFor(cls)
    local list = {}
    for _, b in ipairs(G.builds or {}) do
        if b.cls == cls then list[#list + 1] = b end
    end
    return list
end

local function FirstBuild(cls)
    return (BuildsFor(cls))[1]
end

local function PlayerClass()
    local cls
    if UnitClass then
        local ok, _, token = pcall(UnitClass, "player")
        if ok and type(token) == "string" then cls = token:upper() end
    end
    if not CLASS_LABEL[cls] then cls = "HUNTER" end
    return cls
end

local function PlayerLevel()
    local lvl = 1
    if UnitLevel then
        local ok, value = pcall(UnitLevel, "player")
        value = ok and tonumber(value) or nil
        if value and value > 0 then lvl = value end
    end
    return math.max(1, math.min(59, lvl))
end

local function DefaultBuild(cls)
    local picks = DEFAULT_BUILD[cls]
    if cls == PlayerClass() and picks and WA.module and WA.module.SpecForClass then
        local ok, idx = pcall(WA.module.SpecForClass, WA.module, cls)
        if ok and idx and picks[idx] and FindBuild(cls, picks[idx]) then return picks[idx] end
    end
    if picks and picks[1] and FindBuild(cls, picks[1]) then return picks[1] end
    local first = FirstBuild(cls)
    return first and first.key or nil
end

local function EnsureState()
    if state.cls and state.build and FindBuild(state.cls, state.build) then return end
    if not state.cls or not CLASS_LABEL[state.cls] then state.cls = PlayerClass() end
    if state.tab ~= "pre" and state.tab ~= "p1" and state.tab ~= "level" then state.tab = "pre" end
    if not state.level then state.level = PlayerLevel() end
    state.level = math.max(1, math.min(59, tonumber(state.level) or 1))
    local build = state.build and FindBuild(state.cls, state.build)
    if not build then
        state.build = DefaultBuild(state.cls)
    end
end

local function Refresh()
    if WA.Options and WA.Options.IsOpen and WA.Options:IsOpen() and WA.Options.currentPage == "gear-bis" then
        WA.Options:ShowPage("gear-bis")
    end
end

function gear:SelectTab(tab)
    if tab ~= "pre" and tab ~= "p1" and tab ~= "level" then return end
    EnsureState()
    state.tab = tab
    Refresh()
end

function gear:SelectClass(cls)
    if not CLASS_LABEL[cls] then return end
    EnsureState()
    state.cls = cls
    state.build = DefaultBuild(cls)
    Refresh()
end

function gear:SelectBuild(key)
    EnsureState()
    if not FindBuild(state.cls, key) then return end
    state.build = key
    Refresh()
end

function gear:SelectLevel(level)
    EnsureState()
    level = tonumber(level) or state.level
    state.level = math.max(1, math.min(59, math.floor(level)))
    state.tab = "level"
    Refresh()
end

function gear:AdjustLevel(delta)
    EnsureState()
    self:SelectLevel(state.level + (tonumber(delta) or 0))
end

function gear:ResetState()
    state.tab = "pre"
    state.cls = nil
    state.build = nil
    state.level = nil
    EnsureState()
end

-- Options page helpers -------------------------------------------------------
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

local function GearIconTexture(parent, itemID, size)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetSize(size, size)
    local src = (U and U.ItemIcon and U.ItemIcon(itemID)) or FALLBACK_ICON
    tex:SetTexture(src)
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    return tex
end

local function GearItemTooltip(owner, itemID, slotLabel)
    if not GameTooltip then return end
    local meta = (G.items and G.items[itemID]) or {}
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local shown = false
    if GameTooltip.SetHyperlink then
        local ok, res = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. tostring(itemID))
        shown = ok and res ~= false
    end
    if not shown then
        if GameTooltip.ClearLines then pcall(GameTooltip.ClearLines, GameTooltip) end
        local col = GearQualityColor(meta[2])
        GameTooltip:AddLine(meta[1] or ("Item " .. tostring(itemID)), col[1], col[2], col[3], true)
        local parts = {}
        if slotLabel and slotLabel ~= "" then parts[#parts + 1] = tostring(slotLabel) end
        if tonumber(meta[3]) and tonumber(meta[3]) > 0 then parts[#parts + 1] = "Item level " .. tostring(meta[3]) end
        if tonumber(meta[4]) and tonumber(meta[4]) > 0 then parts[#parts + 1] = "Required level " .. tostring(meta[4]) end
        if #parts > 0 then GameTooltip:AddLine(table.concat(parts, " \194\183 "), 0.62, 0.70, 0.80) end
        if meta[5] and meta[5] ~= "" then
            GameTooltip:AddLine(meta[5], 0.85, 0.89, 0.95, true)
        end
    else
        GameTooltip:AddLine(" ", 0, 0, 0)
    end
    if meta[6] and meta[6] ~= "" then
        GameTooltip:AddLine("Source: " .. tostring(meta[6]), 0.62, 0.70, 0.80, true)
    end
    if meta[7] then
        GameTooltip:AddLine("Classic data: hidden in Forever so far. Stats may differ.", 0.72, 0.62, 0.45, true)
    end
    GameTooltip:AddLine("Item ID: " .. tostring(itemID), 0.45, 0.52, 0.62)
    GameTooltip:Show()
end

local function GearItemRow(parent, x, y, width, itemID, opts)
    opts = opts or {}
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, opts.height or 22)
    row:SetPoint("TOPLEFT", x, -y)
    row:EnableMouse(true)
    row.itemID = itemID
    local hi = row:CreateTexture(nil, "BACKGROUND")
    hi:SetAllPoints(row)
    hi:SetTexture(M.white)
    W.SetColor(hi, C.white, 0)

    local meta = (G.items and G.items[itemID]) or {}
    local col = GearQualityColor(meta[2])
    local icon = GearIconTexture(row, itemID, opts.iconSize or 16)
    icon:SetPoint("LEFT", 0, 0)

    local size = opts.fontSize or (opts.alt and 10.5 or 11.5)
    local reserved = 0
    local src = (not opts.alt) and meta[6] or nil
    local sw = 0
    if src and src ~= "" and width >= 280 then
        sw = math.min(124, math.floor(width * 0.36))
        reserved = sw + 10
    end
    if opts.alt and meta[7] then reserved = 46 end
    local textW = math.max(40, width - 24 - reserved)
    local fullName = tostring(meta[1] or ("Item " .. tostring(itemID)))
    local fs = W.FS(row, opts.alt and "body" or "bodySemi", size, col, fullName)
    fs:SetPoint("LEFT", 22, 0)
    fs:SetWidth(textW)
    fs:SetWordWrap(false)
    if U and U.FitText then U.FitText(fs, fullName, textW) end
    row.label = fs

    if sw > 0 then
        local srcFs = W.FS(row, "body", 9.5, C.faint, src)
        srcFs:SetPoint("RIGHT", 0, 0)
        srcFs:SetWidth(sw)
        srcFs:SetJustifyH("RIGHT")
        if U and U.FitText then U.FitText(srcFs, tostring(src), sw) end
        row.source = srcFs
    elseif opts.alt and meta[7] then
        local mark = W.FS(row, "body", 9, C.faint, "Classic")
        mark:SetPoint("RIGHT", 0, 0)
        row.classicMark = mark
    end

    row:SetScript("OnEnter", function(self)
        W.SetColor(hi, C.white, 0.07)
        GearItemTooltip(self, itemID, opts.slotLabel)
    end)
    row:SetScript("OnLeave", function()
        W.SetColor(hi, C.white, 0)
        if GameTooltip then GameTooltip:Hide() end
    end)
    return row
end

local function SlotBlockHeight(alts)
    return 15 + 23 + math.max(0, math.min(#(alts or {}), 3)) * 18 + 6
end

local function GearSlotBlock(parent, x, y, width, label, mainID, alts)
    local cap = W.FS(parent, "bodySemi", 9.5, C.accent, string.upper(tostring(label or "")))
    cap:SetPoint("TOPLEFT", x, -y)
    local cy = y + 15
    GearItemRow(parent, x, cy, width, mainID, { slotLabel = label })
    cy = cy + 23
    local n = math.min(#(alts or {}), 3)
    for i = 1, n do
        GearItemRow(parent, x, cy, width, alts[i], { alt = true, slotLabel = label, height = 18 })
        cy = cy + 18
    end
    return cy - y + 6
end

local function RenderRows(page, y, width, rows)
    local pad, gap = 16, 14
    local colW = math.floor((width - pad * 2 - gap) / 2)
    local n = #rows
    if n == 0 then
        local card = Card(page, y, 52, M.cardSoft, width)
        local fs = W.FS(card, "body", 11.5, C.dim, "No items listed for this selection yet.")
        fs:SetPoint("TOPLEFT", 18, -16)
        return y + 52 + 12
    end
    local half = math.ceil(n / 2)
    local heights = {}
    local totalH = 0
    for i = 1, half do
        local a, b = rows[i], rows[i + half]
        local ha = SlotBlockHeight(a[3])
        local hb = b and SlotBlockHeight(b[3]) or 0
        heights[i] = math.max(ha, hb)
        totalH = totalH + heights[i]
    end
    local cardH = 16 + totalH + 2
    local card = Card(page, y, cardH, M.card, width)
    local cy = 16
    for i = 1, half do
        local a, b = rows[i], rows[i + half]
        GearSlotBlock(card, pad, cy, colW, a[1], a[2], a[3])
        if b then
            GearSlotBlock(card, pad + colW + gap, cy, colW, b[1], b[2], b[3])
        end
        cy = cy + heights[i]
    end
    return y + cardH
end

local function NoteCard(page, y, text, width)
    width = width or 800
    local innerW = width - 64
    local h = 24 + WrappedLines(text, innerW, 11.5) * 16 + 8
    local card = Card(page, y, h, M.cardSoft, width)
    local dot = card:CreateTexture(nil, "ARTWORK")
    dot:SetTexture(M.white)
    dot:SetSize(7, 7)
    dot:SetPoint("TOPLEFT", 18, -17)
    dot:SetVertexColor(0.31, 0.71, 1, 1)
    local fs = W.FS(card, "body", 11.5, C.dim, text)
    fs:SetPoint("TOPLEFT", 34, -12)
    fs:SetWidth(innerW)
    fs:SetWordWrap(true)
    fs:SetJustifyH("LEFT")
    return y + h
end

local function ChipWidth(label, fontSize)
    return math.min(214, math.max(58, math.floor(#tostring(label) * (fontSize * 0.55)) + 24))
end

local function ChipRows(labels, maxWidth, fontSize)
    local x, rows = 0, 1
    for _, label in ipairs(labels) do
        local w = ChipWidth(label, fontSize)
        if x > 0 and x + w > maxWidth then
            rows = rows + 1
            x = 0
        end
        x = x + w + 5
    end
    return rows
end

local function LevelingRows(cls, level)
    local out = {}
    local tables = G.leveling or {}
    local classLevels = tables[cls] or {}
    for _, r in ipairs(classLevels[level] or {}) do
        local ids = r[2] or {}
        if ids[1] then
            local alts = {}
            for i = 2, #ids do alts[#alts + 1] = ids[i] end
            out[#out + 1] = { r[1], ids[1], alts }
        end
    end
    return out
end

local function BuildSummary(b, tab)
    if b.source == "sim" then
        local score = tab == "pre" and (b.preScore or 0) or (b.p1Score or 0)
        local sub = string.format("Simulated %.1f %s \194\183 %s", score, tostring(b.metric or "DPS"), b.lower and "lower is better" or "higher is better")
        return sub, "The main pick is the item in the simulated set. Alternatives are other top items for the slot. Sets use WoWSims Forever data (" .. tostring(G.sim or "") .. ")."
    end
    if tab == "pre" then
        return "Classic WoW Forever Pre-BiS \194\183 no simulator set", "Pre-BiS picks come from the Classic WoW Forever pre-raid BiS list (" .. tostring(G.guideCredit or "CC BY 4.0") .. "), which follows Wowhead Forever guides. Alternatives are the next best items."
    end
    return "Classic WoW Forever P1 raid BiS \194\183 no simulator set", "Phase 1 picks come from the Classic WoW Forever P1 raid BiS list (" .. tostring(G.guideCredit or "CC BY 4.0") .. "), which follows Wowhead Forever guides. Alternatives are the next best items."
end

local function Render(page, width)
    width = width or 800
    EnsureState()
    local cls = state.cls
    local build = FindBuild(cls, state.build) or FirstBuild(cls)
    if build then state.build = build.key end

    local y = 2
    y = Heading(page, y, "Gear Finder", "Best in Slot gear", "Pre-BiS, Phase 1 and leveling gear for all 9 classes. Pick a class and compare the main pick and alternatives for every slot. Hover an item for its tooltip; sources show when known.", width)

    -- Tabs -------------------------------------------------------------------
    local tabCard = Card(page, y, 58, M.card, width)
    local tx = 16
    local function tabButton(label, key, bw)
        local active = state.tab == key
        local btn = W.Button(tabCard, label, {
            primary = active, height = 30, width = bw, fontSize = 12,
            onClick = function() gear:SelectTab(key) end,
        })
        btn:SetPoint("TOPLEFT", tx, -14)
        tx = tx + bw + 6
    end
    tabButton("Pre-BiS", "pre", 96)
    tabButton("Phase 1", "p1", 96)
    tabButton("Leveling 1-59", "level", 138)
    local tabNote = W.FS(tabCard, "body", 10.5, C.faint, state.tab == "level" and "Levels 1-59" or "Level 60 sets")
    if tabNote then
        tabNote:SetPoint("RIGHT", -18, 0)
        tabNote:SetJustifyH("RIGHT")
    end
    y = y + 58 + 12

    -- Class and selection card ------------------------------------------------
    local list = BuildsFor(cls)
    local rowsNeeded = 1
    if state.tab == "pre" or state.tab == "p1" then
        local labels = {}
        for _, b in ipairs(list) do labels[#labels + 1] = b.build end
        rowsNeeded = ChipRows(labels, width - 32, 11)
    end
    local selectH = 76 + (rowsNeeded - 1) * 30 + 24 + 14
    local selCard = Card(page, y, selectH, M.card, width)

    local classLbl = W.FS(selCard, "bodySemi", 9.5, C.accent, "CLASS")
    classLbl:SetPoint("TOPLEFT", 16, -11)
    local cw, cgap = 81, 4
    for i, c in ipairs(CLASSES) do
        local btn = W.Button(selCard, c.label, {
            primary = state.cls == c.key, height = 26, width = cw, fontSize = 10.5,
            onClick = function() gear:SelectClass(c.key) end,
        })
        btn:SetPoint("TOPLEFT", 16 + (i - 1) * (cw + cgap), -27)
    end

    if state.tab == "level" then
        local lvlLbl = W.FS(selCard, "bodySemi", 9.5, C.accent, "LEVEL")
        lvlLbl:SetPoint("TOPLEFT", 16, -63)
        local lx = 16
        local function stepButton(label, bw, delta)
            local btn = W.Button(selCard, label, {
                height = 26, width = bw, fontSize = 11,
                onClick = function() gear:AdjustLevel(delta) end,
            })
            btn:SetPoint("TOPLEFT", lx, -78)
            lx = lx + bw + 5
        end
        stepButton("-10", 48, -10)
        stepButton("-1", 42, -1)
        local lvlText = W.FS(selCard, "displaySemi", 16, C.text, "Level " .. tostring(state.level))
        lvlText:SetPoint("TOPLEFT", lx + 2, -80)
        lvlText:SetWidth(88)
        lvlText:SetJustifyH("CENTER")
        lx = lx + 96
        local plus1 = W.Button(selCard, "+1", { height = 26, width = 42, fontSize = 11, onClick = function() gear:AdjustLevel(1) end })
        plus1:SetPoint("TOPLEFT", lx, -78)
        lx = lx + 47
        local plus10 = W.Button(selCard, "+10", { height = 26, width = 48, fontSize = 11, onClick = function() gear:AdjustLevel(10) end })
        plus10:SetPoint("TOPLEFT", lx, -78)
        lx = lx + 61
        for _, lv in ipairs({ 1, 10, 20, 30, 40, 50, 59 }) do
            local btn = W.Button(selCard, tostring(lv), {
                primary = state.level == lv, height = 26, width = 38, fontSize = 10.5,
                onClick = function() gear:SelectLevel(lv) end,
            })
            btn:SetPoint("TOPLEFT", lx, -78)
            lx = lx + 43
        end
    else
        local buildLbl = W.FS(selCard, "bodySemi", 9.5, C.accent, "BUILD")
        buildLbl:SetPoint("TOPLEFT", 16, -63)
        local bx, by = 16, 78
        for _, b in ipairs(list) do
            local label = tostring(b.build or b.key or "")
            local bw = ChipWidth(label, 11)
            if bx > 16 and bx + bw > width - 16 then
                bx = 16
                by = by + 30
            end
            local btn = W.Button(selCard, label, {
                primary = build and b.key == build.key, height = 24, width = bw, fontSize = 11,
                onClick = function() gear:SelectBuild(b.key) end,
            })
            btn:SetPoint("TOPLEFT", bx, -by)
            bx = bx + bw + 5
        end
    end
    y = y + selectH + 12

    -- Summary -----------------------------------------------------------------
    local rows = {}
    local title, sub, desc
    if state.tab == "level" then
        rows = LevelingRows(cls, state.level)
        title = (CLASS_LABEL[cls] or cls) .. " \194\183 Level " .. tostring(state.level)
        sub = "Up to 3 items per slot \194\183 class-wide list"
        desc = "Up to 3 items per slot from the WoW Forever KB class gear guides. These lists are class-wide, not spec-specific. Some items use Classic data that is hidden in Forever so far."
    elseif build then
        rows = build[state.tab] or {}
        title = tostring(build.build or build.spec or build.key) .. (state.tab == "pre" and " \194\183 Pre-BiS" or " \194\183 Phase 1")
        sub, desc = BuildSummary(build, state.tab)
    else
        title = "No build selected"
        sub = ""
        desc = "Pick a class and build to see gear."
    end
    local descW = width - 36
    local descLines = WrappedLines(desc, descW, 11)
    local summaryH = 54 + descLines * 15 + 10
    local summaryCard = Card(page, y, summaryH, M.cardSoft, width)
    local titleFs = W.FS(summaryCard, "bodySemi", 13.5, C.text, title)
    titleFs:SetPoint("TOPLEFT", 18, -11)
    if sub and sub ~= "" then
        local subFs = W.FS(summaryCard, "bodySemi", 10.5, build and build.source == "sim" and C.gold or C.accent, sub)
        subFs:SetPoint("TOPLEFT", 18, -33)
    end
    local descFs = W.FS(summaryCard, "body", 11, C.dim, desc)
    descFs:SetPoint("TOPLEFT", 18, -52)
    descFs:SetWidth(descW)
    descFs:SetWordWrap(true)
    descFs:SetJustifyH("LEFT")
    y = y + summaryH + 12

    -- Gear slots ---------------------------------------------------------------
    y = RenderRows(page, y, width, rows)

    -- Hover hint under gear ----------------------------------------------------
    local hintText = "Hover an item to see its tooltip. Alternatives are other strong items for the same slot."
    local hint = W.FS(page, "body", 10.5, C.faint, hintText)
    hint:SetPoint("TOPLEFT", 4, -(y + 8))
    hint:SetWidth(width - 8)
    hint:SetWordWrap(true)
    hint:SetJustifyH("LEFT")
    y = y + 8 + WrappedLines(hintText, width - 8, 10.5) * 14 + 12

    -- Notes ----------------------------------------------------------------------
    local note
    if state.tab == "level" then
        note = "Leveling lists (levels 1-59) come from the WoW Forever KB class gear pages. They are class-wide, not spec-specific, and show up to 3 items per slot. Some items use Classic data that is hidden in Forever so far; stats and sources may differ. Updated " .. tostring(G.generated or "") .. "."
    elseif build and build.source == "sim" then
        note = "Pre-BiS and Phase 1 sets use WoWSims Forever simulated gear (version " .. tostring(G.sim or "") .. "). Alternatives are other top items for the same slot. Item sources show when known. Updated " .. tostring(G.generated or "") .. "."
    else
        local specUrl = build and build.key == "druid-restoration" and "restoration-druid" or "restoration-shaman"
        local tabUrl = state.tab == "p1" and "p1/" or ""
        local tabName = state.tab == "p1" and "P1 raid BiS" or "pre-raid BiS"
        note = "Restoration Shaman and Restoration Druid have no simulator set. This page uses the Classic WoW Forever " .. tabName .. " list (" .. tostring(G.guideCredit or "CC BY 4.0") .. ", classicwowforever.com/bis-list/" .. specUrl .. "/" .. tabUrl .. "), which follows Wowhead Forever guides. Checked " .. tostring(G.guideUpdated or "") .. "."
    end
    y = NoteCard(page, y, note, width)
    return y + 16
end

gear.pages = {
    { key = "gear-bis", label = "Best in Slot", title = "Best in Slot", subtitle = "Pre-BiS, Phase 1 and leveling gear for every class.", icon = WA.Icons.sliders, render = Render },
}

WA.Host:RegisterModule(gear)
