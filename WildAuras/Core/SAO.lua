-- WildAuras - Spell Activation Overlay: bridge to the bundled Spell Activation Overlay engine.
-- The engine files live in WildAuras/SpellActivationOverlay and run in WA.SAOCore.
-- This bridge adds the WildAuras master switch, the separate widget anchor and the preview.
local _, WA = ...
local SAO = {
    initialized = false,
    anchorKey = "saowidget",
    anchor = false,
    hookedGeometry = false,
    hookedShutdown = false,
    previewOn = false,
    editPreviewOn = false,
    previewMode = nil,
}
WA.SAO = SAO

local PREVIEW_SPELLS = { 42000042, 42000043, 42000044 }

function SAO:IsAvailable()
    return WildAurasSAO_ShowAllOverlays ~= nil
        and WildAurasSAOContainerFrame ~= nil
        and WA.SAOCore ~= nil
        and WA.SAOCore.Shutdown ~= nil
end

-- Master switch, saved settings and anchors ------------------------------------
function SAO:IsEnabled()
    local groups = WA.profile and WA.profile.groups
    if groups ~= nil and groups.procglow == false then return false end
    if WA.module and WA.module.enabled == false then return false end
    return true
end

function SAO:AlertEnabled()
    local db = WildAurasSAODB
    if type(db) == "table" and type(db.alert) == "table" then return db.alert.enabled ~= false end
    return true
end

function SAO:GlowEnabled()
    local db = WildAurasSAODB
    if type(db) == "table" and type(db.glow) == "table" then return db.glow.enabled ~= false end
    return true
end

function SAO:SoundEnabled()
    local db = WildAurasSAODB
    if type(db) == "table" and type(db.alert) == "table" then return db.alert.sound ~= 0 end
    return true
end

local function DbReady()
    return type(WildAurasSAODB) == "table" and type(WildAurasSAODB.alert) == "table"
end

function SAO:RefreshAnchorState()
    if not self.anchor or not WA.Anchors then return end
    local on = self:IsAvailable() and self:IsEnabled() and self:AlertEnabled()
    WA.Anchors:SetGroupEnabled(self.anchorKey, on)
end

function SAO:UpdateAnchorSize()
    if not self.anchor or not WA.Anchors then return end
    local offset = 0
    if DbReady() then
        local v = tonumber(WildAurasSAODB.alert.offset)
        if v then offset = v end
    end
    local size = math.floor(256 * 0.8 + offset + 0.5)
    if size < 120 then size = 120 end
    WA.Anchors:SetBounds(self.anchorKey, size, size)
end

function SAO:ApplyAnchor()
    if self.anchor and WA.Anchors and WA.Anchors.ApplyGroup then
        WA.Anchors:ApplyGroup(self.anchorKey)
    end
end

-- Options ---------------------------------------------------------------------
function SAO:SetAlertEnabled(on)
    on = on == true
    if self:IsAvailable() and DbReady() then
        local db = WildAurasSAODB
        local core = WA.SAOCore
        if on then
            db.alert.enabled = true
            if (db.alert.opacity or 0) <= 0 then db.alert.opacity = 1 end
        else
            db.alert.enabled = false
            db.alert.opacity = 0
        end
        local slider = WildAurasSAOOptionsPanelSpellAlertOpacitySlider
        if slider and type(slider.ApplyValueToEngine) == "function" then
            local v = db.alert.opacity
            slider.initialValue = v
            if slider.SetValue and slider:GetValue() ~= v then slider:SetValue(v) end
        elseif self:IsEnabled() and type(core.ApplySpellAlertOpacity) == "function" then
            pcall(core.ApplySpellAlertOpacity, core, true)
        elseif WildAurasSAOContainerFrame and WildAurasSAOContainerFrame.Hide then
            WildAurasSAOContainerFrame:Hide()
        end
        if not self:IsEnabled() and WildAurasSAOContainerFrame and WildAurasSAOContainerFrame.Hide then
            WildAurasSAOContainerFrame:Hide()
        end
    end
    self:RefreshAnchorState()
    self:RefreshPreview()
end

function SAO:SetGlowEnabled(on)
    on = on == true
    if self:IsAvailable() and DbReady() then
        local db = WildAurasSAODB
        local core = WA.SAOCore
        db.glow = type(db.glow) == "table" and db.glow or {}
        db.glow.enabled = on
        local cb = WildAurasSAOOptionsPanelGlowingButtons
        if cb and type(cb.ApplyValueToEngine) == "function" then
            cb.initialValue = on
            if cb.SetChecked then cb:SetChecked(on) end
            cb:ApplyValueToEngine(on)
        elseif type(core.ApplyGlowingButtonsToggle) == "function" then
            pcall(core.ApplyGlowingButtonsToggle, core)
        end
    end
end

function SAO:SetSoundEnabled(on)
    on = on == true
    if self:IsAvailable() and DbReady() then
        local db = WildAurasSAODB
        local core = WA.SAOCore
        db.alert.sound = on and 1 or 0
        local slider = WildAurasSAOOptionsPanelSpellAlertSoundSlider
        if slider and type(slider.ApplyValueToEngine) == "function" then
            slider.initialValue = db.alert.sound
            if slider.SetValue and slider:GetValue() ~= db.alert.sound then slider:SetValue(db.alert.sound) end
        elseif type(core.ApplySpellAlertSound) == "function" then
            pcall(core.ApplySpellAlertSound, core)
        end
    end
