-- WildAuras - custom themed widget kit for the options window.
local _, WA = ...
local W = {}
WA.Widgets = W

local C = WA.Colors
local M = WA.Media

local function unpackColor(color, alpha)
    if type(color) == "table" then
        return color[1] or 1, color[2] or 1, color[3] or 1, alpha or color[4] or 1
    end
    return 1, 1, 1, alpha or 1
end

function W.Color(color, alpha)
    local r, g, b, a = unpackColor(color, alpha)
    return r, g, b, a
end

function W.SetColor(tex, color, alpha)
    local r, g, b, a = unpackColor(color, alpha)
    tex:SetVertexColor(r, g, b, a)
end

function W.Slice(tex, margin)
    if not tex then return end
    if tex.SetTextureSliceMargins then
        pcall(tex.SetTextureSliceMargins, tex, margin, margin, margin, margin)
        if tex.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
            pcall(tex.SetTextureSliceMode, tex, Enum.UITextureSliceMode.Stretch)
        end
    end
end

function W.FS(parent, font, size, color, text, flags)
    if W._capture and type(text) == "string" and text ~= "" then W._capture[#W._capture + 1] = text end
    local fs = parent:CreateFontString(nil, "OVERLAY")
    local ok = fs:SetFont(M.fonts[font] or M.fonts.body, size or 13, flags or "")
    if not ok then fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size or 13, flags or "") end
    local r, g, b, a = unpackColor(color or C.text)
    fs:SetTextColor(r, g, b, a)
    fs:SetShadowOffset(0, 0)
    fs:SetText(text or "")
    fs:SetJustifyH("LEFT")
    return fs
end

-- Panel with a 9-slice rounded background -----------------------------------
function W.Panel(parent, opts)
    opts = opts or {}
    local f = CreateFrame("Frame", nil, parent)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    local tex = opts.texture or M.card
    bg:SetTexture(tex)
    W.Slice(bg, opts.margin or 14)
    f.bg = bg
    return f
end

function W.SetPanelTexture(frame, tex, margin)
    frame.bg:SetTexture(tex)
    W.Slice(frame.bg, margin or 14)
end

function W.Divider(parent, alpha)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture(M.divider)
    t:SetSize(16, 2)
    t:SetVertexColor(1, 1, 1, alpha or 0.7)
    return t
end

-- Tooltips -------------------------------------------------------------------
function W.Tip(frame, title, desc)
    frame:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title or "", 0.95, 0.97, 1, true)
        if desc and desc ~= "" then
            GameTooltip:AddLine(desc, 0.62, 0.70, 0.80, true)
        end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

-- Button ---------------------------------------------------------------------
function W.Button(parent, text, opts)
    opts = opts or {}
    local btn = CreateFrame("Button", nil, parent)
    local h = opts.height or 36
    local fs = W.FS(btn, "bodySemi", opts.fontSize or 13, opts.primary and C.white or C.text, text)
    local iconSize = opts.icon and 16 or 0
    local textWidth = 0
    if fs.GetStringWidth then textWidth = fs:GetStringWidth() end
    local minW = opts.width or math.max(96, textWidth + 34 + (iconSize > 0 and (iconSize + 8) or 0))
    btn:SetSize(minW, h)
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(btn)
    local function normalTexture()
        if opts.danger then return M.btnDanger end
        if opts.primary then return M.btnPrimary end
        return M.btn
    end
    local function hoverTexture()
        if opts.primary then return M.btnPrimaryHover end
        return M.btnHover
    end
    bg:SetTexture(normalTexture())
    W.Slice(bg, 12)
    btn.bg = bg
    if opts.icon then
        local ic = btn:CreateTexture(nil, "ARTWORK")
        ic:SetTexture(opts.icon)
        ic:SetSize(iconSize, iconSize)
        ic:SetPoint("LEFT", 14, 0)
        W.SetColor(ic, opts.primary and C.white or C.accent)
        fs:SetPoint("LEFT", 14 + iconSize + 8, 0)
        btn.icon = ic
    else
        fs:SetPoint("CENTER", 0, 0)
    end
    btn.label = fs
    if opts.tip then W.Tip(btn, opts.tip, opts.tipDesc) end
    btn:SetScript("OnEnter", function(self)
        bg:SetTexture(hoverTexture())
        if opts.tip and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(opts.tip, 0.95, 0.97, 1, true)
            if opts.tipDesc then GameTooltip:AddLine(opts.tipDesc, 0.62, 0.70, 0.80, true) end
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function()
        bg:SetTexture(normalTexture())
        if opts.tip and GameTooltip then GameTooltip:Hide() end
    end)
    btn:SetScript("OnClick", function(self)
        if opts.onClick then opts.onClick(self) end
    end)
    function btn:SetButtonText(newText)
        self.label:SetText(newText or "")
        if not self.icon then self.label:SetPoint("CENTER", 0, 0) end
    end
    function btn:SetButtonEnabled(enabled)
        self:SetEnabled(enabled ~= false)
        self:SetAlpha(enabled == false and 0.45 or 1)
    end
    return btn
