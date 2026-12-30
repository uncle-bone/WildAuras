-- WildAuras - live HUD runtime: icon frames, cooldown/aura updates, throttled refresh.
local _, WA = ...
local U = WA.Util
local R = { updaters = {}, slots = {} }
WA.Runtime = R

local C = WA.Colors
local W = WA.Widgets
local M = WA.Media

local DEFAULT_ICON = "Interface\\ICONS\\INV_Misc_QuestionMark"

function R:CreateHud()
    if self.root then return self.root end
    local root = CreateFrame("Frame", "WildAurasHud", UIParent)
    root:SetAllPoints(UIParent)
    root:SetFrameStrata("MEDIUM")
    root:SetFrameLevel(10)
    root:EnableMouse(false)
    root.RefreshClickState = function()
        if WA.Click then WA.Click:RefreshClickState() end
    end
    R.root = root
    WA.Hud = root
    return root
end

function R:CreateGroupFrame(key)
    local root = self:CreateHud()
    local f = CreateFrame("Frame", nil, root)
    f:SetSize(10, 10)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f.key = key
    f:EnableMouse(false)
    return f
end

-- One icon frame (slot) ------------------------------------------------------
local nextSlotId = 0
function R:CreateIcon(parent, opts)
    opts = opts or {}
    nextSlotId = nextSlotId + 1
    local slot = {
        uid = nextSlotId,
        w = opts.width or 34,
        h = opts.height or 32,
        group = opts.group,
        isAura = opts.isAura == true,
        shown = true,
    }
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(slot.w, slot.h)
    slot.frame = f
    f.slot = slot

    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.white)
    bg:SetVertexColor(0.035, 0.05, 0.075, 1)
    slot.bg = bg

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture(DEFAULT_ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetDesaturated(false)
    slot.icon = icon

    local cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    cd:SetPoint("TOPLEFT", 1, -1)
    cd:SetPoint("BOTTOMRIGHT", -1, 1)
    if cd.SetDrawEdge then pcall(cd.SetDrawEdge, cd, true) end
    if cd.SetSwipeColor then pcall(cd.SetSwipeColor, cd, 0.02, 0.03, 0.05, 0.72) end
    if cd.SetHideCountdownNumbers then pcall(cd.SetHideCountdownNumbers, cd, true) end
    slot.cooldown = cd

    -- thin dark border + subtle top highlight
    local edges = {}
    local function edge(a, b, c, d, r, g, bl, al)
        local t = f:CreateTexture(nil, "OVERLAY")
        t:SetTexture(M.white)
        t:SetPoint(a, f, b, c, d)
        t:SetVertexColor(r, g, bl, al)
        edges[#edges + 1] = t
        return t
    end
    edge("TOPLEFT", "TOPLEFT", 0, 0, 0, 0, 0, 0.9):SetSize(slot.w, 1)
    edge("BOTTOMLEFT", "BOTTOMLEFT", 0, 0, 0, 0, 0, 0.9):SetSize(slot.w, 1)
    edge("TOPLEFT", "TOPLEFT", 0, 0, 0, 0, 0, 0.9):SetSize(1, slot.h)
    edge("TOPRIGHT", "TOPRIGHT", 0, 0, 0, 0, 0, 0.9):SetSize(1, slot.h)
    slot.edges = edges

    local timer = f:CreateFontString(nil, "OVERLAY")
    timer:SetFont(M.fonts.displaySemi, 13, "OUTLINE")
    timer:SetTextColor(1, 1, 1, 1)
    timer:SetJustifyH("CENTER")
    timer:SetPoint("BOTTOM", f, "BOTTOM", 0, 1)
    timer:SetWidth(slot.w - 2)
    timer:SetText("")
    slot.timer = timer

    local stack = f:CreateFontString(nil, "OVERLAY")
    stack:SetFont(M.fonts.displaySemi, 11, "OUTLINE")
    stack:SetTextColor(1, 1, 1, 1)
    stack:SetJustifyH("RIGHT")
    stack:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -1)
    stack:SetWidth(slot.w - 4)
    stack:SetText("")
    slot.stack = stack

    local hover = f:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(f)
    hover:SetTexture(M.white)
    hover:SetVertexColor(1, 1, 1, 0.10)
    slot.hover = hover

    f:EnableMouse(true)
    f:SetScript("OnEnter", function()
        if slot.onEnter then slot.onEnter(slot) end
        R:ShowTooltip(slot, f)
    end)
    f:SetScript("OnLeave", function()
        U.HideTooltip()
    end)

    self.slots[#self.slots + 1] = slot
    return slot
end

function R:ShowTooltip(slot, owner)
    if not slot then return end
    local hud = WA.profile and WA.profile.hud
    if hud and hud.barTooltips == false then return end
    if slot.tooltipSpell then
        U.ShowSpellTooltip(owner or slot.frame, slot.tooltipSpell)
    elseif slot.tooltipItem then
        U.ShowItemTooltip(owner or slot.frame, slot.tooltipItem)
    elseif slot.tooltipTitle then
        if not GameTooltip then return end
        GameTooltip:SetOwner(owner or slot.frame, "ANCHOR_TOP")
        GameTooltip:AddLine(slot.tooltipTitle, 0.95, 0.97, 1, true)
        if slot.tooltipDesc then
            GameTooltip:AddLine(slot.tooltipDesc, 0.62, 0.70, 0.80, true)
        end
        GameTooltip:Show()
    end
end

function R:SetSlotIcon(slot, iconTexture, tint)
    local tex = iconTexture or DEFAULT_ICON
    if U.IsSecret(tex) then tex = DEFAULT_ICON end
    if slot._icon ~= tex then
        slot._icon = tex
        slot.icon:SetTexture(tex)
    end
    if tint then
        local r, g, b = tint[1], tint[2], tint[3]
        if not slot._iconTinted or slot._tintR ~= r or slot._tintG ~= g or slot._tintB ~= b then
            slot.icon:SetVertexColor(r, g, b, 1)
            slot._iconTinted = true
            slot._tintR, slot._tintG, slot._tintB = r, g, b
        end
    elseif slot._iconTinted then
        slot.icon:SetVertexColor(1, 1, 1, 1)
        slot._iconTinted = false
        slot._tintR, slot._tintG, slot._tintB = nil, nil, nil
    end
end

local function CombatLocked()
    return InCombatLockdown and InCombatLockdown() and true or false
end

local function FrameIsProtected(frame)
    if not frame or not frame.IsProtected then return false end
    local ok, protected = pcall(frame.IsProtected, frame)
    return ok and protected == true
end

function R:SetSlotVisible(slot, visible)
    visible = visible == true
    if slot.shown == visible then slot.pendingVisible = nil; return end
    -- Never call Show/Hide on a protected frame in combat. Apply it after combat.
    if CombatLocked() and FrameIsProtected(slot.frame) then
        slot.pendingVisible = visible
        return
    end
    slot.pendingVisible = nil
    slot.shown = visible
    if visible then slot.frame:Show() else slot.frame:Hide() end
    if WA.Click and WA.Click.UpdateSlotVisibility then WA.Click:UpdateSlotVisibility(slot, visible) end
end

function R:FlushPendingVisibility()
    if CombatLocked() then return end
    for _, slot in ipairs(self.slots) do
        local want = slot.pendingVisible
        if want ~= nil then
            slot.pendingVisible = nil
            if slot.shown ~= want then
                slot.shown = want
                if want then slot.frame:Show() else slot.frame:Hide() end
                if WA.Click and WA.Click.UpdateSlotVisibility then WA.Click:UpdateSlotVisibility(slot, want) end
            end
        end
    end
end

-- Free a slot that a bar rebuild has replaced. The frame leaves its parent and
-- the slot leaves the runtime list, so rebuilds do not leak frames.
function R:ReleaseSlot(slot)
    if not slot or slot.released then return end
    slot.released = true
    slot.shown = false
    slot.pendingVisible = nil
    slot.aura = nil
    if WA.Click and WA.Click.Unregister then WA.Click:Unregister(slot) end
    local f = slot.frame
    if f then
        if f.Hide then f:Hide() end
        if f.ClearAllPoints then f:ClearAllPoints() end
        if f.SetParent then pcall(f.SetParent, f, nil) end
    end
end

function R:CompactSlots()
    local out = {}
    for _, slot in ipairs(self.slots) do
        if not slot.released then out[#out + 1] = slot end
    end
    self.slots = out
end

function R:SetSlotCooldownObject(slot, obj)
    if not obj or not slot.cooldown.SetCooldownFromDurationObject then return false end
    -- The refresh runs many times a second. Set the same duration object on
    -- the widget only once.
    if slot._cdObjShown ~= obj then
        local ok = pcall(slot.cooldown.SetCooldownFromDurationObject, slot.cooldown, obj)
        if not ok then return false end
        slot._cdObjShown = obj
        slot._cdKey = nil
    end
    slot.cdEnd = 0
    slot.cdStart = 0
    slot.cdDuration = 0
    slot.cdObject = obj
    self:SetSlotTimerText(slot, "")
    return true
end

-- One owner of the cooldown widget calls. Set start and duration on the
-- widget only when they differ from the last call, because the refresh runs
-- many times a second and the widget call is protected on some clients.
function R:ApplySlotCooldown(slot, start, duration)
    local cdKey = tostring(start) .. "|" .. tostring(duration)
    if slot._cdKey == cdKey then return end
    slot._cdKey = cdKey
    slot._cdObjShown = nil
    if slot.cooldown and slot.cooldown.SetCooldown then
        pcall(slot.cooldown.SetCooldown, slot.cooldown, start, duration)
    end
end

function R:SetSlotCooldown(slot, start, duration)
    slot.cdObject = nil
    local now = GetTime()
    if start and duration and duration > 0 and (start + duration) > now then
        slot.cdEnd = start + duration
        slot.cdStart = start
        slot.cdDuration = duration
        -- Set the countdown text first: the Cooldown widget call is protected
        -- on some clients and must not stop the timer from showing.
        self:SetSlotTimerText(slot, U.FormatDuration(slot.cdEnd - now))
        self:ApplySlotCooldown(slot, start, duration)
    else
        slot.cdEnd = 0
        slot.cdStart = 0
        slot.cdDuration = 0
        self:SetSlotTimerText(slot, "")
        self:ApplySlotCooldown(slot, 0, 0)
    end
end

function R:SetSlotStack(slot, count, max)
    local n = (count and count > 1) and count or 0
    if slot._stackCount == n then return end
    slot._stackCount = n
    if n > 0 then
        slot.stack:SetText(tostring(n))
    else
        slot.stack:SetText("")
    end
end

function R:SetSlotDesaturated(slot, desat)
    if slot._desat ~= (desat == true) then
        slot._desat = desat == true
        slot.icon:SetDesaturated(slot._desat)
    end
end

function R:SetSlotActive(slot, active)
    active = active == true
    if slot._active == active then return end
    slot._active = active
    for _, e in ipairs(slot.edges or {}) do
        if active then e:SetVertexColor(0.96, 0.78, 0.42, 1) else e:SetVertexColor(0, 0, 0, 0.9) end
    end
end

-- Spell activation overlay: the Blizzard proc glow around an ability icon.
local GLOW_ALERT_TEX = "Interface\\SpellActivationOverlay\\IconAlert"
local GLOW_ANTS_TEX = "Interface\\SpellActivationOverlay\\IconAlertAnts"
local ANTS_FRAME_SIZE = 48 / 256
local ANTS_FRAMES = 22
local ANTS_COLUMNS = 5
local ANTS_FRAME_TIME = 0.04

local function SetAntsFrame(tex, frame)
    frame = math.floor(tonumber(frame) or 0) % ANTS_FRAMES
    if frame < 0 then frame = frame + ANTS_FRAMES end
    local col = frame % ANTS_COLUMNS
    local row = math.floor(frame / ANTS_COLUMNS)
    local left = col * ANTS_FRAME_SIZE
    local top = row * ANTS_FRAME_SIZE
    tex:SetTexCoord(left, left + ANTS_FRAME_SIZE, top, top + ANTS_FRAME_SIZE)
end

local function CreateProcGlow(slot)
    local f = slot.frame
    local w, h = slot.w or 34, slot.h or 32
    local ow, oh = w * 1.4, h * 1.4
    local glow = CreateFrame("Frame", nil, f)
    if glow.SetFrameLevel then glow:SetFrameLevel((f.GetFrameLevel and f:GetFrameLevel() or 1) + 5) end
    glow:EnableMouse(false)
    glow:SetSize(ow, oh)
    glow:SetPoint("TOPLEFT", f, "TOPLEFT", -w * 0.2, h * 0.2)
    glow:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", w * 0.2, -h * 0.2)

    local function alert(layer, x1, x2, y1, y2)
        local t = glow:CreateTexture(nil, layer)
        t:SetTexture(GLOW_ALERT_TEX)
        t:SetTexCoord(x1, x2, y1, y2)
        t:SetAlpha(0)
        return t
    end
    local spark = alert("BACKGROUND", 0.00781250, 0.61718750, 0.00390625, 0.26953125)
    spark:SetPoint("CENTER")
    spark:SetSize(ow, oh)
    local innerGlow = alert("ARTWORK", 0.00781250, 0.50781250, 0.27734375, 0.52734375)
    innerGlow:SetPoint("CENTER")
    innerGlow:SetSize(ow, oh)
    local innerGlowOver = alert("ARTWORK", 0.00781250, 0.50781250, 0.53515625, 0.78515625)
    innerGlowOver:SetPoint("TOPLEFT", innerGlow, "TOPLEFT")
    innerGlowOver:SetPoint("BOTTOMRIGHT", innerGlow, "BOTTOMRIGHT")
    local outerGlow = alert("ARTWORK", 0.00781250, 0.50781250, 0.27734375, 0.52734375)
    outerGlow:SetPoint("CENTER")
    outerGlow:SetSize(ow, oh)
    local outerGlowOver = alert("ARTWORK", 0.00781250, 0.50781250, 0.53515625, 0.78515625)
    outerGlowOver:SetPoint("TOPLEFT", outerGlow, "TOPLEFT")
    outerGlowOver:SetPoint("BOTTOMRIGHT", outerGlow, "BOTTOMRIGHT")
    local ants = glow:CreateTexture(nil, "OVERLAY")
    ants:SetPoint("CENTER")
    ants:SetSize(ow * 0.85, oh * 0.85)
    ants:SetTexture(GLOW_ANTS_TEX)
    SetAntsFrame(ants, 0)
    ants:SetAlpha(0)

    glow.spark, glow.innerGlow, glow.innerGlowOver = spark, innerGlow, innerGlowOver
    glow.outerGlow, glow.outerGlowOver, glow.ants = outerGlow, outerGlowOver, ants
    glow._time = 0
    glow._antFrame = 0
    glow._antAcc = 0

    glow:SetScript("OnUpdate", function(self, elapsed)
        if not self:IsShown() then return end
        elapsed = tonumber(elapsed) or 0
        self._time = self._time + elapsed
        local t = self._time
        if t >= 0.5 then
            if not self._steady then
                self._steady = true
                spark:SetAlpha(0)
                innerGlow:SetAlpha(0)
                innerGlowOver:SetAlpha(0)
                outerGlow:SetAlpha(0)
                outerGlowOver:SetAlpha(0)
                innerGlow:SetSize(ow, oh)
                outerGlow:SetSize(ow, oh)
                ants:SetSize(ow * 0.85, oh * 0.85)
                SetAntsFrame(ants, self._antFrame)
                ants:SetAlpha(1)
            end
            self._antAcc = self._antAcc + elapsed
            local steps = math.floor(self._antAcc / ANTS_FRAME_TIME)
            if steps > 0 then
                self._antAcc = self._antAcc - steps * ANTS_FRAME_TIME
                self._antFrame = (self._antFrame + steps) % ANTS_FRAMES
                SetAntsFrame(ants, self._antFrame)
            end
            return
        end
        self._steady = false
        if t < 0.3 then
            local k = t / 0.3
            innerGlow:SetSize(ow * 0.5 * (1 + k), oh * 0.5 * (1 + k))
            innerGlow:SetAlpha(1)
            innerGlowOver:SetAlpha(1 - k)
            outerGlow:SetSize(ow * (2 - k), oh * (2 - k))
            outerGlow:SetAlpha(1)
            outerGlowOver:SetAlpha(1 - k)
            ants:SetAlpha(0)
        else
            local k = (t - 0.3) / 0.2
            innerGlow:SetSize(ow, oh)
            innerGlow:SetAlpha(1 - k)
            innerGlowOver:SetAlpha(0)
            outerGlow:SetSize(ow, oh)
            outerGlow:SetAlpha(1)
            outerGlowOver:SetAlpha(0)
            ants:SetAlpha(k)
        end
        if t < 0.2 then
            local k = t / 0.2
            spark:SetSize(ow * (1 + 0.5 * k), oh * (1 + 0.5 * k))
            spark:SetAlpha(k)
        elseif t < 0.4 then
            local k = (t - 0.2) / 0.2
            spark:SetSize(ow * (1.5 - 0.85 * k), oh * (1.5 - 0.85 * k))
            spark:SetAlpha(1 - k)
        else
            spark:SetAlpha(0)
        end
    end)
    glow:Hide()
    return glow
end

function R:SetSlotProcGlow(slot, on)
    if not slot or not slot.frame then return end
    on = on == true
    if slot._procGlow == on then return end
    slot._procGlow = on
    if on then
        local glow = slot.procGlow
        if not glow then
            glow = CreateProcGlow(slot)
            slot.procGlow = glow
        end
        glow._time = 0
        glow._steady = false
        glow._antFrame = 0
        glow._antAcc = 0
        SetAntsFrame(glow.ants, 0)
        glow.spark:SetAlpha(0)
        glow.innerGlow:SetAlpha(0)
        glow.innerGlowOver:SetAlpha(0)
        glow.outerGlow:SetAlpha(0)
        glow.outerGlowOver:SetAlpha(0)
        glow.ants:SetAlpha(0)
        glow:Show()
    elseif slot.procGlow then
        slot.procGlow:Hide()
    end
end

function R:SetSlotTimerText(slot, text)
    text = text or ""
    -- Keep the last text in Lua. Reading GetText on a frame that once held a
    -- secret string returns a secret value, and comparing it can throw.
    if slot._timerText == text then return end
    slot._timerText = text
    slot.timer:SetText(text)
end

-- Updaters and refresh loop ------------------------------------------------
function R:AddUpdater(fn)
    self.updaters[#self.updaters + 1] = fn
end

function R:ClearUpdaters()
    self.updaters = {}
end

function R:RecordCast(spellID)
    spellID = U.Number(spellID)
    if not spellID then return end
    local castName = U.SpellName(spellID)
    for _, slot in ipairs(self.slots) do
        if slot.spells then
            for _, id in ipairs(slot.spells) do
                local match = (id == spellID)
                if not match and castName then
                    local n = U.SpellName(id)
                    if n == castName then
                        match = true
                    elseif slot.lookup then
                        for _, ln in ipairs(slot.lookup) do
                            if ln == castName then match = true; break end
                        end
                    end
                end
                if match then
                    slot.lastUsed = id
                    if slot.groupKey == "aspects" and WA.module then WA.module.lastActiveAspect = slot.name end
                    break
                end
            end
        end
    end
end

function R:RefreshAll()
    if not WA.module or not WA.module.enabled then return end
    self:FlushPendingVisibility()
    if WA.Anchors and WA.Anchors.FlushPendingApply then WA.Anchors:FlushPendingApply() end
    U.ResetAuraCache()
    for _, fn in ipairs(self.updaters) do
        local ok, err = pcall(fn)
        if not ok then
            WA:Print("Refresh error: " .. tostring(err))
        end
    end
    self:TickTimers()
end

function R:TickTimers()
    local now = GetTime()
    local needRefresh = false
    for _, slot in ipairs(self.slots) do
        if slot.shown then
            if slot.isAura then
                if slot.aura then
                    local rem = (slot.aura.expirationTime or 0) - now
                    if slot.aura.expirationTime and slot.aura.expirationTime > 0 then
                        if rem <= 0 then
                            needRefresh = true
                        else
                            self:SetSlotTimerText(slot, U.FormatDuration(rem))
                        end
                    end
                end
            elseif slot.cdObject then
                -- Cooldown runs through a Blizzard duration object; the widget animates it.
            elseif slot.cdEnd and slot.cdEnd > 0 then
                local rem = slot.cdEnd - now
                if rem <= 0 then
                    slot.cdEnd = 0
                    self:ApplySlotCooldown(slot, 0, 0)
                    self:SetSlotTimerText(slot, "")
                    needRefresh = true
                else
                    self:SetSlotTimerText(slot, U.FormatDuration(rem))
                end
            elseif slot.aura then
                local exp = slot.aura.expirationTime or 0
                if exp > 0 then
                    local rem = exp - now
                    if rem <= 0 then
                        needRefresh = true
                    else
                        self:SetSlotTimerText(slot, U.FormatDuration(rem))
                    end
                end
            end
        end
    end
    if needRefresh then
        self._dirty = true
    end
end

-- Event frame ----------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
local dirty = true
local refreshAcc = 0
local nextFullRefresh = 0

local EVENTS = {
    "PLAYER_ENTERING_WORLD", "PLAYER_LOGIN", "PLAYER_SPEC_CHANGED", "PLAYER_TALENT_UPDATE",
    "ACTIVE_TALENT_GROUP_CHANGED", "SPELLS_CHANGED",
    "UNIT_AURA", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_SWING", "PLAYER_SWING_RANGE_UPDATE", "WEAPON_SLOT_CHANGED",
    "PLAYER_REGEN_DISABLED", "UNIT_SPELLCAST_SUCCEEDED", "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS",
    "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED",
}
for _, ev in ipairs(EVENTS) do
    pcall(eventFrame.RegisterEvent, eventFrame, ev)
end

R.handlers = R.handlers or {}
function R:AddEvent(name)
    pcall(eventFrame.RegisterEvent, eventFrame, name)
end
function R:Hook(fn)
    self.handlers[#self.handlers + 1] = fn
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local a1, a2, a3, a4 = ...
    if event == "UNIT_AURA" then
        -- In combat the unit token can be hidden. A hidden token is not a
        -- reason to drop the event. Other units are not used by any hook.
        local unit = U.Str(a1)
        if unit ~= nil and unit ~= "player" and unit ~= "target" and unit ~= "pet" then return end
    end
    for _, fn in ipairs(R.handlers) do pcall(fn, event, a1, a2, a3, a4) end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit = U.Str(a1)
        if unit == nil or unit == "player" then R:RecordCast(U.Number(a3) or a2) end
    elseif event == "SPELLS_CHANGED" or event == "PLAYER_SPEC_CHANGED" or event == "PLAYER_TALENT_UPDATE"
        or event == "ACTIVE_TALENT_GROUP_CHANGED" then
        U.InvalidateSpellBook()
        if WA.module and WA.module.InvalidateSpecCache then WA.module:InvalidateSpecCache() end
        nextFullRefresh = 0
    elseif event == "PLAYER_ENTERING_WORLD" then
        U.InvalidateSpellBook()
        if U.ResetAuraBlind then U.ResetAuraBlind() end
        nextFullRefresh = 0
        if WA.Anchors and WA.Anchors.ApplyAll then WA.Anchors:ApplyAll() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        R:FlushPendingVisibility()
        if WA.Anchors and WA.Anchors.FlushPendingApply then WA.Anchors:FlushPendingApply() end
        if WA.Click then WA.Click:OnRegenEnabled() end
        -- Combat is over: ask for auras again, and retry cooldown widget calls
        -- that were skipped or blocked while fighting.
        if U.ResetAuraBlind then U.ResetAuraBlind() end
        -- A spellbook scan or bar rebuild that was blocked by combat runs now.
        if U.ScanSpellBookNow then U.ScanSpellBookNow() end
        for _, slot in ipairs(R.slots) do
            slot._cdKey = nil
            slot._cdObjShown = nil
        end
        dirty = true
    end
    dirty = true
end)

eventFrame:SetScript("OnUpdate", function(_, elapsed)
    if not WA.module or not WA.module.enabled then return end
    refreshAcc = refreshAcc + elapsed
    if WA.testExpires and GetTime() > WA.testExpires then
        WA.testExpires = nil
        if WA.profile and WA.profile.hud.test then WA:SetTest(false, true) end
        dirty = true
    end
    -- Regular live tick: secret cooldowns and auras give no reliable events.
    if refreshAcc >= 0.1 then
        refreshAcc = 0
        dirty = false
        R._dirty = false
        R:RefreshAll()
    end
end)

function R:RequestRefresh()
    dirty = true
end

function R:RefreshNow()
    dirty = false
    self._dirty = false
    refreshAcc = 0
    self:RefreshAll()
end

function R:RequestFullRefresh()
    U.InvalidateSpellBook()
    dirty = true
    nextFullRefresh = 0
end
