-- WildAuras - custom themed options window (sidebar navigation + page content).
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local Options = { pages = {}, navItems = {} }
WA.Options = Options

local WIN_W, WIN_H = 1120, 720
local SIDEBAR_W = 236
local HEADER_H = 78
local CONTENT_W = 800
local SCROLL_STEP = 56
local WIN_SCALE_MIN, WIN_SCALE_MAX, WIN_SCALE_DEFAULT = 0.58, 1.15, 1

local function unpackColor(c) return W.Color(c) end

function Options:SetWindowScale(scale)
    scale = math.max(WIN_SCALE_MIN, math.min(WIN_SCALE_MAX, tonumber(scale) or WIN_SCALE_DEFAULT))
    WA.db.global.windowScale = scale
    if self.frame then self.frame:SetScale(scale) end
    if self.frame and self.frame.IsShown and self.frame:IsShown() then self:ClampWindow() end
    return scale
end

-- Keep the whole window on screen. This also repairs an old saved position that put
-- the header above or left of the viewport. Saves the repaired position as CENTER.
function Options:ClampWindow()
    local frame = self.frame
    if not frame or not UIParent then return end
    local left, right, top, bottom
    if frame.GetLeft then local ok, v = pcall(frame.GetLeft, frame); left = ok and U.Number(v) or nil end
    if frame.GetRight then local ok, v = pcall(frame.GetRight, frame); right = ok and U.Number(v) or nil end
    if frame.GetTop then local ok, v = pcall(frame.GetTop, frame); top = ok and U.Number(v) or nil end
    if frame.GetBottom then local ok, v = pcall(frame.GetBottom, frame); bottom = ok and U.Number(v) or nil end
    if not left or not right or not top or not bottom then return end
    local sw, sh = U.Number(UIParent:GetWidth()), U.Number(UIParent:GetHeight())
    if not sw or not sh or sw <= 0 or sh <= 0 then return end
    local bw, bh = right - left, top - bottom
    if bw <= 0 or bh <= 0 then return end
    local margin = 4
    local dx, dy = 0, 0
    if bw <= sw - margin * 2 then
        if left < margin then dx = margin - left
        elseif right > sw - margin then dx = (sw - margin) - right end
    elseif right < 80 then
        dx = 80 - right
    elseif left > sw - 80 then
        dx = (sw - 80) - left
    end
    if bh <= sh - margin * 2 then
        if top > sh - margin then dy = (sh - margin) - top
        elseif bottom < margin then dy = margin - bottom end
    elseif bottom > sh - 80 then
        dy = (sh - 80) - bottom
    elseif top < 80 then
        dy = 80 - top
    end
    if dx == 0 and dy == 0 then return end
    local cx = (left + right) / 2 + dx
    local cy = (top + bottom) / 2 + dy
    local ox, oy = cx - sw / 2, cy - sh / 2
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", ox, oy)
    if WA.db and WA.db.global then
        WA.db.global.windowPos = { point = "CENTER", x = ox, y = oy }
    end
end

function Options:ResetWindow()
    WA.db.global.windowPos = nil
    WA.db.global.windowScale = WIN_SCALE_DEFAULT
    local frame = self.frame
    if frame then
        frame:SetScale(WIN_SCALE_DEFAULT)
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

local function CreateResizeGrip(frame)
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(28, 28)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:RegisterForClicks("LeftButtonUp")
    local hbar = grip:CreateTexture(nil, "ARTWORK")
    hbar:SetTexture(M.white)
    hbar:SetSize(15, 2)
    hbar:SetPoint("BOTTOMRIGHT", -5, 5)
    local vbar = grip:CreateTexture(nil, "ARTWORK")
    vbar:SetTexture(M.white)
    vbar:SetSize(2, 15)
    vbar:SetPoint("BOTTOMRIGHT", -5, 5)
    local glow = grip:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture(M.glow)
    glow:SetSize(46, 46)
    glow:SetPoint("CENTER")
    glow:SetVertexColor(0.31, 0.71, 1, 0)
    local function paint(alpha, hover)
        hbar:SetVertexColor(0.31, 0.71, 1, alpha)
        vbar:SetVertexColor(0.31, 0.71, 1, alpha)
        glow:SetVertexColor(0.31, 0.71, 1, hover and 0.45 or 0)
    end
    paint(0.55, false)
    grip:SetScript("OnEnter", function(self)
        paint(1, true)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Resize window", 0.95, 0.97, 1, true)
            GameTooltip:AddLine("Drag to resize. Double-click to reset to 100%.", 0.62, 0.70, 0.80, true)
            GameTooltip:Show()
        end
    end)
    grip:SetScript("OnLeave", function()
        paint(0.55, false)
        if GameTooltip then GameTooltip:Hide() end
    end)
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local mx, my = GetCursorPosition()
        Options._resize = { mx = mx, my = my, scale = frame:GetScale() or 1, moved = 0 }
    end)
    grip:SetScript("OnUpdate", function()
        local r = Options._resize
        if not r then return end
        if not IsMouseButtonDown("LeftButton") then
            Options._resize = nil
            return
        end
        local mx, my = GetCursorPosition()
        local delta = ((mx - r.mx) + (my - r.my)) / (UIParent:GetEffectiveScale() or 1)
        r.moved = math.max(r.moved, math.abs(mx - r.mx) + math.abs(my - r.my))
        Options:SetWindowScale(r.scale + delta / 420)
    end)
    grip:SetScript("OnMouseUp", function(_, button)
        if button ~= "LeftButton" then return end
        local r = Options._resize
        Options._resize = nil
        if r and r.moved < 4 then
            local now = GetTime and GetTime() or 0
            if Options._lastGripClick and now - Options._lastGripClick < 0.4 then
                Options:SetWindowScale(WIN_SCALE_DEFAULT)
                Options._lastGripClick = nil
            else
                Options._lastGripClick = now
            end
        end
    end)
    return grip
end

local function MakeDragRegion(frame)
    local region = CreateFrame("Frame", nil, frame)
    region:SetPoint("TOPLEFT", SIDEBAR_W, 0)
    region:SetPoint("TOPRIGHT", -78, 0)
    region:SetHeight(HEADER_H)
    region:SetFrameLevel((frame:GetFrameLevel() or 1) + 20)
    region:EnableMouse(true)
    region:RegisterForDrag("LeftButton")
    region:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    region:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        Options:ClampWindow()
        local cx, cy = frame:GetCenter()
        local sw = UIParent and U.Number(UIParent:GetWidth()) or nil
        local sh = UIParent and U.Number(UIParent:GetHeight()) or nil
        cx, cy = U.Number(cx), U.Number(cy)
        if cx and cy and sw and sh then
            WA.db.global.windowPos = { point = "CENTER", x = cx - sw / 2, y = cy - sh / 2 }
        end
    end)
    return region
end

local function CreateCloseButton(frame)
    local btn = CreateFrame("Button", nil, frame)
    btn:SetSize(34, 34)
    btn:SetPoint("TOPRIGHT", -18, -20)
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(btn)
    bg:SetTexture(M.pillSoft)
    W.Slice(bg, 10)
    bg:SetAlpha(0)
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(WA.Icons.close)
    icon:SetSize(14, 14)
    icon:SetPoint("CENTER")
    W.SetColor(icon, C.dim)
    btn:SetScript("OnEnter", function()
        bg:SetAlpha(1)
        W.SetColor(icon, C.white)
    end)
    btn:SetScript("OnLeave", function()
        bg:SetAlpha(0)
        W.SetColor(icon, C.dim)
    end)
    btn:SetScript("OnClick", function() Options:Close() end)
    btn:SetFrameLevel((frame:GetFrameLevel() or 1) + 60)
    if btn.Raise then btn:Raise() end
    Options.closeBtn = btn
    W.Tip(btn, "Close", "Press ESC or click to close the window.")
    return btn
end