end

-- Toggle switch control ------------------------------------------------------
local function MakeSwitch(ctl, width, height)
    local scale = math.min(width / 84, height / 40)
    local track = ctl:CreateTexture(nil, "ARTWORK")
    track:SetTexture(M.switchOff)
    track:SetSize(84 * scale, 40 * scale)
    track:SetPoint("RIGHT", ctl, "RIGHT", 0, 0)
    local knob = ctl:CreateTexture(nil, "OVERLAY")
    knob:SetTexture(M.knob)
    knob:SetSize(32 * scale, 32 * scale)
    local pad = 4 * scale
    local leftX = pad
    local rightX = 84 * scale - pad - 32 * scale
    knob:SetPoint("LEFT", track, "LEFT", leftX, 0)
    ctl.track, ctl.knob = track, knob
    ctl.knobX = leftX
    ctl.knobTarget = leftX
    ctl._knobOff, ctl._knobOn = leftX, rightX
    ctl:SetScript("OnUpdate", function(self, elapsed)
        if not self._animating then return end
        local diff = self.knobTarget - self.knobX
        local step = elapsed * 260
        if math.abs(diff) <= step then
            self.knobX = self.knobTarget
            self._animating = false
        else
            self.knobX = self.knobX + (diff > 0 and step or -step)
        end
        knob:ClearAllPoints()
        knob:SetPoint("LEFT", self.track, "LEFT", self.knobX, 0)
    end)
end

function W.Toggle(parent, opts)
    opts = opts or {}
    local ctl = CreateFrame("Button", nil, parent)
    ctl:SetSize(opts.width or 64, opts.height or 30)
    ctl:EnableMouse(true)
    MakeSwitch(ctl, opts.width or 64, opts.height or 30)
    ctl._on = opts.on == true
    ctl._enabled = true
    local function apply(instant)
        ctl.track:SetTexture(ctl._on and M.switchOn or M.switchOff)
        ctl.knobTarget = ctl._on and ctl._knobOn or ctl._knobOff
        if instant then
            ctl._animating = false
            ctl.knobX = ctl.knobTarget
            ctl.knob:ClearAllPoints()
            ctl.knob:SetPoint("LEFT", ctl.track, "LEFT", ctl.knobX, 0)
        else
            ctl._animating = true
        end
    end
    apply(true)
    function ctl:SetOn(on, silent, instant)
        on = on == true
        if self._on == on then return end
        self._on = on
        apply(instant)
        if not silent and opts.onChange then opts.onChange(on) end
    end
    function ctl:IsOn() return self._on end
    function ctl:SetEnabled(enabled)
        self._enabled = enabled ~= false
        self:SetAlpha(self._enabled and 1 or 0.45)
        self:EnableMouse(self._enabled)
        if not self._enabled then return end
    end
    ctl:SetScript("OnClick", function(self)
        if not self._enabled then return end
        self:SetOn(not self._on)
    end)
    if opts.tip then W.Tip(ctl, opts.tip, opts.tipDesc) end
    return ctl
end

