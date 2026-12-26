-- WildAuras - Boss & Dungeon Info: journal tips, spell tooltips and boss frames.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local R = WA.Runtime

local info = {
    id = "bossinfo",
    secondary = true,
    title = "Boss & Dungeon Info",
    enabled = false,
}
WA.BossInfo = info

local BOSS_W, BOSS_H, BOSS_GAP = 220, 46, 5
local MAX_BOSSES = 5
local TIP_W = 360
local TIP_DURATION = 10
local UNIT_TOKENS = { "target", "focus" }

local function Prof()
    local prof = WA.profile
    if not prof then return {} end
    prof.bossInfo = prof.bossInfo or {}
    local p = prof.bossInfo
    if p.enabled == nil then p.enabled = true end
    if p.frames == nil then p.frames = true end
    if p.tip == nil then p.tip = true end
    if p.spellTooltips == nil then p.spellTooltips = true end
    if p.unitTips == nil then p.unitTips = true end
    return p
end

local function FormatSeconds(value)
    local n = tonumber(value)
    if not n then return nil end
    return string.format("%g s", n)
end

local function FormatSpan(value)
    if type(value) == "table" then
        local a, b = tonumber(value[1]), tonumber(value[2])
        if a and b then return string.format("%g-%g s", a, b) end
        if a then return string.format("%g s", a) end
        return nil
    end
    return FormatSeconds(value)
end

