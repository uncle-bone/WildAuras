-- WildAuras - movable HUD anchors and on-screen edit mode.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local A = { groups = {}, order = {} }
WA.Anchors = A

local SNAP_STEP = 32
local ACCENT = { 0.310, 0.706, 1.000 }
local LOCK_COLOR = { 0.96, 0.78, 0.42 }
local GROUP_PAGES = {
    main = "class-layout", cooldown = "class-layout", healing = "class-layout", aspects = "class-layout", totems = "class-layout",
    consumables = "class-layout", ranged = "class-layout", melee = "class-layout", resource = "class-layout",
    cast = "class-layout", targetcast = "class-layout", pet = "class-layout", buffs = "class-layout",
    procglow = "class-overview", saowidget = "class-overview",
    bossFrames = "boss-info", bossTip = "boss-info",
    raidTimers = "raid-packs", raidAlerts = "raid-packs", raidPrewarns = "raid-packs", pullTimer = "raid-packs",
    raidTools = "raid-tools", breakTimer = "raid-tools", readyCheck = "raid-tools", raidNote = "raid-tools", raidAssign = "raid-tools",
    raidReminder = "raid-reminder", raidHealerMana = "raid-group", raidCoTankFrame = "raid-group",
    raidCast = "raid-extras", raidPower = "raid-extras", raidShield = "raid-extras", raidBerserk = "raid-extras",
    raidWarn = "raid-extras", raidCircle = "raid-extras", raidIcons = "raid-extras", raidLargeIcons = "raid-extras",
    raidCoTank = "raid-extras", raidCooldowns = "raid-extras", raidKick = "raid-extras", raidRequests = "raid-extras",
    gearSets = "gear-sets", gearTrinkets = "gear-sets",
}

function A:Snap(value)
    return math.floor(value / SNAP_STEP + 0.5) * SNAP_STEP
end

function A:SettingsPageFor(key)
    return GROUP_PAGES[key] or "overview"
end

-- Per-module lock: a locked module keeps its position. Drag, auto-reflow and
-- Reset Positions skip it until it is unlocked again with Right Click.
function A:IsLocked(key)
    local locked = WA.profile and WA.profile.anchorsLocked
    return type(locked) == "table" and locked[key] == true
end

function A:BeginSuppressReflow()
    self._suppressReflow = (self._suppressReflow or 0) + 1
end

function A:EndSuppressReflow()
    local n = (self._suppressReflow or 0) - 1
    if n < 0 then n = 0 end
    self._suppressReflow = n
end

-- Reflow is off in edit mode, test mode, level 60 preview and while a mode
-- change refreshes the bars, so sample layouts never push saved anchors.
function A:IsReflowSuppressed()
    if (self._suppressReflow or 0) > 0 then return true end
    if WA.IsEditMode and WA:IsEditMode() then return true end
    local hud = WA.profile and WA.profile.hud
    if type(hud) == "table" and hud.test == true then return true end
    if WA.module and WA.module.MaxPreview and WA.module:MaxPreview() then return true end
    return false
end

function A:DisableGroup(key)
    local handled = false
    local tools = WA.RaidTools
    if tools and tools.DisableGroup and tools:DisableGroup(key) then
        handled = true
    elseif (key == "bossFrames" or key == "bossTip") and WA.BossInfo and WA.BossInfo.SetOption then
        WA.BossInfo:SetOption(key == "bossFrames" and "frames" or "tip", false)
        handled = true
    elseif (key == "gearSets" or key == "gearTrinkets") and WA.Gear and WA.Gear.DisableGroup then
        if WA.Gear:DisableGroup(key) then handled = true end
    elseif key == "pullTimer" and WA.PullTimer then
        if WA.PullTimer.Cancel then WA.PullTimer:Cancel() end
        handled = true
    elseif (key == "raidTimers" or key == "raidAlerts" or key == "raidPrewarns") and WA.Raid then
        if key == "raidTimers" and WA.Raid.SetTimersOn then WA.Raid:SetTimersOn(false); handled = true
        elseif key == "raidAlerts" and WA.Raid.SetAlertsOn then WA.Raid:SetAlertsOn(false); handled = true
        elseif key == "raidPrewarns" and WA.Raid.SetPrewarnsOn then WA.Raid:SetPrewarnsOn(false); handled = true
        end
    end
    local classKey = key == "saowidget" and "procglow" or key
    if not handled then
        local mod = WA.module
        if mod and mod.SetGroupEnabled and (classKey == "procglow" or (mod.groups and mod.groups[classKey])) then
            mod:SetGroupEnabled(classKey, false)
            handled = true
        end
    end
    if not handled then
        if WA.profile then
            WA.profile.groups = WA.profile.groups or {}
            WA.profile.groups[classKey] = false
        end
        self:SetGroupEnabled(key, false)
    end
    self:SetGroupEnabled(key, false)
    return handled