-- Toggle row -----------------------------------------------------------------
function W.ToggleRow(parent, opts)
    opts = opts or {}
    local row = CreateFrame("Button", nil, parent)
    local h = opts.height or 64
    row:SetSize(opts.width or 760, h)
    row:RegisterForClicks("LeftButtonUp")
    local hover = row:CreateTexture(nil, "BACKGROUND")
    hover:SetAllPoints(row)
    hover:SetTexture(M.pillSoft)
    W.Slice(hover, 12)
    hover:SetAlpha(0)
    local title = W.FS(row, "bodySemi", opts.titleSize or 14, C.text, opts.title or "")
    title:SetPoint("TOPLEFT", 18, -12)
    local desc = W.FS(row, "body", 12, C.dim, opts.desc or "")
    desc:SetPoint("TOPLEFT", 18, -31)
    desc:SetWidth((opts.width or 760) - 122)
    desc:SetWordWrap(true)
    desc:SetJustifyH("LEFT")
    local switch = W.Toggle(row, { on = opts.on == true, width = 62, height = 30, onChange = function(on)
        if opts.onChange then opts.onChange(on) end
    end })
    switch:SetPoint("RIGHT", -16, 0)
    row.switch, row.title, row.desc, row.hover = switch, title, desc, hover
    row:SetScript("OnEnter", function()
        hover:SetAlpha(1)
        if opts.tip and GameTooltip then
            GameTooltip:SetOwner(row, "ANCHOR_TOP")
            GameTooltip:AddLine(opts.tip, 0.95, 0.97, 1, true)
            if opts.tipDesc then GameTooltip:AddLine(opts.tipDesc, 0.62, 0.70, 0.80, true) end
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function()
        hover:SetAlpha(0)
        if opts.tip and GameTooltip then GameTooltip:Hide() end
    end)
    row:SetScript("OnClick", function()
        if row._disabled then return end
        switch:SetOn(not switch:IsOn())
    end)
    function row:SetOn(on, silent)
        switch:SetOn(on, silent, true)
    end
    function row:IsOn() return switch:IsOn() end
    function row:SetEnabled(enabled)
        row._disabled = enabled == false
        row:SetAlpha(row._disabled and 0.45 or 1)
        switch:EnableMouse(not row._disabled)
    end
    function row:SetDescription(text)
        desc:SetText(text or "")
    end
    return row
end

-- Slider row -----------------------------------------------------------------
function W.SliderRow(parent, opts)
    opts = opts or {}
    local row = CreateFrame("Frame", nil, parent)
    local h = opts.height or 68
    row:SetSize(opts.width or 760, h)
    local hover = row:CreateTexture(nil, "BACKGROUND")
    hover:SetAllPoints(row)
    hover:SetTexture(M.pillSoft)
    W.Slice(hover, 12)
    hover:SetAlpha(0)
    local title = W.FS(row, "bodySemi", 14, C.text, opts.title or "")
    title:SetPoint("TOPLEFT", 18, -12)
    local desc = W.FS(row, "body", 12, C.dim, opts.desc or "")
    desc:SetPoint("TOPLEFT", 18, -31)
    desc:SetWidth(420)
    desc:SetWordWrap(true)
    local slider = CreateFrame("Frame", nil, row)
    slider:SetSize(220, 28)
    slider:SetPoint("RIGHT", -76, -2)
    local track = slider:CreateTexture(nil, "ARTWORK")
    track:SetTexture(M.sliderBg)
    track:SetSize(220, 8)
    track:SetPoint("LEFT", 0, 0)
    W.Slice(track, 4)
    local fill = slider:CreateTexture(nil, "OVERLAY")
    fill:SetTexture(M.sliderFill)
    fill:SetSize(0, 8)
    fill:SetPoint("LEFT", 0, 0)
    W.Slice(fill, 4)
    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(M.sliderThumb)
    thumb:SetSize(18, 18)
    local valueLabel = W.FS(row, "bodySemi", 13, C.accent, "")
    valueLabel:SetPoint("RIGHT", -22, -2)
    valueLabel:SetWidth(44)
    valueLabel:SetJustifyH("RIGHT")

    local min, max = opts.min or 0, opts.max or 1
    local step = opts.step or 0.05
    local value = opts.value or min
    local function decimals()
        if step >= 1 then return 0 end
        if step >= 0.1 then return 1 end
        return 2
    end
    local function updateVisual(silent)
        local pct = max > min and (value - min) / (max - min) or 0
        pct = math.max(0, math.min(1, pct))
        fill:SetWidth(math.max(1, 220 * pct))
        thumb:ClearAllPoints()
        thumb:SetPoint("CENTER", track, "LEFT", 220 * pct, 0)
        if opts.format then
            valueLabel:SetText(opts.format(value))
        else
            valueLabel:SetText(string.format("%." .. decimals() .. "f", value))
        end
        if not silent and opts.onChange then opts.onChange(value) end
    end
    local function setFromCursor()
        local x = select(1, GetCursorPosition()) / (UIParent:GetEffectiveScale() or 1)
        local left = slider:GetLeft() or 0
        local pct = math.max(0, math.min(1, (x - left) / 220))
        local raw = min + (max - min) * pct
        local v = math.floor(raw / step + 0.5) * step
        v = math.max(min, math.min(max, v))
        -- avoid floating point noise
        v = math.floor(v * 1000 + 0.5) / 1000
        if v ~= value then
            value = v
            updateVisual()
        end
    end
    slider:EnableMouse(true)
    slider:SetScript("OnMouseDown", function()
        slider._dragging = true
        setFromCursor()
    end)
    slider:SetScript("OnMouseUp", function()
        if slider._dragging then setFromCursor() end
        slider._dragging = false
    end)
    slider:SetScript("OnHide", function() slider._dragging = false end)
    slider:SetScript("OnMouseWheel", function(_, delta)
        value = math.max(min, math.min(max, value + (delta > 0 and step or -step)))
        updateVisual()
    end)
    slider:SetScript("OnUpdate", function()
        if not slider._dragging then return end
        if IsMouseButtonDown and IsMouseButtonDown("LeftButton") then
            setFromCursor()
        else
            slider._dragging = false
        end
    end)
    slider:SetHitRectInsets(0, 0, -10, -10)
    row:SetScript("OnEnter", function() hover:SetAlpha(1) end)
    row:SetScript("OnLeave", function() hover:SetAlpha(0) end)
    row.title, row.desc, row.slider, row.valueLabel = title, desc, slider, valueLabel
    function row:GetValue() return value end
    function row:SetValue(v, silent)
        value = math.max(min, math.min(max, v or min))
        updateVisual(silent)
    end
    function row:SetEnabled(enabled)
        row:SetAlpha(enabled == false and 0.45 or 1)
        slider:EnableMouse(enabled ~= false)
    end
    updateVisual(true)
    return row
