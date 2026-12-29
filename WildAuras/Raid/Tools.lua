-- WildAuras - Raid Tools: marker bar, ready check, break timer, raid notes,
-- assignments, invite list and consumable checklist.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local R = WA.Runtime

local tools = {
    id = "raidtools",
    secondary = true,
    title = "Raid Tools",
    enabled = false,
    available = true,
    rcStatus = {},
    chunks = {},
}
WA.RaidTools = tools
WA.Host:RegisterModule(tools)

local BAR_W, BAR_H = 484, 40
local BREAK_W, BREAK_H = 300, 48
local READY_W, READY_H = 340, 140
local PANEL_W = 330
local PREFIX = "WildAuras"
local CHUNK = 180
local MSG_TAG = "RT"
local WORLD = { 5, 6, 3, 2, 7, 1, 4, 8 }
local MARK_NAMES = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }
local ASSIGN_KINDS = { "Kick", "Soak", "CC", "Cooldown", "Other" }
local BREAK_PRESETS = { 3, 5, 10, 15 }

local function FrameProtectedInCombat(frame)
    if not (InCombatLockdown and InCombatLockdown()) or not frame then return false end
    if not frame.IsProtected then return false end
    local ok, protected = pcall(frame.IsProtected, frame)
    return ok and protected == true
end
local REMINDER_POOL = 8
local REQUEST_KINDS = {
    innervate = { label = "Innervate" },
    pi = { label = "Power Infusion" },
    powerinfusion = { label = "Power Infusion" },
    manatide = { label = "Mana Tide Totem" },
    soulstone = { label = "Soulstone" },
    rebirth = { label = "Rebirth" },
    bop = { label = "Blessing of Protection" },
    freedom = { label = "Blessing of Freedom" },
}


local function Prof()
    local prof = WA.profile
    if not prof then return {} end
    prof.raidTools = prof.raidTools or {}
    local p = prof.raidTools
    if p.enabled == nil then p.enabled = true end
    if p.showBar == nil then p.showBar = true end
    if p.hideSolo == nil then p.hideSolo = false end
    if type(p.toolbar) ~= "table" then p.toolbar = {} end
    if tonumber(p.toolbar.pull) == nil then p.toolbar.pull = 10 end
    if tonumber(p.breakSeconds) == nil then p.breakSeconds = 300 end
    if p.announceReady == nil then p.announceReady = true end
    if type(p.note) ~= "string" then p.note = "" end
    if p.noteShow == nil then p.noteShow = true end
    if type(p.assigns) ~= "table" then p.assigns = {} end
    if tonumber(p.assignKind) == nil then p.assignKind = 1 end
    if type(p.invites) ~= "table" then p.invites = {} end
    if type(p.consumables) ~= "table" then p.consumables = {} end
    if p.packCast == nil then p.packCast = true end
    if p.packPower == nil then p.packPower = true end
    if p.packShield == nil then p.packShield = true end
    if p.packBerserk == nil then p.packBerserk = true end
    if p.packBerserkBar == nil then p.packBerserkBar = true end
    if p.packReminder == nil then p.packReminder = true end
    if p.reminderScope == nil then p.reminderScope = "always" end
    if p.reminderScopeMigrated ~= true then
        if p.reminderScope == "boss" then p.reminderScope = "always" end
        p.reminderScopeMigrated = true
    end
    if type(p.trackedBuffs) ~= "table" then p.trackedBuffs = {} end
    if p.packWarn == nil then p.packWarn = true end
    if p.packCircle == nil then p.packCircle = true end
    if p.packIcons == nil then p.packIcons = true end
    if p.packLargeIcons == nil then p.packLargeIcons = true end
    if p.packCoTank == nil then p.packCoTank = true end
    if p.announceRole == nil then p.announceRole = false end
    if p.packCooldowns == nil then p.packCooldowns = true end
    if p.packKick == nil then p.packKick = true end
    if p.packRequests == nil then p.packRequests = true end
    if p.packTaunt == nil then p.packTaunt = true end
    if p.autoCooldowns == nil then p.autoCooldowns = true end
    if p.autoKick == nil then p.autoKick = true end
    if p.targetSwap == nil then p.targetSwap = true end
    if p.requestSound == nil then p.requestSound = true end
    if type(p.kickOrder) ~= "table" then p.kickOrder = {} end
    if tonumber(p.kickIndex) == nil then p.kickIndex = 1 end
    return p
end

local function Trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function ShortName(name)
    name = tostring(name or "")
    local first = name:match("^([^%-]+)") or name
    return Trim(first)
end

local function CleanField(s)
    s = tostring(s or "")
    s = s:gsub("[\r\n\t|]", " ")
    return Trim(s)
end

local function InGroup()
    if IsInGroup then local ok, v = pcall(IsInGroup); if ok then return U.Bool(v) == true end end
    return false
end

local function InRaid()
    if IsInRaid then local ok, v = pcall(IsInRaid); if ok then return U.Bool(v) == true end end
    return false
end

local function CanLead()
    if not InGroup() then return true end
    local ok1, l = pcall(UnitIsGroupLeader, "player")
    local ok2, a = pcall(UnitIsGroupAssistant, "player")
    return (ok1 and U.Bool(l) == true) or (ok2 and U.Bool(a) == true)
end

local function IsLeaderName(name)
    if not name then return false end
    if not InGroup() then return true end
    local short = name
    if Ambiguate then
        local ok, v = pcall(Ambiguate, name, "none")
        local sv = ok and U.Str(v) or nil
        if sv then short = sv end
    end
    local ok1, l = pcall(UnitIsGroupLeader, short)
    local ok2, a = pcall(UnitIsGroupAssistant, short)
    return (ok1 and U.Bool(l) == true) or (ok2 and U.Bool(a) == true)
end

local function GroupUnits()
    local out = {}
    local n = 0
    if GetNumGroupMembers then
        local ok, v = pcall(GetNumGroupMembers)
        if ok then n = U.Number(v) or 0 end
    end
    if InRaid() then
        for i = 1, n do out[#out + 1] = "raid" .. i end
    else
        out[#out + 1] = "player"
        for i = 1, math.max(0, n - 1) do out[#out + 1] = "party" .. i end
    end
    return out
end

local function PlayInfo(name)
    if WA.Raid and WA.Raid.PlayRaidSound then WA.Raid:PlayRaidSound(name or "info") end
end

-- Addon message sync ---------------------------------------------------------
function tools:Channel()
    local channel = WA.GroupChannel and WA.GroupChannel()
    if channel then return channel end
    return InRaid() and "RAID" or "PARTY"
end

function tools:SendChunks(kind, payload)
    payload = tostring(payload or "")
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
    local total = math.max(1, math.ceil(#payload / CHUNK))
    if total > 9 then return false, "too long" end
    for i = 1, total do
        local part = payload:sub((i - 1) * CHUNK + 1, i * CHUNK)
        local msg = string.format("%s|%s|%d|%d|%s", MSG_TAG, kind, i, total, part)
        for j = 1, 2 do
            local ok = pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, self:Channel())
            if ok then break end
        end
    end
    return true
end

function tools:OnAddonMessage(prefix, text, channel, sender)
    if prefix ~= PREFIX or type(text) ~= "string" then return end
    local kind, i, total, part = text:match("^" .. MSG_TAG .. "|([^|]+)|(%d+)|(%d+)|(.*)$")
    if not kind then return end
    i, total = tonumber(i), tonumber(total)
    if not i or not total or total < 1 or total > 9 then return end
    if channel ~= "RAID" and channel ~= "PARTY" and channel ~= "INSTANCE_CHAT" then return end
    local openKind = (kind == "CD" or kind == "REQ" or kind == "KICK" or kind == "REP")
    if not openKind and not IsLeaderName(sender) then return end
    if kind == "BRK" then
        local secs = tonumber(part)
        if secs and secs >= 1 and secs <= 3600 then self:StartBreak(secs, true, sender) end
        return
    elseif kind == "BRKC" then
        self:CancelBreak(true)
        return
    elseif kind == "NOTE" then
        self:ReceiveNote(part, sender)
        return
    elseif kind == "ASG" then
        self:ReceiveAssignments(part)
        return
    end
    local key = tostring(sender or "unknown")
    local boxes = self.chunks[key]
    if not boxes then boxes = {}; self.chunks[key] = boxes end
    local box = boxes[kind]
    if not box or box.total ~= total then
        box = { total = total, got = 0, parts = {} }
        boxes[kind] = box
    end
    if box.parts[i] == nil then
        box.parts[i] = part
        box.got = box.got + 1
    end
    if box.got >= box.total then
        local all = {}
        for n = 1, box.total do all[n] = box.parts[n] or "" end
        boxes[kind] = nil
        local payload = table.concat(all)
        if kind == "NOTE" then
            self:ReceiveNote(payload, sender)
        elseif kind == "ASG" then
            self:ReceiveAssignments(payload)
        elseif kind == "CD" then
            self:ReceiveCooldown(payload, sender)
        elseif kind == "KICK" then
            self:ReceiveKick(payload, sender)
        elseif kind == "REQ" then
            self:ReceiveRequest(payload, sender)
        elseif kind == "REP" then
            self:ReceiveReply(payload, sender)
        end
    end
end

-- Frames ---------------------------------------------------------------------
local MARK_W, MARK_H = 270, 70
local MENU_W = 236
local MENU_ROW_H, MENU_HDR_H = 28, 22
local PULL_CHOICES = { 5, 8, 10, 12, 15, 20, 30 }
local TARGET_ICON = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"
local CLEAR_ICON = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"

local function StyledFrame(parent, width, height)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(width, height)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.pill)
    W.Slice(bg, 10)
    bg:SetVertexColor(0.028, 0.039, 0.058, 0.97)
    f.bg = bg
    f:EnableMouse(true)
    return f
end

local function MarkerCell(parent, x, y, iconTexture, title, desc, attrFn)
    local ok, c = pcall(CreateFrame, "Button", nil, parent, "SecureActionButtonTemplate")
    if not ok or not c then c = CreateFrame("Button", nil, parent) end
    c:SetSize(26, 26)
    c:SetPoint("TOPLEFT", x, -y)
    c:RegisterForClicks("AnyUp", "AnyDown")
    if c.SetAttribute then c:SetAttribute("useOnKeyDown", false) end
    local cbg = c:CreateTexture(nil, "BACKGROUND")
    cbg:SetAllPoints(c)
    cbg:SetTexture(M.chip)
    W.Slice(cbg, 8)
    cbg:SetVertexColor(1, 1, 1, 0.5)
    c.bg = cbg
    local icon = c:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(iconTexture)
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    c.icon = icon
    local active = c:CreateTexture(nil, "BORDER")
    active:SetAllPoints(c)
    active:SetTexture(M.pill)
    W.Slice(active, 8)
    active:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.95)
    active:SetAlpha(0)
    c.active = active
    local hover = c:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(c)
    hover:SetTexture(M.white)
    hover:SetVertexColor(1, 1, 1, 0.14)
    if attrFn then attrFn(c) end
    if title then W.Tip(c, title, desc) end
    return c
end

-- Compact raid tool: a small logo button with a marker tab. Left-click opens the
-- tool menu; the marker tab opens a two-row panel (world marks on top, target marks below).
function tools:CreateBar()
    if self.bar then return end
    local f = R:CreateGroupFrame("raidTools")
    WA.Anchors:RegisterGroup("raidTools", f, "RAID TOOLS")
    f:SetSize(56, 34)
    WA.Anchors:SetBounds("raidTools", 56, 34)

    local btn = CreateFrame("Button", nil, f)
    btn:SetSize(34, 34)
    btn:SetPoint("LEFT", f, "LEFT", 0, 0)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(btn)
    bg:SetTexture(M.pill)
    W.Slice(bg, 10)
    bg:SetVertexColor(0.035, 0.05, 0.075, 0.96)
    btn.bg = bg
    local logo = btn:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(M.logo)
    logo:SetSize(22, 22)
    logo:SetPoint("CENTER", 0, 1)
    btn.logo = logo
    local underline = btn:CreateTexture(nil, "ARTWORK")
    underline:SetTexture(M.white)
    underline:SetSize(16, 2)
    underline:SetPoint("BOTTOM", 0, 3)
    underline:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.92)
    btn.underline = underline
    local hover = btn:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(btn)
    hover:SetTexture(M.white)
    hover:SetVertexColor(1, 1, 1, 0.08)
    btn:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            self:CloseMenu()
            if WA.Options then WA.Options:Open("raid-tools") end
        else
            self:ToggleMenu()
        end
    end)
    btn:SetScript("OnEnter", function()
        bg:SetVertexColor(0.075, 0.11, 0.165, 0.98)
        if GameTooltip then
            GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Raid Tools", 0.95, 0.97, 1, true)
            GameTooltip:AddLine("Click: open raid tools.\nRight-click: open Raid Tools settings.\nDrag in edit mode to move.", 0.62, 0.70, 0.80, true)
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function()
        bg:SetVertexColor(0.035, 0.05, 0.075, 0.96)
        if GameTooltip then GameTooltip:Hide() end
    end)
    self.logoBtn = btn

    local tab = CreateFrame("Button", nil, f)
    tab:SetSize(22, 34)
    tab:SetPoint("LEFT", f, "LEFT", 34, 0)
    local tbg = tab:CreateTexture(nil, "BACKGROUND")
    tbg:SetAllPoints(tab)
    tbg:SetTexture(M.pill)
    W.Slice(tbg, 10)
    tbg:SetVertexColor(0.05, 0.072, 0.105, 0.96)
    tab.bg = tbg
    local ticon = tab:CreateTexture(nil, "ARTWORK")
    ticon:SetTexture(TARGET_ICON .. "6")
    ticon:SetSize(16, 16)
    ticon:SetPoint("CENTER", 0, 0)
    ticon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    tab.icon = ticon
    local thover = tab:CreateTexture(nil, "HIGHLIGHT")
    thover:SetAllPoints(tab)
    thover:SetTexture(M.white)
    thover:SetVertexColor(1, 1, 1, 0.08)
    tab:SetScript("OnClick", function() self:ToggleMarkers() end)
    tab:SetScript("OnEnter", function() tbg:SetVertexColor(0.075, 0.11, 0.165, 0.98) end)
    tab:SetScript("OnLeave", function() tbg:SetVertexColor(0.05, 0.072, 0.105, 0.96) end)
    W.Tip(tab, "Markers", "Click: show or hide the marker panel.")
    self.markerTab = tab

    f:Hide()
    self.bar = f
    self.barShown = false
end

function tools:CreateMenu()
    if self.menu then return end
    local f = StyledFrame(self.bar, MENU_W, 80)
    f:SetPoint("TOPLEFT", self.bar, "BOTTOMLEFT", -90, 6)
    f:Hide()
    self.menu = f
    self.menuRows = {}
    self.menuPage = nil
end

function tools:CreateMenuRow()
    local row = CreateFrame("Button", nil, self.menu)
    row:SetSize(MENU_W - 12, MENU_ROW_H)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    bg:SetTexture(M.pillSoft)
    W.Slice(bg, 9)
    bg:SetAlpha(0)
    row.bg = bg
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(row)
    hover:SetTexture(M.white)
    hover:SetVertexColor(1, 1, 1, 0.07)
    local label = W.FS(row, "bodySemi", 12, C.text, "")
    label:SetPoint("LEFT", 10, 0)
    label:SetJustifyH("LEFT")
    row.label = label
    local tag = W.FS(row, "body", 11, C.dim, "")
    tag:SetPoint("RIGHT", -10, 0)
    tag:SetJustifyH("RIGHT")
    row.tag = tag
    local arrowBtn = CreateFrame("Button", nil, row)
    arrowBtn:SetSize(26, 26)
    arrowBtn:SetPoint("RIGHT", -1, 0)
    local arrow = W.FS(arrowBtn, "bodySemi", 11, C.dim, ">")
    arrow:SetPoint("CENTER", 0, 0)
    arrow:SetJustifyH("CENTER")
    arrowBtn.label = arrow
    arrowBtn:SetScript("OnClick", function()
        if row._onArrow then row._onArrow() end
    end)
    arrowBtn:Hide()
    row.arrowBtn = arrowBtn
    row.arrow = arrow
    row:SetScript("OnEnter", function(self) if not self._disabled then bg:SetAlpha(self._selected and 0.8 or 0.55) end end)
    row:SetScript("OnLeave", function(self) if not self._disabled then bg:SetAlpha(self._selected and 0.55 or 0) end end)
    row:SetScript("OnClick", function(self)
        if self._disabled then return end
        if self._onClick then self._onClick() end
    end)
    return row
end

function tools:ConsumableTag()
    local p = Prof()
    local total = #(p.consumables or {})
    if total == 0 then return nil end
    local okN = 0
    for _, e in ipairs(p.consumables) do
        if self:ItemCount(e.id) >= (tonumber(e.need) or 1) then okN = okN + 1 end
    end
    return tostring(okN) .. "/" .. tostring(total) .. " ready"
end