function Options:Create()
    if self.frame then return self.frame end
    local frame = CreateFrame("Frame", "WildAurasOptions", UIParent)
    self.frame = frame
    frame:SetSize(WIN_W, WIN_H)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(false)
    local pos = WA.db.global.windowPos
    if pos and pos.point then
        frame:SetPoint(pos.point, UIParent, pos.point, pos.x or 0, pos.y or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    frame:SetScale(math.max(WIN_SCALE_MIN, math.min(WIN_SCALE_MAX, tonumber(WA.db.global.windowScale) or WIN_SCALE_DEFAULT)))
    if UISpecialFrames then tinsert(UISpecialFrames, "WildAurasOptions") end

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(frame)
    bg:SetTexture(M.backdrop)
    frame.bg = bg

    MakeDragRegion(frame)
    CreateCloseButton(frame)
    CreateResizeGrip(frame)
    self:BuildSidebar(frame)
    self:BuildHeader(frame)
    self:BuildSearch(frame)
    self:BuildContent(frame)

    frame:SetScript("OnHide", function()
        WA.db.global.lastPage = self.currentPage
        if WA.Click then WA.Click:RefreshClickState() end
    end)
    frame:SetScript("OnMouseWheel", function(_, delta)
        self:ScrollBy(-delta * SCROLL_STEP)
    end)
    frame:Hide()

    -- fade-in
    frame:SetScript("OnShow", function()
        self.fade = 0
        frame:SetAlpha(0)
    end)
    frame:SetScript("OnUpdate", function(_, elapsed)
        if not self.fade then return end
        self.fade = self.fade + elapsed / 0.16
        if self.fade >= 1 then
            frame:SetAlpha(1)
            self.fade = nil
        else
            frame:SetAlpha(self.fade)
        end
    end)
    return frame
end

-- Sidebar --------------------------------------------------------------------
function Options:BuildSidebar(frame)
    local brandIcon = frame:CreateTexture(nil, "ARTWORK")
    brandIcon:SetTexture(M.logo)
    brandIcon:SetSize(44, 44)
    brandIcon:SetPoint("TOPLEFT", 20, -15)
    local wordWhite = W.FS(frame, "display", 24, C.white, "WILD")
    wordWhite:SetPoint("TOPLEFT", 74, -17)
    local wordAccent = W.FS(frame, "display", 24, C.accent, "AURAS")
    wordAccent:SetPoint("LEFT", wordWhite, "RIGHT", 4, 0)
    local sub = W.FS(frame, "bodySemi", 9, C.dim, "CLASS HUD  ·  FOREVER")
    sub:SetPoint("TOPLEFT", 75, -44)

    self.navHolder = CreateFrame("ScrollFrame", nil, frame)
    self.navHolder:SetPoint("TOPLEFT", 10, -86)
    self.navHolder:SetSize(212, 540)
    if self.navHolder.EnableMouseWheel then self.navHolder:EnableMouseWheel(true) end
    local navContent = CreateFrame("Frame", nil, self.navHolder)
    navContent:SetSize(212, 10)
    self.navHolder:SetScrollChild(navContent)
    self.navContent = navContent
    self.navHolder:SetScript("OnMouseWheel", function(_, delta) Options:ScrollNav(-delta * 48) end)
    local navTrack = CreateFrame("Frame", nil, frame)
    navTrack:SetPoint("TOPLEFT", 224, -92)
    navTrack:SetSize(3, 528)
    local navTrackBg = navTrack:CreateTexture(nil, "BACKGROUND")
    navTrackBg:SetAllPoints(navTrack)
    navTrackBg:SetTexture(M.white)
    navTrackBg:SetVertexColor(1, 1, 1, 0.05)
    local navThumb = navTrack:CreateTexture(nil, "ARTWORK")
    navThumb:SetTexture(M.white)
    navThumb:SetWidth(3)
    navThumb:SetPoint("TOPLEFT", 0, 0)
    navThumb:SetVertexColor(0.31, 0.71, 1, 0.55)
    self.navTrack, self.navThumb = navTrack, navThumb
    navTrack:Hide()

    local footLine = W.Divider(frame, 0.5)
    footLine:SetPoint("BOTTOMLEFT", 20, 58)
    footLine:SetSize(196, 2)
    local dot = frame:CreateTexture(nil, "ARTWORK")
    dot:SetTexture(M.white)
    dot:SetSize(7, 7)
    dot:SetPoint("BOTTOMLEFT", 22, 35)
    dot:SetVertexColor(0.4, 0.87, 0.62, 1)
    self.footDot = dot
    local status = W.FS(frame, "bodySemi", 11, C.dim, "HUD READY")
    status:SetPoint("BOTTOMLEFT", 36, 30)
    self.footStatus = status
    local ver = W.FS(frame, "body", 10, C.faint, "v" .. WA.version)
    ver:SetPoint("BOTTOMRIGHT", -18, 30)
end

function Options:BuildNav()
    local content = self.navContent or self.navHolder
    for _, child in ipairs({ content:GetChildren() }) do
        if child and child.Hide then child:Hide() end
    end
    self.navItems = {}
    local entries = WA.Host:GetNavEntries()
    local y = 0
    local index = 0
    for _, entry in ipairs(entries) do
        if entry.kind == "header" then
            local lbl = W.FS(content, "bodySemi", 10, C.faint, string.upper(entry.label))
            if index > 0 then y = y + 12 end
            lbl:SetPoint("TOPLEFT", 14, -y - 6)
            y = y + 24
        else
            index = index + 1
            local btn = CreateFrame("Button", nil, content)
            btn:SetSize(212, 38)
            btn:SetPoint("TOPLEFT", 0, -y)
            btn._top, btn._bottom = y, y + 38
            y = y + 40
            if btn.EnableMouseWheel then btn:EnableMouseWheel(true) end
            btn:SetScript("OnMouseWheel", function(_, delta) Options:ScrollNav(-delta * 48) end)
            local bg = btn:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints(btn)
            bg:SetTexture(M.pill)
            W.Slice(bg, 10)
            bg:SetAlpha(0)
            local accent = btn:CreateTexture(nil, "ARTWORK")
            accent:SetTexture(M.accentBar)
            accent:SetSize(4, 22)
            accent:SetPoint("LEFT", 0, 0)
            accent:SetAlpha(0)
            local icon = btn:CreateTexture(nil, "ARTWORK")
            icon:SetTexture(entry.icon)
            icon:SetSize(18, 18)
            icon:SetPoint("LEFT", 16, 0)
            W.SetColor(icon, C.dim)
            local label = W.FS(btn, "bodySemi", 13, C.dim, entry.label)
            label:SetPoint("LEFT", 44, 0)
            btn.bg, btn.accent, btn.icon, btn.label = bg, accent, icon, label
            btn.pageKey = entry.key
            btn.entry = entry
            btn:SetScript("OnEnter", function(self)
                if self.pageKey ~= Options.currentPage then bg:SetAlpha(0.55) end
            end)
            btn:SetScript("OnLeave", function(self)
                if self.pageKey ~= Options.currentPage then bg:SetAlpha(0) end
            end)
            btn:SetScript("OnClick", function(self)
                Options:ShowPage(self.pageKey)
            end)
            if entry.module then btn.classIcon = entry.module end
            self.navItems[entry.key] = btn
        end
    end
    if content.SetSize then content:SetSize(212, math.max(y, 10)) end
    self.navScrollMax = math.max(0, y - 540)
    self.navScrollY = 0
    self:ScrollNav(0)
    self:UpdateNavActive()
end

function Options:UpdateNavScrollBar(value, maxScroll)
    local thumb, track = self.navThumb, self.navTrack
    if not thumb then return end
    if maxScroll <= 0 then
        if track then track:Hide() end
        return
    end
    if track then track:Show() end
    local viewH = 540
    local contentH = viewH + maxScroll
    local thumbH = math.max(28, viewH * viewH / contentH)
    thumb:SetHeight(thumbH)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOPLEFT", 0, -((viewH - thumbH) * (value / maxScroll)))
end

function Options:ScrollNav(delta)
    local holder = self.navHolder
    if not holder or not holder.SetVerticalScroll then return end
    local maxScroll = self.navScrollMax or 0
    local value = (holder:GetVerticalScroll() or 0) + (delta or 0)
    if value < 0 then value = 0 elseif value > maxScroll then value = maxScroll end
    holder:SetVerticalScroll(value)
    self:UpdateNavScrollBar(value, maxScroll)
end

function Options:EnsureNavVisible(btn)
    local holder = self.navHolder
    if not holder or not btn or (self.navScrollMax or 0) <= 0 then return end
    local top = btn._top or 0
    local bottom = btn._bottom or (top + 38)
    local viewH = 540
    local value = holder:GetVerticalScroll() or 0
    if top - 8 < value then
        value = math.max(0, top - 8)
    elseif bottom + 8 > value + viewH then
        value = math.min(self.navScrollMax, bottom + 8 - viewH)
    end
    holder:SetVerticalScroll(value)
    self:UpdateNavScrollBar(value, self.navScrollMax)
end

function Options:UpdateNavActive()
    for key, btn in pairs(self.navItems) do
        local active = key == self.currentPage
        btn.bg:SetAlpha(active and 1 or 0)
        btn.accent:SetAlpha(active and 1 or 0)
        W.SetColor(btn.icon, active and C.accent or C.dim)
        btn.label:SetTextColor(W.Color(active and C.white or C.dim))
    end
    if self.navItems[self.currentPage] then self:EnsureNavVisible(self.navItems[self.currentPage]) end
    local mod = WA.Host:GetModule()
    local cname = mod and mod.title and string.upper(mod.title) or "HUD"
    if self.footStatus then
        if mod and mod.enabled then
            self.footStatus:SetText(cname .. " READY")
            self.footDot:SetVertexColor(0.40, 0.87, 0.62, 1)
        elseif mod and mod.available then
            self.footStatus:SetText(cname .. " STANDBY")
            self.footDot:SetVertexColor(0.96, 0.78, 0.42, 1)
        else
            self.footStatus:SetText("HOST READY")
            self.footDot:SetVertexColor(0.31, 0.71, 1.00, 1)
        end
    end
end

-- Header ---------------------------------------------------------------------
function Options:BuildHeader(frame)
    local title = W.FS(frame, "display", 28, C.white, "Overview")
    title:SetPoint("TOPLEFT", SIDEBAR_W + 30, -17)
    self.title = title
    local sub = W.FS(frame, "body", 12.5, C.dim, "")
    sub:SetPoint("TOPLEFT", SIDEBAR_W + 31, -51)
    self.subtitle = sub
    local chip = W.Pill(frame, { soft = false })
    chip:SetSize(190, 30)
    chip:SetPoint("TOPRIGHT", -64, -28)
    chip.label = W.FS(chip, "bodySemi", 11, C.accent, "")
    chip.label:SetPoint("CENTER")
    chip.label:SetJustifyH("CENTER")
    self.headerChip = chip
    local line = W.Divider(frame, 0.55)
    line:SetPoint("TOPLEFT", SIDEBAR_W + 26, -HEADER_H)
    line:SetSize(844, 2)
end

-- Content + custom scroll ----------------------------------------------------
function Options:BuildContent(frame)
    local scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetPoint("TOPLEFT", SIDEBAR_W + 26, -HEADER_H - 48)
    scroll:SetPoint("BOTTOMRIGHT", -50, 24)
    scroll:EnableMouse(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        self:ScrollBy(-delta * SCROLL_STEP)
    end)
    self.scroll = scroll
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT_W, 100)
    content:EnableMouse(true)
    content:SetScript("OnMouseWheel", function(_, delta)
        self:ScrollBy(-delta * SCROLL_STEP)
    end)
    scroll:SetScrollChild(content)
    self.content = content

    local track = CreateFrame("Frame", nil, frame)
    track:SetPoint("TOP", scroll, "TOPRIGHT", 10, -2)
    track:SetPoint("BOTTOM", scroll, "BOTTOMRIGHT", 10, 2)
    track:SetWidth(6)
    track:EnableMouse(false)
    local trackBg = track:CreateTexture(nil, "BACKGROUND")
    trackBg:SetAllPoints(track)
    trackBg:SetTexture(M.white)
    trackBg:SetVertexColor(1, 1, 1, 0.045)
    local thumb = CreateFrame("Frame", nil, track)
    thumb:SetWidth(6)
    local thumbTex = thumb:CreateTexture(nil, "ARTWORK")
    thumbTex:SetAllPoints(thumb)
    thumbTex:SetTexture(M.scrollThumb)
    W.Slice(thumbTex, 4)
    thumb:EnableMouse(true)
    thumb:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local _, cy = GetCursorPosition()
        self._thumbDrag = { cy = cy, scroll = scroll:GetVerticalScroll() or 0 }
    end)
    thumb:SetScript("OnMouseUp", function() self._thumbDrag = nil end)
    thumb:SetScript("OnUpdate", function()
        local drag = self._thumbDrag
        if not drag then return end
        if not IsMouseButtonDown("LeftButton") then self._thumbDrag = nil; return end
        local _, cy = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale() or 1
        local dy = (cy - drag.cy) / scale
        local range = self.maxScroll or 0
        local trackH = math.max(1, track:GetHeight() - (self.thumbH or 30))
        local newScroll = drag.scroll - dy * (range / trackH)
        newScroll = math.max(0, math.min(range, newScroll))
        scroll:SetVerticalScroll(newScroll)
        self:UpdateScrollbar()
    end)
    self.track, self.thumb = track, thumb
    self:UpdateScrollbar()
