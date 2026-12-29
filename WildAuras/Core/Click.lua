-- WildAuras - secure click-to-cast overlay (off by default, works in combat).
local _, WA = ...
local U = WA.Util
local Click = { entries = {}, pending = {}, dirty = false }
WA.Click = Click

local function InCombat()
    return InCombatLockdown and InCombatLockdown() and true or false
end

local function StateDriver(btn, value)
    if type(RegisterStateDriver) == "function" then
        pcall(RegisterStateDriver, btn, "visibility", value)
    end
end

local function ParseVisibility(macro)
    if type(SecureCmdOptionParse) ~= "function" then return nil end
    local ok, result = pcall(SecureCmdOptionParse, macro)
    if not ok or type(result) ~= "string" then return nil end
    result = result:lower():match("^%s*(%S+)")
    if result == "show" then return true end
    if result == "hide" then return false end
    return nil
end

function Click:Register(slot, groupKey, opts)
    local entry = {
        slot = slot,
        group = groupKey,
        slotVisible = slot.shown ~= false,
        kind = nil,
        value = nil,
        always = opts and opts.always == true,
        visibility = opts and opts.visibility or nil,
    }
    self.entries[#self.entries + 1] = entry
    slot.clickEntry = entry
    return entry
end

function Click:CanUse(entry)
    if WA:IsEditMode() then return false end
    if WA.Options and WA.Options:IsOpen() then return false end
    if entry and entry.always then return true end
    if not WA:ClickEnabled() then return false end
    return true
end

local DEFAULT_CLICK_GROUPS = { main = true, cooldown = true, healing = true, aspects = true, ranged = true, consumables = true, totems = true, pet = true }

function Click:GetDesired(entry)
    if not self:CanUse(entry) then return nil end
    local clickCfg = WA.profile and WA.profile.click
    if clickCfg and not entry.always then
        local on = clickCfg[entry.group]
        if on == nil then on = DEFAULT_CLICK_GROUPS[entry.group] == true end
        if not on then return nil end
    end
    local slot = entry.slot
    if entry.visibility then
        -- Form and stance buttons stay registered out of combat. A secure state
        -- driver shows only the active form list in combat.
        if not slot.clickSpell then return nil end
        if slot.clickItem or slot.clickMacro then
            -- Form and stance main bar slots only cast spells.
            return nil
        end
    elseif (not entry.slotVisible) or (not slot.shown) then
        return nil
    end
    if slot.clickMacro then return "macro", slot.clickMacro, 0 end
    if slot.clickItem then return "item", "item:" .. tostring(slot.clickItem), 0 end
    local spellID = slot.clickSpell
    if not spellID then return nil end
    local name = slot.clickName
    if not name then name = U.SpellName(spellID) end
    if not name or U.IsSecret(name) then name = tostring(spellID) end
    return "spell", name, spellID
end

function Click:EnsureButton(entry)
    if entry.button then return entry.button end
    local btn = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(120)
    btn:RegisterForClicks("AnyDown")
    btn:EnableMouse(false)
    btn:Hide()
    StateDriver(btn, "hide")
    btn:SetScript("OnEnter", function(self)
        WA.Runtime:ShowTooltip(entry.slot, self)
    end)
    btn:SetScript("OnLeave", function()
        U.HideTooltip()
    end)
    entry.button = btn
    return btn
end

local function PositionButton(btn, slot)
    if not btn or not UIParent then return end
    local rect = slot and slot.clickRect
    if rect then
        btn:ClearAllPoints()
        btn:SetSize(math.max(1, rect.w), math.max(1, rect.h))
        btn:SetPoint("CENTER", UIParent, "CENTER", rect.x, rect.y)
        return
    end
    local frame = slot and slot.frame
    if not frame then return end
    if not frame.GetLeft or not frame.GetBottom then return end
    local left, bottom = frame:GetLeft(), frame:GetBottom()
    local width, height = frame:GetWidth(), frame:GetHeight()
    if not left or not bottom or not width or not height then return end
    local frameScale = (frame.GetEffectiveScale and frame:GetEffectiveScale()) or 1
    local uiScale = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    local scale = uiScale ~= 0 and (frameScale / uiScale) or 1
    btn:ClearAllPoints()
    btn:SetSize(math.max(1, width * scale), math.max(1, height * scale))
    btn:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * scale, bottom * scale)