end

-- Badge / chip ---------------------------------------------------------------
function W.Badge(parent, text, color, opts)
    opts = opts or {}
    local f = CreateFrame("Frame", nil, parent)
    local fs = W.FS(f, "bodySemi", opts.size or 11, color or C.accent, text:upper())
    local tw = 0
    if fs.GetStringWidth then tw = fs:GetStringWidth() end
    local w = opts.width or math.max(46, tw + 20)
    local h = opts.height or 22
    f:SetSize(w, h)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.chip)
    W.Slice(bg, 12)
    W.SetColor(bg, { 1, 1, 1 }, 0.9)
    fs:SetPoint("CENTER", 0, 0)
    f.bg = bg
    f.label = fs
    return f
end

-- Themed text input ----------------------------------------------------------
function W.EditBox(parent, opts)
    opts = opts or {}
    local box = CreateFrame("EditBox", nil, parent)
    local w = opts.width or 240
    box:SetSize(w, opts.height or 28)
    box:SetAutoFocus(false)
    box:EnableKeyboard(true)
    box:SetMaxLetters(opts.maxLetters or 60)
    local ok = pcall(box.SetFont, box, M.fonts.body, opts.fontSize or 12, "")
    if not ok then box:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", opts.fontSize or 12, "") end
    box:SetTextInsets(10, 10, 0, 0)
    box:SetText(opts.text or "")
    box:SetTextColor(0.92, 0.95, 1)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetTexture(M.white)
    W.SetColor(bg, C.white, 0.06)
    if opts.hint then
        local hint = W.FS(box, "body", opts.fontSize or 12, C.faint, opts.hint)
        hint:SetPoint("LEFT", box, "LEFT", 12, 0)
        hint:SetWidth(w - 24)
        hint:SetWordWrap(false)
        local function refreshHint()
            local text = box:GetText() or ""
            if text == "" then hint:Show() else hint:Hide() end
        end
        local function changed(self)
            refreshHint()
            if opts.onChange then opts.onChange(self:GetText() or "") end
        end
        box:SetScript("OnEditFocusGained", function() hint:Hide() end)
        box:SetScript("OnEditFocusLost", refreshHint)
        box:SetScript("OnTextChanged", changed)
        refreshHint()
        box.hint = hint
    elseif opts.onChange then
        box:SetScript("OnTextChanged", function(self) opts.onChange(self:GetText() or "") end)
    end
    box:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        if opts.onEnter then opts.onEnter(self:GetText() or "") end
    end)
    box:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        if opts.onEscape then opts.onEscape() end
    end)
    return box
end

-- Play sprinkle --------------------------------------------------------------
function W.Pill(parent, opts)
    opts = opts or {}
    local f = CreateFrame(opts.button and "Button" or "Frame", nil, parent)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(opts.soft and M.pillSoft or M.pill)
    W.Slice(bg, 12)
    f.bg = bg
    return f
end