end

function Options:UpdateScrollbar()
    if not self.scroll or not self.thumb then return end
    local viewH = self.scroll:GetHeight() or 1
    local contentH = self.content:GetHeight() or viewH
    local maxScroll = math.max(0, contentH - viewH)
    self.maxScroll = maxScroll
    if maxScroll <= 1 then
        self.track:Hide()
        return
    end
    self.track:Show()
    local trackH = self.track:GetHeight() or 1
    local thumbH = math.max(34, trackH * (viewH / contentH))
    self.thumbH = thumbH
    self.thumb:SetSize(6, thumbH)
    local scroll = self.scroll:GetVerticalScroll() or 0
    local offset = (trackH - thumbH) * (scroll / maxScroll)
    self.thumb:ClearAllPoints()
    self.thumb:SetPoint("TOP", self.track, "TOP", 0, -offset)
end

function Options:ScrollBy(amount)
    if not self.scroll then return end
    local maxScroll = self.maxScroll or 0
    if maxScroll <= 0 then return end
    local current = self.scroll:GetVerticalScroll() or 0
    local newValue = math.max(0, math.min(maxScroll, current + amount))
    self.scroll:SetVerticalScroll(newValue)
    self:UpdateScrollbar()
end

-- Settings search -------------------------------------------------------------
local function SetRegionShown(region, on)
    if not region then return end
    if region.SetShown then
        region:SetShown(on and true or false)
    elseif on then
        region:Show()
    else
        region:Hide()
    end
end

function Options:BuildSearch(frame)
    local box = CreateFrame("EditBox", nil, frame)
    box:SetSize(320, 30)
    box:SetPoint("TOPLEFT", SIDEBAR_W + 26, -HEADER_H - 8)
    box:SetAutoFocus(false)
    box:SetFont(M.fonts.bodySemi, 12, "")
    box:SetTextColor(W.Color(C.text))
    box:SetTextInsets(14, 14, 0, 0)
    box:SetMaxLetters(48)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetTexture(M.pillSoft)
    W.Slice(bg, 10)
    local hint = W.FS(frame, "bodySemi", 12, C.faint, "Search settings...")
    hint:SetPoint("LEFT", box, "LEFT", 14, 0)
    hint:SetJustifyH("LEFT")
    local keyHint = W.FS(frame, "body", 11, C.faint, "Enter opens the first result  ·  Esc clears")
    keyHint:SetPoint("LEFT", box, "RIGHT", 12, 0)
    box:SetText("")
    box:SetScript("OnTextChanged", function(self)
        Options:OnSearchText(self:GetText() or "")
    end)
    box:SetScript("OnEditFocusGained", function() hint:Hide() end)
    box:SetScript("OnEditFocusLost", function(self)
        if (self:GetText() or "") == "" then hint:Show() end
    end)
    box:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        if Options.searchResults and #Options.searchResults > 0 then
            Options:OpenSearchResult(1)
        end
    end)
    box:SetScript("OnEscapePressed", function()
        Options:ClearSearch()
    end)
    self.searchBox, self.searchPlaceholder = box, hint
end