end

local function HideEntryButton(entry)
    local btn = entry and entry.button
    if not btn then return end
    btn:EnableMouse(false)
    if btn:IsShown() then btn:Hide() end
    if btn._vis ~= "hide" then
        btn._vis = "hide"
        StateDriver(btn, "hide")
    end
end

function Click:Refresh()
    if InCombat() then
        self.dirty = true
        return
    end
    self.dirty = false
    if #self.pending > 0 then
        for _, entry in ipairs(self.pending) do HideEntryButton(entry) end
        self.pending = {}
    end
    for _, entry in ipairs(self.entries) do
        local kind, value, spellID = self:GetDesired(entry)
        local slot = entry.slot
        local btn = entry.button
        if kind and value then
            btn = btn or self:EnsureButton(entry)
            if btn._kind ~= kind or btn._value ~= value then
                btn._kind, btn._value = kind, value
                btn:SetAttribute("type1", kind)
                btn:SetAttribute("spell", (kind == "spell") and value or nil)
                btn:SetAttribute("item", (kind == "item") and value or nil)
                local macro = (kind == "macro") and value or nil
                btn:SetAttribute("macrotext", macro)
                btn:SetAttribute("macrotext1", macro)
                btn:SetAttribute("unit", nil)
            end
            -- Keep the secure button anchored to UIParent, not to the display
            -- icon. A secure frame anchored to the icon protects it in combat,
            -- which blocks Hide() on form and stance bar changes.
            PositionButton(btn, slot)
            if entry.visibility then
                btn:EnableMouse(true)
                local wantVis = "state:" .. entry.visibility
                if btn._vis ~= wantVis then
                    btn._vis = wantVis
                    StateDriver(btn, entry.visibility)
                end
                -- Refresh runs out of combat: apply the current form or
                -- stance visibility now as well as through the state driver.
                local shown = ParseVisibility(entry.visibility)
                if shown == false then btn:Hide() else btn:Show() end
            else
                btn:Show()
                btn:EnableMouse(true)
                if btn._vis ~= "show" then
                    btn._vis = "show"
                    StateDriver(btn, "show")
                end
            end
        elseif btn then
            HideEntryButton(entry)
        end
    end
end

function Click:RequestRebuild()
    if InCombat() then
        self.dirty = true
        return
    end
    self:Refresh()
end

function Click:OnRegenEnabled()
    if self.dirty then self:Refresh() end
end

function Click:UpdateSlotVisibility(slot, visible)
    local entry = slot.clickEntry
    if not entry then return end
    entry.slotVisible = visible == true
    if InCombat() then
        self.dirty = true
    else
        self:Refresh()
    end
end

function Click:RefreshClickState()
    self:RequestRebuild()
    if WA.Runtime then WA.Runtime:RequestRefresh() end
end

function Click:Unregister(slot)
    local entry = slot and slot.clickEntry
    if not entry then return end
    slot.clickEntry = nil
    for i = #self.entries, 1, -1 do
        if self.entries[i] == entry then table.remove(self.entries, i) end
    end
    if entry.button then
        if InCombat() then
            -- A secure button cannot be hidden in combat. Hide it after combat.
            self.pending[#self.pending + 1] = entry
            self.dirty = true
        else
            HideEntryButton(entry)
        end
    end
end

function Click:Reset()
    -- Remove buttons so a disabled module leaves no secure frames behind.
    for _, entry in ipairs(self.entries) do
        if entry.button then
            if InCombat() then
                self.pending[#self.pending + 1] = entry
                self.dirty = true
            else
                HideEntryButton(entry)
            end
        end
    end
    self.entries = {}
end