function tools:MenuEntries()
    local p = Prof()
    local out = {}
    local function add(e) out[#out + 1] = e end
    local function row(e) e.kind = "row"; add(e) end
    if self.menuPage == "pull" then
        row({ text = "Pull timer", back = true, onClick = function() self.menuPage = nil; self:RefreshMenu() end })
        for _, n in ipairs(PULL_CHOICES) do
            row({ text = tostring(n) .. " seconds", indent = true, checked = (tonumber(p.toolbar.pull) or 10) == n, onClick = function()
                p.toolbar.pull = n
                self.menuPage = nil
                self:CloseMenu()
                if WA.PullTimer then WA.PullTimer:Request(n) end
                if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
            end })
        end
        return out
    elseif self.menuPage == "break" then
        row({ text = "Break timer", back = true, onClick = function() self.menuPage = nil; self:RefreshMenu() end })
        for _, n in ipairs(BREAK_PRESETS) do
            row({ text = tostring(n) .. " minutes", indent = true, checked = (tonumber(p.breakSeconds) or 300) == n * 60, onClick = function()
                p.breakSeconds = n * 60
                self.menuPage = nil
                self:CloseMenu()
                self:StartBreak(n * 60)
                if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
            end })
        end
        return out
    elseif self.menuPage == "cooldown" then
        row({ text = "Announce cooldown", back = true, onClick = function() self.menuPage = nil; self:RefreshMenu() end })
        for _, cd in ipairs(self:ClassCooldowns()) do
            row({ text = cd.name, tag = U.FormatDuration(cd.dur), onClick = function()
                self.menuPage = nil
                self:CloseMenu()
                self:AnnounceCooldown(cd.id)
                self:RefreshMenu()
            end })
        end
        return out
    elseif self.menuPage == "kick" then
        row({ text = "Kick rotation", back = true, onClick = function() self.menuPage = nil; self:RefreshMenu() end })
        local who, idx, total = self:KickState()
        local order = p.kickOrder or {}
        row({ text = "Next kicker", tag = who and (tostring(idx) .. "/" .. tostring(total) .. " " .. tostring(who)) or "not set", disabled = not who, onClick = function()
            self.menuPage = nil
            self:CloseMenu()
            self:NextKick()
        end })
        row({ text = "Reset to first", tag = order[1], disabled = #order == 0, onClick = function()
            self.menuPage = nil
            self:CloseMenu()
            self:ResetKickRotation()
        end })
        row({ text = "Clear rotation", disabled = #order == 0, onClick = function()
            self.menuPage = nil
            self:CloseMenu()
            self:SetKickRotation("")
        end })
        return out
    end
    local canRC = CanLead()
    row({ text = "Ready check", tag = (not canRC) and "leader or assist" or nil, disabled = not canRC, onClick = function()
        self:CloseMenu()
        self:StartReadyCheck()
    end })
    if WA.PullTimer and WA.PullTimer.active then
        local left = math.max(0, (WA.PullTimer.endsAt or 0) - GetTime())
        row({ text = "Stop the pull", tag = U.FormatTime(left), checked = true, onClick = function()
            if WA.PullTimer then WA.PullTimer:Cancel() end
            self:RefreshMenu()
        end })
    else
        row({ text = "Pull", tag = tostring(tonumber(p.toolbar.pull) or 10) .. " s", arrow = true, onClick = function()
            self:CloseMenu()
            if WA.PullTimer then WA.PullTimer:Request(tonumber(p.toolbar.pull) or 10) end
        end, onArrow = function()
            self.menuPage = "pull"
            self:RefreshMenu()
        end })
    end
    if self.breakEnds then
        local left = math.max(0, self.breakEnds - GetTime())
        row({ text = "Stop the break", tag = U.FormatTime(left), checked = true, onClick = function()
            self:CancelBreak(false)
            self:RefreshMenu()
        end })
    else
        row({ text = "Break", tag = tostring(math.floor((tonumber(p.breakSeconds) or 300) / 60)) .. " min", arrow = true, onClick = function()
            self:CloseMenu()
            self:StartBreak(tonumber(p.breakSeconds) or 300)
        end, onArrow = function()
            self.menuPage = "break"
            self:RefreshMenu()
        end })
    end
    row({ text = "Markers", tag = self.markersOpen and "shown" or nil, checked = self.markersOpen == true, onClick = function()
        self:CloseMenu()
        self:ToggleMarkers()
    end })
    add({ kind = "header", text = "Plans" })
    row({ text = "Raid note", tag = self.noteShown and "shown" or nil, checked = self.noteShown == true, onClick = function()
        self:CloseMenu()
        self:ToggleNotePanel()
    end })
    row({ text = "Share note", disabled = Trim(p.note) == "", onClick = function()
        self:CloseMenu()
        self:BroadcastNote()
    end })
    row({ text = "Assignments", tag = tostring(#(p.assigns or {})) .. " saved", onClick = function()
        self:CloseMenu()
        if WA.Options then WA.Options:Open("raid-tools") end
    end })
    row({ text = "Share assignments", disabled = #(p.assigns or {}) == 0, onClick = function()
        self:CloseMenu()
        self:BroadcastAssigns()
    end })
    add({ kind = "header", text = "Raid" })
    row({ text = "Invite all", tag = #(p.invites or {}) > 0 and (tostring(#(p.invites or {})) .. " names") or nil, disabled = #(p.invites or {}) == 0, onClick = function()
        self:CloseMenu()
        self:InviteAll()
    end })
    row({ text = "Consumables", tag = self:ConsumableTag(), onClick = function()
        self:CloseMenu()
        self:PrintConsumables()
    end })
    add({ kind = "header", text = "Extras" })
    local cds = self:ClassCooldowns()
    row({ text = "Announce cooldown", tag = #cds > 0 and (tostring(#cds) .. " spells") or nil, arrow = true, onClick = function()
        self.menuPage = "cooldown"
        self:RefreshMenu()
    end, onArrow = function()
        self.menuPage = "cooldown"
        self:RefreshMenu()
    end })
    local kickWho, kickIdx, kickTotal = self:KickState()
    row({ text = "Kick rotation", tag = kickWho and (tostring(kickIdx) .. "/" .. tostring(kickTotal) .. ": " .. tostring(kickWho)) or "not set", arrow = true, onClick = function()
        self.menuPage = "kick"
        self:RefreshMenu()
    end, onArrow = function()
        self.menuPage = "kick"
        self:RefreshMenu()
    end })
    row({ text = "Ask for Innervate", onClick = function()
        self:CloseMenu()
        self:RequestBuff("innervate")
        self:RefreshMenu()
    end })
    row({ text = "Ask for Power Infusion", onClick = function()
        self:CloseMenu()
        self:RequestBuff("pi")
        self:RefreshMenu()
    end })
    row({ text = "Ask for Mana Tide", onClick = function()
        self:CloseMenu()
        self:RequestBuff("manatide")
        self:RefreshMenu()
    end })
    row({ text = "Ask for Soulstone", onClick = function()
        self:CloseMenu()
        self:RequestBuff("soulstone")
        self:RefreshMenu()
    end })
    row({ text = "Ask for Rebirth", onClick = function()
        self:CloseMenu()
        self:RequestBuff("rebirth")
        self:RefreshMenu()
    end })
    if self.lastRequest and ((GetTime and GetTime() or 0) - (self.lastRequest.at or 0)) < 60 and REQUEST_KINDS[self.lastRequest.kind] then
        row({ text = "Reply: I can give " .. REQUEST_KINDS[self.lastRequest.kind].label, onClick = function()
            local kind = self.lastRequest and self.lastRequest.kind
            self:CloseMenu()
            self:ReplyRequest(kind)
            self:RefreshMenu()
        end })
    end
    row({ text = "Test taunt alert", onClick = function()
        self:CloseMenu()
        self:TauntAlert("Test", "Dummy", 355)
        self:RefreshMenu()
    end })
    row({ text = "Raid Tools settings", onClick = function()
        self:CloseMenu()
        if WA.Options then WA.Options:Open("raid-tools") end
    end })
    return out
end

function tools:RefreshMenu()
    if not self.menu then return end
    local entries = self:MenuEntries()
    local y = 8
    local used = 0
    for i, e in ipairs(entries) do
        local row = self.menuRows[i]
        if not row then row = self:CreateMenuRow(); self.menuRows[i] = row end
        used = i
        local isHeader = e.kind == "header"
        local h = isHeader and MENU_HDR_H or MENU_ROW_H
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 6, -y)
        row:SetSize(MENU_W - 12, h)
        row:Show()
        if isHeader then
            row.bg:SetAlpha(0)
            row.label:SetText(string.upper(e.text or ""))
            row.label:SetFont(M.fonts.bodySemi, 10, "")
            row.label:SetTextColor(C.accent[1], C.accent[2], C.accent[3], 1)
            row.label:ClearAllPoints()
            row.label:SetPoint("BOTTOMLEFT", 10, 5)
            row.tag:SetText("")
            row.arrowBtn:Hide()
            row._onClick = nil
            row._onArrow = nil
            row._disabled = true
            row._selected = false
            row:EnableMouse(false)
            row:SetAlpha(1)
        else
            row.label:SetText(e.text or "")
            row.label:SetFont(M.fonts.bodySemi, 12, "")
            row.label:ClearAllPoints()
            row.label:SetPoint("LEFT", e.indent and 24 or 10, 0)
            local col = e.disabled and C.faint or (e.checked and C.accent or C.text)
            row.label:SetTextColor(col[1], col[2], col[3], 1)
            row.tag:SetText(e.tag or "")
            row._selected = e.checked == true
            row.bg:SetAlpha(e.checked and 0.55 or 0)
            row._disabled = e.disabled == true
            row._onClick = e.onClick
            row._onArrow = e.onArrow
            row:SetAlpha(e.disabled and 0.5 or 1)
            row:EnableMouse(not row._disabled)
            if e.arrow then
                row.arrowBtn:Show()
                if row.arrowBtn.SetEnabled then row.arrowBtn:SetEnabled(not row._disabled) end
                row.arrowBtn:EnableMouse(not row._disabled)
                row.tag:ClearAllPoints()
                row.tag:SetPoint("RIGHT", row.arrowBtn, "LEFT", -2, 0)
            else
                row.arrowBtn:Hide()
                row.tag:ClearAllPoints()
                row.tag:SetPoint("RIGHT", -10, 0)
            end
        end
        y = y + h
    end
    for i = used + 1, #self.menuRows do self.menuRows[i]:Hide() end
    self.menu:SetSize(MENU_W, y + 8)
end

function tools:IsMenuOpen()
    return self.menu ~= nil and self.menu:IsShown()
end

function tools:OpenMenu()
    if not self.menu then self:CreateMenu() end
    self.menuPage = nil
    self:RefreshMenu()
    self.menu:Show()
    self.logoBtn.underline:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
    if self.menuTick then return end
    local ticker = CreateFrame("Frame", nil, UIParent)
    ticker:SetScript("OnUpdate", function(_, elapsed)
        self._menuAcc = (self._menuAcc or 0) + elapsed
        if self._menuAcc < 0.5 then return end
        self._menuAcc = 0
        if not self:IsMenuOpen() then
            self.menuTick = nil
            ticker:SetScript("OnUpdate", nil)
            return
        end
        if not self.menuPage then self:RefreshMenu() end
    end)
    self.menuTick = ticker
end

function tools:CloseMenu()
    if self.menu and self.menu:IsShown() then self.menu:Hide() end
    self.menuPage = nil
    if self.logoBtn then self.logoBtn.underline:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.92) end
end

function tools:ToggleMenu()
    if self:IsMenuOpen() then self:CloseMenu() else self:OpenMenu() end
end

function tools:CreateMarkerPanel()
    if self.markPanel then return end
    local f = StyledFrame(self.bar, MARK_W, MARK_H)
    f:SetPoint("TOPLEFT", self.bar, "BOTTOMLEFT", -107, 6)
    local rule = f:CreateTexture(nil, "ARTWORK")
    rule:SetTexture(M.white)
    rule:SetSize(1, MARK_H - 16)
    rule:SetPoint("TOPRIGHT", -(8 + 26 + 6 + 3), -8)
    rule:SetVertexColor(1, 1, 1, 0.10)
    self.worldMarks, self.targetMarks = {}, {}
    for i = 1, 8 do
        local x = 8 + (i - 1) * 28
        local wc = MarkerCell(f, x, 8, TARGET_ICON .. tostring(i), MARK_NAMES[i] .. " world marker", "Left-click: place the world marker. Right-click: remove it.", function(c)
            if c.SetAttribute then
                c:SetAttribute("type", "worldmarker")
                c:SetAttribute("marker", WORLD[i])
                c:SetAttribute("*action1", "set")
                c:SetAttribute("*action2", "clear")
            end
        end)
        self.worldMarks[i] = wc
        local tc = MarkerCell(f, x, 8 + 28, TARGET_ICON .. tostring(i), MARK_NAMES[i] .. " target marker", "Click: mark your target with this marker.", function(c)
            if c.SetAttribute then
                c:SetAttribute("*type1", "macro")
                c:SetAttribute("*macrotext1", "/targetmarker " .. tostring(i))
            end
        end)
        self.targetMarks[i] = tc
    end
    local clearX = 8 + 8 * 28 + 6
    local wclear = MarkerCell(f, clearX, 8, CLEAR_ICON, "Clear world markers", "Click: remove all world markers.", function(c)
        if c.SetAttribute then
            c:SetAttribute("*type1", "macro")
            c:SetAttribute("*macrotext1", "/clearworldmarker 0")
        end
    end)
    wclear.icon:SetSize(14, 14)
    self.worldClear = wclear
    local tclear = MarkerCell(f, clearX, 8 + 28, CLEAR_ICON, "Clear target marker", "Click: remove the target's marker.", function(c)
        if c.SetAttribute then
            c:SetAttribute("*type1", "macro")
            c:SetAttribute("*macrotext1", "/targetmarker 0")
        end
    end)
    tclear.icon:SetSize(14, 14)
    self.targetClear = tclear
    f:Hide()
    self.markPanel = f
    self.markersOpen = false
end

function tools:RefreshMarkers()
    if not self.markPanel or not self.markersOpen then return end
    for i = 1, 8 do
        local wc = self.worldMarks[i]
        local lit = false
        if IsRaidMarkerActive then
            local ok, v = pcall(IsRaidMarkerActive, WORLD[i])
            lit = ok and U.Bool(v) == true
        end
        if wc then wc.active:SetAlpha(lit and 1 or 0) end
    end
    local idx
    if GetRaidTargetIndex then
        local ok, v = pcall(GetRaidTargetIndex, "target")
        if ok then idx = U.Number(v) end
    end
    for i = 1, 8 do
        local tc = self.targetMarks[i]
        if tc then tc.active:SetAlpha(idx == i and 1 or 0) end
    end
end

function tools:ToggleMarkers()
    if not self.markPanel then self:CreateMarkerPanel() end
    if InCombatLockdown and InCombatLockdown() then
        self.markersWanted = not self.markersOpen
        self.markersDirty = true
        return
    end
    self.markersOpen = not self.markersOpen
    if self.markersOpen then
        self:CloseMenu()
        self.markPanel:Show()
        self.markerTab.bg:SetVertexColor(0.075, 0.11, 0.165, 0.98)
        self:RefreshMarkers()
    else
        self.markPanel:Hide()
        self.markerTab.bg:SetVertexColor(0.05, 0.072, 0.105, 0.96)
    end
end

function tools:CreateBreakFrame()
    if self.breakFrame then return end
    local f = R:CreateGroupFrame("breakTimer")
    WA.Anchors:RegisterGroup("breakTimer", f, "BREAK TIMER")
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.pill)
    W.Slice(bg, 10)
    bg:SetVertexColor(0.035, 0.05, 0.075, 0.96)
    local track = f:CreateTexture(nil, "BORDER")
    track:SetPoint("TOPLEFT", 10, -27)
    track:SetPoint("BOTTOMRIGHT", -10, 9)
    track:SetTexture(M.white)
    track:SetVertexColor(0.11, 0.14, 0.19, 0.95)
    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetPoint("TOPLEFT", 10, -27)
    bar:SetPoint("BOTTOMRIGHT", -10, 9)
    bar:SetStatusBarTexture(M.white)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    bar:SetStatusBarColor(0.4, 0.87, 0.62, 0.9)
    local title = W.FS(f, "bodySemi", 11, C.accent, "BREAK", "OUTLINE")
    title:SetPoint("TOPLEFT", 14, -8)
    local time = W.FS(f, "displaySemi", 21, C.white, "", "OUTLINE")
    time:SetPoint("TOPRIGHT", -14, -5)
    time:SetWidth(72)
    time:SetWordWrap(false)
    time:SetJustifyH("RIGHT")
    local who = W.FS(f, "body", 11, C.dim, "", "OUTLINE")
    who:SetPoint("TOPRIGHT", time, "TOPLEFT", -8, -5)
    who:SetWidth(132)
    who:SetWordWrap(false)
    who:SetJustifyH("RIGHT")
    f:SetSize(BREAK_W, BREAK_H)
    f:Hide()
    self.breakFrame = f
    self.breakBar, self.breakTime, self.breakWho = bar, time, who
    self.breakShown = false
    WA.Anchors:SetGroupEnabled("breakTimer", false)
end

local function MakeButton(parent, text, width, onClick, tip, tipDesc, primary)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 26)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(b)
    bg:SetTexture(primary and M.btnPrimary or M.pillSoft)
    W.Slice(bg, 10)
    local label = W.FS(b, "bodySemi", 11.5, primary and C.white or C.text, text)
    label:SetPoint("CENTER", 0, 0)
    label:SetJustifyH("CENTER")
    b.label = label
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(b)
    hover:SetTexture(M.white)
    hover:SetVertexColor(1, 1, 1, 0.08)
    b:SetScript("OnClick", function() if onClick then onClick() end end)
    if tip then W.Tip(b, tip, tipDesc) end
    return b
end

function tools:CreateReadyFrame()
    if self.readyFrame then return end
    local f = R:CreateGroupFrame("readyCheck")
    WA.Anchors:RegisterGroup("readyCheck", f, "READY CHECK")
    f:SetSize(READY_W, READY_H)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.pill)
    W.Slice(bg, 10)
    bg:SetVertexColor(0.035, 0.05, 0.075, 0.97)
    local accent = f:CreateTexture(nil, "ARTWORK")
    accent:SetTexture(M.white)
    accent:SetSize(3, 22)
    accent:SetPoint("LEFT", 5, 0)
    accent:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.9)
    local title = W.FS(f, "bodySemi", 11, C.accent, "READY CHECK", "OUTLINE")
    title:SetPoint("TOPLEFT", 16, -10)
    local status = W.FS(f, "displaySemi", 17, C.white, "", "OUTLINE")
    status:SetPoint("TOPLEFT", 16, -28)
    local body = W.FS(f, "body", 11.5, C.dim, "")
    body:SetPoint("TOPLEFT", 16, -56)
    body:SetWidth(READY_W - 32)
    body:SetHeight(54)
    body:SetWordWrap(true)
    body:SetJustifyH("LEFT")
    local readyBtn = MakeButton(f, "Ready", 128, function() self:ConfirmReady(true) end, "I am ready", nil, true)
    readyBtn:SetPoint("BOTTOMLEFT", 16, 14)
    readyBtn:SetHeight(30)
    local notBtn = MakeButton(f, "Not ready", 112, function() self:ConfirmReady(false) end, "I am not ready")
    notBtn:SetPoint("LEFT", readyBtn, "RIGHT", 10, 0)
    notBtn:SetHeight(30)
    f:Hide()
    self.readyFrame, self.readyStatus, self.readyBody = f, status, body
    self.readyYes, self.readyNo = readyBtn, notBtn
    self.readyShown = false
    WA.Anchors:SetGroupEnabled("readyCheck", false)
end

function tools:CreateNoteFrame()
    if self.noteFrame then return end
    local f = R:CreateGroupFrame("raidNote")
    WA.Anchors:RegisterGroup("raidNote", f, "RAID NOTE")
    f:SetSize(PANEL_W, 100)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.pill)
    W.Slice(bg, 10)
    bg:SetVertexColor(0.035, 0.05, 0.075, 0.95)
    local accent = f:CreateTexture(nil, "ARTWORK")
    accent:SetTexture(M.white)
    accent:SetSize(3, 18)
    accent:SetPoint("TOPLEFT", 5, -12)
    accent:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 0.9)
    local title = W.FS(f, "bodySemi", 11, C.gold, "RAID NOTE", "OUTLINE")
    title:SetPoint("TOPLEFT", 16, -10)
    local text = W.FS(f, "body", 12, C.text, "")
    text:SetPoint("TOPLEFT", 16, -32)
    text:SetWidth(PANEL_W - 32)
    text:SetWordWrap(true)
    text:SetJustifyH("LEFT")
    f:Hide()
    self.noteFrame, self.noteLabel = f, text
    self.noteShown = false
    WA.Anchors:SetGroupEnabled("raidNote", false)
end

function tools:CreateAssignFrame()
    if self.assignFrame then return end
    local f = R:CreateGroupFrame("raidAssign")
    WA.Anchors:RegisterGroup("raidAssign", f, "ASSIGNMENTS")
    f:SetSize(PANEL_W, 90)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.pill)
    W.Slice(bg, 10)
    bg:SetVertexColor(0.035, 0.05, 0.075, 0.95)
    local accent = f:CreateTexture(nil, "ARTWORK")
    accent:SetTexture(M.white)
    accent:SetSize(3, 18)
    accent:SetPoint("TOPLEFT", 5, -12)
    accent:SetVertexColor(C.accent2[1], C.accent2[2], C.accent2[3], 0.9)
    local title = W.FS(f, "bodySemi", 11, C.accent2, "ASSIGNMENTS", "OUTLINE")
    title:SetPoint("TOPLEFT", 16, -10)
    local text = W.FS(f, "body", 12, C.text, "")
    text:SetPoint("TOPLEFT", 16, -32)
    text:SetWidth(PANEL_W - 32)
    text:SetWordWrap(true)
    text:SetJustifyH("LEFT")
    f:Hide()
    self.assignFrame, self.assignText = f, text
    self.assignShown = false
    WA.Anchors:SetGroupEnabled("raidAssign", false)
end

function tools:CreateCastFrame()
    if self.castFrame then return end
    local f = R:CreateGroupFrame("raidCast")
    WA.Anchors:RegisterGroup("raidCast", f, "BOSS CAST")
    f:SetSize(300, 34)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.pill)
    W.Slice(bg, 8)
    bg:SetVertexColor(0.025, 0.035, 0.055, 0.97)
    local track = f:CreateTexture(nil, "BORDER")
    track:SetPoint("TOPLEFT", 8, -24)
    track:SetPoint("BOTTOMRIGHT", -8, 5)
    track:SetTexture(M.white)
    track:SetVertexColor(0.13, 0.17, 0.24, 1)
    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetPoint("TOPLEFT", 8, -25)
    bar:SetPoint("BOTTOMRIGHT", -8, 6)
    bar:SetStatusBarTexture(M.white)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    bar:SetStatusBarColor(0.93, 0.42, 0.24, 0.95)
    local iconBg = f:CreateTexture(nil, "ARTWORK")
    iconBg:SetTexture(M.white)
    iconBg:SetSize(20, 20)
    iconBg:SetPoint("LEFT", 8, 4)
    iconBg:SetVertexColor(0, 0, 0, 0.9)
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", 9, 4)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local label = W.FS(f, "bodySemi", 9.5, C.accent, "BOSS CAST", "OUTLINE")
    label:SetPoint("TOPLEFT", 34, -4)
    local name = W.FS(f, "bodySemi", 12.5, C.white, "", "OUTLINE")
    name:SetPoint("TOPLEFT", 34, -16)
    name:SetWidth(194)
    name:SetWordWrap(false)
    name:SetJustifyH("LEFT")
    local time = W.FS(f, "displaySemi", 13, C.white, "", "OUTLINE")
    time:SetPoint("RIGHT", -10, 4)
    time:SetWidth(52)
    time:SetWordWrap(false)
    time:SetJustifyH("RIGHT")
    f:Hide()
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self)
        if WA.BossInfo and WA.BossInfo.ShowCastTooltip then WA.BossInfo:ShowCastTooltip(self) end
    end)
    f:SetScript("OnLeave", function() U.HideTooltip() end)
    self.castFrame, self.castBar, self.castIcon, self.castName, self.castTime = f, bar, icon, name, time
    self.castShown = false
    WA.Anchors:SetGroupEnabled("raidCast", false)