function Options:EnsureSearchIndex()
    if self.searchIndex then return self.searchIndex end
    local index = {}
    self.searchIndex = index
    if not self.searchTrash then
        self.searchTrash = CreateFrame("Frame", nil, self.frame)
        self.searchTrash:Hide()
    end
    for _, entry in ipairs(WA.Host:GetNavEntries()) do
        if entry.kind == "item" then
            local key = entry.key
            local pageDef = WA.Host:FindPage(key)
            local label = (pageDef and (pageDef.label or pageDef.title)) or entry.label or key
            local subtitle = (pageDef and pageDef.subtitle) or ""
            local lines = {}
            -- Large library pages set searchTitleOnly so their full pages are
            -- not rendered during a settings search.
            if not (pageDef and pageDef.searchTitleOnly) then
                local page = CreateFrame("Frame", nil, self.searchTrash)
                page:SetSize(CONTENT_W, 10)
                page:Hide()
                local savedJournal = WA.BossInfo and WA.BossInfo.journal
                local savedJournalHome = WA.BossInfo and WA.BossInfo.journalHome
                local savedLootBrowser = WA.BossInfo and WA.BossInfo.lootBrowser
                if key == "boss-journal" and WA.BossInfo then WA.BossInfo.journal = nil; WA.BossInfo.journalHome = nil end
                if key == "boss-loot" and WA.BossInfo then WA.BossInfo.lootBrowser = nil end
                W._capture = lines
                local ok, err = pcall(function()
                    if key == "overview" then
                        self:RenderHome(page)
                    elseif key == "profiles" then
                        self:RenderProfiles(page)
                    elseif key == "about" then
                        self:RenderAbout(page)
                    elseif pageDef and pageDef.render then
                        pageDef.render(page, CONTENT_W)
                    end
                end)
                W._capture = nil
                if key == "boss-journal" and WA.BossInfo then WA.BossInfo.journal = savedJournal; WA.BossInfo.journalHome = savedJournalHome end
                if key == "boss-loot" and WA.BossInfo then WA.BossInfo.lootBrowser = savedLootBrowser end
                if not ok then
                    self.searchScanErrors = self.searchScanErrors or {}
                    self.searchScanErrors[#self.searchScanErrors + 1] = tostring(key) .. ": " .. tostring(err)
                end
                page:Hide()
            end
            if label and label ~= "" then lines[#lines + 1] = label end
            if subtitle and subtitle ~= "" then lines[#lines + 1] = subtitle end
            local seen, clean = {}, {}
            for _, text in ipairs(lines) do
                local line = tostring(text)
                line = line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                line = line:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
                local k = line:lower()
                if #line >= 2 and not seen[k] then
                    seen[k] = true
                    clean[#clean + 1] = line
                end
            end
            index[#index + 1] = {
                key = key, label = label, subtitle = subtitle,
                lines = clean,
                titleHay = (tostring(label) .. " " .. tostring(subtitle)):lower(),
            }
        end
    end
    return index
end

function Options:RunSearch(query)
    query = tostring(query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if query == "" then return {} end
    local index = self:EnsureSearchIndex()
    local words = {}
    for w in query:gmatch("%S+") do words[#words + 1] = w end
    local results = {}
    for _, p in ipairs(index) do
        local score = 0
        local allTitle = true
        for _, w in ipairs(words) do
            if not p.titleHay:find(w, 1, true) then allTitle = false; break end
        end
        if allTitle then score = score + 100 end
        local matched, snippet, target = 0, nil, nil
        for _, line in ipairs(p.lines) do
            local ll = line:lower()
            local hit = true
            for _, w in ipairs(words) do
                if not ll:find(w, 1, true) then hit = false; break end
            end
            if hit then
                matched = matched + 1
                if not snippet then snippet = line; target = line end
            end
        end
        if matched > 0 then score = score + 10 + math.min(matched, 20) end
        if score > 0 then
            if not snippet then
                target = p.subtitle ~= "" and p.subtitle or p.label
                snippet = target
            end
            if #snippet > 76 then snippet = snippet:sub(1, 73) .. "..." end
            results[#results + 1] = { key = p.key, label = p.label, snippet = snippet, target = target, score = score }
        end
    end
    table.sort(results, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return tostring(a.label) < tostring(b.label)
    end)
    return results
end

local function MakeResultRow(panel)
    local row = CreateFrame("Button", nil, panel)
    row:SetSize(414, 42)
    local hover = row:CreateTexture(nil, "BACKGROUND")
    hover:SetAllPoints(row)
    hover:SetTexture(M.pillSoft)
    W.Slice(hover, 10)
    hover:SetAlpha(0)
    local title = W.FS(row, "bodySemi", 13, C.text, "")
    title:SetPoint("TOPLEFT", 12, -5)
    local snip = W.FS(row, "body", 11, C.dim, "")
    snip:SetPoint("BOTTOMLEFT", 12, 5)
    snip:SetWidth(392)
    snip:SetWordWrap(false)
    row:SetScript("OnEnter", function() hover:SetAlpha(1) end)
    row:SetScript("OnLeave", function() hover:SetAlpha(0) end)
    row.title, row.snip = title, snip
    return row
end

function Options:EnsureSearchPanel()
    if self.searchPanel then return self.searchPanel end
    local p = CreateFrame("Frame", nil, self.frame)
    p:SetSize(430, 60)
    p:SetFrameLevel((self.frame:GetFrameLevel() or 1) + 45)
    p:SetPoint("TOPLEFT", self.searchBox, "BOTTOMLEFT", 0, -4)
    local bg = p:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(p)
    bg:SetTexture(M.card)
    W.Slice(bg, 12)
    p:EnableMouse(true)
    p.rows = {}
    p:Hide()
    self.searchPanel = p
    return p
end

function Options:HideSearchResults()
    if self.searchPanel then self.searchPanel:Hide() end
end

function Options:ShowSearchResults(results, query)
    local panel = self:EnsureSearchPanel()
    local shown = math.min(#(results or {}), 8)
    if shown == 0 then
        local row = panel.rows[1]
        if not row then row = MakeResultRow(panel); panel.rows[1] = row end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 8, -8)
        row.title:SetText("No matches")
        row.title:SetTextColor(W.Color(C.dim))
        row.snip:SetText("Nothing found for \"" .. tostring(query or "") .. "\". Try cooldown, circle, berserk or consumed.")
        row.result = nil
        row:SetScript("OnClick", nil)
        row:Show()
        for i = 2, #panel.rows do panel.rows[i]:Hide() end
        panel:SetSize(430, 60)
    else
        for i = 1, shown do
            local res = results[i]
            local row = panel.rows[i]
            if not row then row = MakeResultRow(panel); panel.rows[i] = row end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 44)
            row.title:SetText(res.label)
            row.title:SetTextColor(W.Color(C.text))
            row.snip:SetText(res.snippet or "")
            row.result = res
            row:SetScript("OnClick", function() Options:OpenSearchResult(res) end)
            row:Show()
        end
        for i = shown + 1, #panel.rows do panel.rows[i]:Hide() end
        panel:SetSize(430, 16 + shown * 44)
    end
    panel:Show()
end

function Options:OnSearchText(text)
    text = tostring(text or "")
    self.searchQuery = text
    if self.searchPlaceholder then SetRegionShown(self.searchPlaceholder, text == "") end
    if text:match("^%s*$") then
        self.searchResults = nil
        self:HideSearchResults()
        return
    end
    local results = self:RunSearch(text)
    self.searchResults = results
    self:ShowSearchResults(results, text)
end

local function NormalizeSearchText(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("||", "|")
    text = text:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return text:lower()
end

local function CollectFontStrings(frame, out, depth)
    out = out or {}
    depth = depth or 0
    if not frame or depth > 8 then return out end
    if frame.GetRegions then
        -- WoW returns regions and children as multiple values, not one table.
        local ok, regions = pcall(function() return { frame:GetRegions() } end)
        if ok and type(regions) == "table" then
            for _, region in ipairs(regions) do
                if region and region.GetText and region.GetObjectType then
                    local okT, objType = pcall(region.GetObjectType, region)
                    if okT and objType == "FontString" then out[#out + 1] = region end
                end
            end
        end
    end
    if frame.GetChildren then
        local okC, children = pcall(function() return { frame:GetChildren() } end)
        if okC and type(children) == "table" then
            for _, child in ipairs(children) do CollectFontStrings(child, out, depth + 1) end
        end
    end
    return out
end

function Options:ShowSearchGlow(fs)
    if not fs then return end
    if self.searchGlow then
        self.searchGlow:Hide()
        self.searchGlow:SetScript("OnUpdate", nil)
        self.searchGlow = nil
    end
    local parent = fs.GetParent and fs:GetParent() or nil
    local useParent = false
    if parent and parent ~= self.pageFrame and parent.GetWidth and parent.GetHeight then
        local okW, pw = pcall(parent.GetWidth, parent)
        local okH, ph = pcall(parent.GetHeight, parent)
        pw = okW and U.Number(pw) or nil
        ph = okH and U.Number(ph) or nil
        if pw and ph and pw >= 200 and pw <= 820 and ph >= 24 and ph <= 96 then useParent = true end
    end
    local holder = useParent and parent or self.pageFrame
    if not holder then return end
    local hl = CreateFrame("Frame", nil, holder)
    if hl.SetIgnoreParentAlpha then pcall(hl.SetIgnoreParentAlpha, hl, true) end
    hl:EnableMouse(false)
    if hl.SetFrameLevel then
        local okL, lvl = pcall(holder.GetFrameLevel, holder)
        pcall(hl.SetFrameLevel, hl, (okL and U.Number(lvl) or 1) + 6)
    end
    if useParent then
        hl:SetPoint("TOPLEFT", parent, "TOPLEFT", 2, -2)
        hl:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -2, 2)
    else
        local okW, sw = pcall(fs.GetStringWidth, fs)
        local okH, sh = pcall(fs.GetHeight, fs)
        sw = okW and U.Number(sw) or nil
        sh = okH and U.Number(sh) or nil
        hl:SetPoint("TOPLEFT", fs, "TOPLEFT", -12, 8)
        hl:SetSize(math.min(760, math.max(280, (sw or 320) + 44)), math.max(34, (sh or 14) + 18))
    end
    local fill = hl:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints(hl)
    fill:SetTexture(M.pillSoft)
    W.Slice(fill, 12)
    fill:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.20)
    local glow = hl:CreateTexture(nil, "ARTWORK")
    glow:SetPoint("TOPLEFT", hl, "TOPLEFT", -10, 10)
    glow:SetPoint("BOTTOMRIGHT", hl, "BOTTOMRIGHT", 10, -10)
    glow:SetTexture(M.glow)
    if glow.SetBlendMode then glow:SetBlendMode("ADD") end
    local borders = {}
    for i = 1, 4 do
        local line = hl:CreateTexture(nil, "OVERLAY")
        line:SetTexture(M.white)
        line:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.95)
        borders[i] = line
    end
    borders[1]:SetPoint("TOPLEFT", hl, "TOPLEFT", 0, 0); borders[1]:SetPoint("TOPRIGHT", hl, "TOPRIGHT", 0, 0); borders[1]:SetHeight(2)
    borders[2]:SetPoint("BOTTOMLEFT", hl, "BOTTOMLEFT", 0, 0); borders[2]:SetPoint("BOTTOMRIGHT", hl, "BOTTOMRIGHT", 0, 0); borders[2]:SetHeight(2)
    borders[3]:SetPoint("TOPLEFT", hl, "TOPLEFT", 0, 0); borders[3]:SetPoint("BOTTOMLEFT", hl, "BOTTOMLEFT", 0, 0); borders[3]:SetWidth(2)
    borders[4]:SetPoint("TOPRIGHT", hl, "TOPRIGHT", 0, 0); borders[4]:SetPoint("BOTTOMRIGHT", hl, "BOTTOMRIGHT", 0, 0); borders[4]:SetWidth(2)
    hl._t = 0
    hl:SetAlpha(0)
    hl:SetScript("OnUpdate", function(selfFrame, elapsed)
        selfFrame._t = (selfFrame._t or 0) + (elapsed or 0)
        local t = selfFrame._t
        local total = 1.9
        local a
        if t < 0.15 then a = t / 0.15
        elseif t > total - 0.45 then a = math.max(0, (total - t) / 0.45)
        else a = 1 end
        local pulse = 0.85 + 0.15 * math.sin(t * 12)
        selfFrame:SetAlpha(a)
        glow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.55 * pulse)
        if t >= total then
            selfFrame:Hide()
            selfFrame:SetScript("OnUpdate", nil)
            if Options.searchGlow == selfFrame then Options.searchGlow = nil end
        end
    end)
    self.searchGlow = hl
end

-- Scroll the matched setting into view and flash a 1.9 second glow around it.
function Options:FocusSearchResult(res)
    if not res or not self.pageFrame or not self.scroll then return end
    local want = NormalizeSearchText(res.target or res.snippet or res.label)
    local fonts = CollectFontStrings(self.pageFrame)
    local found, partial
    if want ~= "" then
        for _, fs in ipairs(fonts) do
            local okT, txt = pcall(fs.GetText, fs)
            local norm = okT and NormalizeSearchText(txt) or ""
            if norm == want then found = fs; break end
            if not partial and #norm > 3 and (norm:find(want, 1, true) or want:find(norm, 1, true)) then partial = fs end
        end
    end
    local fs = found or partial or self.title
    if not fs then return end
    local contentTop, fsTop
    if self.content and self.content.GetTop then local ok, v = pcall(self.content.GetTop, self.content); contentTop = ok and U.Number(v) or nil end
    if fs.GetTop then local ok, v = pcall(fs.GetTop, fs); fsTop = ok and U.Number(v) or nil end
    local okH, vh = pcall(self.scroll.GetHeight, self.scroll)
    local viewH = okH and U.Number(vh) or 400
    local maxS = self.maxScroll or 0
    local targetScroll = 0
    if contentTop and fsTop then
        local offset = contentTop - fsTop
        targetScroll = offset - viewH * 0.32
        if targetScroll < 0 then targetScroll = 0 end
        if targetScroll > maxS then targetScroll = maxS end
    end
    if self.scroll.SetVerticalScroll then pcall(self.scroll.SetVerticalScroll, self.scroll, targetScroll) end
    self:UpdateScrollbar()
    self:ShowSearchGlow(fs)
end

function Options:OpenSearchResult(target)
    local res = target
    if type(target) == "number" then res = self.searchResults and self.searchResults[target] end
    if not res or not res.key then return false end
    if self.searchBox then self.searchBox:SetText("") end
    self.searchQuery = ""
    self.searchResults = nil
    if self.searchPlaceholder then SetRegionShown(self.searchPlaceholder, true) end
    self:HideSearchResults()
    if res.key == "boss-journal" and WA.BossInfo then WA.BossInfo.journal = nil end
    if res.key == "boss-loot" and WA.BossInfo then WA.BossInfo.lootBrowser = nil end
    self:ShowPage(res.key, 0)
    self:FocusSearchResult(res)
    return true
end

function Options:ClearSearch()
    if self.searchBox then
        self.searchBox:SetText("")
        if self.searchBox.ClearFocus then self.searchBox:ClearFocus() end
    end
    self.searchQuery = ""
    self.searchResults = nil
    if self.searchPlaceholder then SetRegionShown(self.searchPlaceholder, true) end
    self:HideSearchResults()
end

-- Page switching -------------------------------------------------------------
local function HideChildren(parent)
    for _, child in ipairs({ parent:GetChildren() }) do
        if child and child.Hide then child:Hide() end
    end
end

function Options:Open(pageKey)
    local frame = self:Create()
    self:BuildNav()
    self:ClearSearch()
    frame:Show()
    self:ClampWindow()
    self:ShowPage(pageKey or self.currentPage or WA.db.global.lastPage or "overview")
    if WA.Click then WA.Click:RefreshClickState() end
end

function Options:Close()
    if self.frame then self.frame:Hide() end
end

function Options:Toggle()
    if self:IsOpen() then self:Close() else self:Open() end
end

function Options:IsOpen()
    return self.frame ~= nil and self.frame:IsShown()
end

function Options:SetHeader(title, subtitle, chipText, chipColor)
    self.title:SetText(title or "")
    self.subtitle:SetText(subtitle or "")
    if chipText and chipText ~= "" then
        self.headerChip:Show()
        self.headerChip.label:SetText(chipText)
        self.headerChip.label:SetTextColor(unpackColor(chipColor or C.accent))
    else
        self.headerChip:Hide()
    end
end

-- Full-area pages (the BiS Manager, Codex and Dungeon Journal) fill the content area
-- inside this one WildAuras window instead of opening a separate window.
function Options:EnsureEmbed()
    if self.embed then return self.embed end
    if not self.frame then return nil end
    local e = CreateFrame("Frame", nil, self.frame)
    e:SetPoint("TOPLEFT", SIDEBAR_W + 22, -HEADER_H - 6)
    e:SetPoint("BOTTOMRIGHT", -44, 18)
    e:Hide()
    self.embed = e
    self.embedHosts = {}
    return e
end

function Options:ShowPage(key, keepScrollY)
    if not self.frame then return end
    local entries = WA.Host:GetNavEntries()
    local exists = false
    for _, e in ipairs(entries) do
        if e.kind == "item" and e.key == key then exists = true; break end
    end
    if not exists then key = "overview" end
    if self.searchGlow then
        self.searchGlow:Hide()
        self.searchGlow:SetScript("OnUpdate", nil)
        self.searchGlow = nil
    end
    self:ClampWindow()
    self.currentPage = key
    WA.db.global.lastPage = key
    self:UpdateNavActive()
    if self.closeBtn and self.frame then
        self.closeBtn:SetFrameLevel((self.frame:GetFrameLevel() or 1) + 80)
        if self.closeBtn.Raise then self.closeBtn:Raise() end
    end

    self:HideSearchResults()
    HideChildren(self.content)
    self:EnsureEmbed()
    local fullDef, fullMod = WA.Host:FindPage(key)
    if fullDef and fullDef.build and not fullDef.render then
        self:SetHeader(fullDef.title or fullDef.label, fullDef.subtitle or "", fullMod and fullMod.title and fullMod.title:upper() or nil, C.accent)
        self.scroll:Hide()
        self.embed:Show()
        local host = self.embedHosts[key]
        if not host then
            host = CreateFrame("Frame", nil, self.embed)
            if fullDef.lift then
                host:SetPoint("TOPLEFT", self.embed, "TOPLEFT", 0, fullDef.lift)
                host:SetPoint("BOTTOMRIGHT", self.embed, "BOTTOMRIGHT", 0, 0)
            else
                host:SetAllPoints(self.embed)
            end
            -- Build the page while its host is hidden, then show it. The pages refresh on their
            -- first OnShow, so they fill in on the first click instead of needing a second visit.
            host:Hide()
            self.embedHosts[key] = host
            local ok, err = pcall(fullDef.build, host)
            if not ok then WA:Print("Could not open " .. tostring(fullDef.title or fullDef.label) .. ": " .. tostring(err)) end
        end
        for k, h in pairs(self.embedHosts) do
            local show = k == key
            if show then h:Show() else h:Hide() end
        end
        self.pageFrame = host
        self:UpdateScrollbar()
        return
    end
    if self.embed then self.embed:Hide() end
    self.scroll:Show()
    local page = CreateFrame("Frame", nil, self.content)
    page:SetPoint("TOPLEFT", 0, 0)
    page:SetSize(CONTENT_W, 10)
    page:EnableMouse(true)
    page:SetScript("OnMouseWheel", function(_, delta) self:ScrollBy(-delta * SCROLL_STEP) end)
    page:Hide()
    self.pageFrame = page

    local height
    if key == "overview" then
        self:SetHeader("Overview", "Your class HUD packs and quick actions.", nil)
        height = self:RenderHome(page)
    elseif key == "profiles" then
        self:SetHeader("Profiles", "Saved settings per character, plus import and export.", nil)
        height = self:RenderProfiles(page)
    elseif key == "about" then
        self:SetHeader("About WildAuras", "Native class HUD packs for World of Warcraft: Forever.", nil)
        height = self:RenderAbout(page)
    else
        local pageDef, mod = WA.Host:FindPage(key)
        if pageDef then
            self:SetHeader(pageDef.title or pageDef.label, pageDef.subtitle or "", mod and mod.title and mod.title:upper() or nil, C.accent)
            height = pageDef.render(page, CONTENT_W) or 400
        else
            height = 100
        end
    end
    page:Show()
    height = math.max(height + 16, self.scroll:GetHeight() or 400)
    page:SetSize(CONTENT_W, height)
    self.content:SetHeight(height)
    self:UpdateScrollbar()
    local yScroll = tonumber(keepScrollY) or 0
    local maxS = self.maxScroll or 0
    if yScroll > maxS then yScroll = maxS end
    if yScroll < 0 then yScroll = 0 end
    self.scroll:SetVerticalScroll(yScroll)
    self:UpdateScrollbar()
end

function Options:RefreshPage()
    if self:IsOpen() and self.currentPage then
        local keep = self.scroll and self.scroll:GetVerticalScroll() or 0
        self:ShowPage(self.currentPage, keep)
    end
end

-- Shared page building helpers ----------------------------------------------
function Options:Heading(page, y, kicker, title, desc, width)
    width = width or CONTENT_W
    local yStart = y
    if kicker and kicker ~= "" then
        local k = W.FS(page, "bodySemi", 10, C.accent, string.upper(kicker))
        k:SetPoint("TOPLEFT", 2, -y)
        y = y + 18
    end
    local t = W.FS(page, "displaySemi", 19, C.text, title or "")
    t:SetPoint("TOPLEFT", 0, -y)
    y = y + 26
    if desc and desc ~= "" then
        local d = W.FS(page, "body", 12.5, C.dim, desc)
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

function Options:MakeCard(page, y, height, texture, width)
    local f = W.Panel(page, { texture = texture or M.card, margin = 14 })
    f:SetPoint("TOPLEFT", 0, -y)
    f:SetSize(width or CONTENT_W, height)
    return f
end

-- Home page ------------------------------------------------------------------
function Options:RenderHome(page)
    local mod = WA.Host:GetModule()
    local y = 2
    local data = mod and mod.GetSummary and mod:GetSummary() or {}

    -- Hero card
    local hero = self:MakeCard(page, y, 190, M.cardHero)
    local emblem = hero:CreateTexture(nil, "ARTWORK")
    emblem:SetTexture(data.icon or M.hunter)
    emblem:SetSize(104, 104)
    emblem:SetPoint("LEFT", 26, 0)
    local glow = hero:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture(M.glow)
    glow:SetSize(190, 190)
    glow:SetPoint("CENTER", emblem, "CENTER", 0, 0)
    glow:SetVertexColor(0.31, 0.71, 1, 0.35)
    local title = W.FS(hero, "display", 36, C.white, data.title or "HUNTER")
    title:SetPoint("TOPLEFT", 150, -26)
    local pack = W.FS(hero, "bodySemi", 12, C.accent, data.pack or "Class preset class pack")
    pack:SetPoint("TOPLEFT", 152, -68)
    local desc = W.FS(hero, "body", 13, C.dim, data.description or "")
    desc:SetPoint("TOPLEFT", 152, -92)
    desc:SetWidth(470)
    desc:SetWordWrap(true)
    desc:SetJustifyH("LEFT")
    local statusBadge = W.Badge(hero, (mod and mod.enabled) and "Active" or "Standby", (mod and mod.enabled) and C.green or C.gold, { size = 11, height = 24 })
    statusBadge:SetPoint("TOPRIGHT", -20, -22)
    local chipTexts = { data.slotSummary or "Live tracking", "Native runtime", "Class preset content" }
    local prevChip
    for i, text in ipairs(chipTexts) do
        local chip = W.Badge(hero, text, i == 1 and C.accent or C.dim, { size = 10, height = 22 })
        W.SetColor(chip.bg, { 1, 1, 1 }, 0.55)
        if prevChip then
            chip:SetPoint("LEFT", prevChip, "RIGHT", 8, 0)
        else
            chip:SetPoint("BOTTOMLEFT", 152, 20)
        end
        prevChip = chip
    end
    y = y + 190 + 16

    -- Quick cards row
    local cardW = 256
    local gap = 16
    local cardH = 214

    -- Card 1: Class module
    local c1 = self:MakeCard(page, y, cardH, M.card, cardW)
    c1:SetPoint("TOPLEFT", 0, -y)
    local ic1 = c1:CreateTexture(nil, "ARTWORK")
    ic1:SetTexture(WA.Icons["class"])
    ic1:SetSize(22, 22)
    ic1:SetPoint("TOPLEFT", 18, -18)
    W.SetColor(ic1, C.accent)
    local t1 = W.FS(c1, "displaySemi", 17, C.text, "Class HUD")
    t1:SetPoint("TOPLEFT", 48, -18)
    local d1 = W.FS(c1, "body", 12, C.dim, "Class abilities, aspects, resource, cast bar and auras on the WildAuras runtime.")
    d1:SetPoint("TOPLEFT", 18, -52)
    d1:SetWidth(cardW - 36)
    d1:SetWordWrap(true)
    local line1 = W.FS(c1, "body", 11.5, C.faint, "Spec: " .. (data.spec or "—") .. "\nSlots: " .. (data.slots or "—") .. "\nContent: " .. (data.packShort or "Class preset"))
    line1:SetPoint("TOPLEFT", 18, -112)
    line1:SetSpacing(4)
    local b1 = W.Button(c1, "Open class HUD", { height = 32, fontSize = 12, width = cardW - 36, onClick = function()
        Options:ShowPage("class-overview")
    end })
    b1:SetPoint("BOTTOM", 0, 14)

    -- Card 2: Click to cast
    local c2 = self:MakeCard(page, y, cardH, M.card, cardW)
    c2:SetPoint("TOPLEFT", cardW + gap, -y)
    local ic2 = c2:CreateTexture(nil, "ARTWORK")
    ic2:SetTexture(WA.Icons.click)
    ic2:SetSize(22, 22)
    ic2:SetPoint("TOPLEFT", 18, -18)
    W.SetColor(ic2, WA:ClickEnabled() and C.accent or C.dim)
    local t2 = W.FS(c2, "displaySemi", 17, C.text, "Click to Cast")
    t2:SetPoint("TOPLEFT", 48, -18)
    local badge2 = W.Badge(c2, WA:ClickEnabled() and "On" or "Off", WA:ClickEnabled() and C.green or C.gold, { size = 10, height = 20 })
    badge2:SetPoint("TOPRIGHT", -16, -20)
    local d2 = W.FS(c2, "body", 12, C.dim, "Cast abilities by clicking their HUD icons. Off by default and safe in combat.")
    d2:SetPoint("TOPLEFT", 18, -52)
    d2:SetWidth(cardW - 36)
    d2:SetWordWrap(true)
    local sw2 = W.Toggle(c2, { on = WA:ClickEnabled(), width = 62, height = 30, onChange = function(on)
        WA:SetClickEnabled(on)
        badge2.label:SetText(on and "ON" or "OFF")
        badge2.label:SetTextColor(W.Color(on and C.green or C.gold))
        W.SetColor(ic2, on and C.accent or C.dim)
    end, tip = "Click to cast", tipDesc = "Enable clickable icon overlays on the Hunter HUD." })
    sw2:SetPoint("BOTTOMLEFT", 18, 22)
    local hint2 = W.FS(c2, "body", 11, C.dim, "Per-bar switches inside")
    hint2:SetPoint("LEFT", sw2, "RIGHT", 8, 0)
    local b2 = W.Button(c2, "Open click settings", { height = 30, fontSize = 12, width = cardW - 36, onClick = function()
        Options:ShowPage("class-click")
    end })
    b2:SetPoint("BOTTOM", 0, 54)

    -- Card 3: Layout
    local c3 = self:MakeCard(page, y, cardH, M.card, cardW)
    c3:SetPoint("TOPLEFT", (cardW + gap) * 2, -y)
    local ic3 = c3:CreateTexture(nil, "ARTWORK")
    ic3:SetTexture(WA.Icons.layout)
    ic3:SetSize(22, 22)
    ic3:SetPoint("TOPLEFT", 18, -18)
    W.SetColor(ic3, C.accent)
    local t3 = W.FS(c3, "displaySemi", 17, C.text, "Layout & Anchors")
    t3:SetPoint("TOPLEFT", 48, -18)
    local d3 = W.FS(c3, "body", 12, C.dim, "Move bars and buffs with on-screen anchor boxes. Scale everything at once.")
    d3:SetPoint("TOPLEFT", 18, -52)
    d3:SetWidth(cardW - 36)
    d3:SetWordWrap(true)
    local edit3 = W.Button(c3, "Edit layout", { height = 30, fontSize = 12, width = cardW - 36, icon = WA.Icons.edit, onClick = function()
        WA:StartEditMode()
    end })
    edit3:SetPoint("BOTTOM", 0, 48)
    local test3
    test3 = W.Button(c3, (WA.profile.hud.test and "Stop test mode" or "Preview (test mode)"), { height = 30, fontSize = 12, width = cardW - 36, icon = WA.Icons.play, onClick = function()
        local on = not WA.profile.hud.test
        WA:SetTest(on)
        test3:SetButtonText(on and "Stop test mode" or "Preview (test mode)")
    end })
    test3:SetPoint("BOTTOM", 0, 14)

    y = y + cardH + 18

    -- Commands card
    local cmd = self:MakeCard(page, y, 128, M.cardSoft)
    local ct = W.FS(cmd, "displaySemi", 16, C.text, "Slash Commands")
    ct:SetPoint("TOPLEFT", 18, -14)
    local cd = W.FS(cmd, "body", 11.5, C.dim, "Everything is reachable from chat too.")
    cd:SetPoint("LEFT", ct, "RIGHT", 12, 0)
    local commands = {
        { "/wa", "Open or close this window" },
        { "/wa edit", "Move your HUD anchors" },
        { "/wa click on|off", "Toggle click-to-cast" },
        { "/wa test", "Preview every tracker" },
    }
    local slotPos = {
        { x = 18, y = -50, dx = 176 },
        { x = 440, y = -50, dx = 604 },
        { x = 18, y = -88, dx = 176 },
        { x = 440, y = -88, dx = 604 },
    }
    for i, item in ipairs(commands) do
        local p = slotPos[i]
        local code = W.Pill(cmd, { soft = true })
        code:SetSize(150, 30)
        code:SetPoint("TOPLEFT", p.x, p.y)
        local label = W.FS(code, "bodySemi", 11.5, C.accent, item[1])
        label:SetPoint("CENTER")
        local desc = W.FS(cmd, "body", 11.5, C.dim, item[2])
        desc:SetPoint("TOPLEFT", p.dx, p.y - 6)
    end
    y = y + 128
    return y
end

-- Profiles page --------------------------------------------------------------
function Options:RenderProfiles(page)
    local y = 2
    local profileKey = WA:CurrentProfileKey()
    local ps = WA.ProfileShare
    local charInfo = WA:CurrentCharInfo()
    local specLine = charInfo.class and ((charInfo.specName or "Spec") .. " " .. (charInfo.className or charInfo.class)) or "Class and spec not ready yet"
    local card = self:MakeCard(page, y, 150)
    local t = W.FS(card, "displaySemi", 18, C.text, "Character profile")
    t:SetPoint("TOPLEFT", 18, -16)
    local d = W.FS(card, "body", 12.5, C.dim, "WildAuras stores your HUD settings per character. Positions, scale, visibility and click switches are all saved automatically. Use the import and export code below to copy settings to this character, your spec, your class or your whole account.")
    d:SetPoint("TOPLEFT", 18, -46)
    d:SetWidth(CONTENT_W - 40)
    d:SetWordWrap(true)
    local name = W.FS(card, "bodySemi", 13, C.accent, profileKey)
    name:SetPoint("TOPLEFT", 18, -88)
    local reset = W.Button(card, "Reset HUD to defaults", { danger = true, height = 32, fontSize = 12, icon = WA.Icons.reset, onClick = function()
        WA:ResetProfile()
        WA:Print("HUD settings reset to defaults for this character.")
        Options:ShowPage("profiles")
    end, tip = "Reset settings", tipDesc = "Restores anchor positions, scale, group visibility and click options for this character." })
    reset:SetPoint("RIGHT", -16, -84)
    y = y + 150 + 16

    if ps then
        y = self:Heading(page, y, "Share settings", "Import and export", "Export your current character settings as a WAS1 code, or export a layout as a WAL1 code that applies across all classes and new characters. Paste a code and pick a scope for settings import. Import replaces the settings of the selected scope. Class and spec scopes also become the starting settings for new characters. Layout codes change only layout keys.")

        local scopeCard = self:MakeCard(page, y, 118, M.card)
        local sl = W.FS(scopeCard, "bodySemi", 10, C.accent, "IMPORT TO")
        sl:SetPoint("TOPLEFT", 18, -14)
        local scopeDefs = { { key = "character", text = "Character" }, { key = "spec", text = "Spec" }, { key = "class", text = "Class" }, { key = "account", text = "Account" } }
        local bx = 18
        for _, def in ipairs(scopeDefs) do
            local active = ps.scope == def.key
            local btn = W.Button(scopeCard, def.text, { primary = active, height = 30, width = 108, fontSize = 12, onClick = function()
                ps.scope = def.key
                ps.confirmScope = nil
                ps.confirmCode = nil
                ps:SetStatus("", "info")
                Options:RefreshPage()
            end })
            btn:SetPoint("TOPLEFT", bx, -32)
            bx = bx + 116
        end
        local scopeInfo = ps:CurrentScopeInfo(ps.scope)
        local sd = W.FS(scopeCard, "body", 12, C.dim, scopeInfo.desc)
        sd:SetPoint("TOPLEFT", 18, -72)
        sd:SetWidth(CONTENT_W - 40)
        sd:SetWordWrap(true)
        y = y + 118 + 10

        local codeCard = self:MakeCard(page, y, 166, M.card)
        local box = CreateFrame("EditBox", nil, codeCard)
        box:SetSize(CONTENT_W - 36, 38)
        box:SetPoint("TOPLEFT", 18, -16)
        local bg = box:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(box)
        bg:SetTexture(M.pillSoft)
        W.Slice(bg, 10)
        -- Single-line EditBox: long codes scroll sideways and never cover the buttons below.
        if box.SetMultiLine then box:SetMultiLine(false) end
        if box.SetAutoFocus then box:SetAutoFocus(false) end
        if box.SetMaxLetters then box:SetMaxLetters(0) end
        if box.SetTextInsets then box:SetTextInsets(10, 10, 10, 10) end
        if box.SetTextColor then box:SetTextColor(0.91, 0.93, 0.97, 1) end
        if box.SetFont then
            local ok = pcall(box.SetFont, box, M.fonts.body, 11.5, "")
            if not ok and box.SetFontObject then box:SetFontObject(GameFontHighlight) end
        end
        if box.EnableMouse then box:EnableMouse(true) end
        if box.SetText then box:SetText(ps.code or "") end
        if box.SetScript then
            box:SetScript("OnEscapePressed", function(self) if self.ClearFocus then self:ClearFocus() end end)
            box:SetScript("OnTextChanged", function(self, userInput)
                if userInput then
                    ps.code = self:GetText() or ""
                    if ps.confirmCode and ps.confirmCode ~= ps.code then ps.confirmCode = nil end
                end
            end)
        end
        box:SetPoint("TOPLEFT", 18, -16)

        local exportBtn = W.Button(codeCard, "Export settings", { height = 32, fontSize = 12, width = 132, onClick = function()
            ps.confirmScope = nil
            ps.confirmCode = nil
            local code = ps:ExportCurrent()
            if code then
                if box.SetText then box:SetText(code) end
                if box.SetFocus then box:SetFocus() end
                if box.HighlightText then box:HighlightText() end
            end
            Options:RefreshPage()
        end, tip = "Export settings", tipDesc = "Puts this character's settings in the code box. Press Ctrl+A, then Ctrl+C, to copy the code." })
        exportBtn:SetPoint("TOPLEFT", 18, -64)

        local exportLayoutBtn = W.Button(codeCard, "Export layout", { height = 32, fontSize = 12, width = 122, onClick = function()
            ps.confirmScope = nil
            ps.confirmCode = nil
            local code = ps:ExportLayout()
            if code then
                if box.SetText then box:SetText(code) end
                if box.SetFocus then box:SetFocus() end
                if box.HighlightText then box:HighlightText() end
            end
            Options:RefreshPage()
        end, tip = "Export layout", tipDesc = "Puts this character's layout in the code box: anchors, scale, bar direction, group visibility, swing options and bar text. Paste it on any character and press Import settings. Layout codes apply to all characters and new characters without changing class settings." })
        exportLayoutBtn:SetPoint("LEFT", exportBtn, "RIGHT", 10, 0)

        local confirming = ps.confirmScope == ps.scope and ps.confirmCode ~= nil and ps.confirmCode == (ps.code or "")
        local importBtn = W.Button(codeCard, confirming and "Confirm import" or "Import settings", { primary = true, height = 32, fontSize = 12, width = 152, onClick = function()
            local code = box.GetText and box:GetText() or ps.code or ""
            ps.code = code
            local scope = ps.scope
            local info = ps:CurrentScopeInfo(scope)
            local trimmed = code:gsub("%s+", "")
            if trimmed == "" then
                ps.confirmScope = nil
                ps.confirmCode = nil
                ps:SetStatus("Paste a WildAuras settings code first.", "error")
                Options:RefreshPage()
                return
            end
            local isLayout = trimmed:sub(1, 5) == "WAL1."
            if not confirming then
                ps.confirmScope = scope
                ps.confirmCode = code
                if isLayout then
                    ps:SetStatus("Click Confirm import again to apply this layout to all characters (" .. tostring(ps:ScopeCount()) .. " saved characters) and new characters. Class settings stay unchanged.", "info")
                else
                    ps:SetStatus("Click Confirm import again to replace settings for " .. tostring(info.target) .. " (" .. tostring(info.count) .. (info.count == 1 and " character)." or " characters)."), "info")
                end
                Options:RefreshPage()
                return
            end
            ps.confirmScope = nil
            ps.confirmCode = nil
            local ok = ps:Import(code, scope)
            if not ok then Options:RefreshPage() end
        end, tip = "Import settings", tipDesc = "Applies the code to the selected scope. Layout codes apply to all characters and new characters. You must click twice to confirm." })
        importBtn:SetPoint("LEFT", exportLayoutBtn, "RIGHT", 10, 0)

        local clearBtn = W.Button(codeCard, "Clear", { height = 32, fontSize = 12, width = 76, onClick = function()
            ps.code = ""
            ps.confirmScope = nil
            ps.confirmCode = nil
            ps:SetStatus("", "info")
            Options:RefreshPage()
        end })
        clearBtn:SetPoint("LEFT", importBtn, "RIGHT", 10, 0)

        local statusText = ps.status or ""
        if statusText == "" then statusText = "Settings codes start with WAS1. Layout codes start with WAL1 and apply to all characters without changing class settings. The code box shows one line and scrolls sideways." end
        local status = W.FS(codeCard, "body", 11.5, ps.status ~= "" and (ps.statusKind == "error" and C.red or (ps.statusKind == "ok" and C.green or C.dim)) or C.faint, statusText)
        status:SetPoint("TOPLEFT", 18, -108)
        status:SetWidth(CONTENT_W - 40)
        status:SetWordWrap(true)
        status:SetJustifyH("LEFT")
        y = y + 166 + 16
    end

    y = self:Heading(page, y, "Saved data", "How it works")
    local lines = {
        { "Scope", "Per character (name and realm)." },
        { "Class and spec", specLine },
        { "Saved characters", tostring(ps and ps:ScopeCount() or 0) .. " on this account" },
        { "Stored in", "WTF/Account/<Account>/SavedVariables/WildAurasDB.lua" },
        { "Click-to-cast", WA:ClickEnabled() and "Enabled" or "Off (default)" },
        { "HUD scale", string.format("%.2fx", WA:GetScale()) },
    }
    local infoH = 30 + #lines * 27
    local infoCard = self:MakeCard(page, y, infoH, M.cardSoft)
    for i, row in ipairs(lines) do
        local k = W.FS(infoCard, "bodySemi", 12, C.dim, row[1])
        k:SetPoint("TOPLEFT", 18, -14 - (i - 1) * 27)
        local v = W.FS(infoCard, "body", 12.5, i == 5 and (WA:ClickEnabled() and C.green or C.gold) or C.text, row[2])
        v:SetPoint("TOPLEFT", 150, -14 - (i - 1) * 27)
    end
    return y + infoH
end

-- About page ----------------------------------------------------------------
function Options:RenderAbout(page)
    local y = 2
    local card = self:MakeCard(page, y, 582, M.card)
    local logo = card:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(M.logo)
    logo:SetSize(64, 64)
    logo:SetPoint("TOPLEFT", 24, -22)
    local t = W.FS(card, "display", 30, C.white, "WILD")
    t:SetPoint("TOPLEFT", 102, -24)
    local ta = W.FS(card, "display", 30, C.accent, "AURAS")
    ta:SetPoint("LEFT", t, "RIGHT", 6, 0)
    local v = W.FS(card, "bodySemi", 11, C.dim, "VERSION " .. WA.version .. "  ·  FOREVER 16001")
    v:SetPoint("TOPLEFT", 104, -60)
    local desc = W.FS(card, "body", 13, C.dim, "A native class HUD add-on for World of Warcraft: Forever. Your spec's cooldowns, buffs and procs live on one movable HUD, with optional click-to-cast. Hunter is the first class module; dungeon and raid modules come next.")
    desc:SetPoint("TOPLEFT", 24, -108)
    desc:SetWidth(CONTENT_W - 50)
    desc:SetWordWrap(true)
    desc:SetJustifyH("LEFT")

    local function section(title, body, yy)
        local st = W.FS(card, "displaySemi", 16, C.text, title)
        st:SetPoint("TOPLEFT", 24, -yy)
        local sb = W.FS(card, "body", 12.5, C.dim, body)
        sb:SetPoint("TOPLEFT", 24, -yy - 24)
        sb:SetWidth(CONTENT_W - 50)
        sb:SetWordWrap(true)
        sb:SetJustifyH("LEFT")
        return yy + 24 + (sb:GetHeight() or 18) + 20
    end
    y = section("Content", "Hunter preset lists abilities, aspects and buffs. Every class gets an editable generic spellbook preset. All code, layout and art in WildAuras are original, and WildAuras is an independent add-on.", 136)
    y = section("Runtime", "Icons update from live game events (auras, cooldowns, charges and spellbook changes) with shared throttled refreshes. Click-to-cast uses secure action buttons and is off by default. It re-arms automatically after combat, edit mode and settings changes.", y)
    y = section("Fonts", "Rajdhani and Barlow are bundled under the SIL Open Font License 1.1. All theme textures, the logo and the minimap icon are original WildAuras art.", y)
    y = section("Commands", "/wa opens this window. /wa edit toggles anchor edit mode. /wa click on|off toggles click-to-cast. /wa test previews all trackers for 15 seconds. /wa reset resets bars, HUD settings and the window. /wa debug prints spell and add-on button diagnostics.", y)
    return 582
end