local function TimelineText(script)
    if type(script) ~= "table" then return nil end
    local parts, extra = {}, false
    for i, v in ipairs(script) do
        if i > 6 then extra = true; break end
        local n = tonumber(v)
        if n then parts[#parts + 1] = string.format("%g", n) end
    end
    if #parts == 0 then return nil end
    local text = table.concat(parts, ", ") .. " s"
    if extra or #script > 6 then text = text .. " ..." end
    return text
end

local function EstimateLines(text, charsPerLine)
    if type(text) ~= "string" or text == "" then return 1 end
    local lines = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        lines = lines + math.max(1, math.ceil(#line / charsPerLine))
    end
    return math.max(1, lines)
end

local function AbilityName(def)
    if type(def.name) == "string" and def.name ~= "" then return def.name end
    if def.spellNameID then
        local name = U.SpellName(def.spellNameID)
        if name then return name end
    end
    for _, id in ipairs(def.ids or {}) do
        local name = U.SpellName(id)
        if name then return name end
    end
    return "Boss ability"
end

local function FirstSpellID(def)
    local id = tonumber(def.spellNameID)
    if id then return id end
    for _, v in ipairs(def.ids or {}) do
        id = tonumber(v)
        if id then return id end
    end
    return nil
end

local function UnitExistsSafe(unit)
    if not UnitExists then return false end
    local ok, v = pcall(UnitExists, unit)
    return ok and U.Bool(v) == true
end

local function UnitNameSafe(unit)
    if not UnitName then return nil end
    local ok, name = pcall(UnitName, unit)
    if not ok then return nil end
    return U.Str(name)
end

local function UnitGUIDString(unit)
    if not UnitGUID then return nil end
    local ok, guid = pcall(UnitGUID, unit)
    if not ok then return nil end
    return U.Str(guid)
end

local function UnitIsPlayerSafe(unit)
    if not UnitIsPlayer then return false end
    local ok, v = pcall(UnitIsPlayer, unit)
    return ok and U.Bool(v) == true
end

local function UnitIsDeadSafe(unit)
    if not UnitIsDeadOrGhost then return false end
    local ok, v = pcall(UnitIsDeadOrGhost, unit)
    return ok and U.Bool(v) == true
end

local function UnitIsTargetSafe(unit)
    if not UnitIsUnit then return false end
    local ok, v = pcall(UnitIsUnit, unit, "target")
    return ok and U.Bool(v) == true
end

local function UnitNPC(unit)
    local guid = UnitGUIDString(unit)
    if not guid then return nil, nil end
    local prefix, rest = guid:match("^(%a+)%-(.*)$")
    if prefix ~= "Creature" and prefix ~= "Vehicle" then return nil, guid end
    local index = 0
    for part in rest:gmatch("[^-]+") do
        index = index + 1
        if index == 5 then return tonumber(part), guid end
    end
    return nil, guid
end

local function UnitHealthFrac(unit)
    local hpOk, hp = pcall(UnitHealth, unit)
    local maxOk, max = pcall(UnitHealthMax, unit)
    hp = hpOk and U.Number(hp) or nil
    max = maxOk and U.Number(max) or nil
    if hp and max and max > 0 then
        local frac = math.max(0, math.min(1, hp / max))
        return frac, tostring(math.floor(frac * 100 + 0.5)) .. "%"
    end
    if UnitHealthPercent then
        local ok, pct = pcall(UnitHealthPercent, unit, true)
        pct = ok and U.Number(pct) or nil
        if pct then
            if pct > 1 then pct = pct / 100 end
            pct = math.max(0, math.min(1, pct))
            return pct, tostring(math.floor(pct * 100 + 0.5)) .. "%"
        end
    end
    return 0, ""
end

local function UnitCastInfo(unit, now)
    local nowMs = (now or GetTime()) * 1000
    local function Read(fn)
        if not fn then return nil end
        local ok, name, _, _, startMs, endMs = pcall(fn, unit)
        name = ok and U.Str(name) or nil
        startMs = ok and U.Number(startMs) or nil
        endMs = ok and U.Number(endMs) or nil
        if name and startMs and endMs and endMs > startMs then
            local rem = (endMs - nowMs) / 1000
            if rem > 0.05 then
                local frac = math.max(0, math.min(1, (nowMs - startMs) / (endMs - startMs)))
                return name, rem, frac
            end
        end
        return nil
    end
    local name, rem, frac = Read(UnitCastingInfo)
    if not name then name, rem, frac = Read(UnitChannelInfo) end
    return name, rem, frac
end

local function PackOf(enc)
    if not enc then return nil end
    local D = WA.RaidData
    for _, pack in ipairs(D and D.packs or {}) do
        for _, e in ipairs(pack.encounters or {}) do
            if e == enc then return pack end
        end
    end
    return nil
end

local function NameMatches(enc, name)
    if not enc or not name then return false end
    local low = name:lower()
    local own = enc.name and enc.name:lower()
    if own and (low == own or low:find(own, 1, true)) then return true end
    for _, a in ipairs(enc.aliases or {}) do
        local al = tostring(a):lower()
        if al ~= "" and (low == al or low:find(al, 1, true)) then return true end
    end
    return false
end

-- Journal tips ----------------------------------------------------------------
local tipIndex

local function BuildTipIndex()
    if tipIndex then return tipIndex end
    local byNPC, byName = {}, {}
    local data = WA.BossInfoData or {}
    local D = WA.RaidData
    for _, pack in ipairs(D and D.packs or {}) do
        for _, enc in ipairs(pack.encounters or {}) do
            local tip = info:TipFor(enc)
            if tip then
                local npc = tonumber(enc.npc)
                if npc and npc > 0 then byNPC[npc] = tip end
                if type(enc.name) == "string" then byName[enc.name:lower()] = tip end
                for _, a in ipairs(enc.aliases or {}) do
                    local al = tostring(a):lower()
                    if al ~= "" then byName[al] = tip end
                end
            end
        end
    end
    if type(data.npc) == "table" then
        for npc, tip in pairs(data.npc) do
            if not byNPC[npc] then byNPC[npc] = tip end
        end
    end
    tipIndex = { npc = byNPC, name = byName }
    return tipIndex
end

function info:TipFor(enc)
    if type(enc) ~= "table" then return nil end
    if type(enc.tip) == "string" and enc.tip ~= "" then return enc.tip end
    local data = WA.BossInfoData
    if data then
        if type(data.encounter) == "table" and enc.key and data.encounter[enc.key] then
            return data.encounter[enc.key]
        end
        local npc = tonumber(enc.npc)
        if npc and type(data.npc) == "table" and data.npc[npc] then return data.npc[npc] end
    end
    return nil
end

function info:TipForNPC(npc)
    if not npc then return nil end
    return BuildTipIndex().npc[npc]
end

function info:TipForName(name)
    if type(name) ~= "string" or name == "" then return nil end
    return BuildTipIndex().name[name:lower()]
end

function info:Counts()
    local total, tips, timed = 0, 0, 0
    local D = WA.RaidData
    for _, pack in ipairs(D and D.packs or {}) do
        for _, enc in ipairs(pack.encounters or {}) do
            total = total + 1
            if self:TipFor(enc) then tips = tips + 1 end
            local anyTimed = false
            for _, td in ipairs(enc.timers or {}) do
                if td.first or td.script or td.cd then anyTimed = true; break end
            end
            if anyTimed then timed = timed + 1 end
        end
    end
    return total, tips, timed
end

-- Tooltips --------------------------------------------------------------------
function info:AbilityTooltip(owner, def, enc, pack, extraLine)
    if not def or not GameTooltip then return end
    local p = Prof()
    if not self.enabled or p.enabled == false or p.spellTooltips == false then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(AbilityName(def), 0.95, 0.97, 1, true)
    if enc then
        local where = tostring(enc.name or "Boss")
        if pack and pack.name then where = where .. " - " .. tostring(pack.name) end
        GameTooltip:AddLine("Boss: " .. where, 0.62, 0.70, 0.80, true)
    end
    local spellID = FirstSpellID(def)
    if spellID then
        GameTooltip:AddLine("Spell ID: " .. tostring(spellID), 0.62, 0.70, 0.80)
    end
    local lines = {}
    local timeline = TimelineText(def.script)
    if timeline then
        lines[#lines + 1] = "Timeline: " .. timeline
    elseif def.first then
        local first = FormatSpan(def.first)
        if first then lines[#lines + 1] = "First: " .. first end
    end
    local repeatText = FormatSpan(def.cd)
    if repeatText then lines[#lines + 1] = "Repeats every: " .. repeatText end
    local castText = FormatSpan(def.cast)
    if castText then lines[#lines + 1] = "Cast time: " .. castText end
    if tonumber(def.pw) then
        lines[#lines + 1] = "Prewarn: " .. string.format("%g s before", tonumber(def.pw))
    end
    if type(def.pwText) == "string" and def.pwText ~= "" then
        lines[#lines + 1] = "Prewarn text: " .. def.pwText
    end
    if extraLine and extraLine ~= "" then lines[#lines + 1] = extraLine end
    if not timeline and not def.first and not def.cd and (def.noAuto or def.triggerOn) then
        lines[#lines + 1] = "Alert: shown when the boss starts this cast."
    end
    for _, line in ipairs(lines) do
        GameTooltip:AddLine(line, 0.85, 0.89, 0.95, true)
    end
    if type(def.alert) == "string" and def.alert ~= "" then
        GameTooltip:AddLine("Callout: " .. def.alert, 0.96, 0.78, 0.42, true)
    end
    local tip = enc and self:TipFor(enc)
    if tip then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("BOSS TIP", 0.31, 0.71, 1, true)
        GameTooltip:AddLine(tip, 0.90, 0.93, 0.97, true)
    end
    GameTooltip:Show()
end

function info:ShowTimerTooltip(owner, def, enc, pack)
    self:AbilityTooltip(owner, def, enc, pack)
end

local function DefHasSpellID(def, id)
    if not id then return false end
    if tonumber(def.spellNameID) == id then return true end
    for _, v in ipairs(def.ids or {}) do
        if tonumber(v) == id then return true end
    end
    for _, v in ipairs(def.triggerOn or {}) do
        if tonumber(v) == id then return true end
    end
    return false
end

function info:ShowCastTooltip(owner)
    if not owner then return end
    local p = Prof()
    if not self.enabled or p.enabled == false or p.spellTooltips == false then return end
    local rt = WA.RaidTools
    local name = rt and rt.lastCastName
    if not name then return end
    local enc = WA.Raid and WA.Raid.current
    local pack = WA.Raid and WA.Raid.currentPack
    local spellID = rt.lastCastSpellID
    local def
    if enc then
        for _, td in ipairs(enc.timers or {}) do
            if td.name == name or DefHasSpellID(td, spellID) then
                def = td
                break
            end
        end
    end
    local extra
    if rt.lastCastEndMs then
        local rem = (rt.lastCastEndMs - GetTime() * 1000) / 1000
        if rem > 0 then extra = string.format("Casting now: %.1f s left", rem) end
    end
    if not def then
        def = { name = name, spellNameID = spellID }
    end
    self:AbilityTooltip(owner, def, enc, pack, extra)
end

function info:ShowBossTooltip(owner, boss)
    if not boss or not GameTooltip then return end
    local p = Prof()
    if not self.enabled or p.enabled == false or p.frames == false then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(tostring(boss.name or "Boss"), 0.95, 0.97, 1, true)
    if boss.enc then
        local where = boss.pack and boss.pack.name and tostring(boss.pack.name) or "Encounter"
        GameTooltip:AddLine("Boss: " .. tostring(boss.enc.name or boss.name) .. " - " .. where, 0.62, 0.70, 0.80, true)
    end
    if boss.npc and boss.npc > 0 then
        GameTooltip:AddLine("NPC ID: " .. tostring(boss.npc), 0.62, 0.70, 0.80)
    end
    if type(boss.hpText) == "string" and boss.hpText ~= "" then
        GameTooltip:AddLine("Health: " .. boss.hpText, 0.85, 0.89, 0.95)
    end
    if boss.castName then
        local line = "Casting: " .. tostring(boss.castName)
        if boss.castRemain then line = line .. string.format(" (%.1f s left)", boss.castRemain) end
        GameTooltip:AddLine(line, 0.96, 0.78, 0.42, true)
    end
    local tip = boss.enc and self:TipFor(boss.enc)
    if tip then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("BOSS TIP", 0.31, 0.71, 1, true)
        GameTooltip:AddLine(tip, 0.90, 0.93, 0.97, true)
    end
    if boss.unit then
        GameTooltip:AddLine("Click to target", 0.62, 0.70, 0.80)
    end
    GameTooltip:Show()
end

function info:OnUnitTooltip(tooltip, data)
    local p = Prof()
    if not self.enabled or p.enabled == false or p.unitTips == false then return false end
    if not tooltip then return false end
    -- GameTooltip:GetUnit() returns name, unit. Prefer the unit from the tooltip data.
    local unit, name
    if tooltip.GetUnit then
        local ok, a, b = pcall(tooltip.GetUnit, tooltip)
        if ok then
            if type(b) == "string" then
                name, unit = a, b
            elseif type(a) == "string" then
                unit = a
            end
        end
    end
    if type(data) == "table" and type(data.unit) == "string" then
        unit = data.unit
        if type(data.name) == "string" then name = data.name end
    end
    if type(unit) ~= "string" then return false end
    if type(name) ~= "string" or name == "" then name = UnitNameSafe(unit) end
    local npc = UnitNPC(unit)
    local tip = npc and self:TipForNPC(npc) or nil
    if not tip and name then tip = self:TipForName(name) end
    if not tip then return false end
    local ok = pcall(function()
        tooltip:AddLine(" ")
        tooltip:AddLine("BOSS TIP", 0.31, 0.71, 1, true)
        tooltip:AddLine(tip, 0.90, 0.93, 0.97, true)
    end)
    return ok
end

function info:InstallUnitTooltips()
    if self.tooltipsInstalled then return end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum
        and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
        local ok = pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Unit,
            function(tooltip, data) self:OnUnitTooltip(tooltip, data) end)
        if ok then self.tooltipsInstalled = true; return end
    end
    if GameTooltip and GameTooltip.HookScript then
        local ok = pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit",
            function(tooltip) self:OnUnitTooltip(tooltip, nil) end)
        if ok then self.tooltipsInstalled = true end
    end
end

-- Frames ----------------------------------------------------------------------
function info:CreateFrames()
    if self.frames then return end
    local bf = R:CreateGroupFrame("bossFrames")
    WA.Anchors:RegisterGroup("bossFrames", bf, "BOSS FRAMES")
    local tf = R:CreateGroupFrame("bossTip")
    WA.Anchors:RegisterGroup("bossTip", tf, "BOSS TIP")
    self.bossFrame, self.tipFrame = bf, tf

    self.slots = {}
    for i = 1, MAX_BOSSES do
        local f = CreateFrame("Button", nil, bf)
        f:SetSize(BOSS_W, BOSS_H)
        f:Hide()
        f:EnableMouse(true)
        local bg = f:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(f)
        bg:SetTexture(M.pill)
        W.Slice(bg, 8)
        bg:SetVertexColor(0.025, 0.035, 0.055, 0.96)
        local hpTrack = f:CreateTexture(nil, "BORDER")
        hpTrack:SetPoint("TOPLEFT", 6, -4)
        hpTrack:SetPoint("TOPRIGHT", -6, -4)
        hpTrack:SetHeight(22)
        hpTrack:SetTexture(M.white)
        hpTrack:SetVertexColor(0.10, 0.13, 0.19, 1)
        local hpBar = CreateFrame("StatusBar", nil, f)
        hpBar:SetPoint("TOPLEFT", 6, -4)
        hpBar:SetPoint("TOPRIGHT", -6, -4)
        hpBar:SetHeight(22)
        hpBar:SetStatusBarTexture(M.white)
        hpBar:SetMinMaxValues(0, 1)
        hpBar:SetValue(0)
        hpBar:SetStatusBarColor(0.78, 0.24, 0.22, 0.92)
        hpBar:SetFrameLevel(f:GetFrameLevel() + 1)
        local hpGloss = f:CreateTexture(nil, "OVERLAY")
        hpGloss:SetPoint("TOPLEFT", 6, -4)
        hpGloss:SetPoint("TOPRIGHT", -6, -4)
        hpGloss:SetHeight(2)
        hpGloss:SetTexture(M.white)
        hpGloss:SetVertexColor(1, 1, 1, 0.12)
        local name = W.FS(f, "bodySemi", 12.5, C.white, "", "OUTLINE")
        name:SetPoint("LEFT", 14, 8)
        name:SetWidth(BOSS_W - 74)
        name:SetJustifyH("LEFT")
        name:SetWordWrap(false)
        local pct = W.FS(f, "displaySemi", 12, C.white, "", "OUTLINE")
        pct:SetPoint("RIGHT", -13, 8)
        pct:SetJustifyH("RIGHT")
        local castTrack = f:CreateTexture(nil, "BORDER")
        castTrack:SetPoint("TOPLEFT", 6, -29)
        castTrack:SetPoint("TOPRIGHT", -6, -29)
        castTrack:SetHeight(13)
        castTrack:SetTexture(M.white)
        castTrack:SetVertexColor(0.13, 0.17, 0.24, 1)
        local castBar = CreateFrame("StatusBar", nil, f)
        castBar:SetPoint("TOPLEFT", 6, -29)
        castBar:SetPoint("TOPRIGHT", -6, -29)
        castBar:SetHeight(13)
        castBar:SetStatusBarTexture(M.white)
        castBar:SetMinMaxValues(0, 1)
        castBar:SetValue(0)
        castBar:SetStatusBarColor(0.93, 0.52, 0.24, 0.95)
        castBar:SetFrameLevel(f:GetFrameLevel() + 1)
        local castIcon = f:CreateTexture(nil, "OVERLAY")
        castIcon:SetSize(11, 11)
        castIcon:SetPoint("LEFT", 9, -12.5)
        castIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        castIcon:Hide()
        local castName = W.FS(f, "bodySemi", 10.5, C.white, "", "OUTLINE")
        castName:SetPoint("LEFT", 24, -12.5)
        castName:SetWidth(BOSS_W - 90)
        castName:SetJustifyH("LEFT")
        castName:SetWordWrap(false)
        local castTime = W.FS(f, "body", 10, C.white, "", "OUTLINE")
        castTime:SetPoint("RIGHT", -13, -12.5)
        castTime:SetJustifyH("RIGHT")
        f:SetScript("OnEnter", function(self)
            self._hover = true
            if WA.BossInfo then WA.BossInfo:ShowBossTooltip(self, self.bossData) end
        end)
        f:SetScript("OnLeave", function(self)
            self._hover = false
            U.HideTooltip()
        end)
        f:SetScript("OnClick", function(self)
            local unit = self.bossData and self.bossData.unit
            if unit and TargetUnit then pcall(TargetUnit, unit) end
        end)
        self.slots[i] = {
            frame = f, hpBar = hpBar, name = name, pct = pct,
            castBar = castBar, castIcon = castIcon, castName = castName, castTime = castTime,
        }
    end

    tf:SetSize(TIP_W, 64)
    local tipBg = tf:CreateTexture(nil, "BACKGROUND")
    tipBg:SetAllPoints(tf)
    tipBg:SetTexture(M.pill)
    W.Slice(tipBg, 10)
    tipBg:SetVertexColor(0.025, 0.035, 0.055, 0.96)
    local stripe = tf:CreateTexture(nil, "ARTWORK")
    stripe:SetTexture(M.white)
    stripe:SetSize(3, 34)
    stripe:SetPoint("TOPLEFT", 12, -12)
    stripe:SetVertexColor(0.31, 0.71, 1, 1)
    local kicker = W.FS(tf, "bodySemi", 9.5, C.accent, "BOSS JOURNAL", "OUTLINE")
    kicker:SetPoint("TOPLEFT", 24, -10)
    local pack = W.FS(tf, "bodySemi", 10, C.dim, "")
    pack:SetPoint("TOPRIGHT", -16, -10)
    pack:SetJustifyH("RIGHT")
    local tipName = W.FS(tf, "displaySemi", 17, C.text, "Boss")
    tipName:SetPoint("TOPLEFT", 24, -24)
    tipName:SetWidth(TIP_W - 48)
    tipName:SetJustifyH("LEFT")
    tipName:SetWordWrap(false)
    local tipText = W.FS(tf, "body", 12.5, C.white, "")
    tipText:SetPoint("TOPLEFT", 24, -50)
    tipText:SetWidth(TIP_W - 48)
    tipText:SetWordWrap(true)
    tipText:SetJustifyH("LEFT")
    tf.name, tf.pack, tf.text = tipName, pack, tipText
    tf:Hide()

    self.frames = true
    self:RefreshAnchorState()
end

function info:RefreshAnchorState()
    if not WA.Anchors or not self.frames then return end
    local p = Prof()
    local on = self.enabled and p.enabled ~= false
    WA.Anchors:SetGroupEnabled("bossFrames", on and p.frames ~= false)
    WA.Anchors:SetGroupEnabled("bossTip", on and p.tip ~= false)
end

function info:HideBossFrames()
    if self.bossFrame and self.bossFrame:IsShown() then self.bossFrame:Hide() end
    for _, slot in ipairs(self.slots or {}) do
        if slot.frame:IsShown() then slot.frame:Hide() end
        slot.frame.bossData = nil
    end
    if WA.Anchors then WA.Anchors:SetBounds("bossFrames", 24, 24) end
end

function info:HideTipPanel()
    if self.tipFrame and self.tipFrame:IsShown() then self.tipFrame:Hide() end
    if self.tipFrame then self.tipFrame._height = nil end
    if WA.Anchors then WA.Anchors:SetBounds("bossTip", TIP_W, 64) end
end

-- Boss frames ---------------------------------------------------------------
function info:SampleEntries()
    local raid = WA.Raid
    local enc = raid and raid.current
    local pack = (raid and raid.currentPack) or PackOf(enc)
    local list = {}
    if enc then
        list[1] = enc
        for _, e in ipairs(pack and pack.encounters or {}) do
            if #list >= 3 then break end
            if e ~= enc then list[#list + 1] = e end
        end
    else
        for _, p in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
            for _, e in ipairs(p.encounters or {}) do
                if not pack then pack = p end
                if pack == p then list[#list + 1] = e end
                if #list >= 3 then break end
            end
            if #list >= 3 then break end
        end
    end
    local entries = {}
    local hpValues = { 0.72, 0.41, 0.18 }
    for i, e in ipairs(list) do
        local frac = hpValues[i] or 0.5
        local entry = {
            enc = e, pack = pack or PackOf(e), name = e.name, npc = tonumber(e.npc),
            hpFrac = frac, hpText = tostring(math.floor(frac * 100 + 0.5)) .. "%",
            unit = nil, sample = true,
        }
        if i == 1 then
            local def = e.timers and e.timers[1]
            if def then
                entry.castName = AbilityName(def)
                entry.castRemain = 1.4
                entry.castFrac = 0.62
            end
        end
        entries[#entries + 1] = entry
    end
    if #entries == 0 then
        entries[1] = {
            name = "Sample Boss", hpFrac = 0.72, hpText = "72%",
            castName = "Sample cast", castRemain = 1.4, castFrac = 0.62, sample = true,
        }
    end
    return entries
end

function info:LiveEntries(enc, pack, now)
    local entries, seen = {}, {}
    local function Add(unit, acceptAny)
        if #entries >= MAX_BOSSES then return end
        if not UnitExistsSafe(unit) then return end
        if not acceptAny and UnitIsPlayerSafe(unit) then return end
        if UnitIsDeadSafe(unit) then return end
        local name = UnitNameSafe(unit)
        if not name then return end
        local npc, guid = UnitNPC(unit)
        if not acceptAny then
            local npcMatch = npc and tonumber(enc and enc.npc) == npc
            if not npcMatch and not (enc and NameMatches(enc, name)) then return end
        end
        local key = guid or name:lower()
        if seen[key] then return end
        seen[key] = true
        entries[#entries + 1] = {
            unit = unit, name = name, npc = npc, enc = enc, pack = pack,
            isTarget = UnitIsTargetSafe(unit),
        }
    end
    for i = 1, 5 do Add("boss" .. i, true) end
    for _, unit in ipairs(UNIT_TOKENS) do Add(unit, false) end
    for i = 1, 8 do Add("nameplate" .. i, false) end
    for _, entry in ipairs(entries) do
        if entry.unit then
            entry.hpFrac, entry.hpText = UnitHealthFrac(entry.unit)
            entry.castName, entry.castRemain, entry.castFrac = UnitCastInfo(entry.unit, now)
        end
    end
    if #entries == 0 and enc then
        entries[1] = {
            enc = enc, pack = pack, name = enc.name or "Boss", npc = tonumber(enc.npc),
            hpFrac = 0, hpText = "", fallback = true,
        }
    end
    return entries
end

function info:RenderBossFrames(entries, now)
    local count = math.min(#entries, MAX_BOSSES)
    if count <= 0 then
        self:HideBossFrames()
        return
    end
    local total = count * BOSS_H + math.max(0, count - 1) * BOSS_GAP
    local topY = total / 2
    for i = 1, MAX_BOSSES do
        local slot = self.slots[i]
        local entry = entries[i]
        if i <= count and entry then
            slot.hpBar:SetValue(entry.hpFrac or 0)
            if entry.isTarget then
                slot.hpBar:SetStatusBarColor(0.90, 0.30, 0.26, 0.95)
            else
                slot.hpBar:SetStatusBarColor(0.70, 0.22, 0.20, 0.92)
            end
            slot.name:SetText(tostring(entry.name or "Boss"))
            slot.pct:SetText(entry.hpText or "")
            if entry.castName then
                slot.castBar:SetValue(entry.castFrac or 0)
                slot.castName:SetText(entry.castName)
                slot.castTime:SetText(entry.castRemain and string.format("%.1f", entry.castRemain) or "")
                slot.castIcon:Show()
            else
                slot.castBar:SetValue(0)
                slot.castName:SetText("")
                slot.castTime:SetText("")
                slot.castIcon:Hide()
            end
            slot.frame.bossData = {
                unit = entry.unit, name = entry.name, enc = entry.enc, pack = entry.pack,
                npc = entry.npc, hpText = entry.hpText, castName = entry.castName,
                castRemain = entry.castRemain,
            }
            slot.frame:ClearAllPoints()
            slot.frame:SetPoint("TOPLEFT", self.bossFrame, "CENTER", -BOSS_W / 2, topY)
            if not slot.frame:IsShown() then slot.frame:Show() end
            topY = topY - BOSS_H - BOSS_GAP
        else
            if slot.frame:IsShown() then slot.frame:Hide() end
            slot.frame.bossData = nil
            if slot.frame._hover then
                slot.frame._hover = false
                U.HideTooltip()
            end
        end
    end
    if not self.bossFrame:IsShown() then self.bossFrame:Show() end
    if WA.Anchors then WA.Anchors:SetBounds("bossFrames", BOSS_W, total) end
end

-- Boss tip panel ------------------------------------------------------------
local function FirstTipSample()
    local D = WA.RaidData
    for _, pack in ipairs(D and D.packs or {}) do
        for _, enc in ipairs(pack.encounters or {}) do
            if info:TipFor(enc) then return enc, pack end
        end
    end
    return nil, nil
end

function info:SetTipContent(enc, pack, text)
    local tf = self.tipFrame
    if not tf or not enc or not text then return end
    tf.name:SetText(tostring(enc.name or "Boss"))
    tf.pack:SetText(pack and pack.name and tostring(pack.name) or "")
    tf.text:SetText(text)
    local height = 64 + EstimateLines(text, 46) * 16
    if tf._height ~= height then
        tf._height = height
        tf:SetSize(TIP_W, height)
        if WA.Anchors then WA.Anchors:SetBounds("bossTip", TIP_W, height) end
    end
end

function info:UpdateTipPanel(now, mode, raid)
    if mode == "hide" then
        self:HideTipPanel()
        return
    end
    local enc, pack, text, alpha
    if mode == "sample" then
        enc = raid and raid.current
        pack = (raid and raid.currentPack) or PackOf(enc)
        text = enc and self:TipFor(enc) or nil
        if not text then enc, pack = FirstTipSample(); text = enc and self:TipFor(enc) or nil end
        alpha = 1
    else
        if not self.tipActive or not self.tipEnc then
            self:HideTipPanel()
            return
        end
        local left = TIP_DURATION - ((now or GetTime()) - (self.tipShownAt or now or GetTime()))
        if left <= 0 then
            self.tipActive = false
            self:HideTipPanel()
            return
        end
        enc, pack = self.tipEnc, self.tipPack
        text = self:TipFor(enc)
        alpha = left < 0.6 and math.max(0, left / 0.6) or 1
    end
    if not enc or not text then
        self:HideTipPanel()
        return
    end
    self:SetTipContent(enc, pack, text)
    self.tipFrame:SetAlpha(alpha or 1)
    if not self.tipFrame:IsShown() then self.tipFrame:Show() end
end

-- Encounter hooks -----------------------------------------------------------
function info:OnEncounterStart(enc, now, test)
    if not enc then return end
    local raid = WA.Raid
    self.tipEnc = enc
    self.tipPack = (raid and raid.currentPack) or PackOf(enc)
    self.tipShownAt = now or GetTime()
    self.tipActive = true
    self.testing = test == true
end

function info:OnEncounterStop()
    self.tipActive = false
    self.tipEnc = nil
    self.tipPack = nil
    self.tipShownAt = nil
    self.testing = false
    self:HideTipPanel()
    if self.slots then
        local p = Prof()
        local on = self.enabled and p.enabled ~= false
        local raid = WA.Raid
        local edit = WA.IsEditMode and WA:IsEditMode()
        if not (on and (edit or (raid and raid.testing))) then self:HideBossFrames() end
    end
end

function info:ShowsTipPanel(enc)
    if not self.enabled then return false end
    local p = Prof()
    if p.enabled == false or p.tip == false then return false end
    return self:TipFor(enc) ~= nil
end

-- Update loop ---------------------------------------------------------------
function info:Update(now)
    if not self.frames then return end
    now = now or GetTime()
    local p = Prof()
    local on = self.enabled and p.enabled ~= false
    local raid = WA.Raid
    local edit = WA.IsEditMode and WA:IsEditMode()
    local testing = raid and raid.testing == true
    local mode = "hide"
    if on and (edit or testing) then
        mode = "sample"
    elseif on and raid and raid.current then
        mode = "live"
    end
    if mode ~= "hide" and p.frames ~= false then
        local entries
        if mode == "sample" then
            entries = self:SampleEntries()
        else
            entries = self:LiveEntries(raid.current, raid.currentPack, now)
        end
        self:RenderBossFrames(entries, now)
    else
        self:HideBossFrames()
    end
    if p.tip ~= false then
        self:UpdateTipPanel(now, mode, raid)
    else
        self:HideTipPanel()
    end
end

function info:SetOption(field, on)
    on = on == true
    Prof()[field] = on
    if field == "enabled" then
        if on then WA:Print("Boss & Dungeon Info on.") else WA:Print("Boss & Dungeon Info off.") end
    end
    self:RefreshAnchorState()
    self:Update(GetTime())
end

function info:StatusText()
    local p = Prof()
    local bits = {
        "Boss & Dungeon Info " .. (p.enabled ~= false and "on" or "off"),
        "boss frames " .. (p.frames ~= false and "on" or "off"),
        "boss tip panel " .. (p.tip ~= false and "on" or "off"),
        "spell tooltips " .. (p.spellTooltips ~= false and "on" or "off"),
        "journal tips in unit tooltips " .. (p.unitTips ~= false and "on" or "off"),
    }
    local raid = WA.Raid
    if raid and raid.current then
        bits[#bits + 1] = "current encounter: " .. tostring(raid.current.name) .. (raid.testing and " (test)" or "")
    end
    return table.concat(bits, ", ") .. "."
end

function info:TryEnable()
    if self.enabled then return end
    self.enabled = true
    self:CreateFrames()
    self:InstallUnitTooltips()
    local ticker = CreateFrame("Frame", nil, UIParent)
    ticker:SetScript("OnUpdate", function(_, elapsed)
        self._acc = (self._acc or 0) + elapsed
        if self._acc < 0.1 then return end
        self._acc = 0
        self:Update(GetTime())
    end)
    self.ticker = ticker
    self:Update(GetTime())
end

function info:OnProfileReset()
    if not self.frames then return end
    self:RefreshAnchorState()
    self:Update(GetTime())
end

-- Options pages ---------------------------------------------------------------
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

local function RenderSettings(page, width)
    width = width or 800
    local y = 2
    local p = Prof()
    local total, tips, timed = info:Counts()
    y = Heading(page, y, "Boss & Dungeon Info", "Journal tips, spell tooltips and boss frames", "Journal tips for Forever raid and dungeon bosses, compact boss frames with health and casts, and extra details when you hover boss ability bars, the boss cast bar or a boss creature. ", width)
    local rows = {
        { field = "enabled", title = "Boss & Dungeon Info", desc = "Master switch for boss frames, the boss tip panel and boss tooltips.", on = p.enabled ~= false },
        { field = "frames", title = "Boss frames", desc = "Up to 5 compact boss frames with health, cast bar and journal tip. Left-click a frame to target the boss.", on = p.frames ~= false },
        { field = "tip", title = "Boss tip panel", desc = "Shows the boss journal tip on screen for 10 seconds when an encounter starts.", on = p.tip ~= false },
        { field = "spellTooltips", title = "Spell tooltips", desc = "Hover a raid timer bar, a prewarn bar or the BOSS CAST bar to see ability details, callout, timings and the boss tip.", on = p.spellTooltips ~= false },
        { field = "unitTips", title = "Journal tips in unit tooltips", desc = "Hover a boss creature in the world to add its journal tip to the game tooltip.", on = p.unitTips ~= false },
    }
    local cardH = 58 * #rows + 12
    local swCard = Card(page, y, cardH, M.card, width)
    for i, row in ipairs(rows) do
        local r = W.ToggleRow(swCard, {
            width = width - 28, height = 58,
            title = row.title, desc = row.desc, on = row.on,
            onChange = function(on) info:SetOption(row.field, on) end,
        })
        r:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 58)
    end
    y = y + cardH + 16

    y = Heading(page, y, "Journal coverage", "Boss tips and timed abilities", tostring(tips) .. " of " .. tostring(total) .. " raid and dungeon bosses have a journal tip. " .. tostring(timed) .. " bosses have timed ability bars. The Boss Journal page lists every boss and its tip.", width)
    y = Info(page, y, info:StatusText(), width)

    y = Heading(page, y, "Preview", "Test boss frames and boss tips", "Test mode cycles sample encounters and shows sample boss frames and the boss tip panel. Edit mode also shows samples so you can place the BOSS FRAMES and BOSS TIP groups.", width)
    local raid = WA.Raid
    local testOn = raid and raid.IsTest and raid:IsTest()
    local testCard = Card(page, y, 72, M.card, width)
    local testBtn = W.Button(testCard, testOn and "Stop raid test" or "Start raid test", { primary = true, height = 34, width = 160, icon = WA.Icons.play, onClick = function()
        if WA.Raid then WA.Raid:SetTest(not WA.Raid:IsTest()) end
    end })
    testBtn:SetPoint("TOPLEFT", 18, -18)
    local status = W.FS(testCard, "body", 12, C.dim, raid and raid.ZoneStatusText and raid:ZoneStatusText() or "Raid packs not loaded.")
    status:SetPoint("LEFT", testBtn, "RIGHT", 14, 0)
    y = y + 72 + 16

    y = Heading(page, y, "Placement", "Move the new groups", "Use edit mode to move the BOSS FRAMES and BOSS TIP groups. Enabled groups show a drag box. BOSS FRAMES starts at the left of the screen. BOSS TIP starts near the bottom center.", width)
    local placeCard = Card(page, y, 70, M.card, width)
    local editBtn = W.Button(placeCard, "Open edit mode", { height = 34, width = 160, icon = WA.Icons.edit, onClick = function()
        if WA.SetEditMode then WA:SetEditMode(true) end
    end })
    editBtn:SetPoint("TOPLEFT", 18, -18)
    local resetBtn = W.Button(placeCard, "Reset positions", { height = 34, width = 160, icon = WA.Icons.reset, onClick = function()
        if WA.Anchors then WA.Anchors:ResetPositions() end
    end })
    resetBtn:SetPoint("LEFT", editBtn, "RIGHT", 10, 0)
    y = y + 70 + 16

    y = Info(page, y, "Boss frames scan boss1-boss5, your target, focus and nameplates during an encounter. A boss with no unit match still shows one frame with the encounter name. Hover a boss frame, a raid timer bar, a prewarn bar or the BOSS CAST bar for details.", width)
    return y
end

local function RenderJournal(page, width)
    width = width or 800
    local y = 2
    local total, tips = info:Counts()
    y = Heading(page, y, "Boss Journal", "Journal tips for every boss", tostring(tips) .. " of " .. tostring(total) .. " raid and dungeon bosses have a journal tip. Hover a boss row to see its tracked abilities. Each pack lists its bosses in dungeon journal order.", width)
    for _, pack in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
        local bossCount, tipCount, timedCount, abilityTotal = 0, 0, 0, 0
        for _, enc in ipairs(pack.encounters or {}) do
            bossCount = bossCount + 1
            if info:TipFor(enc) then tipCount = tipCount + 1 end
            local anyTimed = false
            for _, td in ipairs(enc.timers or {}) do
                abilityTotal = abilityTotal + 1
                if td.first or td.script or td.cd then anyTimed = true end
            end
            if anyTimed then timedCount = timedCount + 1 end
        end
        local headH = 46
        local head = Card(page, y, headH, M.cardSoft, width)
        local pname = W.FS(head, "displaySemi", 17, C.text, pack.name or pack.key or "Pack")
        pname:SetPoint("TOPLEFT", 18, -12)
        local meta = W.FS(head, "bodySemi", 11, C.accent, tostring(bossCount) .. " bosses  ·  " .. tostring(tipCount) .. " tips  ·  " .. tostring(timedCount) .. " with timed bars  ·  " .. tostring(abilityTotal) .. " abilities")
        meta:SetPoint("TOPRIGHT", -18, -16)
        meta:SetJustifyH("RIGHT")
        y = y + headH + 8
        for _, enc in ipairs(pack.encounters or {}) do
            local tip = info:TipFor(enc)
            local shown = tip or "No journal tip yet."
            local lines = EstimateLines(shown, 96)
            local cardH = 35 + lines * 15
            local card = Card(page, y, cardH, M.card, width)
            local name = W.FS(card, "bodySemi", 13, C.text, enc.name or "Boss")
            name:SetPoint("TOPLEFT", 18, -8)
            local abilities, timed = {}, 0
            for _, td in ipairs(enc.timers or {}) do
                abilities[#abilities + 1] = td.name or "Boss ability"
                if td.first or td.script or td.cd then timed = timed + 1 end
            end
            local metaText = tostring(#abilities) .. " abilities  ·  " .. (timed > 0 and (tostring(timed) .. " timed") or "cast alerts")
            local meta2 = W.FS(card, "body", 10.5, C.faint, metaText)
            meta2:SetPoint("TOPRIGHT", -18, -10)
            meta2:SetJustifyH("RIGHT")
            local tipFS = W.FS(card, "body", 11.5, tip and C.dim or C.faint, shown)
            tipFS:SetPoint("TOPLEFT", 18, -27)
            tipFS:SetWidth(width - 36)
            tipFS:SetWordWrap(true)
            tipFS:SetJustifyH("LEFT")
            local summary = #abilities > 0 and table.concat(abilities, ", ") or "No tracked abilities yet."
            card:EnableMouse(true)
            W.Tip(card, (enc.name or "Boss") .. "  ·  " .. tostring(#abilities) .. " abilities", summary)
            y = y + cardH + 6
        end
        y = y + 10
    end
    y = Info(page, y, "Some optional and rare bosses have no journal tip yet. Boss abilities with a cast alert show when the boss starts the cast. Timed bars have a set first time, timeline or repeat time.", width)
    return y
end

info.pages = {
    { key = "boss-info", label = "Boss Info", title = "Boss & Dungeon Info", subtitle = "Journal tips, spell tooltips and boss frames.", icon = WA.Icons.info, render = RenderSettings },
    { key = "boss-journal", label = "Boss Journal", title = "Boss Journal", subtitle = "Journal tips and abilities for every boss.", icon = WA.Icons.sliders, render = RenderJournal },
}

WA.Host:RegisterModule(info)