end

function tools:CreatePowerFrame()
    if self.powerFrame then return end
    local f = R:CreateGroupFrame("raidPower")
    WA.Anchors:RegisterGroup("raidPower", f, "ENCOUNTER POWER")
    f:SetSize(300, 32)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.pill)
    W.Slice(bg, 8)
    bg:SetVertexColor(0.025, 0.035, 0.055, 0.97)
    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetPoint("TOPLEFT", 8, -19)
    bar:SetPoint("BOTTOMRIGHT", -8, 5)
    bar:SetStatusBarTexture(M.white)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    bar:SetStatusBarColor(0.49, 0.42, 1.0, 0.95)
    local track = f:CreateTexture(nil, "BORDER")
    track:SetPoint("TOPLEFT", 8, -18)
    track:SetPoint("BOTTOMRIGHT", -8, 6)
    track:SetTexture(M.white)
    track:SetVertexColor(0.13, 0.17, 0.24, 1)
    local name = W.FS(f, "bodySemi", 12, C.white, "Encounter Power", "OUTLINE")
    name:SetPoint("LEFT", 12, 5)
    name:SetWidth(156)
    name:SetWordWrap(false)
    local value = W.FS(f, "displaySemi", 13, C.white, "", "OUTLINE")
    value:SetPoint("RIGHT", -10, 5)
    value:SetWidth(100)
    value:SetWordWrap(false)
    value:SetJustifyH("RIGHT")
    f:Hide()
    self.powerFrame, self.powerBar, self.powerName, self.powerValue = f, bar, name, value
    self.powerShown = false
    WA.Anchors:SetGroupEnabled("raidPower", false)
end

function tools:CreateShieldFrame()
    if self.shieldFrame then return end
    local f = R:CreateGroupFrame("raidShield")
    WA.Anchors:RegisterGroup("raidShield", f, "BOSS SHIELD")
    f:SetSize(300, 30)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.pill)
    W.Slice(bg, 8)
    bg:SetVertexColor(0.025, 0.035, 0.055, 0.97)
    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetPoint("TOPLEFT", 8, -17)
    bar:SetPoint("BOTTOMRIGHT", -8, 5)
    bar:SetStatusBarTexture(M.white)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    bar:SetStatusBarColor(0.91, 0.93, 0.97, 0.95)
    local track = f:CreateTexture(nil, "BORDER")
    track:SetPoint("TOPLEFT", 8, -16)
    track:SetPoint("BOTTOMRIGHT", -8, 6)
    track:SetTexture(M.white)
    track:SetVertexColor(0.13, 0.17, 0.24, 1)
    local name = W.FS(f, "bodySemi", 12, C.white, "Boss Shield", "OUTLINE")
    name:SetPoint("LEFT", 12, 4)
    name:SetWidth(150)
    name:SetWordWrap(false)
    local value = W.FS(f, "displaySemi", 12, C.white, "", "OUTLINE")
    value:SetPoint("RIGHT", -10, 4)
    value:SetWidth(106)
    value:SetWordWrap(false)
    value:SetJustifyH("RIGHT")
    f:Hide()
    self.shieldFrame, self.shieldBar, self.shieldValue = f, bar, value
    self.shieldShown = false
    WA.Anchors:SetGroupEnabled("raidShield", false)
end

function tools:CreateBerserkFrame()
    if self.berserkFrame then return end
    local f = R:CreateGroupFrame("raidBerserk")
    WA.Anchors:RegisterGroup("raidBerserk", f, "BERSERK")
    f:SetSize(300, 28)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.pill)
    W.Slice(bg, 8)
    bg:SetVertexColor(0.025, 0.035, 0.055, 0.97)
    local track = f:CreateTexture(nil, "BORDER")
    track:SetPoint("TOPLEFT", 8, -16)
    track:SetPoint("BOTTOMRIGHT", -8, 4)
    track:SetTexture(M.white)
    track:SetVertexColor(0.13, 0.17, 0.24, 1)
    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetPoint("TOPLEFT", 8, -17)
    bar:SetPoint("BOTTOMRIGHT", -8, 5)
    bar:SetStatusBarTexture(M.white)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(1)
    bar:SetStatusBarColor(0.93, 0.28, 0.24, 0.92)
    local name = W.FS(f, "bodySemi", 11.5, C.white, "BERSERK", "OUTLINE")
    name:SetPoint("LEFT", 10, 5)
    local time = W.FS(f, "displaySemi", 13, C.white, "", "OUTLINE")
    time:SetPoint("RIGHT", -10, 5)
    time:SetJustifyH("RIGHT")
    f:Hide()
    self.berserkFrame = f
    self.berserkBar, self.berserkTime = bar, time
    self.berserkShown = false
    WA.Anchors:SetGroupEnabled("raidBerserk", false)
end

local DEBUFF_ICON_SMALL, DEBUFF_ICON_LARGE = 28, 44

function tools:MakeDebuffRow(key, label, size, maxCount)
    local f = R:CreateGroupFrame(key)
    WA.Anchors:RegisterGroup(key, f, label)
    f:SetSize(maxCount * size + (maxCount - 1) * 4, size)
    local slots = {}
    for i = 1, maxCount do
        local sf = CreateFrame("Frame", nil, f)
        sf:SetSize(size, size)
        sf:SetPoint("TOPLEFT", (i - 1) * (size + 4), 0)
        local bg = sf:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(sf)
        bg:SetTexture(M.white)
        bg:SetVertexColor(0.03, 0.045, 0.065, 0.95)
        local border = sf:CreateTexture(nil, "BORDER")
        border:SetAllPoints(sf)
        border:SetTexture(M.white)
        border:SetVertexColor(0.31, 0.71, 1.0, 0.55)
        local icon = sf:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", -2, 2)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local time = W.FS(sf, "displaySemi", size >= 40 and 12 or 10.5, C.white, "", "OUTLINE")
        time:SetPoint("BOTTOMRIGHT", -3, 3)
        time:SetJustifyH("RIGHT")
        if time.SetDrawLayer then time:SetDrawLayer("OVERLAY", 5) end
        sf:Hide()
        slots[i] = { frame = sf, icon = icon, time = time, shown = false }
    end
    f:Hide()
    return f, slots
end

function tools:CreateRaidReminderFrame()
    if self.reminderFrame then return end
    local f = R:CreateGroupFrame("raidReminder")
    WA.Anchors:RegisterGroup("raidReminder", f, "RAID REMINDER")
    f:SetSize(44, 44)
    local slots = {}
    for i = 1, REMINDER_POOL do
        local sf = CreateFrame("Frame", nil, f)
        sf:SetSize(44, 44)
        sf:SetPoint("TOPLEFT", (i - 1) * 48, 0)
        local glow = sf:CreateTexture(nil, "BACKGROUND")
        glow:SetAllPoints(sf)
        glow:SetTexture(M.white)
        glow:SetVertexColor(0.96, 0.30, 0.30, 0.8)
        local bg = sf:CreateTexture(nil, "ARTWORK")
        bg:SetPoint("TOPLEFT", 3, -3)
        bg:SetPoint("BOTTOMRIGHT", -3, 3)
        bg:SetTexture(M.white)
        bg:SetVertexColor(0.03, 0.045, 0.065, 0.96)
        local icon = sf:CreateTexture(nil, "OVERLAY")
        icon:SetPoint("TOPLEFT", 6, -6)
        icon:SetPoint("BOTTOMRIGHT", -6, 6)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        sf:Hide()
        local slot = { frame = sf, glow = glow, icon = icon, shown = false }
        slots[i] = slot
        if WA.Click then WA.Click:Register(slot, "raidReminder", { always = true }) end
    end
    f:Hide()
    self.reminderFrame, self.reminderSlots = f, slots
    self.reminderIcon, self.reminderGlow = slots[1].icon, slots[1].glow
    self.raidReminderShown = false
    WA.Anchors:SetGroupEnabled("raidReminder", false)
end

function tools:CreateRaidWarnFrame()
    if self.warnFrame then return end
    local f = R:CreateGroupFrame("raidWarn")
    WA.Anchors:RegisterGroup("raidWarn", f, "SPECIAL WARNING")
    f:SetSize(480, 44)
    local text = W.FS(f, "displaySemi", 24, C.white, "", "OUTLINE")
    text:SetPoint("CENTER", 0, 0)
    text:SetWidth(480)
    text:SetJustifyH("CENTER")
    f:Hide()
    self.warnFrame, self.warnText = f, text
    self.raidWarnShown = false
    WA.Anchors:SetGroupEnabled("raidWarn", false)
end

function tools:CreateRaidCircleFrame()
    if self.circleFrame then return end
    local f = R:CreateGroupFrame("raidCircle")
    WA.Anchors:RegisterGroup("raidCircle", f, "CIRCLES")
    WA.Anchors:SetBounds("raidCircle", 280, 164)
    local ring = CreateFrame("Frame", nil, f)
    ring:SetSize(100, 100)
    ring:SetPoint("CENTER", f, "CENTER", 0, 0)
    local bg = ring:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(ring)
    bg:SetTexture(M.ring)
    bg:SetVertexColor(0, 0, 0, 0.65)
    local fg = ring:CreateTexture(nil, "ARTWORK")
    fg:SetAllPoints(ring)
    fg:SetTexture(M.ring)
    fg:SetVertexColor(1.0, 0.917647, 0.0, 1.0)
    local cd = CreateFrame("Cooldown", nil, ring, "CooldownFrameTemplate")
    cd:SetAllPoints(ring)
    if cd.SetReverse then pcall(cd.SetReverse, cd, true) end
    if cd.SetDrawEdge then pcall(cd.SetDrawEdge, cd, false) end
    if cd.SetDrawBling then pcall(cd.SetDrawBling, cd, false) end
    if cd.SetHideCountdownNumbers then pcall(cd.SetHideCountdownNumbers, cd, true) end
    if cd.SetSwipeColor then pcall(cd.SetSwipeColor, cd, 0, 0, 0, 0.80) end
    local swipeOK = false
    local mask = ring.CreateMaskTexture and ring:CreateMaskTexture()
    if mask then
        if mask.SetTexture then pcall(mask.SetTexture, mask, M.ring) end
        if mask.SetAllPoints then pcall(mask.SetAllPoints, mask, ring) end
        if cd.AddMaskTexture then swipeOK = pcall(cd.AddMaskTexture, cd, mask) end
    end
    self.circleMask = mask
    if cd.SetDrawSwipe then pcall(cd.SetDrawSwipe, cd, swipeOK == true) end
    local text = W.FS(f, "displaySemi", 18, C.white, "", "OUTLINE")
    text:SetPoint("BOTTOM", ring, "TOP", 0, 8)
    text:SetWidth(272)
    text:SetJustifyH("CENTER")
    text:SetWordWrap(false)
    f:Hide()
    self.circleFrame, self.circleBg, self.circleFg = f, bg, fg
    self.circleCooldown, self.circleText = cd, text
    self.circleShown = false
    self.circleCdKey, self.circleCdStart, self.circleCdDur = nil, nil, nil
    WA.Anchors:SetGroupEnabled("raidCircle", false)
end

function tools:CreateRaidDebuffFrames()
    if self.debuffIconsFrame then return end
    self.debuffIconsFrame, self.debuffIconSlots = self:MakeDebuffRow("raidIcons", "DEBUFF ICONS", DEBUFF_ICON_SMALL, 3)
    self.debuffLargeFrame, self.debuffLargeSlots = self:MakeDebuffRow("raidLargeIcons", "LARGE ICONS", DEBUFF_ICON_LARGE, 3)
    self.debuffCoTankFrame, self.debuffCoTankSlots = self:MakeDebuffRow("raidCoTank", "CO-TANK ICONS", DEBUFF_ICON_SMALL, 3)
    self.raidDebuffShown = {}
    WA.Anchors:SetGroupEnabled("raidIcons", false)
    WA.Anchors:SetGroupEnabled("raidLargeIcons", false)
    WA.Anchors:SetGroupEnabled("raidCoTank", false)
end

-- Raid extras: cooldown tracker, kick rotation, Innervate / Power Infusion
-- requests and taunt alerts -------------------------------------------------
local EXTRA_CDS = {
    [29166] = { name = "Innervate", dur = 360, cls = "DRUID" },
    [10060] = { name = "Power Infusion", dur = 180, cls = "PRIEST" },
    [20748] = { name = "Rebirth", dur = 1800, cls = "DRUID" },
    [9863] = { name = "Tranquility", dur = 300, cls = "DRUID" },
    [16190] = { name = "Mana Tide Totem", dur = 300, cls = "SHAMAN" },
    [12051] = { name = "Evocation", dur = 480, cls = "MAGE" },
    [45438] = { name = "Ice Block", dur = 300, cls = "MAGE" },
    [12042] = { name = "Arcane Power", dur = 180, cls = "MAGE" },
    [871] = { name = "Shield Wall", dur = 1800, cls = "WARRIOR" },
    [12975] = { name = "Last Stand", dur = 600, cls = "WARRIOR" },
    [1719] = { name = "Recklessness", dur = 1800, cls = "WARRIOR" },
    [642] = { name = "Divine Shield", dur = 300, cls = "PALADIN" },
    [633] = { name = "Lay on Hands", dur = 3600, cls = "PALADIN" },
    [10278] = { name = "Blessing of Protection", dur = 300, cls = "PALADIN" },
    [1856] = { name = "Vanish", dur = 300, cls = "ROGUE" },
    [5277] = { name = "Evasion", dur = 300, cls = "ROGUE" },
    [2983] = { name = "Sprint", dur = 300, cls = "ROGUE" },
    [16166] = { name = "Elemental Mastery", dur = 180, cls = "SHAMAN" },
    [17116] = { name = "Nature's Swiftness", dur = 180, cls = "SHAMAN" },
    [3045] = { name = "Rapid Fire", dur = 300, cls = "HUNTER" },
    [19574] = { name = "Bestial Wrath", dur = 140, cls = "HUNTER" },
}
local function PlayerClassToken()
    if not UnitClass then return nil end
    local ok, _, token = pcall(UnitClass, "player")
    if ok and type(token) == "string" then return token end
    return nil
end