end

local function EnsureHud()
    if WA.Runtime then WA.Runtime:CreateHud() end
    return WA.Hud
end

function A:RegisterGroup(key, frame, label)
    local edit = CreateFrame("Button", nil, EnsureHud())
    edit:SetFrameStrata("MEDIUM")
    edit:SetFrameLevel(90)
    edit:SetSize(180, 70)
    -- Light translucent fill so the real widgets stay visible under the box.
    local bg = edit:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(edit)
    bg:SetTexture(M.white)
    bg:SetVertexColor(0.05, 0.12, 0.20, 0.16)
    edit.bg = bg
    -- Thin blue border around the group.
    local border = {}
    for i = 1, 4 do
        local line = edit:CreateTexture(nil, "ARTWORK")
        line:SetTexture(M.white)
        line:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)
        border[i] = line
    end
    border[1]:SetPoint("TOPLEFT", 0, 0); border[1]:SetPoint("TOPRIGHT", 0, 0); border[1]:SetHeight(2)
    border[2]:SetPoint("BOTTOMLEFT", 0, 0); border[2]:SetPoint("BOTTOMRIGHT", 0, 0); border[2]:SetHeight(2)
    border[3]:SetPoint("TOPLEFT", 0, 0); border[3]:SetPoint("BOTTOMLEFT", 0, 0); border[3]:SetWidth(2)
    border[4]:SetPoint("TOPRIGHT", 0, 0); border[4]:SetPoint("BOTTOMRIGHT", 0, 0); border[4]:SetWidth(2)
    edit.border = border
    -- Small name chip that sits above the group (the drag handle).
    local bar = edit:CreateTexture(nil, "OVERLAY")
    bar:SetTexture(M.pill)
    bar:SetSize(120, 22)
    W.Slice(bar, 8)
    bar:SetVertexColor(0.04, 0.07, 0.11, 0.95)
    edit.bar = bar
    local dot = edit:CreateTexture(nil, "OVERLAY")
    dot:SetTexture(M.white)
    dot:SetSize(4, 12)
    dot:SetPoint("LEFT", bar, "LEFT", 6, 0)
    dot:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    edit.dot = dot
    local text = W.FS(edit, "displaySemi", 12, C.white, label or key, "OUTLINE")
    text:SetPoint("CENTER", bar, "CENTER", 4, 0)
    text:SetJustifyH("CENTER")
    edit.label = text
    edit:EnableMouse(false)
    edit:Hide()

    if WA.profile and type(WA.profile.anchors) == "table" and WA.profile.anchors[key] == nil and WA.DefaultProfile then
        local da = WA.DefaultProfile().anchors[key]
        if da then WA.profile.anchors[key] = { x = da.x, y = da.y } end
    end
    local grp = { key = key, label = label or key, frame = frame, edit = edit, w = 180, h = 32, enabled = true }
    self.groups[key] = grp
    self.order[#self.order + 1] = key

    edit:SetScript("OnMouseDown", function(_, button)
        if not WA:IsEditMode() then return end
        local shift = IsShiftKeyDown and IsShiftKeyDown()
        if shift and button == "LeftButton" then
            edit._drag = nil
            edit:SetScript("OnUpdate", nil)
            if GameTooltip then GameTooltip:Hide() end
            WA:OpenSettingsFromEdit(self:SettingsPageFor(key))
            return
        elseif shift and button == "RightButton" then
            edit._drag = nil
            edit:SetScript("OnUpdate", nil)
            if GameTooltip then GameTooltip:Hide() end
            self:DisableGroup(key)
            return
        elseif button == "RightButton" then
            edit._drag = nil
            edit:SetScript("OnUpdate", nil)
            if GameTooltip then GameTooltip:Hide() end
            local locked = not self:IsLocked(key)
            self:SetLocked(key, locked)
            if locked then
                WA:Print(grp.label .. " locked in place. Right-click it in edit mode to unlock.")
            else
                WA:Print(grp.label .. " unlocked. You can move it again.")
            end
            return
        end
        if button ~= "LeftButton" then return end
        if self:IsLocked(key) then
            edit._drag = nil
            edit:SetScript("OnUpdate", nil)
            WA:Print(grp.label .. " is locked in place. Right-click it in edit mode to unlock it first.")
            return
        end
        local px, py = GetCursorPosition()
        local anchor = WA.profile.anchors[key]
        edit._drag = { px = px, py = py, x = anchor.x, y = anchor.y, moved = false }
        edit:SetScript("OnUpdate", function()
            local drag = edit._drag
            if not drag then return end
            if not IsMouseButtonDown("LeftButton") then
                edit._drag = nil
                edit:SetScript("OnUpdate", nil)
                if WA.Click then WA.Click:RequestRebuild() end
                return
            end
            local mx, my = GetCursorPosition()
            local scale = UIParent:GetEffectiveScale() or 1
            local dx = (mx - drag.px) / scale
            local dy = (my - drag.py) / scale
            if math.abs(dx) + math.abs(dy) > 0 then drag.moved = true end
            local nx = math.max(-3000, math.min(3000, drag.x + dx))
            local ny = math.max(-3000, math.min(3000, drag.y + dy))
            nx = self:Snap(nx)
            ny = self:Snap(ny)
            if WA.profile.anchors[key].x ~= nx or WA.profile.anchors[key].y ~= ny then
                WA.profile.anchors[key].x = nx
                WA.profile.anchors[key].y = ny
                self:ApplyGroup(key)
            end
        end)
    end)
    edit:SetScript("OnMouseUp", function()
        edit._drag = nil
        edit:SetScript("OnUpdate", nil)
        if WA.Click then WA.Click:RequestRebuild() end
    end)
    edit:SetScript("OnEnter", function()
        if GameTooltip then
            GameTooltip:SetOwner(edit, "ANCHOR_TOP")
            GameTooltip:AddLine(grp.label, 0.95, 0.97, 1, true)
            if self:IsLocked(key) then
                GameTooltip:AddLine("Locked in place. This module cannot move, and other bars cannot push it.", 0.62, 0.70, 0.80, true)
                GameTooltip:AddLine("Right Click: unlock this module.", 0.96, 0.78, 0.42, true)
            else
                GameTooltip:AddLine("Hold Left Click to move this module. It snaps to the 32 px grid. Positions are saved per character.", 0.62, 0.70, 0.80, true)
                GameTooltip:AddLine("Right Click: lock this module in place.", 0.96, 0.78, 0.42, true)
            end
            GameTooltip:AddLine("Shift + Left Click: open settings for this module.", 0.62, 0.70, 0.80, true)
            GameTooltip:AddLine("Shift + Right Click: disable this module.", 0.62, 0.70, 0.80, true)
            GameTooltip:Show()
        end
    end)
    edit:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    self:UpdateEditStyle(key)
    self:ApplyGroup(key)
    return grp
end

function A:UpdateEditStyle(key)
    local grp = self.groups[key]
    if not grp then return end
    local edit = grp.edit
    local locked = self:IsLocked(key)
    grp.locked = locked
    local r, g, b = ACCENT[1], ACCENT[2], ACCENT[3]
    if locked then r, g, b = LOCK_COLOR[1], LOCK_COLOR[2], LOCK_COLOR[3] end
    for _, line in ipairs(edit.border or {}) do line:SetVertexColor(r, g, b, 0.95) end
    if edit.dot then edit.dot:SetVertexColor(r, g, b, 1) end
    if edit.bar then
        if locked then edit.bar:SetVertexColor(0.16, 0.11, 0.04, 0.96)
        else edit.bar:SetVertexColor(0.04, 0.07, 0.11, 0.95) end
    end
    if edit.label then
        local text = locked and (grp.label .. "  (LOCKED)") or grp.label
        if edit.label:GetText() ~= text then edit.label:SetText(text) end
    end
end

function A:SetLocked(key, locked)
    local grp = self.groups[key]
    if not grp or not WA.profile then return end
    locked = locked == true
    if type(WA.profile.anchorsLocked) ~= "table" then WA.profile.anchorsLocked = {} end
    if locked then WA.profile.anchorsLocked[key] = true else WA.profile.anchorsLocked[key] = nil end
    grp.edit._drag = nil
    grp.edit:SetScript("OnUpdate", nil)
    self:UpdateEditStyle(key)
    self:ApplyGroup(key)
    if WA.Click and WA.Click.RequestRebuild then WA.Click:RequestRebuild() end
end

function A:RefreshLocks()
    for key in pairs(self.groups) do
        self:UpdateEditStyle(key)
        self:ApplyGroup(key)
    end
end

function A:GetAnchor(key)
    local anchors = WA.profile and WA.profile.anchors
    return anchors and anchors[key] or { x = 0, y = 0 }
end

function A:SetGroupEnabled(key, enabled)
    local grp = self.groups[key]
    if not grp then return end
    grp.enabled = enabled ~= false
    if not grp.enabled then
        grp.edit:Hide()
        grp.edit:EnableMouse(false)
    elseif WA:IsEditMode() then
        grp.edit:Show()
        grp.edit:EnableMouse(true)
    end
end

function A:IsGroupEnabled(key)
    local grp = self.groups[key]
    return grp == nil or grp.enabled ~= false
end

local function CombatLocked()
    return InCombatLockdown and InCombatLockdown() and true or false
end

local function FrameIsProtected(frame)
    if not frame or not frame.IsProtected then return false end
    local ok, protected = pcall(frame.IsProtected, frame)
    return ok and protected == true
end

function A:FlushPendingApply()
    if CombatLocked() then return end
    local pending = self._pendingApply
    if not pending then return end
    self._pendingApply = nil
    for key in pairs(pending) do self:ApplyGroup(key) end
end

function A:ApplyGroup(key)
    local grp = self.groups[key]
    if not grp then return end
    -- Moving or resizing a protected frame in combat is blocked by the client.
    -- Keep the new bounds and anchor data and apply them after combat ends.
    if CombatLocked() and (FrameIsProtected(grp.frame) or FrameIsProtected(grp.edit)) then
        self._pendingApply = self._pendingApply or {}
        self._pendingApply[key] = true
        return
    end
    if self._pendingApply then self._pendingApply[key] = nil end
    local anchor = self:GetAnchor(key)
    local scale = WA:GetScale()
    grp.frame:ClearAllPoints()
    grp.frame:SetPoint("CENTER", UIParent, "CENTER", anchor.x, anchor.y)
    grp.frame:SetScale(scale)
    -- Keep the group frame the same size as the edit box content area so
    -- modules that anchor from its edges or corners stay centered in the box.
    grp.frame:SetSize(grp.w, grp.h)
    grp.edit:ClearAllPoints()
    grp.edit:SetPoint("CENTER", UIParent, "CENTER", anchor.x, anchor.y)
    grp.edit:SetSize(math.max(44, grp.w * scale + 18), math.max(44, grp.h * scale + 18))
    local labelW = grp.edit.label:GetStringWidth() or 60
    local chipW = math.max(56, labelW + 26)
    grp.edit.bar:SetSize(chipW, 22)
    grp.edit.bar:ClearAllPoints()
    grp.edit.bar:SetPoint("BOTTOM", grp.edit, "TOP", 0, 3)
end

function A:ApplyAll()
    for key in pairs(self.groups) do
        self:ApplyGroup(key)
    end
end

local REFLOW_TOUCH = 8

-- Move only enabled groups that directly touch the old edge of a resized group.
-- The move continues through the touching chain on that side, and stops there.
-- Groups on the other side of the screen or without horizontal overlap do not move.
function A:ReflowAround(key, oldW, oldH, newW, newH)
    if self:IsReflowSuppressed() then return end
    local anchors = WA.profile and WA.profile.anchors
    local ka = anchors and anchors[key]
    if not ka or type(ka.x) ~= "number" or type(ka.y) ~= "number" then return end
    local scale = WA:GetScale()
    local x, y = ka.x, ka.y
    local oldL = x - oldW * scale / 2
    local oldR = x + oldW * scale / 2
    local oldB = y - oldH * scale / 2
    local oldT = y + oldH * scale / 2
    local newL = x - newW * scale / 2
    local newR = x + newW * scale / 2
    local newB = y - newH * scale / 2
    local newT = y + newH * scale / 2
    if oldL == newL and oldR == newR and oldB == newB and oldT == newT then return end
    local queue = { { oldL = oldL, oldR = oldR, oldB = oldB, oldT = oldT, newL = newL, newR = newR, newB = newB, newT = newT } }
    local moved = { [key] = true }
    local changes = {}
    local qi = 1
    while qi <= #queue do
        local src = queue[qi]
        qi = qi + 1
        for otherKey, grp in pairs(self.groups) do
            local visible = (not grp.frame) or (not grp.frame.IsShown) or grp.frame:IsShown()
            if not moved[otherKey] and grp.enabled and grp.boundsReady and visible and not self:IsLocked(otherKey) then
                local oa = anchors[otherKey]
                if oa and type(oa.x) == "number" and type(oa.y) == "number" then
                    local l = oa.x - grp.w * scale / 2
                    local r = oa.x + grp.w * scale / 2
                    local b = oa.y - grp.h * scale / 2
                    local t = oa.y + grp.h * scale / 2
                    local overlapX = math.min(r, src.oldR) - math.max(l, src.oldL) > 1
                    local overlapY = math.min(t, src.oldT) - math.max(b, src.oldB) > 1
                    local dx, dy = 0, 0
                    if overlapX then
                        if math.abs(b - src.oldT) <= REFLOW_TOUCH and src.newT ~= src.oldT then
                            dy = src.newT - src.oldT
                        elseif math.abs(t - src.oldB) <= REFLOW_TOUCH and src.newB ~= src.oldB then
                            dy = src.newB - src.oldB
                        end
                    end
                    if overlapY and dy == 0 then
                        if math.abs(r - src.oldL) <= REFLOW_TOUCH and src.newL ~= src.oldL then
                            dx = src.newL - src.oldL
                        elseif math.abs(l - src.oldR) <= REFLOW_TOUCH and src.newR ~= src.oldR then
                            dx = src.newR - src.oldR
                        end
                    end
                    if dx ~= 0 or dy ~= 0 then
                        moved[otherKey] = true
                        changes[otherKey] = { x = oa.x + dx, y = oa.y + dy }
                        queue[#queue + 1] = {
                            oldL = l, oldR = r, oldB = b, oldT = t,
                            newL = l + dx, newR = r + dx, newB = b + dy, newT = t + dy,
                        }
                    end
                end
            end
        end
    end
    for otherKey, c in pairs(changes) do
        anchors[otherKey].x = c.x
        anchors[otherKey].y = c.y
        self:ApplyGroup(otherKey)
    end
end

function A:SetBounds(key, width, height, reflow)
    local grp = self.groups[key]
    if not grp then return end
    width = math.max(1, width or 24)
    height = math.max(1, height or 24)
    if grp.w == width and grp.h == height then return end
    local oldW, oldH = grp.w, grp.h
    local first = not grp.boundsReady
    grp.boundsReady = true
    if reflow and not first and not self:IsReflowSuppressed() then
        self:ReflowAround(key, oldW, oldH, width, height)
    end
    grp.w, grp.h = width, height
    self:ApplyGroup(key)
end

function A:ResetPositions()
    local def = WA.DefaultProfile().anchors
    for key in pairs(self.groups) do
        if def[key] and not self:IsLocked(key) then
            WA.profile.anchors[key] = { x = def[key].x, y = def[key].y }
        end
    end
    self:ApplyAll()
    if WA.Runtime then WA.Runtime:RequestRefresh() end
    if WA.Click then WA.Click:RequestRebuild() end
end

function A:EnsureBanner()
    if self.banner then return self.banner end
    local b = CreateFrame("Frame", "WildAurasEditBanner", UIParent)
    b:SetSize(560, 46)
    b:SetPoint("TOP", UIParent, "TOP", 0, -64)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(120)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(b)
    bg:SetTexture(M.pill)
    W.Slice(bg, 12)
    local dot = b:CreateTexture(nil, "ARTWORK")
    dot:SetTexture(M.white)
    dot:SetSize(8, 8)
    dot:SetPoint("LEFT", 18, 0)
    dot:SetVertexColor(0.31, 0.71, 1, 1)
    local title = W.FS(b, "displaySemi", 14, C.text, "EDIT MODE")
    title:SetPoint("LEFT", 32, 0)
    local desc = W.FS(b, "body", 12, C.dim, "· Drag: move · Right click: lock / unlock · 32 px grid")
    desc:SetPoint("LEFT", title, "RIGHT", 8, 0)
    local done = W.Button(b, "Done", { primary = true, height = 28, fontSize = 12, onClick = function()
        WA:SetEditMode(false)
    end })
    done:SetPoint("RIGHT", -10, 0)
    b:Hide()
    self.banner = b
    self.doneButton = done
    return b
end

local function CreateLine(grid, horizontal)
    local line = grid:CreateTexture(nil, "BACKGROUND")
    line:SetTexture(M.white)
    if horizontal then
        line:SetHeight(1)
        line:SetVertexColor(0.31, 0.71, 1, 0.10)
    else
        line:SetWidth(1)
        line:SetVertexColor(0.31, 0.71, 1, 0.10)
    end
    return line
end

function A:EnsureGrid()
    if self.grid then return self.grid end
    local grid = CreateFrame("Frame", "WildAurasEditGrid", UIParent)
    grid:SetAllPoints(UIParent)
    grid:SetFrameStrata("LOW")
    grid:SetFrameLevel(1)
    grid:EnableMouse(false)
    grid.hLines, grid.vLines = {}, {}
    for i = 1, 140 do grid.hLines[i] = CreateLine(grid, true) end
    for i = 1, 80 do grid.vLines[i] = CreateLine(grid, false) end
    grid:Hide()
    self.grid = grid
    return grid
end

function A:UpdateGrid()
    local grid = self:EnsureGrid()
    local w = UIParent:GetWidth() or 1920
    local h = UIParent:GetHeight() or 1080
    local cx, cy = w / 2, h / 2
    local horizon = math.floor(cy / SNAP_STEP)
    for i, line in ipairs(grid.hLines) do
        local k = i - horizon
        local y = k * SNAP_STEP
        if i <= horizon * 2 + 1 then
            line:ClearAllPoints()
            line:SetPoint("CENTER", grid, "CENTER", 0, y)
            line:SetWidth(w)
            line:SetVertexColor(0.31, 0.71, 1, k == 0 and 0.22 or 0.10)
            line:Show()
        else
            line:Hide()
        end
    end
    local vert = math.floor(cx / SNAP_STEP)
    for i, line in ipairs(grid.vLines) do
        local k = i - vert
        local x = k * SNAP_STEP
        if i <= vert * 2 + 1 then
            line:ClearAllPoints()
            line:SetPoint("CENTER", grid, "CENTER", x, 0)
            line:SetHeight(h)
            line:SetVertexColor(0.31, 0.71, 1, k == 0 and 0.22 or 0.10)
            line:Show()
        else
            line:Hide()
        end
    end
end

function A:SetEditMode(on)
    on = on == true
    local grid = self:EnsureGrid()
    if on then
        self:UpdateGrid()
        grid:Show()
    else
        grid:Hide()
        if self.grid then self.grid:Hide() end
    end
    for key in pairs(self.groups) do
        local grp = self.groups[key]
        if on then
            self:UpdateEditStyle(key)
            self:ApplyGroup(key)
            if self:IsGroupEnabled(key) then
                grp.edit:Show()
                grp.edit:EnableMouse(true)
            else
                grp.edit:Hide()
                grp.edit:EnableMouse(false)
            end
        else
            grp.edit._drag = nil
            grp.edit:SetScript("OnUpdate", nil)
            grp.edit:Hide()
            grp.edit:EnableMouse(false)
        end
    end
    local banner = self:EnsureBanner()
    if on then banner:Show() else banner:Hide() end
    if WA.Click then WA.Click:RequestRebuild() end
end
