-- WildAuras - minimap button and addon compartment entry.
local addonName, WA = ...
local M = WA.Media
local Mini = {}
WA.Minimap = Mini

local TIP_LEFT = "Left click: open WildAuras"
local TIP_RIGHT = "Right click: toggle click-to-cast"
local DEFAULT_ANGLE = 215
local RING_GAP = 12

local function ToggleCast()
    WA:SetClickEnabled(not WA:ClickEnabled())
    WA:Print("Click-to-cast " .. (WA:ClickEnabled() and "on" or "off") .. ".")
end

function Mini:Init()
    -- A real button on the Minimap, like WildSpark and WildFPS do. Minimap
    -- button group add-ons gather these buttons, so one must exist.
    self:EnsureButton()
end

function Mini:OnClick(button)
    if button == "RightButton" then
        ToggleCast()
    elseif not WA:OpenUI() and WA.Options then
        WA.Options:Toggle()
    end
end

local function FillTooltip(tooltip)
    tooltip:AddLine("WildAuras", 0.31, 0.71, 1, true)
    tooltip:AddLine(TIP_LEFT, 0.62, 0.70, 0.80, false)
    tooltip:AddLine(TIP_RIGHT, 0.62, 0.70, 0.80, false)
end

function Mini:OnEnter(btn)
    if not GameTooltip then return end
    local owner = btn or UIParent
    if not owner or not owner.GetObjectType then owner = UIParent end
    if owner then
        GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    end
    FillTooltip(GameTooltip)
    GameTooltip:Show()
end

function Mini:OnLeave()
    if GameTooltip then GameTooltip:Hide() end
end

-- TOC callbacks (AddonCompartmentFunc / ...OnEnter / ...OnLeave) ---------------
-- The game calls Click(addonName, mouseButton) and Enter/Leave(addonName, button).
function WildAuras_OnAddonCompartmentClick(addonNameArg, mouseButton)
    local b = mouseButton
    if type(b) == "table" then b = b.buttonName end
    Mini:OnClick(b == "RightButton" and "RightButton" or "LeftButton")
end

function WildAuras_OnAddonCompartmentEnter(addonNameArg, btn)
    Mini:OnEnter(btn)
end

function WildAuras_OnAddonCompartmentLeave()
    Mini:OnLeave()
end

-- Minimap button ---------------------------------------------------------------
local function SavedAngle()
    local a = WA.db and WA.db.global and WA.db.global.minimap and WA.db.global.minimap.angle
    if type(a) ~= "number" then return DEFAULT_ANGLE end
    return a
end

local function UpdateButtonPosition(btn)
    if not (btn and Minimap and Minimap.GetCenter) then return end
    local width = 140
    if Minimap.GetWidth then
        width = Minimap:GetWidth() or 140
    end
    local radius = width / 2 + RING_GAP
    local angle = math.rad(SavedAngle())
    if btn.ClearAllPoints then btn:ClearAllPoints() end
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function DragButton()
    if not (Minimap and Minimap.GetCenter and GetCursorPosition) then return end
    local mx, my = Minimap:GetCenter()
    local scale = Minimap.GetEffectiveScale and Minimap:GetEffectiveScale() or 1
    local cx, cy = GetCursorPosition()
    if not (mx and my and cx and cy and scale and scale ~= 0) then return end
    local angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
    if WA.db and WA.db.global and WA.db.global.minimap then
        WA.db.global.minimap.angle = angle
    end
    UpdateButtonPosition(Mini.classicBtn)
end

function Mini:ApplyVisibility()
    local btn = self.classicBtn
    if not btn then return end
    local hide = false
    if WA.db and WA.db.global and WA.db.global.minimap then
        hide = WA.db.global.minimap.hide == true
    end
    if hide then btn:Hide() else btn:Show() end
end

