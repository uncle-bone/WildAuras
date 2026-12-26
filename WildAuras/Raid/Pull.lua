-- WildAuras - pull timer synced through the game player countdown.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local R = WA.Runtime

local pull = {
    enabled = false,
    active = false,
    total = 0,
    endsAt = 0,
    shown = false,
    sounds = true,
}
WA.PullTimer = pull

local PULL_W, PULL_H = 300, 48
local COUNTDOWN_FROM = 5

local function SoundFile(file)
    if WA.Raid and WA.Raid.SoundFilePath then return WA.Raid:SoundFilePath(file) end
    return "Interface\\AddOns\\WildAuras\\Sounds\\Set1\\" .. tostring(file)
end

local function Prof()
    local prof = WA.profile
    if not prof then return { enabled = true, sounds = true } end
    prof.pull = prof.pull or {}
    if prof.pull.enabled == nil then prof.pull.enabled = true end
    if prof.pull.sounds == nil then prof.pull.sounds = true end
    return prof.pull
end

function pull:PlaySound(path, force)
    if not path or not PlaySoundFile then return end
    if not force and not Prof().sounds then return end
    pcall(PlaySoundFile, path, "Master")
end

function pull:CreateFrames()
    if self.frame then return end
    local f = R:CreateGroupFrame("pullTimer")
    self.frame = f
    WA.Anchors:RegisterGroup("pullTimer", f, "PULL TIMER")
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
    bar:SetStatusBarColor(0.31, 0.71, 1.0, 0.92)
    local title = W.FS(f, "bodySemi", 11, C.accent, "PULL IN", "OUTLINE")
    title:SetPoint("TOPLEFT", 14, -8)
    local time = W.FS(f, "displaySemi", 21, C.white, "", "OUTLINE")
    time:SetPoint("TOPRIGHT", -14, -5)
    time:SetJustifyH("RIGHT")
    local who = W.FS(f, "body", 10.5, C.dim, "", "OUTLINE")
    who:SetPoint("TOPRIGHT", time, "TOPLEFT", -8, -5)
    who:SetJustifyH("RIGHT")
    f:SetSize(PULL_W, PULL_H)
    f:Hide()
    self.bar, self.title, self.time, self.who = bar, title, time, who
    self.shown = false
    self:RefreshAnchorState()
end

function pull:RefreshAnchorState()
    if not self.frame then return end
    WA.Anchors:SetGroupEnabled("pullTimer", self.active == true)
end

function pull:Hide()
    self.active = false
    self.endsAt = 0
    if self.frame then
        if self.frame:IsShown() then self.frame:Hide() end
        WA.Anchors:SetBounds("pullTimer", 24, 24)
    end
    self:RefreshAnchorState()
end

function pull:Cancel()
    self:Hide()
end

function pull:Start(seconds, fromName, silent)
    seconds = tonumber(seconds) or 10
    if seconds <= 0 then
        self:Cancel()
        return
    end
    seconds = math.min(seconds, 3600)
    self.active = true
    self.total = seconds
    self.endsAt = GetTime() + seconds
    self.lastTick = math.ceil(seconds) + 1
    self.sender = fromName
    if not silent then
        self:PlaySound(SoundFile("PullStart.ogg"))
    end
    self:RefreshAnchorState()
    self:Update(GetTime())
end

function pull:Request(seconds, silent)
    seconds = tonumber(seconds)
    if seconds == nil then seconds = 10 end
    if seconds <= 0 then
        self:Cancel()
        if C_PartyInfo and C_PartyInfo.DoCountdown then
            pcall(C_PartyInfo.DoCountdown, 0)
        end
        return false
    end
    if seconds < 3 then
        WA:Print("Pull timer must be at least 3 seconds (or 0 to cancel).")
        return false
    end
    seconds = math.min(seconds, 3600)
    local ok = false
    if C_PartyInfo and C_PartyInfo.DoCountdown then
        ok = pcall(C_PartyInfo.DoCountdown, seconds)
    end
    if not ok then
        self:Start(seconds, nil)
    else
        self:Start(seconds, nil)
    end
    return true