end

function SAO:OpenOptions()
    if not self:IsAvailable() then return end
    local core = WA.SAOCore
    local panel = core.OptionsPanel
    if not panel then return end
    if type(core.HasMidnightUI) == "function" and core.HasMidnightUI() and panel.category and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(panel.category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end

-- Preview (edit mode and test mode) --------------------------------------------
function SAO:PaintPreview(mode)
    if not self:IsAvailable() then return end
    local core = WA.SAOCore
    if type(core.ActivateOverlay) ~= "function" or type(core.DeactivateOverlay) ~= "function" then return end
    local show = mode ~= nil and self:IsEnabled() and self:AlertEnabled()
    local endTime = mode == "test" and (GetTime() + 15) or nil
    local specs = {
        { spell = PREVIEW_SPELLS[1], tex = "imp_empowerment", pos = "Left + Right (Flipped)", outer = 0 },
        { spell = PREVIEW_SPELLS[2], tex = "genericarc_02", pos = "Left + Right (Flipped)", outer = 1 },
        { spell = PREVIEW_SPELLS[3], tex = "brain_freeze", pos = "Top", outer = 0 },
    }
    for _, sp in ipairs(specs) do
        if show then
            local texture = core.TexName and core.TexName[sp.tex] or nil
            if texture then
                local extra = { level = 9000, outer = sp.outer }
                pcall(core.ActivateOverlay, core, 0, sp.spell, texture, sp.pos, 1, 255, 255, 255, 255, false, true, endTime, false, extra)
            end
        else
            pcall(core.DeactivateOverlay, core, sp.spell)
        end
    end
end

function SAO:RefreshPreview()
    local on = self:IsEnabled() and self:AlertEnabled()
    local mode = nil
    if on and self.editPreviewOn then
        mode = "edit"
    elseif on and self.previewOn then
        mode = "test"
    end
    if mode == self.previewMode then return end
    self.previewMode = mode
    self:PaintPreview(mode)
end

function SAO:SetEditMode(on)
    self.editPreviewOn = on == true
    self:RefreshPreview()
end

function SAO:Preview(on)
    self.previewOn = on == true
    self:RefreshPreview()
end

-- Engine state ------------------------------------------------------------------
function SAO:ApplyState()
    if not self:IsAvailable() then
        self:RefreshAnchorState()
        return
    end
    local core = WA.SAOCore
    local frame = WildAurasSAOContainerFrame
    local on = self:IsEnabled()
    if on then
        if DbReady() and type(core.ApplyAllVariables) == "function" then
            pcall(core.ApplyAllVariables, core)
        end
    else
        if frame and frame.Hide then frame:Hide() end
        if type(core.HideAllOverlays) == "function" and core.Frame then
            pcall(core.HideAllOverlays, core.Frame)
        end
        if DbReady() and type(core.ApplyGlowingButtonsToggle) == "function" then
            pcall(core.ApplyGlowingButtonsToggle, core)
        end
    end
    self:UpdateAnchorSize()
    self:ApplyAnchor()
    self:RefreshAnchorState()
    self.previewMode = nil
    self:RefreshPreview()
end

local function WarnStandalone()
    local getInfo = C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
    local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    if type(getInfo) ~= "function" and type(isLoaded) ~= "function" then return end
    local ok, loaded = pcall(function()
        if type(isLoaded) == "function" then return isLoaded("WildAurasSAO") end
        local _, _, _, enabled = getInfo("WildAurasSAO")
        return enabled
    end)
    if ok and loaded and WA.Print then
        WA:Print("The separate Spell Activation Overlay addon is also enabled. Disable it: WildAuras now includes it.")
    end
end

function SAO:Init()
    if self.initialized then return end
    self.initialized = true
    if not self:IsAvailable() then return end
    WarnStandalone()
    local core = WA.SAOCore
    if core.Shutdown and type(core.Shutdown.IsAddonDisabled) == "function" and not self.hookedShutdown then
        local orig = core.Shutdown.IsAddonDisabled
        self.hookedShutdown = true
        core.Shutdown.IsAddonDisabled = function(shutdown)
            if WA.SAO and not WA.SAO:IsEnabled() then return true end
            return orig(shutdown)
        end
    end
    if WildAurasSAOContainerFrame and WA.Anchors and not self.anchor then
        WA.Anchors:RegisterGroup(self.anchorKey, WildAurasSAOContainerFrame, "SPELL ACTIVATION OVERLAY")
        self.anchor = true
        self:UpdateAnchorSize()
    end
    self:ApplyState()
end

-- The engine re-centers its container when the scale or offset changes. Keep the
-- WildAuras anchor in control after every geometry change.
if type(WildAurasSAO_OnChangeGeometry) == "function" and not SAO.hookedGeometry then
    local orig = WildAurasSAO_OnChangeGeometry
    SAO.hookedGeometry = true
    WildAurasSAO_OnChangeGeometry = function(frame)
        orig(frame)
        if WA.SAO then
            WA.SAO:UpdateAnchorSize()
            WA.SAO:ApplyAnchor()
            WA.SAO:RefreshAnchorState()
        end
    end
end