function tools:ClassCooldowns()
    local token = PlayerClassToken()
    local out = {}
    for id, info in pairs(EXTRA_CDS) do
        if token == nil or info.cls == nil or info.cls == token then
            out[#out + 1] = { id = id, name = info.name, dur = info.dur }
        end
    end
    table.sort(out, function(a, b) return (a.dur or 0) < (b.dur or 0) end)
    return out
end
local TAUNT_SPELLS = {
    [355] = "Taunt", [6795] = "Growl", [5209] = "Challenging Roar",
    [62124] = "Hand of Reckoning", [56222] = "Dark Command",
    [694] = "Mocking Blow", [1161] = "Challenging Shout", [31789] = "Righteous Defense",
}
local function Now()
    return (GetTime and GetTime()) or 0
end

function tools:RecordCooldown(name, spellID, dur, by, endsAt)
    self.cooldowns = self.cooldowns or {}
    local key = tostring(spellID or name)
    self.cooldowns[key] = {
        name = tostring(name or key), spellID = tonumber(spellID),
        dur = tonumber(dur) or 0, by = tostring(by or ""),
        endsAt = tonumber(endsAt) or (Now() + (tonumber(dur) or 0)),
    }
end

function tools:AnnounceCooldown(spellID, seconds, autoName)
    spellID = tonumber(spellID)
    local info = EXTRA_CDS[spellID]
    local name = autoName or (info and info.name)
    if not name then return false end
    if Prof().packCooldowns == false then return false end
    local dur = tonumber(seconds) or (info and info.dur) or 0
    if dur <= 0 then return false end
    self:RecordCooldown(name, spellID, dur, "You", Now() + dur)
    self:SendChunks("CD", string.format("%d|%s|%s", spellID, tostring(math.floor(dur + 0.5)), name))
    WA:Print("Announced " .. name .. " (" .. tostring(math.floor(dur + 0.5)) .. " s).")
    return true
end

-- Auto cooldown announce: any player class cooldown of 60 s or more is sent
-- to the group once, without using the menu.
function tools:TryAutoCooldown(spellID)
    if Prof().packCooldowns == false or Prof().autoCooldowns == false then return false end
    spellID = tonumber(spellID)
    if not spellID then return false end
    local now = Now()
    self._autoCdAt = self._autoCdAt or {}
    if self._autoCdAt[spellID] and now - self._autoCdAt[spellID] < 3 then return false end
    local info = EXTRA_CDS[spellID]
    local name = info and info.name or U.SpellName(spellID)
    local dur = info and info.dur
    if not dur then
        local _, d = U.Cooldown(spellID, name)
        dur = tonumber(d)
    end
    if not name or not dur or dur < 60 or dur > 3600 then return false end
    self._autoCdAt[spellID] = now
    return self:AnnounceCooldown(spellID, dur, name)
end

function tools:ReceiveCooldown(payload, sender)
    local id, dur, name = tostring(payload or ""):match("^(%-?%d+)|([%d%.]+)|(.*)$")
    id, dur = tonumber(id), tonumber(dur)
    if not id or not dur then return end
    local info = EXTRA_CDS[id]
    name = (name and name ~= "" and name) or (info and info.name) or ("Spell " .. tostring(id))
    self:RecordCooldown(name, id, dur, ShortName(sender or "?"), Now() + dur)
end

function tools:SetKickRotation(text)
    local p = Prof()
    local names = {}
    for part in tostring(text or ""):gmatch("[^,;%s]+") do
        local nm = CleanField(part)
        if nm ~= "" then names[#names + 1] = nm end
    end
    p.kickOrder, p.kickIndex = names, 1
    self:SendChunks("KICK", "S|" .. table.concat(names, ","))
    if #names > 0 then
        WA:Print("Kick rotation: " .. table.concat(names, " > ") .. ".")
    else
        WA:Print("Kick rotation cleared.")
    end
    self:UpdateKick()
    local who, idx, total = self:KickState()
    if who then self:Notify("Kick " .. idx .. "/" .. total .. ": " .. who) end
end

function tools:KickState()
    local p = Prof()
    local order = p.kickOrder or {}
    if #order == 0 then return nil end
    local idx = tonumber(p.kickIndex) or 1
    if idx < 1 or idx > #order then idx = 1 end
    return order[idx], idx, #order, order
end

function tools:NextKick(remote)
    local p = Prof()
    local order = p.kickOrder or {}
    if #order == 0 then
        WA:Print("No kick rotation set. Use /wa rt kick Name1 Name2.")
        return
    end
    local idx = (tonumber(p.kickIndex) or 1) % #order + 1
    p.kickIndex = idx
    local who = order[idx]
    self:UpdateKick()
    self:Notify("Kick " .. idx .. "/" .. #order .. ": " .. tostring(who))
    if not remote then self:SendChunks("KICK", "N|" .. tostring(idx) .. "|" .. tostring(who or "")) end
end

function tools:ResetKickRotation()
    local p = Prof()
    local order = p.kickOrder or {}
    if #order == 0 then
        WA:Print("No kick rotation set. Use /wa rt kick Name1 Name2.")
        return
    end
    p.kickIndex = 1
    self:UpdateKick()
    self:Notify("Kick 1/" .. #order .. ": " .. tostring(order[1]))
    self:SendChunks("KICK", "N|1|" .. tostring(order[1] or ""))
end

function tools:ReceiveKick(payload, sender)
    local p = Prof()
    local mode, rest = tostring(payload or ""):match("^([SN])|(.*)$")
    if mode == "S" then
        local names = {}
        for part in tostring(rest or ""):gmatch("[^,;]+") do
            local nm = CleanField(part)
            if nm ~= "" then names[#names + 1] = nm end
        end
        p.kickOrder, p.kickIndex = names, 1
        self:UpdateKick()
    elseif mode == "N" then
        local idx = tonumber(tostring(rest or ""):match("^(%d+)"))
        if idx and idx >= 1 then
            p.kickIndex = idx
            self:UpdateKick()
            local who = self:KickState()
            if who then self:Notify("Kick " .. idx .. "/" .. #(p.kickOrder or {}) .. ": " .. tostring(who)) end
        end
    end
end

function tools:RequestBuff(kind)
    kind = tostring(kind or ""):lower()
    local info = REQUEST_KINDS[kind]
    if not info then return false end
    if Prof().packRequests == false then return false end
    self:SendChunks("REQ", kind)
    self:Notify("You asked for " .. info.label .. ".")
    return true
end

function tools:ReceiveRequest(kind, sender)
    kind = tostring(kind or ""):lower()
    local info = REQUEST_KINDS[kind]
    if not info or Prof().packRequests == false then return end
    local who = ShortName(sender or "Someone")
    self.lastRequest = { kind = kind, sender = sender, at = Now() }
    local msg = who .. " asks for " .. info.label .. "."
    self:Notify(msg)
    WA:Print(msg)
    if Prof().requestSound ~= false then PlayInfo("info") end
end

function tools:ReplyRequest(kind)
    kind = tostring(kind or ""):lower()
    if not REQUEST_KINDS[kind] then return false end
    if Prof().packRequests == false then return false end
    self:SendChunks("REP", kind)
    self:Notify("You can give: " .. REQUEST_KINDS[kind].label .. ".")
    return true
end

function tools:ReceiveReply(kind, sender)
    kind = tostring(kind or ""):lower()
    local info = REQUEST_KINDS[kind]
    if not info or Prof().packRequests == false then return end
    local msg = ShortName(sender or "Someone") .. " can give: " .. info.label .. "."
    self:Notify(msg)
    WA:Print(msg)
    if Prof().requestSound ~= false then PlayInfo("info") end
end

function tools:TauntAlert(srcName, dstName, spellID)
    if Prof().packTaunt == false then return end
    local spell = TAUNT_SPELLS[tonumber(spellID)] or "Taunt"
    local msg = tostring(srcName or "Someone") .. " used " .. spell
    if dstName and dstName ~= "" then msg = msg .. " on " .. dstName end
    self:Notify(msg)
end

local function UnitNameSafe(unit)
    if not unit or not UnitName then return nil end
    local ok, n = pcall(UnitName, unit)
    if ok and type(n) == "string" and n ~= "" then return n end
    return nil
end

-- Taunt alerts use UNIT_SPELLCAST_SUCCEEDED. COMBAT_LOG_EVENT_UNFILTERED is
-- blocked for add-ons on this client.
function tools:OnUnitCast(unit, spellID)
    spellID = tonumber(spellID)
    if not spellID then return end
    if unit == "player" then self:TryAutoCooldown(spellID) end
    if not TAUNT_SPELLS[spellID] then return end
    local src = UnitNameSafe(unit)
    local dstUnit = (unit == "player") and "target" or (tostring(unit or "") .. "target")
    local dst = UnitNameSafe(dstUnit)
    self:TauntAlert(ShortName(src or unit or "Someone"), dst and ShortName(dst) or "", spellID)
end

-- Auto kick rotation: when the current target is interrupted by anyone in the
-- group, show the next player in the rotation.
function tools:OnInterrupt(unit)
    if Prof().packKick == false or Prof().autoKick == false then return end
    if unit ~= "target" and unit ~= "focus" and unit ~= "mouseover" then return end
    if not InGroup() then return end
    if #(Prof().kickOrder or {}) == 0 then return end
    local now = Now()
    if self._lastAutoKick and now - self._lastAutoKick < 1.5 then return end
    self._lastAutoKick = now
    self:NextKick()
end

-- Target swap warning: same enemy target starts hitting a different group
-- member (not you).
function tools:CheckTargetSwap()
    local p = Prof()
    if p.packTaunt == false or p.targetSwap == false then return end
    if not InGroup() then return end
    if not (UnitExists and UnitExists("target")) then
        self._swapSrc, self._swapDst = nil, nil
        return
    end
    local src = UnitNameSafe("target")
    local dst = UnitNameSafe("targettarget")
    if not src then return end
    if dst == "player" then dst = nil end
    if UnitIsUnit then
        local okU, same = pcall(UnitIsUnit, "targettarget", "player")
        if okU and same == true then dst = nil end
    end
    if UnitCanAttack then
        local okA, can = pcall(UnitCanAttack, "player", "target")
        if okA and can == false then dst = nil end
    end
    local prevSrc, prevDst = self._swapSrc, self._swapDst
    if src == prevSrc and prevDst and dst and dst ~= prevDst then
        local now = Now()
        if not self._lastSwapAt or now - self._lastSwapAt >= 2 then
            self._lastSwapAt = now
            self:Notify("Target swap: " .. ShortName(src) .. " > " .. ShortName(dst))
            if p.requestSound ~= false then PlayInfo("warn") end
        end
    end
    self._swapSrc, self._swapDst = src, dst
end

function tools:Notify(text, duration)
    text = tostring(text or "")
    if text == "" then return end
    self.extraText = text
    self.extraEndsAt = Now() + (tonumber(duration) or 4)
    if self.reqFrame then
        U.FitText(self.reqText, text, 356)
        self.reqShown = true
        self.reqFrame:Show()
        WA.Anchors:SetGroupEnabled("raidRequests", true)
        WA.Anchors:SetBounds("raidRequests", 360, 30)
    end
end

function tools:CreateRaidCooldownFrame()
    if self.cdFrame then return end
    local f = R:CreateGroupFrame("raidCooldowns")
    WA.Anchors:RegisterGroup("raidCooldowns", f, "RAID COOLDOWNS")
    f:SetSize(250, 24)
    self.cdRows = {}
    for i = 1, 5 do
        local t = W.FS(f, "bodySemi", 12, C.text, "")
        t:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 18)
        t:SetWidth(242)
        t:SetWordWrap(false)
        self.cdRows[i] = t
    end
    f:Hide()
    self.cdFrame = f
    self.cdShown = false
    WA.Anchors:SetGroupEnabled("raidCooldowns", false)
end

function tools:CreateKickFrame()
    if self.kickFrame then return end
    local f = R:CreateGroupFrame("raidKick")
    WA.Anchors:RegisterGroup("raidKick", f, "KICK ROTATION")
    f:SetSize(260, 30)
    local t = W.FS(f, "bodySemi", 13, C.text, "")
    t:SetPoint("LEFT", 4, 0)
    t:SetWidth(252)
    t:SetWordWrap(false)
    f:Hide()
    self.kickFrame, self.kickText = f, t
    self.kickShown = false
    WA.Anchors:SetGroupEnabled("raidKick", false)
end

function tools:CreateRequestFrame()
    if self.reqFrame then return end
    local f = R:CreateGroupFrame("raidRequests")
    WA.Anchors:RegisterGroup("raidRequests", f, "RAID REQUESTS")
    f:SetSize(360, 30)
    local t = W.FS(f, "bodySemi", 14, C.white, "")
    t:SetPoint("CENTER", 0, 0)
    t:SetWidth(356)
    t:SetWordWrap(false)
    t:SetJustifyH("CENTER")
    f:Hide()
    self.reqFrame, self.reqText = f, t
    self.reqShown = false
    WA.Anchors:SetGroupEnabled("raidRequests", false)
end

function tools:UpdateCooldowns(now)
    if not self.cdFrame then return end
    local p = Prof()
    self.cooldowns = self.cooldowns or {}
    now = now or Now()
    local rows = {}
    for key, cd in pairs(self.cooldowns) do
        if now > (tonumber(cd.endsAt) or 0) + 30 then
            self.cooldowns[key] = nil
        elseif p.enabled ~= false and p.packCooldowns ~= false then
            rows[#rows + 1] = { name = cd.name, rem = (tonumber(cd.endsAt) or 0) - now, by = cd.by or "" }
        end
    end
    table.sort(rows, function(a, b)
        if a.rem ~= b.rem then return a.rem < b.rem end
        return a.name < b.name
    end)
    if #rows == 0 then
        if self.cdShown then
            self.cdShown = false
            self.cdFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidCooldowns", false)
        end
        return
    end
    local shown = 0
    for i, t in ipairs(self.cdRows) do
        local row = rows[i]
        if row then
            U.FitText(t, (row.by ~= "" and (row.by .. ": ") or "") .. row.name .. "  " .. (row.rem > 0 and (tostring(math.ceil(row.rem)) .. " s") or "Ready"), 242)
            t:Show()
            shown = i
        else
            t:Hide()
        end
    end
    local h = math.max(24, shown * 18 + 8)
    self.cdFrame:SetSize(250, h)
    if not self.cdShown then
        self.cdShown = true
        self.cdFrame:Show()
        WA.Anchors:SetGroupEnabled("raidCooldowns", true)
    end
    WA.Anchors:SetBounds("raidCooldowns", 250, h)
end

function tools:UpdateKick()
    if not self.kickFrame then return end
    local p = Prof()
    local who, idx, total = self:KickState()
    if not who or p.enabled == false or p.packKick == false then
        if self.kickShown then
            self.kickShown = false
            self.kickFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidKick", false)
        end
        return
    end
    U.FitText(self.kickText, "Kick " .. idx .. "/" .. total .. ": " .. tostring(who), 252)
    if not self.kickShown then
        self.kickShown = true
        self.kickFrame:Show()
        WA.Anchors:SetGroupEnabled("raidKick", true)
        WA.Anchors:SetBounds("raidKick", 260, 30)
    end
end

function tools:UpdateRequests(now)
    if not self.reqFrame then return end
    now = now or Now()
    if self.reqShown and (not self.extraEndsAt or now > self.extraEndsAt) then
        self.reqShown = false
        self.extraEndsAt = nil
        self.reqFrame:Hide()
        WA.Anchors:SetGroupEnabled("raidRequests", false)
    end
end

function tools:CreateFrames()
    if self.frames then return end
    self.frames = true
    self:CreateBar()
    self:CreateBreakFrame()
    self:CreateReadyFrame()
    self:CreateNoteFrame()
    self:CreateAssignFrame()
    self:CreateCastFrame()
    self:CreatePowerFrame()
    self:CreateShieldFrame()
    self:CreateBerserkFrame()
    self:CreateRaidReminderFrame()
    self:CreateRaidWarnFrame()
    self:CreateRaidCircleFrame()
    self:CreateRaidDebuffFrames()
    self:CreateRaidCooldownFrame()
    self:CreateKickFrame()
    self:CreateRequestFrame()
end

-- Toolbar visibility ---------------------------------------------------------
function tools:RefreshBar()
    if not self.bar then return end
    local p = Prof()
    local want = p.enabled ~= false and p.showBar ~= false
    if want and p.hideSolo and not InGroup() and not WA:IsEditMode() then want = false end
    if want == self.barShown then return end
    if InCombatLockdown and InCombatLockdown() then
        self.barDirty = true
        return
    end
    self.barShown = want
    if want then
        self.bar:Show()
    else
        self:CloseMenu()
        self.bar:Hide()
    end
    WA.Anchors:SetGroupEnabled("raidTools", want)
end

-- Ready check ----------------------------------------------------------------
function tools:StartReadyCheck()
    if not InGroup() then
        WA:Print("You are not in a party or raid.")
        return
    end
    local ok = false
    if C_PartyInfo and C_PartyInfo.DoReadyCheck then
        ok = pcall(C_PartyInfo.DoReadyCheck)
    end
    if not ok and DoReadyCheck then ok = pcall(DoReadyCheck) end
    if not ok then
        WA:Print("Ready check failed. Only the leader or an assistant can start one.")
    end
end

function tools:ConfirmReady(ready)
    local ok = false
    if ConfirmReadyCheck then ok = pcall(ConfirmReadyCheck, ready == true) end
    if not ok and C_PartyInfo and C_PartyInfo.ConfirmReadyCheck then
        ok = pcall(C_PartyInfo.ConfirmReadyCheck, ready == true)
    end
    self.rcOwn = ready and "ready" or "notready"
    if self.readyStatus then
        self.readyStatus:SetText(ready and "You are ready." or "You are not ready.")
        self.readyStatus:SetTextColor(W.Color(ready and C.green or C.red))
    end
    if self.readyYes then self.readyYes:Hide() end
    if self.readyNo then self.readyNo:Hide() end
    WA:Print(ready and "You answered ready." or "You answered not ready.")
end

function tools:OnReadyCheck()
    local now = GetTime()
    self.rcActive = true
    self.rcStatus = {}
    self.rcOwn = nil
    self.rcSummary = nil
    self.rcHideAt = nil
    self.rcStart = now
    if self.readyFrame then
        self.readyStatus:SetText("Are you ready?")
        self.readyStatus:SetTextColor(W.Color(C.white))
        self.readyBody:SetText("Press Ready or Not ready. Results show when the check ends.")
        self.readyYes:Show()
        self.readyNo:Show()
    end
    PlayInfo("info")
end

function tools:FinishReadyCheck()
    local units = GroupUnits()
    local readyNames, notNames, waitNames = {}, {}, {}
    for _, unit in ipairs(units) do
        local st
        if GetReadyCheckStatus then
            local ok, v = pcall(GetReadyCheckStatus, unit)
            if ok and type(v) == "string" then st = v end
        end
        if not st then
            local v = self.rcStatus[unit]
            if v == true then st = "ready" elseif v == false then st = "notready" else st = "waiting" end
        end
        local name = unit
        if UnitName then
            local ok, n = pcall(UnitName, unit)
            if ok and type(n) == "string" and n ~= "" then name = n end
        end
        if st == "ready" then readyNames[#readyNames + 1] = name
        elseif st == "notready" then notNames[#notNames + 1] = name
        else waitNames[#waitNames + 1] = name end
    end
    local total = #units
    local readyN, notN = #readyNames, #notNames
    self.rcActive = false
    self.rcSummary = {
        total = total,
        ready = readyN,
        notReady = notN,
        readyNames = readyNames,
        notNames = notNames,
        waitNames = waitNames,
    }
    local lines = {}
    if notN > 0 then lines[#lines + 1] = "Not ready: " .. table.concat(notNames, ", ") end
    if #waitNames > 0 then lines[#lines + 1] = "No answer: " .. table.concat(waitNames, ", ") end
    if #readyNames > 0 and (notN == 0 and #waitNames == 0) then
        lines[#lines + 1] = "Everyone is ready (" .. tostring(readyN) .. "/" .. tostring(total) .. ")."
    end
    if self.readyFrame then
        self.readyStatus:SetText(tostring(readyN) .. " of " .. tostring(total) .. " ready")
        self.readyStatus:SetTextColor(W.Color(notN == 0 and #waitNames == 0 and C.green or C.gold))
        self.readyBody:SetText(table.concat(lines, "\n"))
        self.readyYes:Hide()
        self.readyNo:Hide()
    end
    if self.rcOwn then
        -- keep the player's answer visible in the body when it was given
    end
    self.rcHideAt = GetTime() + 9
    if Prof().announceReady then
        local msg = "Ready check: " .. tostring(readyN) .. " of " .. tostring(total) .. " ready"
        if notN > 0 then msg = msg .. ", " .. tostring(notN) .. " not ready: " .. table.concat(notNames, ", ") end
        if #waitNames > 0 then msg = msg .. ", no answer: " .. table.concat(waitNames, ", ") end
        WA:Print(msg .. ".")
    end
    PlayInfo((notN == 0 and #waitNames == 0) and "info" or "warn")
end

function tools:UpdateReady(now)
    if not self.readyFrame then return end
    local show = self.rcActive == true or (self.rcHideAt and now < self.rcHideAt)
    if not show then
        if self.readyShown then
            self.readyShown = false
            self.readyFrame:Hide()
            WA.Anchors:SetGroupEnabled("readyCheck", false)
        end
        return
    end
    if not self.readyShown then
        self.readyShown = true
        self.readyFrame:Show()
        WA.Anchors:SetGroupEnabled("readyCheck", true)
        WA.Anchors:SetBounds("readyCheck", READY_W, READY_H)
    end
    if not self.rcActive and self.rcSummary then
        local s = self.rcSummary
        self.readyStatus:SetText(tostring(s.ready) .. " of " .. tostring(s.total) .. " ready")
    end
end

-- Break timer ----------------------------------------------------------------
function tools:StartBreak(seconds, remote, byName)
    seconds = tonumber(seconds) or 300
    seconds = math.max(5, math.min(seconds, 3600))
    local prof = Prof()
    if not remote then prof.breakSeconds = seconds end
    self.breakEnds = GetTime() + seconds
    self.breakTotal = seconds
    self.breakRemote = remote == true
    self.breakBy = byName
    if not remote then
        if InGroup() and C_ChatInfo and C_ChatInfo.SendAddonMessage then
            self:SendChunks("BRK", tostring(seconds))
        end
        local mins = math.floor(seconds / 60)
        local secs = seconds % 60
        local text = mins > 0 and (tostring(mins) .. " min" .. (mins ~= 1 and "s" or "")) or (tostring(secs) .. " s")
        if secs > 0 and mins > 0 then text = text .. " " .. tostring(secs) .. " s" end
        WA:Print("Break for " .. text .. ".")
        PlayInfo("info")
    else
        WA:Print("Break timer started by " .. tostring(byName or "the leader") .. ".")
    end
end

function tools:CancelBreak(remote)
    if not self.breakEnds and not remote then return end
    self.breakEnds = nil
    if not remote and InGroup() and C_ChatInfo and C_ChatInfo.SendAddonMessage then
        self:SendChunks("BRKC", "1")
    end
    if self.breakFrame and self.breakShown then
        self.breakShown = false
        self.breakFrame:Hide()
        WA.Anchors:SetGroupEnabled("breakTimer", false)
    end
    if not remote then WA:Print("Break timer cancelled.") end
end

function tools:UpdateBreak(now)
    if not self.breakFrame then return end
    if not self.breakEnds then
        if self.breakShown then
            self.breakShown = false
            self.breakFrame:Hide()
            WA.Anchors:SetGroupEnabled("breakTimer", false)
        end
        return
    end
    local left = self.breakEnds - now
    if left <= 0 then
        self.breakEnds = nil
        self.breakShown = false
        self.breakFrame:Hide()
        WA.Anchors:SetGroupEnabled("breakTimer", false)
        WA:Print("Break over! Pull when ready.")
        PlayInfo("info")
        return
    end
    if not self.breakShown then
        self.breakShown = true
        self.breakFrame:Show()
        WA.Anchors:SetGroupEnabled("breakTimer", true)
        WA.Anchors:SetBounds("breakTimer", BREAK_W, BREAK_H)
    end
    local col = left <= 10 and { 0.93, 0.28, 0.24 } or { 0.4, 0.87, 0.62 }
    self.breakBar:SetStatusBarColor(col[1], col[2], col[3], 0.92)
    self.breakBar:SetValue(math.max(0, math.min(1, left / math.max(self.breakTotal or 1, 1))))
    U.FitText(self.breakTime, U.FormatTime(left), 72)
    self.breakTime:SetTextColor(col[1], col[2], col[3])
    U.FitText(self.breakWho, self.breakBy and ("by " .. tostring(ShortName(self.breakBy))) or "", 132)
end

-- Raid note ------------------------------------------------------------------
function tools:ShowNote()
    if not self.noteFrame then return end
    local p = Prof()
    local text = self.noteText or ""
    local show = p.noteShow ~= false and text ~= "" and p.enabled ~= false
    if not show then
        if self.noteShown then
            self.noteShown = false
            self.noteFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidNote", false)
        end
        return
    end
    self.noteLabel:SetText(text)
    local h = math.max(56, 36 + (self.noteLabel:GetHeight() or 34) + 10)
    self.noteFrame:SetSize(PANEL_W, h)
    if not self.noteShown then
        self.noteShown = true
        self.noteFrame:Show()
        WA.Anchors:SetGroupEnabled("raidNote", true)
    end
    WA.Anchors:SetBounds("raidNote", PANEL_W, h)
end

function tools:ToggleNotePanel()
    local p = Prof()
    if self.noteShown then
        p.noteShow = false
    else
        p.noteShow = true
        if (not self.noteText or self.noteText == "") and Trim(p.note) ~= "" then self.noteText = Trim(p.note) end
    end
    self:ShowNote()
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function tools:BroadcastNote()
    local p = Prof()
    local note = Trim(p.note)
    if note == "" then
        WA:Print("Raid note is empty.")
        return
    end
    p.note = note
    p.noteShow = true
    self.noteText = note
    self:ShowNote()
    if InGroup() then
        local ok, err = self:SendChunks("NOTE", note)
        if not ok then
            WA:Print("Note could not be sent: " .. tostring(err or "addon messages are not available") .. ".")
            return
        end
        WA:Print("Raid note shared with your group.")
    else
        WA:Print("Not in a group. The note is saved for you.")
    end
end

function tools:ReceiveNote(text, sender)
    self.noteText = tostring(text or "")
    self.noteSender = sender
    if self.noteFrame then
        local p = Prof()
        p.noteShow = true
        local was = self.noteShown
        self.noteShown = false
        self:ShowNote()
        if was then
            -- force resize/refresh
        end
    end
    WA:Print("Raid note updated by " .. tostring(ShortName(sender or "the leader")) .. ".")
end

-- Assignments ----------------------------------------------------------------
local function EncodeAssigns(list)
    local out = {}
    for _, e in ipairs(list or {}) do
        out[#out + 1] = CleanField(e.name) .. "\t" .. CleanField(e.text) .. "\t" .. tostring(tonumber(e.kind) or 1)
    end
    return table.concat(out, "\n")
end

local function DecodeAssigns(payload)
    local out = {}
    for line in tostring(payload or ""):gmatch("[^\n]+") do
        local name, text, kind = line:match("^([^\t]*)\t([^\t]*)\t?(%d*)$")
        if name and text and name ~= "" then
            out[#out + 1] = { name = name, text = text, kind = tonumber(kind) or 1 }
        end
    end
    return out
end

function tools:PlayerNames()
    local full, first = "player", "player"
    if UnitName then
        local ok, n = pcall(UnitName, "player")
        if ok and type(n) == "string" and n ~= "" then
            full = n
            first = n:match("^([^%s]+)") or n
        end
    end
    return full:lower(), first:lower()
end

function tools:RefreshAssign()
    if not self.assignFrame then return end
    local p = Prof()
    local remote = self.remoteAssigns
    local entries = remote or p.assigns
    local lines = {}
    if remote then
        local full, first = self:PlayerNames()
        for _, e in ipairs(entries) do
            local n = tostring(e.name or ""):lower()
            local n1 = n:match("^([^%s]+)") or n
            if n == full or n1 == first or n == "everyone" or n == "raid" or n == "all" then
                local kind = ASSIGN_KINDS[e.kind] or ASSIGN_KINDS[1]
                lines[#lines + 1] = "|cff" .. "4fb4ff" .. kind .. "|r  " .. tostring(e.text or "")
            end
        end
    else
        for _, e in ipairs(entries) do
            local kind = ASSIGN_KINDS[e.kind] or ASSIGN_KINDS[1]
            lines[#lines + 1] = tostring(e.name or "?") .. "  |cff" .. "94a6bd" .. kind .. "|r  " .. tostring(e.text or "")
        end
    end
    local text = table.concat(lines, "\n")
    local show = p.enabled ~= false and text ~= ""
    if not show then
        if self.assignShown then
            self.assignShown = false
            self.assignFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidAssign", false)
        end
        return
    end
    self.assignText:SetText(text)
    local h = math.max(56, 36 + (self.assignText:GetHeight() or 34) + 12)
    self.assignFrame:SetSize(PANEL_W, h)
    if not self.assignShown then
        self.assignShown = true
        self.assignFrame:Show()
        WA.Anchors:SetGroupEnabled("raidAssign", true)
    end
    WA.Anchors:SetBounds("raidAssign", PANEL_W, h)
end

function tools:BroadcastAssigns()
    local p = Prof()
    self.remoteAssigns = nil
    self:RefreshAssign()
    if #p.assigns == 0 then
        WA:Print("No assignments to share.")
        return
    end
    if not InGroup() then
        WA:Print("Not in a group. Assignments are saved for you.")
        return
    end
    local ok, err = self:SendChunks("ASG", EncodeAssigns(p.assigns))
    if not ok then
        WA:Print("Assignments could not be sent: " .. tostring(err or "list too long") .. ".")
        return
    end
    WA:Print("Assignments shared with your group (" .. tostring(#p.assigns) .. " entries).")
end

function tools:ReceiveAssignments(payload)
    local list = DecodeAssigns(payload)
    self.remoteAssigns = list
    self:RefreshAssign()
    local full, first = self:PlayerNames()
    local mine = 0
    for _, e in ipairs(list) do
        local n = tostring(e.name or ""):lower()
        local n1 = n:match("^([^%s]+)") or n
        if n == full or n1 == first or n == "everyone" or n == "raid" or n == "all" then mine = mine + 1 end
    end
    if mine > 0 then
        WA:Print("You have " .. tostring(mine) .. " new assignment" .. (mine ~= 1 and "s" or "") .. ".")
        PlayInfo("info")
    end
end

-- Invites --------------------------------------------------------------------
function tools:InviteAll()
    local p = Prof()
    if not InGroup() then
        WA:Print("You are not in a party or raid. Invite at least one player first.")
    end
    local n = 0
    for _, name in ipairs(p.invites) do
        name = Trim(name)
        if name ~= "" then
            local ok = false
            if C_PartyInfo and C_PartyInfo.InviteUnit then ok = pcall(C_PartyInfo.InviteUnit, name) end
            if not ok and InviteUnit then ok = pcall(InviteUnit, name) end
            if ok then n = n + 1 end
        end
    end
    WA:Print(n > 0 and ("Invited " .. tostring(n) .. " players from your list.") or "No invites sent. Check your invite list.")
end

-- Consumables ----------------------------------------------------------------
function tools:ItemCount(id)
    id = tonumber(id)
    if not id then return 0 end
    if C_Item and C_Item.GetItemCount then
        local ok, n = pcall(C_Item.GetItemCount, id, true)
        if ok then return U.Number(n) or 0 end
    end
    if GetItemCount then
        local ok, n = pcall(GetItemCount, id, true)
        if ok then return U.Number(n) or 0 end
    end
    return 0
end

function tools:ItemName(id)
    id = tonumber(id)
    if not id then return "?" end
    if C_Item and C_Item.GetItemNameByID then
        local ok, n = pcall(C_Item.GetItemNameByID, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    if GetItemInfo then
        local ok, n = pcall(GetItemInfo, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    return "Item " .. tostring(id)
end

function tools:PrintConsumables()
    local p = Prof()
    if #p.consumables == 0 then
        WA:Print("Your consumable checklist is empty. Add items on the Raid Tools page.")
        return
    end
    local parts = {}
    for _, e in ipairs(p.consumables) do
        local have = self:ItemCount(e.id)
        local need = tonumber(e.need) or 1
        parts[#parts + 1] = self:ItemName(e.id) .. " " .. tostring(have) .. "/" .. tostring(need)
    end
    WA:Print("Consumables: " .. table.concat(parts, ", ") .. ".")
end

-- Pack extras (cast, power, shield, berserk warnings) ------------------------
function tools:UpdateCast(now)
    if not self.castFrame then return end
    local p = Prof()
    local raid = WA.Raid
    local show = p.enabled ~= false and p.packCast ~= false and raid and raid.current and not raid.testing and raid.enabled
    local name, texture, startMs, endMs, spellId
    if show then
        local units = { "boss1", "boss2", "boss3", "boss4", "boss5", "target", "focus" }
        for _, unit in ipairs(units) do
            local exists = true
            if UnitExists then
                local ok, v = pcall(UnitExists, unit)
                if ok then exists = U.Bool(v) == true end
            end
            if exists then
                local ok, n, _, tex, st, en, _, _, _, sid = pcall(UnitCastingInfo, unit)
                n = ok and U.Str(n) or nil
                st = ok and U.Number(st) or nil
                en = ok and U.Number(en) or nil
                if n and st and en and en > st then
                    name, texture, startMs, endMs, spellId = n, U.TextureValue(tex), st, en, (ok and U.Number(sid) or nil)
                    break
                end
                if UnitChannelInfo then
                    local ok2, n2, _, tex2, st2, en2, _, _, sid2 = pcall(UnitChannelInfo, unit)
                    n2 = ok2 and U.Str(n2) or nil
                    st2 = ok2 and U.Number(st2) or nil
                    en2 = ok2 and U.Number(en2) or nil
                    if n2 and st2 and en2 and en2 > st2 then
                        name, texture, startMs, endMs, spellId = n2, U.TextureValue(tex2), st2, en2, (ok2 and U.Number(sid2) or nil)
                        break
                    end
                end
            end
        end
    end
    if not name then
        self.lastCastName, self.lastCastSpellID, self.lastCastStartMs, self.lastCastEndMs = nil, nil, nil, nil
        if self.castShown then
            self.castShown = false
            self.castFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidCast", false)
        end
        return
    end
    local nowMs = (now or GetTime()) * 1000
    local dur = math.max(1, endMs - startMs)
    local frac = math.max(0, math.min(1, (nowMs - startMs) / dur))
    self.lastCastName, self.lastCastSpellID = name, spellId
    self.lastCastStartMs, self.lastCastEndMs = startMs, endMs
    self.castBar:SetValue(frac)
    U.FitText(self.castName, name, 194)
    self.castTime:SetText(string.format("%.1f", math.max(0, (endMs - nowMs) / 1000)))
    if type(texture) == "string" and texture ~= "" then self.castIcon:SetTexture(texture) end
    if not self.castShown then
        self.castShown = true
        self.castFrame:Show()
        WA.Anchors:SetGroupEnabled("raidCast", true)
        WA.Anchors:SetBounds("raidCast", 300, 34)
    end
end

function tools:UpdatePower(now)
    if not self.powerFrame then return end
    local p = Prof()
    local raid = WA.Raid
    local inRaid = false
    if GetInstanceInfo then
        local ok, _, itype = pcall(GetInstanceInfo)
        if ok and itype == "raid" then inRaid = true end
    end
    local show = p.enabled ~= false and p.packPower ~= false and raid and raid.enabled and (inRaid or (raid.current and not raid.testing))
    if show and GetUnitPowerBarInfo then
        local ok, info = pcall(GetUnitPowerBarInfo, "player")
        if not ok or not info then show = false end
    end
    if show then
        local alt = 10
        if Enum and Enum.PowerType and Enum.PowerType.Alternate then alt = Enum.PowerType.Alternate end
        local ok1, cur = pcall(UnitPower, "player", alt)
        local ok2, mx = pcall(UnitPowerMax, "player", alt)
        cur, mx = U.Number(cur) or 0, U.Number(mx) or 0
        if not ok1 or not ok2 or mx <= 0 then
            show = false
        else
            self.powerBar:SetValue(math.max(0, math.min(1, cur / mx)))
            U.FitText(self.powerValue, tostring(cur) .. " / " .. tostring(mx), 100)
            local label
            if GetUnitPowerBarStrings then
                local ok3, n = pcall(GetUnitPowerBarStrings, "player")
                if ok3 and type(n) == "string" and n ~= "" then label = n end
            end
            U.FitText(self.powerName, label or "Encounter Power", 156)
        end
    end
    if not show then
        if self.powerShown then
            self.powerShown = false
            self.powerFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidPower", false)
        end
        return
    end
    if not self.powerShown then
        self.powerShown = true
        self.powerFrame:Show()
        WA.Anchors:SetGroupEnabled("raidPower", true)
        WA.Anchors:SetBounds("raidPower", 300, 32)
    end
end

function tools:UpdateShield(now)
    if not self.shieldFrame then return end
    local p = Prof()
    local raid = WA.Raid
    local show = p.enabled ~= false and p.packShield ~= false and raid and raid.current and not raid.testing and raid.enabled
    local amount, unitFound
    if show and UnitGetTotalAbsorbs then
        local units = { "boss1", "boss2", "boss3", "boss4", "boss5", "target", "focus" }
        for _, unit in ipairs(units) do
            local ok, a = pcall(UnitGetTotalAbsorbs, unit)
            a = ok and U.Number(a) or nil
            if a and a > 0 then
                amount, unitFound = a, unit
                break
            end
        end
    end
    if not amount then
        self.shieldUnit = nil
        self.shieldMax = nil
        if self.shieldShown then
            self.shieldShown = false
            self.shieldFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidShield", false)
        end
        return
    end
    if self.shieldUnit ~= unitFound then
        self.shieldUnit = unitFound
        self.shieldMax = amount
    end
    if amount > (self.shieldMax or 0) then self.shieldMax = amount end
    local maxV = math.max(self.shieldMax or amount, 1)
    self.shieldBar:SetValue(math.max(0, math.min(1, amount / maxV)))
    local value = tostring(math.floor(amount + 0.5))
    if value == "0" and amount > 0 then value = "1" end
    U.FitText(self.shieldValue, value .. " shield", 106)
    if not self.shieldShown then
        self.shieldShown = true
        self.shieldFrame:Show()
        WA.Anchors:SetGroupEnabled("raidShield", true)
        WA.Anchors:SetBounds("raidShield", 300, 30)
    end
end

function tools:UpdateBerserk(now)
    local p = Prof()
    local raid = WA.Raid
    if p.enabled == false or p.packBerserk == false or not raid or not raid.current or raid.testing or not raid.enabled then return end
    for _, def in ipairs(raid.timers or {}) do
        local nm = type(def.name) == "string" and def.name:lower() or ""
        local isBerserk = def.key == "berserk" or nm:find("berserk", 1, true) ~= nil or nm:find("enrage", 1, true) ~= nil
        if isBerserk and def.phase == "cd" and def.nextAt then
            if def._zAt ~= def.nextAt then
                def._zAt = def.nextAt
                def._z30, def._z10 = nil, nil
            end
            local rem = def.nextAt - now
            if rem > 0 and rem <= 30 and not def._z30 then
                def._z30 = true
                if rem > 10 then
                    raid:PushAlert("Berserk in 30 s", "danger", raid:TimerIcon(def), "berserksoon")
                end
            end
            if rem > 0 and rem <= 10 and not def._z10 then
                def._z10 = true
                                    raid:PushAlert("Berserk in 10 s", "danger", raid:TimerIcon(def), "berserk")
            end
        end
    end
end

function tools:UpdateBerserkBar(now)
    if not self.berserkFrame then return end
    local p = Prof()
    local raid = WA.Raid
    local show = p.enabled ~= false and p.packBerserkBar ~= false and raid and raid.enabled and raid.current and raid.timers
    local zerk
    if show then
        for _, def in ipairs(raid.timers or {}) do
            local nm = type(def.name) == "string" and def.name:lower() or ""
            local isBerserk = def.key == "berserk" or nm:find("berserk", 1, true) ~= nil or nm:find("enrage", 1, true) ~= nil
            if isBerserk then
                local rem, dur
                if def.phase == "cast" and def.castEnds then
                    rem, dur = def.castEnds - now, def.cast
                elseif def.phase == "cd" and def.nextAt then
                    rem, dur = def.nextAt - now, def.fullDur
                end
                if rem and rem > 0 then zerk = { rem = rem, dur = dur }; break end
            end
        end
    end
    if not zerk then
        if self.berserkShown then
            self.berserkShown = false
            self.berserkFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidBerserk", false)
        end
        return
    end
    local frac = math.max(0, math.min(1, zerk.rem / math.max(zerk.dur or zerk.rem, 0.1)))
    self.berserkBar:SetValue(frac)
    self.berserkTime:SetText(U.FormatDuration(zerk.rem))
    local pulse = zerk.rem <= 30 and (0.72 + 0.28 * math.abs(math.sin(now * 6))) or 0.92
    self.berserkBar:SetStatusBarColor(0.93, 0.28, 0.24, pulse)
    if not self.berserkShown then
        self.berserkShown = true
        self.berserkFrame:Show()
        WA.Anchors:SetGroupEnabled("raidBerserk", true)
    end
    WA.Anchors:SetBounds("raidBerserk", 300, 28)
end

local function TimerLabel(raid, def)
    if type(def.name) == "string" and def.name ~= "" then return def.name end
    if def.spellNameID and raid and raid.SpellNameFor then
        local ok, n = pcall(raid.SpellNameFor, raid, def)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    return "Boss ability"
end

local function TimerIconFor(raid, def)
    if raid and raid.TimerIcon then
        local ok, tex = pcall(raid.TimerIcon, raid, def)
        if ok then
            local v = U.TextureValue(tex)
            if v then return v end
        end
    end
    return M.hunter
end

local function TimerEarlier(a, b) return a.rem < b.rem end

local function ActiveTimers(raid, now)
    local out = {}
    for _, def in ipairs((raid and raid.timers) or {}) do
        local rem, isCast, dur
        if def.phase == "cast" and def.castEnds then
            rem, isCast, dur = def.castEnds - now, true, def.cast
        elseif def.phase == "cd" and def.nextAt then
            rem, dur = def.nextAt - now, def.fullDur
        end
        if rem and rem > 0 then
            out[#out + 1] = { def = def, rem = rem, dur = dur, isCast = isCast, label = TimerLabel(raid, def) }
        end
    end
    if #out > 1 then table.sort(out, TimerEarlier) end
    return out
end

function tools:UpdateRaidReminder(now)
    if not self.reminderFrame or not self.reminderSlots then return end
    if not (InCombatLockdown and InCombatLockdown()) then
        if self._reminderShowPending then
            self._reminderShowPending, self._reminderHidePending = nil, nil
            self.reminderFrame:Show()
        elseif self._reminderHidePending then
            self._reminderShowPending, self._reminderHidePending = nil, nil
            self.reminderFrame:Hide()
        end
    end
    local items = (WA.Reminders and WA.Reminders.MissingEntries and WA.Reminders:MissingEntries(now)) or {}
    local slots = self.reminderSlots
    local n = math.min(#items, #slots)
    local pulse = 0.55 + 0.45 * math.abs(math.sin((now or GetTime()) * 4))
    local clickChanged = false
    for i = 1, #slots do
        local s = slots[i]
        local item = i <= n and items[i] or nil
        local blocked = FrameProtectedInCombat(s.frame)
        if item then
            s.icon:SetTexture(item.icon)
            s.glow:SetVertexColor(0.96, 0.30, 0.30, pulse)
            local spell = item.spell
            local name = spell and (item.name or U.SpellName(spell)) or nil
            local castMode = item.castMode or "friendly"
            local macro = name and WA.Reminders and WA.Reminders.BuildCastMacro and WA.Reminders:BuildCastMacro(name, castMode) or nil
            if s.clickSpell ~= spell or s.clickName ~= name or s.clickMacro ~= macro then
                s.clickSpell, s.clickName, s.clickMacro = spell, name, macro
                clickChanged = true
            end
            s.tooltipTitle = name
            s.tooltipDesc = name and (WA.Reminders and WA.Reminders.CastModeHint and WA.Reminders:CastModeHint(castMode, name)
                or "Left Click: cast on yourself or your friendly target.") or nil
            if not s.shown and not blocked then
                s.frame:Show()
                s.shown = true
                if WA.Click and WA.Click.UpdateSlotVisibility then WA.Click:UpdateSlotVisibility(s, true) end
            end
        elseif s.shown and not blocked then
            s.frame:Hide()
            s.shown = false
            s.clickSpell, s.clickName, s.clickMacro = nil, nil, nil
            s.tooltipTitle, s.tooltipDesc = nil, nil
            if WA.Click and WA.Click.UpdateSlotVisibility then WA.Click:UpdateSlotVisibility(s, false) end
        end
    end
    if clickChanged and WA.Click and WA.Click.Refresh then WA.Click:Refresh() end
    local frameBlocked = FrameProtectedInCombat(self.reminderFrame)
    if n > 0 then
        if not self.raidReminderShown then
            self.raidReminderShown = true
            self._reminderHidePending = nil
            if frameBlocked then
                self._reminderShowPending = true
            else
                self.reminderFrame:Show()
            end
            WA.Anchors:SetGroupEnabled("raidReminder", true)
        end
        WA.Anchors:SetBounds("raidReminder", n * 44 + (n - 1) * 4, 44)
    elseif self.raidReminderShown then
        self.raidReminderShown = false
        self._reminderShowPending = nil
        if frameBlocked then
            self._reminderHidePending = true
        else
            self.reminderFrame:Hide()
        end
        WA.Anchors:SetGroupEnabled("raidReminder", false)
    end
end

function tools:UpdateRaidWarn(now)
    if not self.warnFrame then return end
    local p, raid = Prof(), WA.Raid
    local show = p.enabled ~= false and p.packWarn ~= false and raid and raid.enabled and raid.current and raid.timers
    local pick
    if show then
        local list = ActiveTimers(raid, now)
        for _, e in ipairs(list) do
            if e.def.kind == "danger" and (e.isCast or e.rem <= 4.5 or raid.testing) then pick = e; break end
        end
        if not pick and raid.testing then pick = list[1] end
    end
    if not pick then
        if self.raidWarnShown then
            self.raidWarnShown = false
            self.warnFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidWarn", false)
        end
        return
    end
    U.FitText(self.warnText, tostring(pick.label) .. "!", 480)
    if pick.def.kind == "danger" then
        self.warnText:SetTextColor(1.0, 0.36, 0.30)
    else
        self.warnText:SetTextColor(0.98, 0.80, 0.42)
    end
    self.warnFrame:SetAlpha(0.72 + 0.28 * math.abs(math.sin(now * 7)))
    if not self.raidWarnShown then
        self.raidWarnShown = true
        self.warnFrame:Show()
        WA.Anchors:SetGroupEnabled("raidWarn", true)
        WA.Anchors:SetBounds("raidWarn", 480, 44)
    end
end

local CIRCLE_DEFAULT_RING = { 1.0, 0.917647, 0.0, 1.0 }
local CIRCLE_DEFAULT_BG_ALPHA = 0.65
local CIRCLE_MOVE_OUT_RING = { 1.0, 0.25, 0.95, 1.0 }
local CIRCLE_MOVE_OUT_DEBUFFS = {
    [1270650] = { text = "MOVE OUT", ringColor = CIRCLE_MOVE_OUT_RING, textColor = CIRCLE_MOVE_OUT_RING },
    [1270651] = { text = "MOVE OUT", ringColor = CIRCLE_MOVE_OUT_RING, textColor = CIRCLE_MOVE_OUT_RING },
}
local CIRCLE_DEBUFF_FALLBACK_DURATION = 20
local CIRCLE_DEBUFF_ENCOUNTER = "PriestessoftheEclipse"
local CIRCLE_DEBUFF_ENCOUNTER_ID = 3341
local CIRCLE_PREVIEW_TEXT = "SPREAD"
local CIRCLE_PREVIEW_DURATION = 5

local function CircleColorHex(col)
    if type(col) ~= "table" or not col[1] then return nil end
    local r = math.floor(math.max(0, math.min(1, tonumber(col[1]) or 0)) * 255 + 0.5)
    local g = math.floor(math.max(0, math.min(1, tonumber(col[2]) or 0)) * 255 + 0.5)
    local b = math.floor(math.max(0, math.min(1, tonumber(col[3]) or 0)) * 255 + 0.5)
    return string.format("|cFF%02x%02x%02x", r, g, b)
end

local function CircleTimerText(rem, dur)
    rem = math.max(0, tonumber(rem) or 0)
    dur = tonumber(dur) or 0
    if rem <= 5 then return string.format("%.1f", rem) end
    if dur <= 0 then dur = rem end
    local pct = math.floor(math.max(0, math.min(1, rem / dur)) * 100 + 0.5)
    return string.format("%d%%", pct)
end

local function CircleRefreshText(self, pick)
    local text = tostring(pick.text or "")
    local color = CircleColorHex(pick.textColor)
    if color then text = color .. text .. "|r" end
    local timer = CircleTimerText(pick.rem, pick.dur)
    self.circleText:SetText("|cFFffffff\194\187|r " .. text .. " |cFFffffff(" .. timer .. ") \194\171|r")
end

local function CircleDebuffPick(raid, now)
    local enc = raid and raid.current
    if not enc or (enc.key ~= CIRCLE_DEBUFF_ENCOUNTER and enc.encounterID ~= CIRCLE_DEBUFF_ENCOUNTER_ID) then return nil end
    if not U.GetAuraMap then return nil end
    local map = U.GetAuraMap("player", "HARMFUL")
    local best
    for id, entries in pairs(map) do
        local meta = CIRCLE_MOVE_OUT_DEBUFFS[id]
        if meta then
            for _, aura in ipairs(entries) do
                local expires = tonumber(aura.expirationTime) or 0
                local rem = expires - now
                if expires > 0 and expires <= now + 86400 * 30 and rem > 0 then
                    local dur = tonumber(aura.duration) or 0
                    if dur <= 0 then dur = CIRCLE_DEBUFF_FALLBACK_DURATION end
                    if dur < rem then dur = rem end
                    if not best or expires < best.expires then
                        best = {
                            key = "debuff:" .. tostring(id),
                            text = meta.text,
                            ringColor = meta.ringColor,
                            textColor = meta.textColor,
                            rem = rem,
                            dur = dur,
                            startAt = expires - dur,
                            expires = expires,
                        }
                    end
                end
            end
        end
    end
    return best
end

local function CircleTimerPick(raid, now)
    if not raid or not raid.timers then return nil end
    local alertPick
    for _, def in ipairs(raid.timers) do
        local c = def and def.circle
        if type(c) == "table" and c.alertText and c.alertText ~= "" then
            local ends = tonumber(def.circleAlertEnds)
            if ends and now < ends then
                local startAt = tonumber(def.circleAlertStart) or now
                local rem = ends - now
                local dur = tonumber(c.alertDur) or tonumber(def.alertDur) or (ends - startAt)
                if dur < rem then dur = rem end
                if not alertPick or ends < alertPick.ends then
                    alertPick = {
                        key = tostring(def.key or def.name or "ability") .. ":alert",
                        text = c.alertText,
                        ringColor = c.ringColor,
                        textColor = c.textColor,
                        rem = rem,
                        dur = dur,
                        startAt = startAt,
                        ends = ends,
                    }
                end
            end
        end
    end
    if alertPick then return alertPick end
    for _, e in ipairs(ActiveTimers(raid, now)) do
        local def = e.def
        local c = def and def.circle
        if type(c) == "table" then
            local key = tostring(def.key or def.name or "ability")
            if c.castText and c.castText ~= "" and def.phase == "cast" and def.castEnds then
                local rem = def.castEnds - now
                if rem > 0 then
                    local dur = tonumber(def.cast) or rem
                    if dur < rem then dur = rem end
                    return {
                        key = key .. ":cast",
                        text = c.castText,
                        ringColor = c.ringColor,
                        textColor = c.textColor,
                        rem = rem,
                        dur = dur,
                        startAt = tonumber(def.castStart) or (now - (dur - rem)),
                    }
                end
            end
        end
    end
end

local function CirclePreviewPick(now)
    local dur = CIRCLE_PREVIEW_DURATION
    local elapsed = now % dur
    return {
        key = "preview",
        text = CIRCLE_PREVIEW_TEXT,
        ringColor = CIRCLE_DEFAULT_RING,
        rem = dur - elapsed,
        dur = dur,
        startAt = now - elapsed,
    }
end

local function CircleSyncCooldown(self, pick, now)
    local cd = self.circleCooldown
    if not cd then return end
    local dur = tonumber(pick.dur) or 0
    local rem = tonumber(pick.rem) or 0
    if dur <= 0 then dur = math.max(rem, 0.1) end
    local startAt = tonumber(pick.startAt) or (now - math.max(0, dur - rem))
    local key = tostring(pick.key or pick.text or "")
    if self.circleCdKey ~= key or self.circleCdStart == nil or math.abs(self.circleCdStart - startAt) > 0.25 or math.abs((self.circleCdDur or 0) - dur) > 0.1 then
        self.circleCdKey, self.circleCdStart, self.circleCdDur = key, startAt, dur
        if cd.SetCooldown then pcall(cd.SetCooldown, cd, startAt, dur) end
    end
end

function tools:UpdateRaidCircle(now)
    if not self.circleFrame then return end
    now = tonumber(now) or 0
    local p, raid = Prof(), WA.Raid
    local show = p.enabled ~= false and p.packCircle ~= false and raid and raid.enabled and raid.current and raid.timers
    local pick
    if show then
        pick = CircleDebuffPick(raid, now) or CircleTimerPick(raid, now)
        if not pick and raid.testing then pick = CirclePreviewPick(now) end
    end
    if not pick then
        if self.circleShown then
            self.circleShown = false
            self.circleFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidCircle", false)
        end
        self.circleCdKey, self.circleCdStart, self.circleCdDur = nil, nil, nil
        return
    end
    local ring = pick.ringColor or CIRCLE_DEFAULT_RING
    self.circleFg:SetVertexColor(ring[1] or 1, ring[2] or 0.917647, ring[3] or 0, ring[4] or 1)
    self.circleBg:SetVertexColor(0, 0, 0, CIRCLE_DEFAULT_BG_ALPHA)
    CircleRefreshText(self, pick)
    CircleSyncCooldown(self, pick, now)
    if not self.circleShown then
        self.circleShown = true
        self.circleFrame:Show()
        WA.Anchors:SetGroupEnabled("raidCircle", true)
    end
end

local function UnitDebuffList(unit, maxCount)
    local out = {}
    if not unit or not U.CollectAuras then return out end
    local list = U.CollectAuras(unit, "HARMFUL")
    local now = GetTime()
    for _, aura in ipairs(list) do
        local rem = (aura.expirationTime and aura.expirationTime > 0) and (aura.expirationTime - now) or 0
        if rem > 0 then
            out[#out + 1] = {
                id = aura.spellId,
                icon = U.TextureValue(aura.icon) or U.SpellTexture(aura.spellId) or M.hunter,
                rem = rem,
                stacks = aura.stacks or 1,
            }
        end
    end
    table.sort(out, function(a, b) return a.rem < b.rem end)
    local res = {}
    for i = 1, math.min(#out, maxCount) do res[i] = out[i] end
    return res
end

local function SampleDebuffs(raid, now, maxCount)
    local res = {}
    for _, e in ipairs(ActiveTimers(raid, now)) do
        res[#res + 1] = { icon = TimerIconFor(raid, e.def), rem = e.rem, stacks = 1, sample = true }
        if #res >= math.min(2, maxCount) then break end
    end
    if #res == 0 then res[1] = { icon = M.hunter, rem = 5, stacks = 1, sample = true } end
    return res
end

function tools:FindCoTank()
    if self.coTankUnit and UnitExists then
        local ok, ex = pcall(UnitExists, self.coTankUnit)
        if ok and U.Bool(ex) == true then return self.coTankUnit end
    end
    self.coTankUnit = nil
    if not UnitGroupRolesAssigned or not UnitExists then return nil end
    local units = {}
    for i = 1, 4 do units[#units + 1] = "party" .. i end
    if IsInRaid and IsInRaid() then
        for i = 1, 40 do units[#units + 1] = "raid" .. i end
    end
    for _, u in ipairs(units) do
        local okE, ex = pcall(UnitExists, u)
        local isSelf = false
        if UnitIsUnit then
            local okU, same = pcall(UnitIsUnit, u, "player")
            isSelf = okU and same == true
        end
        if okE and U.Bool(ex) == true and not isSelf then
            local ok, role = pcall(UnitGroupRolesAssigned, u)
            if ok and role == "TANK" then
                self.coTankUnit = u
                return u
            end
        end
    end
    return nil
end

function tools:LayoutDebuffRow(key, frame, slots, size, list, active, maxCount)
    local n = active and math.min(#list, maxCount) or 0
    for i = 1, maxCount do
        local s = slots[i]
        local e = list[i]
        if e and i <= n then
            s.icon:SetTexture(e.icon or M.hunter)
            local label = U.FormatDuration(e.rem or 0)
            if (e.stacks or 1) > 1 then label = tostring(e.stacks) end
            s.time:SetText(label)
            if not s.shown then s.frame:Show(); s.shown = true end
        elseif s.shown then
            s.frame:Hide()
            s.shown = false
        end
    end
    local showing = n > 0
    local was = self.raidDebuffShown[key]
    if showing then
        if was ~= true then
            self.raidDebuffShown[key] = true
            frame:Show()
            WA.Anchors:SetGroupEnabled(key, true)
        end
        WA.Anchors:SetBounds(key, n * size + (n - 1) * 4, size)
    elseif was then
        self.raidDebuffShown[key] = false
        frame:Hide()
        WA.Anchors:SetGroupEnabled(key, false)
    end
end

function tools:UpdateRaidDebuffs(now)
    if not self.debuffIconsFrame then return end
    local p, raid = Prof(), WA.Raid
    local base = p.enabled ~= false and raid and raid.enabled and raid.current
    local testing = raid and raid.testing
    local pList, pActive = {}, false
    if base then
        pList = UnitDebuffList("player", 3)
        pActive = #pList > 0
        if not pActive and testing then pList = SampleDebuffs(raid, now, 3); pActive = #pList > 0 end
    end
    if base and p.packIcons ~= false then
        self:LayoutDebuffRow("raidIcons", self.debuffIconsFrame, self.debuffIconSlots, DEBUFF_ICON_SMALL, pList, pActive, 3)
    else
        self:LayoutDebuffRow("raidIcons", self.debuffIconsFrame, self.debuffIconSlots, DEBUFF_ICON_SMALL, {}, false, 3)
    end
    if base and p.packLargeIcons ~= false then
        self:LayoutDebuffRow("raidLargeIcons", self.debuffLargeFrame, self.debuffLargeSlots, DEBUFF_ICON_LARGE, pList, pActive, 3)
    else
        self:LayoutDebuffRow("raidLargeIcons", self.debuffLargeFrame, self.debuffLargeSlots, DEBUFF_ICON_LARGE, {}, false, 3)
    end
    local showCoTank = p.enabled ~= false and p.packCoTank ~= false and raid and raid.enabled and raid.current
    if showCoTank then
        local unit = self:FindCoTank()
        local cList, cActive = {}, false
        if unit then cList = UnitDebuffList(unit, 3); cActive = #cList > 0 end
        if not cActive and testing then cList = SampleDebuffs(raid, now, 3); cActive = #cList > 0 end
        self:LayoutDebuffRow("raidCoTank", self.debuffCoTankFrame, self.debuffCoTankSlots, DEBUFF_ICON_SMALL, cList, cActive, 3)
    else
        self:LayoutDebuffRow("raidCoTank", self.debuffCoTankFrame, self.debuffCoTankSlots, DEBUFF_ICON_SMALL, {}, false, 3)
    end
end

function tools:Update(now, elapsed)
    if not self.enabled then return end
    elapsed = tonumber(elapsed) or 0.05
    now = tonumber(now) or Now()
    -- The cast bar needs the full tick rate; the other panels need less.
    self:UpdateCast(now)
    self:UpdateRequests(now)
    self._slowAcc = (self._slowAcc or 0) + elapsed
    if self._slowAcc < 0.1 then return end
    local slowDt = self._slowAcc
    self._slowAcc = self._slowAcc - 0.1
    if self._slowAcc > 0.1 then self._slowAcc = 0 end
    self:UpdateBreak(now)
    self:UpdateReady(now)
    self:UpdatePower(now)
    self:UpdateShield(now)
    self:UpdateBerserk(now)
    self:UpdateBerserkBar(now)
    self:UpdateRaidWarn(now)
    self:UpdateRaidCircle(now)
    self:UpdateCooldowns(now)
    self:UpdateKick()
    self._reminderAcc = (self._reminderAcc or 0) + slowDt
    if self._reminderAcc >= 0.19 then
        self._reminderAcc = self._reminderAcc - 0.2
        if self._reminderAcc > 0.2 then self._reminderAcc = 0 end
        self:UpdateRaidReminder(now)
    end
    self._debuffAcc = (self._debuffAcc or 0) + slowDt
    if self._debuffAcc >= 0.19 then
        self._debuffAcc = self._debuffAcc - 0.2
        if self._debuffAcc > 0.2 then self._debuffAcc = 0 end
        self:UpdateRaidDebuffs(now)
    end
    if self.barDirty and not (InCombatLockdown and InCombatLockdown()) then
        self.barDirty = false
        self:RefreshBar()
    end
    if self.markersDirty and not (InCombatLockdown and InCombatLockdown()) then
        self.markersDirty = false
        local want = self.markersWanted
        self.markersWanted = nil
        if want ~= nil and want ~= (self.markersOpen == true) then self:ToggleMarkers() end
    end
    self._markAcc = (self._markAcc or 0) + slowDt
    if self._markAcc >= 0.24 then
        self._markAcc = self._markAcc - 0.25
        if self._markAcc > 0.25 then self._markAcc = 0 end
        self:RefreshMarkers()
    end
end

-- Events ---------------------------------------------------------------------
function tools:OnEvent(event, a1, a2, a3, a4)
    if event == "READY_CHECK" then
        self:OnReadyCheck()
    elseif event == "READY_CHECK_CONFIRM" then
        local unit, ready = a1, a2
        if type(unit) == "string" then
            if type(ready) == "boolean" then
                self.rcStatus[unit] = ready
            elseif type(ready) == "string" then
                self.rcStatus[unit] = (ready == "ready")
            end
        end
    elseif event == "READY_CHECK_FINISHED" then
        self:FinishReadyCheck()
    elseif event == "CHAT_MSG_ADDON" then
        self:OnAddonMessage(a1, a2, a3, a4)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        self:OnUnitCast(a1, a3)
    elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
        self:OnInterrupt(a1)
    elseif event == "PLAYER_TARGET_CHANGED" then
        self:CheckTargetSwap()
    elseif event == "UNIT_TARGET" then
        if a1 == "target" or a1 == "player" then self:CheckTargetSwap() end
    elseif event == "PLAYER_REGEN_ENABLED" or event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
        self:RefreshBar()
    end
end

function tools:TryEnable()
    if self.enabled then return end
    self.enabled = true
    self:CreateFrames()
    for _, ev in ipairs({
        "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED", "CHAT_MSG_ADDON",
        "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED", "PLAYER_TARGET_CHANGED", "UNIT_TARGET",
        "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD",
    }) do R:AddEvent(ev) end
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
    end
    R:Hook(function(event, a1, a2, a3, a4)
        self:OnEvent(event, a1, a2, a3, a4)
    end)
    local ticker = CreateFrame("Frame", nil, UIParent)
    ticker:SetScript("OnUpdate", function(_, elapsed)
        self._acc = (self._acc or 0) + elapsed
        if self._acc < 0.05 then return end
        local step = self._acc
        self._acc = self._acc - 0.05
        if self._acc > 0.05 then self._acc = 0 end
        self:Update(GetTime(), step)
    end)
    self.ticker = ticker
    self:RefreshBar()
    self:RefreshAssign()
    self:ShowNote()
end

function tools:SetEnabled(on)
    Prof().enabled = on == true
    self:RefreshBar()
    if on then
        self:ShowNote()
    else
        if self.breakEnds then self:CancelBreak(true) end
        if self.readyFrame and self.readyShown then
            self.readyShown = false
            self.readyFrame:Hide()
            WA.Anchors:SetGroupEnabled("readyCheck", false)
        end
    end
    self:RefreshAssign()
    WA:Print(on and "Raid Tools on." or "Raid Tools off.")
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function tools:SetBarOn(on)
    Prof().showBar = on == true
    self.barShown = nil
    self:RefreshBar()
end

function tools:SetHideSolo(on)
    Prof().hideSolo = on == true
    self.barShown = nil
    self:RefreshBar()
end

function tools:DisableGroup(key)
    local p = Prof()
    local now = GetTime()
    if key == "raidTools" then
        self:SetEnabled(false)
    elseif key == "breakTimer" then
        self:CancelBreak(false)
        if self.breakFrame and self.breakShown then self.breakShown = false; self.breakFrame:Hide() end
    elseif key == "readyCheck" then
        self.rcActive = false
        self.rcHideAt = nil
        if self.readyFrame and self.readyShown then self.readyShown = false; self.readyFrame:Hide() end
    elseif key == "raidNote" then
        p.noteShow = false
        self:ShowNote()
    elseif key == "raidAssign" then
        if self.assignFrame and self.assignShown then self.assignShown = false; self.assignFrame:Hide() end
    elseif key == "raidReminder" then
        p.packReminder = false
        self:UpdateRaidReminder(now)
    elseif key == "raidWarn" then
        p.packWarn = false
        self:UpdateRaidWarn(now)
    elseif key == "raidCircle" then
        p.packCircle = false
        self:UpdateRaidCircle(now)
    elseif key == "raidCast" then
        p.packCast = false
        self:UpdateCast(now)
    elseif key == "raidPower" then
        p.packPower = false
        self:UpdatePower(now)
    elseif key == "raidShield" then
        p.packShield = false
        self:UpdateShield(now)
    elseif key == "raidBerserk" then
        p.packBerserkBar = false
        self:UpdateBerserkBar(now)
    elseif key == "raidCooldowns" then
        p.packCooldowns = false
        self:UpdateCooldowns(now)
    elseif key == "raidKick" then
        p.packKick = false
        self:UpdateKick()
    elseif key == "raidRequests" then
        p.packRequests = false
        p.packTaunt = false
        self.extraEndsAt = nil
        if self.reqFrame and self.reqShown then self.reqShown = false; self.reqFrame:Hide() end
    elseif key == "raidIcons" or key == "raidLargeIcons" or key == "raidCoTank" then
        if key == "raidIcons" then p.packIcons = false
        elseif key == "raidLargeIcons" then p.packLargeIcons = false
        else p.packCoTank = false end
        self._debuffAcc = 1
        self:UpdateRaidDebuffs(now)
    else
        return false
    end
    WA.Anchors:SetGroupEnabled(key, false)
    return true
end

function tools:StatusText()
    local p = Prof()
    local bits = { "Raid Tools " .. (p.enabled ~= false and "on" or "off") }
    bits[#bits + 1] = "bar " .. (p.showBar ~= false and "on" or "off")
    bits[#bits + 1] = "note " .. (#(p.note) > 0 and "saved" or "empty")
    bits[#bits + 1] = tostring(#(p.assigns or {})) .. " assignments"
    bits[#bits + 1] = tostring(#(p.invites or {})) .. " invites"
    bits[#bits + 1] = tostring(#(p.consumables or {})) .. " consumables"
    return table.concat(bits, ", ") .. "."
end

function tools:Slash(raw)
    raw = Trim(raw)
    local sub, rest = raw:match("^(%S+)%s*(.-)$")
    sub = sub and sub:lower() or ""
    rest = Trim(rest)
    local p = Prof()
    if sub == "on" then
        self:SetEnabled(true)
    elseif sub == "off" then
        self:SetEnabled(false)
    elseif sub == "note" then
        if rest == "" then
            WA:Print("Current note: " .. (p.note ~= "" and p.note or "(empty)"))
        else
            p.note = rest
            self:BroadcastNote()
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end
    elseif sub == "notehide" then
        p.noteShow = false
        self:ShowNote()
    elseif sub == "noteshow" then
        p.noteShow = true
        self:ShowNote()
    elseif sub == "break" then
        local mins = tonumber(rest)
        self:StartBreak(mins and (mins * 60) or p.breakSeconds)
    elseif sub == "breakstop" or sub == "breakcancel" then
        self:CancelBreak(false)
    elseif sub == "invite" or sub == "inv" then
        self:InviteAll()
    elseif sub == "consume" or sub == "consumables" then
        self:PrintConsumables()
    elseif sub == "broadcast" then
        self:BroadcastNote()
    elseif sub == "assign" then
        local name, text = rest:match("^(%S+)%s+(.+)$")
        if not name then
            self:BroadcastAssigns()
        else
            p.assigns[#p.assigns + 1] = { name = CleanField(name), text = CleanField(text), kind = tonumber(p.assignKind) or 1 }
            self:BroadcastAssigns()
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end
    elseif sub == "clearassign" then
        p.assigns = {}
        self.remoteAssigns = nil
        self:RefreshAssign()
        self:BroadcastAssigns()
    elseif sub == "rc" or sub == "ready" then
        self:StartReadyCheck()
    elseif sub == "cd" or sub == "cooldown" then
        local id, secs = rest:match("^(%d+)%s*(%d*)$")
        if id then
            if not self:AnnounceCooldown(tonumber(id), tonumber(secs)) then
                WA:Print("Unknown cooldown spell ID or the cooldown tracker is off.")
            end
        else
            local bits = {}
            for sid, info in pairs(EXTRA_CDS) do bits[#bits + 1] = tostring(sid) .. "=" .. info.name end
            table.sort(bits)
            WA:Print("Cooldown tracker: /wa rt cd <spellID> [seconds]. Spells: " .. table.concat(bits, ", "))
        end
    elseif sub == "kick" then
        self:SetKickRotation(rest)
    elseif sub == "kicknext" or sub == "nextkick" then
        self:NextKick()
    elseif sub == "kickreset" then
        self:ResetKickRotation()
    elseif sub == "kickclear" then
        self:SetKickRotation("")
    elseif sub == "req" or sub == "request" then
        if not self:RequestBuff(rest) then WA:Print("Use: /wa rt req innervate|pi|manatide|soulstone|rebirth|bop|freedom") end
    elseif sub == "reply" then
        local kind = rest ~= "" and rest or (self.lastRequest and self.lastRequest.kind) or ""
        if not self:ReplyRequest(kind) then WA:Print("Use: /wa rt reply innervate|pi|manatide|soulstone|rebirth|bop|freedom") end
    elseif sub == "taunttest" or sub == "taunt" then
        self:TauntAlert("Test", "Dummy", 355)
        WA:Print("Taunt test shown in the RAID REQUESTS banner for 4 seconds.")
    elseif sub == "" or sub == "status" then
        WA:Print(self:StatusText())
        WA:Print("Commands: /wa rt on|off, /wa rt note <text>, /wa rt break <minutes>, /wa rt breakstop, /wa rt assign <name> <task>, /wa rt invite, /wa rt consume, /wa rt cd <spellID>, /wa rt kick <names>, /wa rt kicknext, /wa rt req innervate|pi, /wa rt taunttest, /wbreak <minutes>")
    else
        WA:Print("Unknown Raid Tools command: " .. sub)
    end
end

-- Options page ---------------------------------------------------------------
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

local function Info(parent, y, text, width)
    local card = Card(parent, y, 52, M.cardSoft, width)
    local dot = card:CreateTexture(nil, "ARTWORK")
    dot:SetTexture(M.white)
    dot:SetSize(7, 7)
    dot:SetPoint("TOPLEFT", 18, -18)
    dot:SetVertexColor(0.31, 0.71, 1, 1)
    local fs = W.FS(card, "body", 11.5, C.dim, text)
    fs:SetPoint("TOPLEFT", 34, -13)
    fs:SetWidth((width or 800) - 62)
    fs:SetWordWrap(true)
    fs:SetJustifyH("LEFT")
    return y + 52 + 16
end

local function MakeEditBox(parent, x, y, w, h, text, multi)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetSize(w, h)
    box:SetPoint("TOPLEFT", x, -y)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetTexture(M.pillSoft)
    W.Slice(bg, 10)
    if box.SetMultiLine then box:SetMultiLine(multi == true) end
    if box.SetAutoFocus then box:SetAutoFocus(false) end
    if box.SetMaxLetters then box:SetMaxLetters(0) end
    if box.SetTextInsets then box:SetTextInsets(10, 10, 8, 8) end
    if box.SetTextColor then box:SetTextColor(0.91, 0.93, 0.97, 1) end
    if box.SetFont then
        local ok = pcall(box.SetFont, box, M.fonts.body, multi and 12 or 12.5, "")
        if not ok and box.SetFontObject then box:SetFontObject(GameFontHighlight) end
    end
    if box.EnableMouse then box:EnableMouse(true) end
    box:SetText(text or "")
    box:SetScript("OnEscapePressed", function(self) if self.ClearFocus then self:ClearFocus() end end)
    if box.SetScript then
        box:SetScript("OnEnterPressed", function(self)
            if not multi and self.ClearFocus then self:ClearFocus() end
            if multi and self.Insert then self:Insert("\n") end
        end)
    end
    return box
end

local function AddTextButton(parent, text, x, y, onClick, opts)
    opts = opts or {}
    local b = W.Button(parent, text, { height = opts.height or 30, width = opts.width or 110, primary = opts.primary, danger = opts.danger, fontSize = 12, onClick = function()
        onClick()
        if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
    end })
    b:SetPoint("TOPLEFT", x, -y)
    return b
end

local function RenderTools(page, width)
    width = width or 800
    local y = 2
    local p = Prof()
    y = Heading(page, y, "Raid Tools", "Group tools for raid night", "A movable toolbar with markers, ready check, pull timer and break timer. Notes, assignments, invites and a consumable checklist live here. Everything is saved per character.", width)

    local swCard = Card(page, y, 58 * 3 + 12, M.card, width)
    local rows = {
        { title = "Raid Tools", desc = "Master switch for the raid tool button and all group tools.", on = p.enabled ~= false, onChange = function(on) tools:SetEnabled(on) end },
        { title = "Show raid tool button", desc = "The small raid tool button with the marker tab. Left-click opens the tool menu. Move it with edit mode.", on = p.showBar ~= false, onChange = function(on) tools:SetBarOn(on) end },
        { title = "Hide toolbar when solo", desc = "Hide the toolbar when you are not in a party or raid. Edit mode still shows it.", on = p.hideSolo == true, onChange = function(on) tools:SetHideSolo(on) end },
    }
    for i, row in ipairs(rows) do
        local r = W.ToggleRow(swCard, { width = width - 28, height = 58, title = row.title, desc = row.desc, on = row.on, onChange = row.onChange })
        r:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 58)
    end
    y = y + 58 * 3 + 12 + 12

    -- Ready check
    y = Heading(page, y, "Ready check", "Start, answer and summarise", "The panel shows Ready and Not ready buttons when a ready check starts. When it ends, the result lists every player who is not ready.", width)
    local rcCard = Card(page, y, 64, M.card, width)
    local rcStart = AddTextButton(rcCard, "Start ready check", 18, 16, function() tools:StartReadyCheck() end, { primary = true, width = 152 })
    local rcToggle = W.Toggle(rcCard, { on = p.announceReady ~= false, width = 62, height = 30, onChange = function(on)
        p.announceReady = on
    end })
    rcToggle:SetPoint("RIGHT", -18, 0)
    local rcLabel = W.FS(rcCard, "bodySemi", 13, C.text, "Announce results in chat")
    rcLabel:SetPoint("LEFT", rcCard, "LEFT", 560, 0)
    y = y + 64 + 12

    -- Break timer
    y = Heading(page, y, "Break timer", "Shared break countdown", "Start a break for your group. Every WildAuras user in the group sees the break bar. Use /wbreak 5 or /wa rt break 5 for a 5 minute break.", width)
    local brCard = Card(page, y, 96, M.card, width)
    local bx = 18
    for _, mins in ipairs(BREAK_PRESETS) do
        AddTextButton(brCard, tostring(mins) .. " min", bx, 16, function() tools:StartBreak(mins * 60) end, { width = 82, primary = mins == 5 })
        bx = bx + 90
    end
    AddTextButton(brCard, "Cancel break", bx + 6, 16, function() tools:CancelBreak(false) end, { width = 110, danger = true })
    local brDesc = W.FS(brCard, "body", 11.5, C.dim, "The tool menu Break row uses " .. tostring(math.floor((p.breakSeconds or 300) / 60)) .. " minutes. Change it with /wa rt break <minutes> or pick a preset above.")
    brDesc:SetPoint("TOPLEFT", 18, -58)
    brDesc:SetWidth(width - 36)
    y = y + 96 + 12

    -- Raid note
    y = Heading(page, y, "Raid note", "Shared note panel", "Write the note, then share it with your group. Every WildAuras user sees the note panel on screen.", width)
    local noteCard = Card(page, y, 192, M.card, width)
    local noteBox = MakeEditBox(noteCard, 18, 16, width - 36, 92, p.note, true)
    local nbBroadcast = AddTextButton(noteCard, "Share note", 18, 120, function()
        p.note = Trim(noteBox:GetText())
        tools:BroadcastNote()
    end, { primary = true, width = 114 })
    local ntToggle = W.Toggle(noteCard, { on = p.noteShow ~= false, width = 62, height = 30, onChange = function(on)
        p.noteShow = on
        tools:ShowNote()
    end })
    ntToggle:SetPoint("TOPLEFT", 142, -122)
    local ntLabel = W.FS(noteCard, "bodySemi", 12.5, C.text, "Show note panel")
    ntLabel:SetPoint("LEFT", ntToggle, "RIGHT", 8, 0)
    local ntHint = W.FS(noteCard, "body", 11, C.dim, "Saved note: " .. ((p.note ~= "" and #p.note or 0) > 0 and (#p.note .. " characters") or "empty"))
    ntHint:SetPoint("LEFT", nbBroadcast, "RIGHT", 14, 0)
    y = y + 192 + 12

    -- Assignments
    y = Heading(page, y, "Assignments", "Kick, soak, CC and cooldown tasks", "Add a player and a task. Share the list and each WildAuras user sees their own tasks on screen. The leader sees the full list.", width)
    local asgRows = math.max(1, #p.assigns)
    local asgCardH = 130 + asgRows * 30
    local asgCard = Card(page, y, asgCardH, M.card, width)
    local nameHint = W.FS(asgCard, "body", 10.5, C.faint, "Player name")
    nameHint:SetPoint("TOPLEFT", 24, -8)
    local taskHint = W.FS(asgCard, "body", 10.5, C.faint, "Task (for example: Kick the add)")
    taskHint:SetPoint("TOPLEFT", 222, -8)
    local nameBox = MakeEditBox(asgCard, 18, 24, 190, 30, "")
    local taskBox = MakeEditBox(asgCard, 216, 24, 280, 30, "")
    local kindIdx = tonumber(p.assignKind) or 1
    local kindBtn
    kindBtn = W.Button(asgCard, ASSIGN_KINDS[kindIdx] or "Kick", { height = 30, width = 92, fontSize = 12, onClick = function()
        kindIdx = (kindIdx % #ASSIGN_KINDS) + 1
        p.assignKind = kindIdx
        kindBtn:SetButtonText(ASSIGN_KINDS[kindIdx])
    end, tip = "Assignment type", tipDesc = "Click to change the type: Kick, Soak, CC, Cooldown or Other." })
    kindBtn:SetPoint("TOPLEFT", 504, -24)
    local addAsg = W.Button(asgCard, "Add", { height = 30, width = 70, fontSize = 12, primary = true, onClick = function()
        local nm, tx = CleanField(nameBox:GetText()), CleanField(taskBox:GetText())
        if nm == "" or tx == "" then
            WA:Print("Enter a player name and a task first.")
            return
        end
        p.assigns[#p.assigns + 1] = { name = nm, text = tx, kind = tonumber(p.assignKind) or 1 }
        tools.remoteAssigns = nil
        tools:RefreshAssign()
        if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
    end })
    addAsg:SetPoint("TOPLEFT", 584, -24)
    local shareAsg = AddTextButton(asgCard, "Share list", 658, 24, function() tools:BroadcastAssigns() end, { width = 100 })
    local clearAsg = AddTextButton(asgCard, "Clear all", 18, 62, function()
        p.assigns = {}
        tools.remoteAssigns = nil
        tools:RefreshAssign()
        tools:BroadcastAssigns()
    end, { width = 90, danger = true })
    local asgHint = W.FS(asgCard, "body", 11, C.dim, "Use Everyone as the name to assign a task to the whole raid. Share list sends it to the group.")
    asgHint:SetPoint("LEFT", clearAsg, "RIGHT", 12, 0)
    local ry = 100
    if #p.assigns == 0 then
        local none = W.FS(asgCard, "body", 11.5, C.faint, "No assignments yet.")
        none:SetPoint("TOPLEFT", 20, -ry)
        ry = ry + 30
    end
    for i, e in ipairs(p.assigns) do
        local line = W.FS(asgCard, "bodySemi", 12, C.text, tostring(e.name or "?") .. "  |cff94a6bd" .. (ASSIGN_KINDS[e.kind] or ASSIGN_KINDS[1]) .. "|r  " .. tostring(e.text or ""))
        line:SetPoint("TOPLEFT", 20, -ry)
        local idx = i
        local rm = W.Button(asgCard, "Remove", { height = 24, width = 70, fontSize = 11, onClick = function()
            table.remove(p.assigns, idx)
            tools.remoteAssigns = nil
            tools:RefreshAssign()
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end })
        rm:SetPoint("TOPRIGHT", -16, -(ry - 1))
        ry = ry + 30
    end
    y = y + asgCardH + 12

    -- Invites
    y = Heading(page, y, "Invites", "Saved invite list", "Add player names once, then invite everyone with one click from here or with /wa rt invite.", width)
    local invH = 108 + math.max(1, #p.invites) * 28
    local invCard = Card(page, y, invH, M.card, width)
    local invBox = MakeEditBox(invCard, 18, 16, 250, 30, "")
    local addInv = W.Button(invCard, "Add name", { height = 30, width = 88, fontSize = 12, primary = true, onClick = function()
        local nm = CleanField(invBox:GetText())
        if nm == "" then return end
        for _, n in ipairs(p.invites) do if tostring(n):lower() == nm:lower() then return end end
        p.invites[#p.invites + 1] = nm
        if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
    end })
    addInv:SetPoint("TOPLEFT", 276, -16)
    local invAll = AddTextButton(invCard, "Invite all", 372, 16, function() tools:InviteAll() end, { width = 100 })
    local invHint = W.FS(invCard, "body", 11, C.dim, "Invite all invites every saved name. In a raid, only the leader or an assistant can invite.")
    invHint:SetPoint("LEFT", invAll, "RIGHT", 12, 0)
    local iy = 58
    if #p.invites == 0 then
        local none = W.FS(invCard, "body", 11.5, C.faint, "No saved names yet.")
        none:SetPoint("TOPLEFT", 20, -iy)
        iy = iy + 28
    end
    for i, nm in ipairs(p.invites) do
        local line = W.FS(invCard, "bodySemi", 12, C.text, tostring(nm))
        line:SetPoint("TOPLEFT", 20, -iy)
        local idx = i
        local rm = W.Button(invCard, "Remove", { height = 24, width = 70, fontSize = 11, onClick = function()
            table.remove(p.invites, idx)
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end })
        rm:SetPoint("TOPRIGHT", -16, -(iy - 1))
        iy = iy + 28
    end
    y = y + invH + 12

    -- Consumables
    y = Heading(page, y, "Consumables", "Raid night checklist", "Add item IDs and how many you want. WildAuras counts what you carry and colours the row green when you have enough.", width)
    local conH = 118 + math.max(1, #p.consumables) * 28
    local conCard = Card(page, y, conH, M.card, width)
    local idBox = MakeEditBox(conCard, 18, 16, 130, 30, "")
    local needBox = MakeEditBox(conCard, 156, 16, 56, 30, "1")
    local addCon = W.Button(conCard, "Add item", { height = 30, width = 84, fontSize = 12, primary = true, onClick = function()
        local id, need = tonumber(Trim(idBox:GetText())), tonumber(Trim(needBox:GetText())) or 1
        if not id then WA:Print("Enter an item ID."); return end
        need = math.max(1, math.floor(need))
        local found = false
        for _, e in ipairs(p.consumables) do
            if e.id == id then e.need = need; found = true; break end
        end
        if not found then p.consumables[#p.consumables + 1] = { id = id, need = need } end
        if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
    end })
    addCon:SetPoint("TOPLEFT", 222, -16)
    local sayCon = AddTextButton(conCard, "Print status", 314, 16, function() tools:PrintConsumables() end, { width = 104 })
    local conHint = W.FS(conCard, "body", 11, C.dim, "Item ID, then how many. Example flask: 13512. Right-click an item in chat to copy its ID if your chat add-on allows it.")
    conHint:SetPoint("TOPLEFT", 20, -56)
    conHint:SetWidth(width - 40)
    local cy = 84
    if #p.consumables == 0 then
        local none = W.FS(conCard, "body", 11.5, C.faint, "No items on your checklist yet.")
        none:SetPoint("TOPLEFT", 20, -cy)
        cy = cy + 28
    end
    for i, e in ipairs(p.consumables) do
        local have = tools:ItemCount(e.id)
        local need = tonumber(e.need) or 1
        local ok = have >= need
        local line = W.FS(conCard, "bodySemi", 12, ok and C.green or C.gold, tools:ItemName(e.id) .. "  " .. tostring(have) .. "/" .. tostring(need) .. "  (" .. tostring(e.id) .. ")")
        line:SetPoint("TOPLEFT", 20, -cy)
        local idx = i
        local rm = W.Button(conCard, "Remove", { height = 24, width = 70, fontSize = 11, onClick = function()
            table.remove(p.consumables, idx)
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end })
        rm:SetPoint("TOPRIGHT", -16, -(cy - 1))
        cy = cy + 28
    end
    y = y + conH + 12

    y = Info(page, y, "Raid tool button: left-click opens the menu, right-click opens this page. Marker tab: top row places world markers (left-click place, right-click remove), bottom row marks your target, and the right column clears them. The pull timer uses the game countdown so other countdown users stay in sync. Ready check needs you to be leader or assistant. Break timer, notes and assignments sync to WildAuras users in your party or raid.", width)
    return y
end

local function RenderExtras(page, width)
    width = width or 800
    local y = 2
    local p = Prof()
    y = Heading(page, y, "Raid pack extras", "More on-screen tools for boss fights", "These options add to the raid and dungeon packs. They show only during a boss encounter in a supported raid or dungeon.", width)
    local rows = {
        { title = "Boss cast bar", desc = "Shows the boss cast or channel with spell icon, name and time left.", field = "packCast", on = p.packCast ~= false },
        { title = "Encounter power bar", desc = "Shows your encounter power in raids (alternate power), for example a mechanic or vehicle bar.", field = "packPower", on = p.packPower ~= false },
        { title = "Boss shield bar", desc = "Shows a boss damage absorb bar and how much shield is left.", field = "packShield", on = p.packShield ~= false },
        { title = "Berserk countdown warnings", desc = "Adds Berserk in 30 s and Berserk in 10 s callouts when a boss has a Berserk or Enrage timer.", field = "packBerserk", on = p.packBerserk ~= false },
        { title = "Berserk bar", desc = "Dedicated Berserk or Enrage bar with time left when the boss has a Berserk timer.", field = "packBerserkBar", on = p.packBerserkBar ~= false },
        { title = "Raid reminder icons", desc = "Big red reminder icons for missing class buffs, stances and your tracked buffs. The Raid Reminder page sets when they show and lets you edit the reminder list.", field = "packReminder", on = p.packReminder ~= false },
        { title = "Special warning text", desc = "Big center warning text when a danger ability is casting or about to land.", field = "packWarn", on = p.packWarn ~= false },
        { title = "Circle callouts", desc = "Shows a colored countdown ring with the raid pack callout, such as SPREAD, MOVE, MOVE OUT or Dodge Slam. It also shows MOVE OUT when you have Lunar Fire or Umbral Fire. Raid test mode shows a SPREAD sample.", field = "packCircle", on = p.packCircle ~= false },
        { title = "Debuff icons", desc = "Shows your current harmful effects during a boss encounter.", field = "packIcons", on = p.packIcons ~= false },
        { title = "Large debuff icons", desc = "The same debuffs as bigger icons.", field = "packLargeIcons", on = p.packLargeIcons ~= false },
        { title = "Co-tank debuff icons", desc = "Shows debuffs on the other tank in your party or raid.", field = "packCoTank", on = p.packCoTank ~= false },
        { title = "Raid cooldown tracker", desc = "Shows cooldowns announced by your group with time left. Use the Raid Tools menu Extras button or /wa rt cd <spellID>.", field = "packCooldowns", on = p.packCooldowns ~= false },
        { title = "Announce my cooldowns automatically", desc = "When you use a class cooldown of 60 s or more, WildAuras announces it to the group once.", field = "autoCooldowns", on = p.autoCooldowns ~= false },
        { title = "Kick rotation", desc = "Shows the next player in your kick order. Use the Raid Tools menu Extras buttons or /wa rt kick Name1 Name2.", field = "packKick", on = p.packKick ~= false },
        { title = "Auto-advance kick rotation", desc = "When your current target is interrupted, shows the next player in your kick rotation.", field = "autoKick", on = p.autoKick ~= false },
        { title = "Innervate, Power Infusion and other requests", desc = "Group members can ask for Innervate, Power Infusion, Mana Tide, Soulstone, Rebirth, Blessing of Protection or Freedom from the Raid Tools menu or /wa rt req. Everyone can reply from the menu or /wa rt reply.", field = "packRequests", on = p.packRequests ~= false },
        { title = "Request and reply sounds", desc = "Plays a short sound when a group member asks for a buff or replies that they can help.", field = "requestSound", on = p.requestSound ~= false },
        { title = "Target swap warnings", desc = "Shows a short banner in RAID REQUESTS when the enemy you target starts hitting a different group member.", field = "targetSwap", on = p.targetSwap ~= false },
        { title = "Taunt alerts", desc = "Shows a short banner in RAID REQUESTS when a group member uses a taunt ability. Use Test taunt alert in the Raid Tools menu to preview it.", field = "packTaunt", on = p.packTaunt ~= false },
        { title = "Print role and difficulty on zone-in", desc = "Prints your group role and the raid difficulty when you enter a raid.", field = "announceRole", on = p.announceRole == true },
    }
    local swCard = Card(page, y, #rows * 58 + 12, M.card, width)
    for i, row in ipairs(rows) do
        local r = W.ToggleRow(swCard, { width = width - 28, height = 58, title = row.title, desc = row.desc, on = row.on, onChange = function(on)
            p[row.field] = on
            if WA.RaidExtras and WA.RaidExtras.Update then WA.RaidExtras:Update(GetTime()) end
        end })
        r:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 58)
    end
    y = y + #rows * 58 + 12 + 12
    return Info(page, y, "The extra bars can be moved with edit mode anchors: BOSS CAST, ENCOUNTER POWER, BOSS SHIELD, BERSERK, RAID REMINDER, SPECIAL WARNING, CIRCLES, DEBUFF ICONS, LARGE ICONS and CO-TANK ICONS. Raid test mode shows samples so you can place them before a boss pull. The encounter power bar shows only when the game gives you an encounter power bar in a raid.", width)
end

local function RenderReminderPage(page, width)
    width = width or 800
    local y = 2
    local p = Prof()
    local rem = WA.Reminders
    local scope = rem and rem:Scope() or "always"
    local scopeInfo = rem and rem:ScopeInfo(scope) or { label = scope, desc = "" }
    y = Heading(page, y, "Raid Reminder", "Missing self buffs, stances and tracked buffs", "Raid Reminder shows a red icon for each missing class buff, stance or tracked buff on you. It works for all 9 classes and your current specialization. Click an icon to cast it: self-only buffs cast on you, group buffs cast on your friendly target or on you, and Hunter's Mark casts on your target.", width)
    local swCard = Card(page, y, 70, M.card, width)
    local swRow = W.ToggleRow(swCard, { width = width - 28, height = 58, title = "Raid reminder icons", desc = "Master switch for the RAID REMINDER icons. The same switch is on the Raid Extras page.", on = p.packReminder ~= false, onChange = function(on)
        p.packReminder = on == true
        tools:UpdateRaidReminder(GetTime())
    end })
    swRow:SetPoint("TOPLEFT", 8, -8)
    y = y + 70 + 14

    y = Heading(page, y, "When to show", "Reminder scope", "Pick when the reminder icons can show: everywhere, only in combat, only inside dungeons and raids, or in combat and during boss fights.", width)
    local scopeCard = Card(page, y, 122, M.card, width)
    local bx = 18
    for _, s in ipairs((rem and rem.SCOPES) or {}) do
        local btn = W.Button(scopeCard, s.label, { height = 32, width = 152, primary = scope == s.key, fontSize = 12, onClick = function()
            if WA.Reminders then WA.Reminders:SetScope(s.key) end
            tools:UpdateRaidReminder(GetTime())
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end, tip = s.label, tipDesc = s.desc })
        btn:SetPoint("TOPLEFT", bx, -16)
        bx = bx + 160
    end
    local cur = W.FS(scopeCard, "body", 11.5, C.dim, "Now: " .. tostring(scopeInfo.label) .. ". " .. tostring(scopeInfo.desc))
    cur:SetPoint("TOPLEFT", 18, -62)
    cur:SetWidth(width - 36)
    cur:SetWordWrap(true)
    local testNote = W.FS(scopeCard, "body", 11, C.faint, "Test mode and edit mode always show sample icons, even when the scope would hide them.")
    testNote:SetPoint("TOPLEFT", 18, -96)
    y = y + 122 + 14

    local classToken = WA.module and WA.module.classToken or ""
    local className, specName, specIndex = classToken, "", 1
    if WA.module then
        if WA.module.ClassName then local ok, n = pcall(WA.module.ClassName, WA.module); if ok and type(n) == "string" then className = n end end
        if WA.module.SpecIndex then local ok, v = pcall(WA.module.SpecIndex, WA.module); if ok and type(v) == "number" then specIndex = v end end
        if WA.module.SpecName then local ok, n = pcall(WA.module.SpecName, WA.module); if ok and type(n) == "string" then specName = n end end
    end
    local who = tostring(className) .. (specName ~= "" and (" (" .. specName .. ")") or "")

    local function refreshAfter()
        tools:UpdateRaidReminder(GetTime())
        if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
    end

    local function dropReminderSpell()
        if not (GetCursorInfo and WA.Reminders) then return end
        local kind, a, b = GetCursorInfo()
        if kind ~= "spell" then return end
        local id = tonumber(b) or tonumber(a)
        if not id then return end
        if ClearCursor then pcall(ClearCursor) end
        local ok, msg = WA.Reminders:AddTracked(math.floor(id))
        WA:Print(msg)
        if ok then refreshAfter() end
    end

    local rows = (rem and rem.Rows and rem:Rows(classToken, specIndex)) or {}
    local shownCount = 0
    for _, r in ipairs(rows) do if not r.hidden then shownCount = shownCount + 1 end end
    local anyEdit = rem and rem.HasEdits and rem:HasEdits() or false
    local iconsOn = p.packReminder ~= false

    y = Heading(page, y, "Reminder spells", "Edit reminders", "Use ^ and v on a row or drag rows to reorder. Removed built-in reminders stay in the list with a Restore button. Type a buff or spell name or ID and press Enter, or drag a spell from your spellbook onto the card.", width)
    local rowH = 36
    local bottomH = 92
    local cardH = 46 + math.max(1, #rows) * rowH + bottomH
    local card = Card(page, y, cardH, M.card, width)
    card:EnableMouse(true)
    card:SetScript("OnReceiveDrag", function() dropReminderSpell() end)

    local title = W.FS(card, "displaySemi", 15, C.text, "Reminders for " .. who)
    title:SetPoint("TOPLEFT", 18, -12)
    local countText = tostring(shownCount) .. " active  ·  " .. tostring(#rows) .. " rows" .. (iconsOn and "" or "  ·  icons OFF")
    local count = W.FS(card, "body", 10.5, iconsOn and (shownCount > 0 and C.green or C.gold) or C.red, countText)
    count:SetPoint("LEFT", title, "RIGHT", 10, 0)

    if anyEdit then
        local resetBtn = W.Button(card, "Reset list", { width = 112, height = 24, fontSize = 11, icon = WA.Icons.reset, onClick = function()
            if WA.Reminders and WA.Reminders.ResetRows then WA.Reminders:ResetRows() end
            WA:Print("Raid Reminder list reset to the default order.")
            refreshAfter()
        end, tip = "Reset reminders", tipDesc = "Restore the built-in reminders and their order. Your custom buffs stay in the list." })
        resetBtn:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -8)
    end

    if #rows == 0 then
        local empty = W.FS(card, "body", 12, C.dim, "No reminders yet. Add one below or drop one from your spellbook.")
        empty:SetPoint("TOPLEFT", 20, -48)
    end
    for i, r in ipairs(rows) do
        local ry = -42 - (i - 1) * rowH
        local hidden = r.hidden == true
        local key = r.key
        local isCustom = r.custom == true
        local row = CreateFrame("Button", nil, card)
        row:SetSize(width - 32, rowH - 2)
        row:SetPoint("TOPLEFT", 16, ry)
        row._reminderRowKey = key
        local rowBg = row:CreateTexture(nil, "BACKGROUND")
        rowBg:SetAllPoints(row)
        rowBg:SetTexture(M.pillSoft)
        W.Slice(rowBg, 10)
        rowBg:SetAlpha(0)
        row:SetScript("OnEnter", function()
            rowBg:SetAlpha(0.7)
            local d = WA.Options and WA.Options._reminderDrag
            if d and d.key ~= key and not hidden then d.target = key end
        end)
        row:SetScript("OnLeave", function() rowBg:SetAlpha(0) end)
        row:SetScript("OnDragStart", function(self)
            if hidden then return end
            if WA.Options then WA.Options._reminderDrag = { key = key, classToken = classToken, spec = specIndex } end
            self:SetAlpha(0.5)
        end)
        row:SetScript("OnDragStop", function(self)
            self:SetAlpha(1)
            local d = WA.Options and WA.Options._reminderDrag
            if WA.Options then WA.Options._reminderDrag = nil end
            if d and d.key == key and GetMouseFocus then
                local focus = GetMouseFocus()
                if focus and focus._reminderRowKey and focus._reminderRowKey ~= key then
                    if WA.Reminders and WA.Reminders.MoveRowTo and WA.Reminders:MoveRowTo(classToken, specIndex, key, focus._reminderRowKey) then
                        WA:Print("Moved " .. tostring(r.name) .. ".")
                        refreshAfter()
                    end
                end
            end
        end)
        row:RegisterForDrag("LeftButton")
        row:SetScript("OnReceiveDrag", function() dropReminderSpell() end)

        local name = W.FS(row, "bodySemi", 13, hidden and C.faint or C.text, r.name or "Reminder")
        name:SetPoint("LEFT", 14, 0)
        local tag = "#" .. tostring(r.spell or "?")
        if isCustom then tag = tag .. "  ·  custom"
        elseif hidden then tag = tag .. "  ·  hidden"
        elseif r.kind == "any" or r.kind == "stance" then tag = tag .. "  ·  group"
        elseif r.kind == "mark" then tag = tag .. "  ·  target"
        end
        local idText = W.FS(row, "body", 11, C.faint, tag)
        idText:SetPoint("LEFT", name, "RIGHT", 10, 0)

        if hidden then
            local restore = W.Button(row, "Restore", { width = 92, height = 24, fontSize = 11, onClick = function()
                if WA.Reminders and WA.Reminders.SetHidden then WA.Reminders:SetHidden(key, false) end
                refreshAfter()
            end, tip = "Restore reminder", tipDesc = "Show " .. tostring(r.name) .. " again." })
            restore:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        else
            local downBtn = W.Button(row, "v", { width = 28, height = 24, fontSize = 12, onClick = function()
                if WA.Reminders and WA.Reminders.MoveRow and WA.Reminders:MoveRow(classToken, specIndex, key, 1) then refreshAfter() end
            end, tip = "Move down", tipDesc = "Move " .. tostring(r.name) .. " one row later." })
            downBtn:SetPoint("RIGHT", row, "RIGHT", -4, 0)
            local upBtn = W.Button(row, "^", { width = 28, height = 24, fontSize = 12, onClick = function()
                if WA.Reminders and WA.Reminders.MoveRow and WA.Reminders:MoveRow(classToken, specIndex, key, -1) then refreshAfter() end
            end, tip = "Move up", tipDesc = "Move " .. tostring(r.name) .. " one row earlier." })
            upBtn:SetPoint("RIGHT", downBtn, "LEFT", -6, 0)
            local removeBtn = W.Button(row, "Remove", { width = 92, height = 24, fontSize = 11, danger = true, onClick = function()
                if isCustom then
                    local ok, msg = WA.Reminders:RemoveTracked(r.trackIndex)
                    if msg then WA:Print(msg) end
                else
                    WA.Reminders:SetHidden(key, true)
                    WA:Print(tostring(r.name) .. " hidden from Raid Reminder.")
                end
                refreshAfter()
            end })
            removeBtn:SetPoint("RIGHT", upBtn, "LEFT", -6, 0)
        end
    end

    local dropBtn = W.Button(card, "Drop spell here", { width = 150, height = 30, fontSize = 11.5, icon = WA.Icons.spell, onClick = function()
        WA:Print("Drag a spell from your spellbook and drop it on this card or button.")
    end })
    dropBtn:SetPoint("BOTTOMLEFT", 18, 12)
    dropBtn:SetScript("OnReceiveDrag", function() dropReminderSpell() end)

    local eb = CreateFrame("EditBox", nil, card)
    eb:SetSize(250, 30)
    eb:SetPoint("BOTTOMLEFT", 180, 12)
    eb:SetAutoFocus(false)
    if M.fonts and M.fonts.body then pcall(eb.SetFont, eb, M.fonts.body, 12, "") end
    if eb.SetTextColor then eb:SetTextColor(0.91, 0.93, 0.97, 1) end
    if eb.SetTextInsets then eb:SetTextInsets(12, 12, 0, 0) end
    if eb.SetMaxLetters then eb:SetMaxLetters(60) end
    local ebBg = eb:CreateTexture(nil, "BACKGROUND")
    ebBg:SetAllPoints(eb)
    ebBg:SetTexture(M.pillSoft)
    W.Slice(ebBg, 10)
    eb:SetText("")
    local function submit()
        local ok, msg = WA.Reminders:AddTracked(eb:GetText() or "")
        WA:Print(msg)
        if ok then
            eb:SetText("")
            if eb.ClearFocus then eb:ClearFocus() end
            refreshAfter()
        end
    end
    eb:SetScript("OnEnterPressed", function() submit() end)
    eb:SetScript("OnEscapePressed", function(self) if self.ClearFocus then self:ClearFocus() end end)
    local addBtn = W.Button(card, "Add reminder", { primary = true, width = 120, height = 30, fontSize = 12, onClick = submit })
    addBtn:SetPoint("LEFT", eb, "RIGHT", 10, 0)
    local hint = W.FS(card, "body", 11, C.dim, "Use ^ / v or drag rows to reorder. Type a buff or spell name or ID and press Enter, or drag a spell from your spellbook here. Examples: Thorns, Mark of the Wild, Arcane Intellect, 467.")
    hint:SetPoint("BOTTOMLEFT", 20, 52)
    hint:SetWidth(width - 40)
    hint:SetJustifyH("LEFT")
    y = y + cardH + 14

    y = Info(page, y, "Raid Reminder uses the RAID REMINDER anchor group. Test mode and edit mode show sample icons so you can place the group. Use Edit reminders to hide, restore, reorder or add reminder spells. Your reminder edits and custom buffs are saved for this character only.", width)
    return y
end

tools.pages = {
    { key = "raid-tools", label = "Raid Tools", title = "Raid Tools", subtitle = "Markers, ready check, break timer, notes, assignments and invites.", icon = WA.Icons.check, render = RenderTools },
    { key = "raid-extras", label = "Raid Extras", title = "Raid Extras", subtitle = "Boss bars, reminders, warnings, circles and debuff icons.", icon = WA.Icons.bolt, render = RenderExtras },
    { key = "raid-reminder", label = "Raid Reminder", title = "Raid Reminder", subtitle = "Class self-buff reminders, scope and the editable reminder list.", icon = WA.Icons.info, render = RenderReminderPage },
}

function tools:GetSummary()
    return {
        title = "RAID TOOLS",
        pack = "Group tools for raid night",
        description = "Marker bar, ready check, break timer, shared notes, assignments, invite list and a consumable checklist. Plus boss cast, encounter power and boss shield bars.",
        slotSummary = "9 tools",
        slots = "Ready check + break timer",
        packShort = "Marker bar + notes",
        icon = M.hunter,
    }
end

-- Slash commands -------------------------------------------------------------
local function ConfirmBreakCommand(text)
    local mins = tonumber(text)
    tools:StartBreak(mins and (mins * 60) or Prof().breakSeconds)
end

SLASH_WILDAURASBREAK1 = "/wbreak"
SlashCmdList["WILDAURASBREAK"] = ConfirmBreakCommand

-- Also accept /break when no other add-on owns it, or chain to the old handler.
local prevBreak
for key, fn in pairs(SlashCmdList) do
    local i = 1
    local slash = _G["SLASH_" .. tostring(key) .. i]
    while type(slash) == "string" do
        if slash:lower() == "/break" then prevBreak = fn; break end
        i = i + 1
        slash = _G["SLASH_" .. tostring(key) .. i]
    end
    if prevBreak then break end
end
if not prevBreak then
    SLASH_WILDAURASBREAK2 = "/break"
end
local function BreakCommand(text)
    ConfirmBreakCommand(text)
    if prevBreak then pcall(prevBreak, text) end
end
SlashCmdList["WILDAURASBREAK"] = BreakCommand