function Mini:EnsureButton()
    local btn = self.classicBtn
    if btn then
        UpdateButtonPosition(btn)
        return btn
    end
    if not (Minimap and CreateFrame) then return nil end
    btn = CreateFrame("Button", "WildAurasMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    if btn.RegisterForDrag then btn:RegisterForDrag("LeftButton") end
    if btn.SetHighlightTexture then
        btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    end
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(M.minimap)
    icon:SetSize(17, 17)
    icon:SetPoint("TOPLEFT", 7, -6)
    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    btn:SetScript("OnClick", function(_, button) Mini:OnClick(button) end)
    btn:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", DragButton) end)
    btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    btn:SetScript("OnEnter", function(self) Mini:OnEnter(self) end)
    btn:SetScript("OnLeave", Mini.OnLeave)
    self.classicBtn = btn
    UpdateButtonPosition(btn)
    self:ApplyVisibility()
    return btn
end

function Mini:SetHidden(hide)
    if WA.db and WA.db.global and WA.db.global.minimap then
        WA.db.global.minimap.hide = hide == true
    end
    self:ApplyVisibility()
end

-- Addon compartment entry ------------------------------------------------------
-- The .toc metadata (AddonCompartmentFunc*) adds the menu entry at
-- PLAYER_ENTERING_WORLD. The helpers below check that entry and add it by hand
-- if it is missing.
local function Plain(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    return text:lower()
end

function Mini:HasCompartment()
    local frame = _G.AddonCompartmentFrame
    return frame ~= nil and frame.RegisterAddon ~= nil
end

function Mini:InCompartmentList()
    local frame = _G.AddonCompartmentFrame
    if not (frame and type(frame.registeredAddons) == "table") then return false end
    for _, entry in ipairs(frame.registeredAddons) do
        if entry == self.button then return true end
        if type(entry) == "table" and Plain(entry.text):find("wildauras", 1, true) then
            return true
        end
    end
    return false
end

function Mini:MakeData()
    return {
        text = addonName or "WildAuras",
        icon = M.minimap,
        notCheckable = true,
        registerForAnyClick = true,
        func = function(_, menuInputData, _, _, clickType)
            local b = clickType
            if type(menuInputData) == "table" and menuInputData.buttonName then b = menuInputData.buttonName end
            if type(b) ~= "string" then b = "LeftButton" end
            Mini:OnClick(b == "RightButton" and "RightButton" or "LeftButton")
        end,
        funcOnEnter = function(_, btn) Mini:OnEnter(btn) end,
        funcOnLeave = function() Mini:OnLeave() end,
    }
end

function Mini:RegisterDirect()
    local frame = _G.AddonCompartmentFrame
    if not (frame and type(frame.RegisterAddon) == "function") then return false end
    if self:InCompartmentList() then return true end
    if not self.button then self.button = self:MakeData() end
    local ok = pcall(frame.RegisterAddon, frame, self.button)
    if ok and self:InCompartmentList() then
        self.directTried = true
        if frame.UpdateDisplay then pcall(frame.UpdateDisplay, frame) end
        return true
    end
    return false
end

function Mini:EnsureVisible(final)
    self:EnsureButton()
    if self:InCompartmentList() then return true end
    if self:HasCompartment() then
        if self:RegisterDirect() then return true end
    end
    return self.classicBtn ~= nil
end

local function ScheduleCheck(delay, final)
    if C_Timer and C_Timer.After then
        C_Timer.After(delay, function()
            if WA.Minimap and WA.Minimap.EnsureVisible then WA.Minimap:EnsureVisible(final == true) end
        end)
    end
end

function Mini:OnEnteringWorld()
    self:EnsureButton()
    self:EnsureVisible()
    -- The minimap can load late. Check the compartment entry again shortly
    -- after, and add it by hand if the .toc entry is missing.
    ScheduleCheck(1)
    ScheduleCheck(3)
    ScheduleCheck(8, true)
end

function Mini:Create()
    return self:EnsureButton()
end

-- Diagnostic text for /wa debug.
function Mini:DebugInfo()
    local frame = _G.AddonCompartmentFrame
    return string.format("minimap: button=%s shown=%s via=%s compartment: frame=%s register=%s list=%s inList=%s classic=%s",
        tostring(self.classicBtn ~= nil),
        tostring(self.classicBtn ~= nil and self.classicBtn:IsShown() == true),
        tostring(self.via or "minimap"),
        tostring(frame ~= nil),
        tostring(frame ~= nil and frame.RegisterAddon ~= nil),
        tostring(frame ~= nil and type(frame.registeredAddons) == "table" and #frame.registeredAddons or 0),
        tostring(self:InCompartmentList()),
        tostring(self.classicBtn ~= nil))
end
