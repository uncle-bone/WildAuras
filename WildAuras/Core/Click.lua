-- WildAuras - secure click-to-cast overlay (off by default, works in combat).
local _, WA = ...
local U = WA.Util
local Click = { entries = {}, dirty = false }
WA.Click = Click

local function InCombat()
    return InCombatLockdown and InCombatLockdown() and true or false
end

local function StateDriver(btn, value)
    if type(RegisterStateDriver) == "function" then
        pcall(RegisterStateDriver, btn, "visibility", value)
    end
end

function Click:Register(slot, groupKey, opts)
    local entry = {
        slot = slot,
        group = groupKey,
        slotVisible = slot.shown ~= false,
        kind = nil,
        value = nil,
        always = opts and opts.always == true,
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
    if not entry.slotVisible or not slot.shown then return nil end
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

function Click:Refresh()
    if InCombat() then
        self.dirty = true
        return
    end
    self.dirty = false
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
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", slot.frame, "TOPLEFT", 0, 0)
            btn:SetPoint("BOTTOMRIGHT", slot.frame, "BOTTOMRIGHT", 0, 0)
            btn:Show()
            btn:EnableMouse(true)
            if btn._vis ~= "show" then
                btn._vis = "show"
                StateDriver(btn, "show")
            end
        elseif btn then
            btn:EnableMouse(false)
            if btn:IsShown() then btn:Hide() end
            if btn._vis ~= "hide" then
                btn._vis = "hide"
                StateDriver(btn, "hide")
            end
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
    if entry.button then
        entry.button:Hide()
        entry.button:EnableMouse(false)
        StateDriver(entry.button, "hide")
    end
    for i = #self.entries, 1, -1 do
        if self.entries[i] == entry then table.remove(self.entries, i) end
    end
end

function Click:Reset()
    -- Remove buttons so a disabled module leaves no secure frames behind.
    if InCombat() then return end
    for _, entry in ipairs(self.entries) do
        if entry.button then
            entry.button:Hide()
            entry.button:EnableMouse(false)
            StateDriver(entry.button, "hide")
        end
    end
end