end

function pull:Update(now)
    if not self.frame then return end
    if not self.active then
        if self.frame:IsShown() then self:Hide() end
        return
    end
    now = now or GetTime()
    local left = self.endsAt - now
    if left <= 0 then
        WA:Print("Pull now!")
        self:Hide()
        return
    end
    local prof = Prof()
    local show = prof.enabled ~= false
    if not show then
        if self.frame:IsShown() then self.frame:Hide() end
        self.shown = false
        WA.Anchors:SetBounds("pullTimer", 24, 24)
        return
    end
    local ceil = math.ceil(left)
    if ceil ~= self.lastTick then
        self.lastTick = ceil
        if ceil >= 1 and ceil <= COUNTDOWN_FROM then
            self:PlaySound(SoundFile("Countdown\\" .. ceil .. ".ogg"))
        end
    end
    local col = ceil <= 3 and { 0.93, 0.28, 0.24 } or { 0.31, 0.71, 1.0 }
    self.bar:SetStatusBarColor(col[1], col[2], col[3], 0.92)
    self.bar:SetValue(math.max(0, math.min(1, left / math.max(self.total, 1))))
    self.time:SetText(string.format("%d", ceil))
    self.time:SetTextColor(col[1], col[2], col[3])
    self.who:SetText(self.sender and ("by " .. tostring(self.sender)) or "")
    local pulse = ceil <= 3 and (0.88 + 0.12 * math.abs(math.sin(now * 7))) or 1
    self.frame:SetAlpha(pulse)
    if not self.frame:IsShown() then self.frame:Show() end
    self.shown = true
    WA.Anchors:SetBounds("pullTimer", PULL_W, PULL_H)
end

function pull:OnEvent(event, a1, a2)
    if event == "START_PLAYER_COUNTDOWN" then
        local seconds = tonumber(a2)
        if not seconds or seconds <= 0 then return end
        local now = GetTime()
        if self.active and math.abs((now + seconds) - self.endsAt) < 1.2 then
            return
        end
        self:Start(seconds, nil, true)
    elseif event == "CANCEL_PLAYER_COUNTDOWN" then
        if self.active then self:Cancel() end
    end
end

function pull:TryEnable()
    if self.enabled then return end
    self.enabled = true
    self:CreateFrames()
    for _, ev in ipairs({ "START_PLAYER_COUNTDOWN", "CANCEL_PLAYER_COUNTDOWN" }) do R:AddEvent(ev) end
    R:Hook(function(event, a1, a2)
        self:OnEvent(event, a1, a2)
    end)
    local ticker = CreateFrame("Frame", nil, UIParent)
    ticker:SetScript("OnUpdate", function(_, elapsed)
        self._acc = (self._acc or 0) + elapsed
        if self._acc < 0.05 then return end
        self._acc = 0
        self:Update(GetTime())
    end)
    self.ticker = ticker
end

function pull:SetEnabled(on)
    Prof().enabled = on == true
    self:Update(GetTime())
    WA:Print(on and "Pull timer display on." or "Pull timer display off.")
end

function pull:SetSoundsOn(on)
    Prof().sounds = on == true
    WA:Print(on and "Pull timer sounds on." or "Pull timer sounds off.")
end

-- Slash commands: /pull [seconds] and /rpull (30 seconds).
local function OnPullCommand(msg)
    local seconds = tonumber(msg)
    if seconds == nil then seconds = 10 end
    pull:Request(seconds)
end
SLASH_WILDAURASPULL1 = "/pull"
SLASH_WILDAURASPULL2 = "/wpull"
SlashCmdList["WILDAURASPULL"] = OnPullCommand
SLASH_WILDAURASRPULL1 = "/rpull"
SlashCmdList["WILDAURASRPULL"] = function() pull:Request(30) end

function pull:StatusText()
    if self.active then return "Pull in " .. tostring(math.ceil(self.endsAt - GetTime())) .. " s." end
    return "No pull timer running."
end
