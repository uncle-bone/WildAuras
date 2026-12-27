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

local BOSS_W, BOSS_H, BOSS_GAP = 220, 56, 5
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

function info:JournalCounts()
    local J = WA.JournalData or {}
    local D = WA.RaidData
    local packs, bosses, entries, loot, quests, descs = 0, 0, 0, 0, 0, 0
    for _, pack in ipairs(D and D.packs or {}) do
        local j = J[pack.key]
        if j then
            packs = packs + 1
            for _, b in ipairs(j.bosses or {}) do
                entries = entries + 1
                if not b.trash then bosses = bosses + 1 end
                loot = loot + #(b.loot or {})
            end
            quests = quests + #(j.quests or {})
            if type(j.description) == "string" and j.description ~= "" then descs = descs + 1 end
        end
    end
    return packs, bosses, loot, quests, descs, entries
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
        bg:SetVertexColor(0.025, 0.035, 0.055, 0.97)
        -- Readable bar rule (same as the raid timer bars): all text sits on the dark card, and the
        -- coloured fill is a thin strip under its row. The fill never sits behind the text.
        local hpTrack = f:CreateTexture(nil, "BORDER")
        hpTrack:SetPoint("TOPLEFT", 6, -24)
        hpTrack:SetPoint("TOPRIGHT", -6, -24)
        hpTrack:SetHeight(7)
        hpTrack:SetTexture(M.white)
        hpTrack:SetVertexColor(0.13, 0.17, 0.24, 1)
        local hpBar = CreateFrame("StatusBar", nil, f)
        hpBar:SetPoint("TOPLEFT", 6, -24)
        hpBar:SetPoint("TOPRIGHT", -6, -24)
        hpBar:SetHeight(7)
        hpBar:SetStatusBarTexture(M.white)
        hpBar:SetMinMaxValues(0, 1)
        hpBar:SetValue(0)
        hpBar:SetStatusBarColor(0.78, 0.24, 0.22, 0.95)
        hpBar:SetFrameLevel(f:GetFrameLevel() + 1)
        local name = W.FS(f, "bodySemi", 12.5, C.white, "", "OUTLINE")
        name:SetPoint("TOPLEFT", 12, -6)
        name:SetWidth(BOSS_W - 74)
        name:SetJustifyH("LEFT")
        name:SetWordWrap(false)
        local pct = W.FS(f, "displaySemi", 12.5, C.white, "", "OUTLINE")
        pct:SetPoint("TOPRIGHT", -12, -6)
        pct:SetJustifyH("RIGHT")
        local castTrack = f:CreateTexture(nil, "BORDER")
        castTrack:SetPoint("TOPLEFT", 6, -48)
        castTrack:SetPoint("TOPRIGHT", -6, -48)
        castTrack:SetHeight(6)
        castTrack:SetTexture(M.white)
        castTrack:SetVertexColor(0.13, 0.17, 0.24, 1)
        local castBar = CreateFrame("StatusBar", nil, f)
        castBar:SetPoint("TOPLEFT", 6, -48)
        castBar:SetPoint("TOPRIGHT", -6, -48)
        castBar:SetHeight(6)
        castBar:SetStatusBarTexture(M.white)
        castBar:SetMinMaxValues(0, 1)
        castBar:SetValue(0)
        castBar:SetStatusBarColor(0.93, 0.52, 0.24, 0.95)
        castBar:SetFrameLevel(f:GetFrameLevel() + 1)
        local castIcon = f:CreateTexture(nil, "OVERLAY")
        castIcon:SetSize(12, 12)
        castIcon:SetPoint("TOPLEFT", 9, -33)
        castIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        castIcon:Hide()
        local castName = W.FS(f, "bodySemi", 11, C.white, "", "OUTLINE")
        castName:SetPoint("TOPLEFT", 25, -32)
        castName:SetWidth(BOSS_W - 92)
        castName:SetJustifyH("LEFT")
        castName:SetWordWrap(false)
        local castTime = W.FS(f, "displaySemi", 11, C.white, "", "OUTLINE")
        castTime:SetPoint("TOPRIGHT", -12, -32)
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
    local packs, jbosses, jloot, jquests = info:JournalCounts()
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

    y = Heading(page, y, "Journal coverage", "Boss tips, drops and quests", tostring(tips) .. " of " .. tostring(total) .. " timed encounter bosses have a journal tip. " .. tostring(timed) .. " bosses have timed ability bars. The Boss Journal has " .. tostring(packs) .. " instances, " .. tostring(jbosses) .. " bosses, " .. tostring(jloot) .. " drops and " .. tostring(jquests) .. " quests.", width)
    y = Info(page, y, info:StatusText(), width)
    local journalCard = Card(page, y, 64, M.card, width)
    local journalBtn = W.Button(journalCard, "Open Boss Journal", { primary = true, height = 34, width = 176, icon = WA.Icons.sliders, onClick = function()
        info.journal = nil
        if WA.Options then WA.Options:ShowPage("boss-journal") end
    end })
    journalBtn:SetPoint("TOPLEFT", 18, -15)
    local journalNote = W.FS(journalCard, "body", 12, C.dim, "Browse every raid and dungeon: boss notes, tips, tracked abilities, drops and quests.")
    journalNote:SetPoint("LEFT", journalBtn, "RIGHT", 14, 0)
    journalNote:SetWidth(width - 240)
    journalNote:SetWordWrap(true)
    y = y + 64 + 16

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

-- Boss Journal: instances, bosses, drops and quests ------------------------------
local JOURNAL_QUALITY = {
    [0] = { 0.64, 0.64, 0.64 },
    [1] = { 0.66, 0.66, 0.66 },
    [2] = { 0.40, 0.87, 0.62 },
    [3] = { 0.31, 0.706, 1.0 },
    [4] = { 0.73, 0.49, 1.0 },
    [5] = { 0.96, 0.784, 0.42 },
}

local function JournalQualityColor(quality)
    quality = tonumber(quality) or 1
    if quality <= 0 then quality = 1 end
    return JOURNAL_QUALITY[quality] or JOURNAL_QUALITY[1]
end

local function JournalChance(chance)
    chance = tonumber(chance)
    if not chance or chance <= 0 then return nil end
    return string.format("%g%%", chance)
end

local function JournalSpellName(id)
    local name = U.SpellName(id)
    if type(name) == "string" and name ~= "" then return name end
    return "Spell " .. tostring(id)
end

local function JournalSpellTooltip(row, id, spellName)
    if not row or not id or not GameTooltip then return end
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local shown = false
        if GameTooltip.SetHyperlink then
            local ok, res = pcall(GameTooltip.SetHyperlink, GameTooltip, "spell:" .. tostring(id))
            shown = ok and res ~= false
        end
        if not shown then
            if GameTooltip.ClearLines then GameTooltip:ClearLines() end
            GameTooltip:AddLine(spellName or JournalSpellName(id), 0.95, 0.97, 1, true)
        end
        GameTooltip:AddLine("Spell ID: " .. tostring(id), 0.62, 0.70, 0.80)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function JournalNorm(text)
    if type(text) ~= "string" then return "" end
    local out = text:lower():gsub("\226\128\153", "'")
    out = out:gsub("[^%w]", "")
    return out
end

local function JournalFit(text, maxLen)
    text = tostring(text or "")
    if #text <= maxLen then return text end
    if maxLen <= 3 then return text:sub(1, maxLen) end
    return text:sub(1, maxLen - 3) .. "..."
end

local function JournalChars(width, size)
    return math.max(12, math.floor(width / (size * 0.6)))
end

local function JournalWrappedHeight(text, width, size)
    return EstimateLines(text or "", JournalChars(width, size)) * (size + 4)
end

local function JournalEncounter(pack, jboss)
    local list = pack and pack.encounters or {}
    local targets = { JournalNorm(jboss.name) }
    for _, a in ipairs(jboss.aliases or {}) do targets[#targets + 1] = JournalNorm(a) end
    local bossNpc = tonumber(jboss.npc)
    local best, bestScore
    for _, enc in ipairs(list) do
        local score = 0
        local encNpc = tonumber(enc.npc)
        if bossNpc and encNpc and bossNpc > 0 and bossNpc == encNpc then score = 95 end
        local names = { JournalNorm(enc.name) }
        for _, a in ipairs(enc.aliases or {}) do names[#names + 1] = JournalNorm(a) end
        for _, en in ipairs(names) do
            if #en >= 3 then
                for _, tn in ipairs(targets) do
                    if #tn >= 3 then
                        if en == tn then score = math.max(score, 100)
                        elseif #en >= 4 and #tn >= 4 and (tn:find(en, 1, true) or en:find(tn, 1, true)) then
                            score = math.max(score, 60 + math.min(#en, #tn))
                        end
                    end
                end
            end
        end
        if score > 0 and (not bestScore or score > bestScore) then best, bestScore = enc, score end
    end
    if bestScore and bestScore >= 60 then return best end
    return nil
end

local function JournalBossTip(pack, jboss, enc)
    local tip = enc and info:TipFor(enc) or nil
    if not tip and jboss.npc then tip = info:TipForNPC(tonumber(jboss.npc)) end
    if not tip and jboss.name then tip = info:TipForName(jboss.name) end
    return tip
end

local function JournalAbilityLine(td)
    local parts = {}
    if td.first then
        local first = FormatSpan(td.first)
        if first then parts[#parts + 1] = "first " .. first end
    elseif td.script then
        local timeline = TimelineText(td.script)
        if timeline then parts[#parts + 1] = "timeline " .. timeline end
    end
    if td.cd then
        local cd = FormatSpan(td.cd)
        if cd then parts[#parts + 1] = "repeats " .. cd end
    end
    if td.cast then
        local cast = FormatSpan(td.cast)
        if cast then parts[#parts + 1] = "cast " .. cast end
    end
    if #parts == 0 then parts[#parts + 1] = "cast alert" end
    local text = AbilityName(td) .. " \226\128\148 " .. table.concat(parts, ", ")
    local id = FirstSpellID(td)
    if id then text = text .. "  \194\183  ID " .. tostring(id) end
    return text
end

local function JournalItemTooltip(row, item, sourceName, sourceLabel)
    if not row or not item then return end
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local shown = false
        if GameTooltip.SetHyperlink then
            local ok, res = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. tostring(item[1]))
            shown = ok and res ~= false
        end
        if not shown then
            if GameTooltip.ClearLines then GameTooltip:ClearLines() end
            local col = JournalQualityColor(item[4])
            GameTooltip:AddLine(item[2] or "Item", col[1], col[2], col[3], true)
            if item[3] and item[3] ~= "" then GameTooltip:AddLine(tostring(item[3]), 0.62, 0.70, 0.80, true) end
        else
            GameTooltip:AddLine(" ", 0, 0, 0)
        end
        GameTooltip:AddLine("Item ID: " .. tostring(item[1]), 0.62, 0.70, 0.80)
        if item[5] and item[5] ~= "" then GameTooltip:AddLine(tostring(item[5]), 0.85, 0.89, 0.95, true) end
        if item[6] then GameTooltip:AddLine("Drop chance: " .. tostring(JournalChance(item[6]) or item[6]), 0.62, 0.70, 0.80) end
        if sourceName and sourceName ~= "" then GameTooltip:AddLine((sourceLabel or "Drops from") .. ": " .. tostring(sourceName), 0.62, 0.70, 0.80, true) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function JournalAddDrops(card, cy, x0, innerW, loot, bossName)
    local n = #loot
    if n == 0 then return cy end
    local kicker = W.FS(card, "bodySemi", 9.5, C.accent, "DROPS (" .. tostring(n) .. ")")
    kicker:SetPoint("TOPLEFT", x0, -cy)
    cy = cy + 16
    local gap = 14
    local colW = math.floor((innerW - gap) / 2)
    local rows = math.ceil(n / 2)
    for idx, item in ipairs(loot) do
        local col, rowIndex
        if idx <= rows then col, rowIndex = 0, idx - 1 else col, rowIndex = 1, idx - rows - 1 end
        local row = CreateFrame("Frame", nil, card)
        row:SetSize(colW, 16)
        row:SetPoint("TOPLEFT", x0 + col * (colW + gap), -(cy + rowIndex * 17))
        local colr = JournalQualityColor(item[4])
        local text = "\226\128\162 " .. tostring(item[2] or "Item")
        if item[3] and item[3] ~= "" then text = text .. "  |cff6c7f91" .. tostring(item[3]) .. "|r" end
        if item[6] then text = text .. "  |cff8f9aa8" .. tostring(JournalChance(item[6]) or item[6]) .. "|r" end
        local fs = W.FS(row, "body", 11, colr, text)
        fs:SetPoint("LEFT", 0, 0)
        JournalItemTooltip(row, item, bossName)
    end
    return cy + rows * 17 + 4
end

local function RenderJournalBoss(page, y, width, pack, jboss)
    local card = Card(page, y, 80, M.card, width)
    local innerW = width - 36
    local cy = 11
    local title = W.FS(card, "bodySemi", 14, C.text, tostring(jboss.name or "Boss"))
    title:SetPoint("TOPLEFT", 18, -cy)
    title:SetWidth(innerW - 220)
    title:SetWordWrap(false)
    local flags = {}
    if jboss.trash and not jboss.tag then flags[#flags + 1] = "Trash drops" end
    if jboss.tag then flags[#flags + 1] = jboss.tag end
    if jboss.chest then flags[#flags + 1] = jboss.chestLabel or "Tribute chest" end
    if jboss.rare then flags[#flags + 1] = jboss.rareLabel or "Rare spawn" end
    if jboss.optional then flags[#flags + 1] = "Optional" end
    if jboss.npc then flags[#flags + 1] = "NPC " .. tostring(jboss.npc) end
    if #flags > 0 then
        local flagColor = jboss.rare and C.gold or (jboss.optional and C.accent2 or C.faint)
        local fl = W.FS(card, "bodySemi", 10, flagColor, table.concat(flags, "  \194\183  "))
        fl:SetPoint("TOPRIGHT", -18, -(cy + 2))
        fl:SetJustifyH("RIGHT")
    end
    cy = cy + 21
    local desc = jboss.desc
    if type(desc) == "string" and desc ~= "" then
        local fs = W.FS(card, "body", 12, C.dim, desc)
        fs:SetPoint("TOPLEFT", 18, -cy)
        fs:SetWidth(innerW)
        fs:SetWordWrap(true)
        fs:SetJustifyH("LEFT")
        cy = cy + JournalWrappedHeight(desc, innerW, 12) + 5
    end
    local enc = JournalEncounter(pack, jboss)
    local tip = JournalBossTip(pack, jboss, enc)
    local journalTip = type(jboss.tip) == "string" and jboss.tip ~= "" and jboss.tip or nil
    if journalTip then
        if tip and tip ~= journalTip then
            if not tip:find(journalTip, 1, true) and not journalTip:find(tip, 1, true) then
                tip = tip .. "\n" .. journalTip
            end
        elseif not tip then
            tip = journalTip
        end
    end
    if tip and tip ~= desc then
        local k = W.FS(card, "bodySemi", 9.5, C.accent, "BOSS TIP")
        k:SetPoint("TOPLEFT", 18, -cy)
        cy = cy + 14
        local fs = W.FS(card, "body", 12, C.text, tip)
        fs:SetPoint("TOPLEFT", 18, -cy)
        fs:SetWidth(innerW)
        fs:SetWordWrap(true)
        fs:SetJustifyH("LEFT")
        cy = cy + JournalWrappedHeight(tip, innerW, 12) + 6
    end
    if jboss.spells and #jboss.spells > 0 then
        local k = W.FS(card, "bodySemi", 9.5, C.accent, "ABILITIES (" .. tostring(#jboss.spells) .. ")")
        k:SetPoint("TOPLEFT", 18, -cy)
        cy = cy + 14
        for _, spellID in ipairs(jboss.spells) do
            local spellName = JournalSpellName(spellID)
            local lineText = "\226\128\162 " .. spellName .. "  \194\183  ID " .. tostring(spellID)
            local rowH = math.max(16, JournalWrappedHeight(lineText, innerW - 12, 11.5))
            local row = CreateFrame("Frame", nil, card)
            row:SetSize(innerW - 4, rowH)
            row:SetPoint("TOPLEFT", 22, -cy)
            local fs = W.FS(row, "body", 11.5, C.dim, lineText)
            fs:SetPoint("TOPLEFT", 0, 0)
            fs:SetWidth(innerW - 12)
            fs:SetWordWrap(true)
            fs:SetJustifyH("LEFT")
            JournalSpellTooltip(row, spellID, spellName)
            cy = cy + rowH + 1
        end
        cy = cy + 5
    end
    local timers = enc and enc.timers or {}
    if #timers > 0 then
        local k = W.FS(card, "bodySemi", 9.5, C.accent, "TRACKED ABILITIES (" .. tostring(#timers) .. ")")
        k:SetPoint("TOPLEFT", 18, -cy)
        cy = cy + 14
        for _, td in ipairs(timers) do
            local line = JournalAbilityLine(td)
            local fs = W.FS(card, "body", 11.5, C.dim, "\226\128\162 " .. line)
            fs:SetPoint("TOPLEFT", 22, -cy)
            fs:SetWidth(innerW - 4)
            fs:SetWordWrap(true)
            fs:SetJustifyH("LEFT")
            cy = cy + JournalWrappedHeight(line, innerW - 12, 11.5) + 1
        end
        cy = cy + 5
    end
    if type(jboss.note) == "string" and jboss.note ~= "" then
        local fs = W.FS(card, "bodySemi", 11, C.gold, jboss.note)
        fs:SetPoint("TOPLEFT", 18, -cy)
        fs:SetWidth(innerW)
        fs:SetWordWrap(true)
        fs:SetJustifyH("LEFT")
        cy = cy + JournalWrappedHeight(jboss.note, innerW, 11) + 5
    end
    local loot = jboss.loot or {}
    if #loot > 0 then
        cy = JournalAddDrops(card, cy, 18, innerW, loot, jboss.name)
    elseif not jboss.trash then
        local fs = W.FS(card, "body", 11, C.faint, "No drops listed.")
        fs:SetPoint("TOPLEFT", 18, -cy)
        cy = cy + 17
    end
    local cardH = cy + 7
    card:SetHeight(cardH)
    return y + cardH + 6
end

local function JournalQuestRewardRow(card, cy, innerW, item, source)
    local row = CreateFrame("Frame", nil, card)
    row:SetSize(innerW, 16)
    row:SetPoint("TOPLEFT", 22, -cy)
    local col = JournalQualityColor(item[3])
    local text = "\226\128\162 " .. tostring(item[2] or "Item") .. "  |cff6c7f91(item " .. tostring(item[1]) .. ")|r"
    local fs = W.FS(row, "body", 11.5, col, text)
    fs:SetPoint("LEFT", 0, 0)
    JournalItemTooltip(row, { item[1], item[2], "", item[3] }, source, "Reward for")
    return cy + 17
end

local function RenderJournalQuest(page, y, width, pack, q)
    local card = Card(page, y, 80, M.card, width)
    local innerW = width - 36
    local cy = 11
    local nameText = tostring(q.name or "Quest")
    local nameW = innerW - 220
    local lines = EstimateLines(nameText, JournalChars(nameW, 14))
    local title = W.FS(card, "bodySemi", 14, C.text, nameText)
    title:SetPoint("TOPLEFT", 18, -cy)
    title:SetWidth(nameW)
    title:SetWordWrap(true)
    title:SetJustifyH("LEFT")
    local meta = {}
    if q.faction then meta[#meta + 1] = q.faction end
    if q.level then meta[#meta + 1] = "Level " .. tostring(q.level) .. (q.requires and (" (needs " .. tostring(q.requires) .. ")") or "") end
    if q.repeatable then meta[#meta + 1] = "Repeatable" end
    if q.id then meta[#meta + 1] = "Quest " .. tostring(q.id) end
    local metaFS = W.FS(card, "bodySemi", 10, C.accent, table.concat(meta, "  \194\183  "))
    metaFS:SetPoint("TOPRIGHT", -18, -(cy + 2))
    metaFS:SetJustifyH("RIGHT")
    cy = cy + math.max(20, lines * 17 + 2)
    if q.classOnly and #q.classOnly > 0 then
        local fs = W.FS(card, "bodySemi", 10.5, C.gold, "Class only: " .. table.concat(q.classOnly, ", "))
        fs:SetPoint("TOPLEFT", 18, -cy)
        cy = cy + 17
    end
    if q.objective then
        local fs = W.FS(card, "body", 12, C.text, q.objective)
        fs:SetPoint("TOPLEFT", 18, -cy)
        fs:SetWidth(innerW)
        fs:SetWordWrap(true)
        fs:SetJustifyH("LEFT")
        cy = cy + JournalWrappedHeight(q.objective, innerW, 12) + 5
    end
    local function AddRow(label, text, color)
        if type(text) ~= "string" or text == "" then return end
        local valueW = innerW - 96
        local l = W.FS(card, "bodySemi", 10.5, C.dim, label)
        l:SetPoint("TOPLEFT", 18, -cy)
        local fs = W.FS(card, "body", 11.5, color or C.dim, text)
        fs:SetPoint("TOPLEFT", 112, -cy)
        fs:SetWidth(valueW)
        fs:SetWordWrap(true)
        fs:SetJustifyH("LEFT")
        cy = cy + math.max(16, JournalWrappedHeight(text, valueW, 11.5)) + 3
    end
    AddRow("Pick up", q.pickup)
    AddRow("Turn in", q.turnin)
    if q.prereq and #q.prereq > 0 then
        local names = {}
        for _, step in ipairs(q.prereq) do
            names[#names + 1] = tostring(step[2] or ("Quest " .. tostring(step[1])))
        end
        AddRow("Chain", "After: " .. table.concat(names, " \226\134\146 "), C.gold)
    end
    if q.startItem then AddRow("Start item", tostring(q.startItem[2] or "Item") .. " (item " .. tostring(q.startItem[1]) .. ")") end
    if q.providedItem then
        local text = tostring(q.providedItem[2] or "Item") .. " (item " .. tostring(q.providedItem[1]) .. ")"
        if q.providedItem[3] then text = text .. " - " .. tostring(q.providedItem[3]) end
        AddRow("Provided", text)
    end
    if q.requiredItems and #q.requiredItems > 0 then
        local parts = {}
        for _, it in ipairs(q.requiredItems) do
            local text = tostring(it[2] or "Item")
            if it[3] then text = text .. " (" .. tostring(it[3]) .. ")" end
            parts[#parts + 1] = text
        end
        AddRow("Items needed", table.concat(parts, "; "))
    end
    if q.noteItem then
        local text = tostring(q.noteItem[2] or "Item")
        if q.noteItem[3] then text = text .. " - " .. tostring(q.noteItem[3]) end
        AddRow("Quest item", text, C.gold)
    end
    local rewardText = q.rewards
    if rewardText and q.summary and q.summary ~= "" and not rewardText:find(q.summary, 1, true) then
        rewardText = rewardText .. "\n" .. q.summary
    elseif not rewardText then
        rewardText = q.summary
    end
    AddRow("Rewards", rewardText)
    if q.xp then AddRow("Experience", tostring(q.xp) .. " XP") end
    local items = q.rewardItems or {}
    if #items > 0 then
        local heading = (q.choice and #items > 1) and "CHOOSE ONE REWARD" or (#items == 1 and "REWARD ITEM" or "REWARD ITEMS")
        local k = W.FS(card, "bodySemi", 9.5, C.accent, heading)
        k:SetPoint("TOPLEFT", 18, -cy)
        cy = cy + 15
        for _, it in ipairs(items) do cy = JournalQuestRewardRow(card, cy, innerW, it, q.name) end
        cy = cy + 3
    end
    local noteItems = q.noteRewardItems
    if noteItems and #noteItems > 0 then
        local k = W.FS(card, "bodySemi", 9.5, C.accent, "ALSO REWARDS")
        k:SetPoint("TOPLEFT", 18, -cy)
        cy = cy + 15
        for _, it in ipairs(noteItems) do cy = JournalQuestRewardRow(card, cy, innerW, it, q.name) end
        cy = cy + 3
    end
    if q.note then AddRow("Note", q.note, C.text) end
    if q.warning then AddRow("Warning", q.warning, C.gold) end
    if q.startsInDungeon or q.turninInDungeon then
        local where = {}
        if q.startsInDungeon then where[#where + 1] = "starts inside" end
        if q.turninInDungeon then where[#where + 1] = "turns in inside" end
        local fs = W.FS(card, "body", 10.5, C.faint, "This quest " .. table.concat(where, " and ") .. ".")
        fs:SetPoint("TOPLEFT", 18, -cy)
        cy = cy + 16
    end
    local cardH = cy + 7
    card:SetHeight(cardH)
    return y + cardH + 6
end

local function JournalRosterTag(b)
    if type(b.tag) == "string" and b.tag ~= "" then return "  (" .. string.lower(b.tag) .. ")" end
    if b.trash then return "  (trash)" end
    if b.rare then return "  (" .. string.lower(tostring(b.rareLabel or "rare spawn")) .. ")" end
    if b.optional then return "  (optional)" end
    if b.chest then return "  (" .. string.lower(tostring(b.chestLabel or "tribute chest")) .. ")" end
    return ""
end

local function RenderJournalOverview(page, y, width, pack, j)
    local bosses = j.bosses or {}
    local quests = j.quests or {}
    local totalBosses, totalLoot = 0, 0
    for _, b in ipairs(bosses) do
        if not b.trash then totalBosses = totalBosses + 1 end
        totalLoot = totalLoot + #(b.loot or {})
    end
    local desc = j.description or "No overview text is listed for this instance yet."
    local innerW = width - 36
    local descH = JournalWrappedHeight(desc, innerW, 12.5)
    local facts = {
        { "Type", j.kind == "raid" and "Raid" or "Dungeon" },
        { "Level", j.level or "Not listed" },
        { "Location", j.location or "Not listed" },
        { "Bosses", tostring(totalBosses) },
        { "Drops", tostring(totalLoot) },
        { "Quests", tostring(#quests) },
    }
    local factRows = math.ceil(#facts / 2)
    local cardH = 16 + descH + 12 + 12 + factRows * 24 + 8
    local card = Card(page, y, cardH, M.card, width)
    local fs = W.FS(card, "body", 12.5, C.text, desc)
    fs:SetPoint("TOPLEFT", 18, -14)
    fs:SetWidth(innerW)
    fs:SetWordWrap(true)
    fs:SetJustifyH("LEFT")
    local cy = 14 + descH + 10
    local div = W.Divider(card, 0.55)
    div:SetPoint("TOPLEFT", 18, -cy)
    div:SetWidth(innerW)
    cy = cy + 12
    local colW = math.floor((innerW - 10) / 2)
    for i, row in ipairs(facts) do
        local col = (i - 1) % 2
        local r = math.floor((i - 1) / 2)
        local x = 18 + col * (colW + 10)
        local k = W.FS(card, "bodySemi", 10.5, C.dim, row[1])
        k:SetPoint("TOPLEFT", x, -(cy + r * 24))
        local v = W.FS(card, "body", 12, C.text, row[2])
        v:SetPoint("TOPLEFT", x + 74, -(cy + r * 24))
        v:SetWidth(colW - 78)
        v:SetWordWrap(false)
    end
    y = y + cardH + 14

    if #bosses > 0 then
        local rows = math.ceil(#bosses / 2)
        local rh = 36 + rows * 20 + 8
        local roster = Card(page, y, rh, M.card, width)
        local hd = W.FS(roster, "bodySemi", 9.5, C.accent, "BOSSES (" .. tostring(totalBosses) .. ")")
        hd:SetPoint("TOPLEFT", 18, -12)
        local bcolW = math.floor((innerW - 16) / 2)
        for i, b in ipairs(bosses) do
            local col, r
            if i <= rows then col, r = 0, i - 1 else col, r = 1, i - rows - 1 end
            local x = 18 + col * (bcolW + 16)
            local f = W.FS(roster, "body", 11.5, b.trash and C.dim or C.text, "\226\128\162 " .. tostring(b.name or "Boss") .. JournalRosterTag(b))
            f:SetPoint("TOPLEFT", x, -(36 + r * 20))
            f:SetWidth(bcolW - 68)
            f:SetWordWrap(false)
            local cnt = W.FS(roster, "body", 10, C.faint, tostring(#(b.loot or {})) .. " drops")
            cnt:SetPoint("TOPRIGHT", x + bcolW, -(38 + r * 20))
            cnt:SetJustifyH("RIGHT")
        end
        y = y + rh + 14
    end
    if #quests > 0 then
        local rows = math.ceil(#quests / 2)
        local rh = 36 + rows * 20 + 8
        local roster = Card(page, y, rh, M.card, width)
        local hd = W.FS(roster, "bodySemi", 9.5, C.accent, "QUESTS (" .. tostring(#quests) .. ")")
        hd:SetPoint("TOPLEFT", 18, -12)
        local qcolW = math.floor((innerW - 16) / 2)
        for i, q in ipairs(quests) do
            local col, r
            if i <= rows then col, r = 0, i - 1 else col, r = 1, i - rows - 1 end
            local x = 18 + col * (qcolW + 16)
            local text = tostring(q.name or "Quest")
            if q.faction and q.faction ~= "Both" then text = text .. " (" .. q.faction .. ")" end
            local f = W.FS(roster, "body", 11.5, C.text, "\226\128\162 " .. JournalFit(text, math.floor(qcolW / 6.2)))
            f:SetPoint("TOPLEFT", x, -(36 + r * 20))
            f:SetWidth(qcolW)
            f:SetWordWrap(false)
        end
        y = y + rh + 14
    end
    local notes = 0
    for _, b in ipairs(bosses) do if type(b.desc) == "string" and b.desc ~= "" then notes = notes + 1 end end
    y = Info(page, y, tostring(notes) .. " of " .. tostring(#bosses) .. " boss entries have a journal note. Drops, boss tips, tracked HUD abilities and quest details are on the other tabs.", width)
    return y
end

local function RenderJournalHome(page, width)
    local y = 2
    local J = WA.JournalData or {}
    local packs, bosses, loot, quests, descs = info:JournalCounts()
    y = Heading(page, y, "Boss Journal", "Dungeons, raids, bosses, drops and quests", tostring(packs) .. " instances, " .. tostring(bosses) .. " bosses, " .. tostring(loot) .. " drops and " .. tostring(quests) .. " quests. Open an instance to see its overview, every boss with its drops and tracked abilities, and every quest.", width)
    local statCard = Card(page, y, 56, M.cardSoft, width)
    local stats = {
        { tostring(packs), "Instances" },
        { tostring(bosses), "Bosses" },
        { tostring(loot), "Drops" },
        { tostring(quests), "Quests" },
    }
    local sw = math.floor((width - 36) / #stats)
    for i, s in ipairs(stats) do
        local num = W.FS(statCard, "displaySemi", 18, C.text, s[1])
        num:SetPoint("TOPLEFT", 18 + (i - 1) * sw, -8)
        local lab = W.FS(statCard, "bodySemi", 9.5, C.dim, string.upper(s[2]))
        lab:SetPoint("TOPLEFT", 18 + (i - 1) * sw, -34)
    end
    y = y + 56 + 16

    for _, group in ipairs({ { kind = "raid", kicker = "Raid journal", title = "Raids", blurb = "Raid bosses, drops, trash drops and quests." }, { kind = "dungeon", kicker = "Dungeon journal", title = "Dungeons", blurb = "Dungeon bosses, rare spawns, chests, trash drops and quests." } }) do
        local list = {}
        for _, pack in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
            local j = J[pack.key]
            if j and j.kind == group.kind then list[#list + 1] = { pack = pack, j = j } end
        end
        if #list > 0 then
            y = Heading(page, y, group.kicker, group.title, group.blurb .. " " .. tostring(#list) .. (group.kind == "raid" and " raids." or " dungeons."), width)
            for _, entry in ipairs(list) do
                local pack, j = entry.pack, entry.j
                local bc, drops, tracked = 0, 0, 0
                for _, b in ipairs(j.bosses or {}) do
                    if not b.trash then bc = bc + 1 end
                    drops = drops + #(b.loot or {})
                end
                for _, enc in ipairs(pack.encounters or {}) do tracked = tracked + #(enc.timers or {}) end
                local descText = j.description or "No overview text is listed for this instance yet."
                local descW = width - 190
                local descH = JournalWrappedHeight(descText, descW, 11.5)
                local cardH = math.max(116, 58 + descH + 22 + 10)
                local card = Card(page, y, cardH, M.card, width)
                local nm = W.FS(card, "displaySemi", 17, C.text, pack.name or j.name or "Instance")
                nm:SetPoint("TOPLEFT", 18, -11)
                local bits = {}
                if j.level then bits[#bits + 1] = "Level " .. j.level end
                if j.location then bits[#bits + 1] = j.location end
                local meta = W.FS(card, "bodySemi", 10.5, C.accent, table.concat(bits, "  \194\183  "))
                meta:SetPoint("TOPLEFT", 18, -36)
                local desc = W.FS(card, "body", 11.5, C.dim, descText)
                desc:SetPoint("TOPLEFT", 18, -55)
                desc:SetWidth(descW)
                desc:SetWordWrap(true)
                desc:SetJustifyH("LEFT")
                local counts = W.FS(card, "body", 10.5, C.faint, tostring(bc) .. " bosses  \194\183  " .. tostring(drops) .. " drops  \194\183  " .. tostring(#(j.quests or {})) .. " quests")
                counts:SetPoint("TOPLEFT", 18, -(58 + descH + 6))
                local open = W.Button(card, "Open journal", { primary = false, height = 32, width = 126, fontSize = 12, onClick = function()
                    info.journal = { pack = pack.key, tab = "overview" }
                    if WA.Options then WA.Options:ShowPage("boss-journal") end
                end })
                open:SetPoint("RIGHT", -16, 0)
                card:EnableMouse(true)
                card:SetScript("OnMouseUp", function(_, button)
                    if button == "LeftButton" then
                        info.journal = { pack = pack.key, tab = "overview" }
                        if WA.Options then WA.Options:ShowPage("boss-journal") end
                    end
                end)
                y = y + cardH + 8
            end
            y = y + 8
        end
    end
    return y
end

local function RenderJournalDetail(page, y, width, pack, j)
    local tab = info.journal and info.journal.tab or "overview"
    local innerW = width - 36
    local bosses = j.bosses or {}
    local quests = j.quests or {}
    local totalBosses, totalLoot = 0, 0
    for _, b in ipairs(bosses) do
        if not b.trash then totalBosses = totalBosses + 1 end
        totalLoot = totalLoot + #(b.loot or {})
    end
    local header = Card(page, y, 124, M.card, width)
    local back = W.Button(header, "All instances", { height = 30, width = 118, fontSize = 12, onClick = function()
        info.journal = nil
        if WA.Options then WA.Options:ShowPage("boss-journal") end
    end })
    back:SetPoint("TOPLEFT", 18, -14)
    local title = W.FS(header, "displaySemi", 21, C.text, pack.name or j.name or "Instance")
    title:SetPoint("TOPLEFT", 150, -9)
    title:SetWidth(width - 380)
    title:SetWordWrap(false)
    local bits = { j.kind == "raid" and "Raid" or "Dungeon" }
    if j.level then bits[#bits + 1] = "Level " .. j.level end
    if j.location then bits[#bits + 1] = j.location end
    local meta = W.FS(header, "bodySemi", 10.5, C.accent, table.concat(bits, "  \194\183  "))
    meta:SetPoint("TOPLEFT", 150, -37)
    meta:SetWidth(width - 360)
    meta:SetWordWrap(true)
    local countFS = W.FS(header, "body", 10.5, C.faint, tostring(totalBosses) .. " bosses  \194\183  " .. tostring(totalLoot) .. " drops  \194\183  " .. tostring(#quests) .. " quests")
    countFS:SetPoint("TOPRIGHT", -18, -16)
    countFS:SetJustifyH("RIGHT")
    local tabs = {
        { key = "overview", label = "Overview", w = 106 },
        { key = "bosses", label = "Bosses & Drops", w = 154 },
        { key = "quests", label = "Quests (" .. tostring(#quests) .. ")", w = 130 },
    }
    local tx = 18
    for _, t in ipairs(tabs) do
        local key = t.key
        local btn = W.Button(header, t.label, { primary = tab == key, height = 30, width = t.w, fontSize = 12, onClick = function()
            info.journal = { pack = pack.key, tab = key }
            if WA.Options then WA.Options:ShowPage("boss-journal") end
        end })
        btn:SetPoint("TOPLEFT", tx, -84)
        tx = tx + t.w + 8
    end
    y = y + 124 + 12
    if tab == "bosses" then
        y = Info(page, y, tostring(#bosses) .. " boss and loot entries in journal order. Each card shows the boss note, boss tip, tracked HUD abilities and every listed drop. Hover an item for its tooltip.", width)
        for _, jboss in ipairs(bosses) do y = RenderJournalBoss(page, y, width, pack, jboss) end
        return y
    elseif tab == "quests" then
        if #quests == 0 then
            y = Info(page, y, "No quests are listed for this instance yet.", width)
        else
            y = Info(page, y, tostring(#quests) .. " quests for this instance, with pick-up and turn-in places, objectives, rewards and notes.", width)
            for _, q in ipairs(quests) do y = RenderJournalQuest(page, y, width, pack, q) end
        end
        return y
    end
    return RenderJournalOverview(page, y, width, pack, j)
end

local function RenderJournal(page, width)
    width = width or 800
    local J = WA.JournalData or {}
    local state = info.journal
    if state and state.pack then
        local pack, j
        for _, p in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
            if p.key == state.pack then pack = p; break end
        end
        j = pack and J[pack.key]
        if pack and j then return RenderJournalDetail(page, 2, width, pack, j) end
        info.journal = nil
    end
    return RenderJournalHome(page, width)
end

info.pages = {
    { key = "boss-info", label = "Boss Info", title = "Boss & Dungeon Info", subtitle = "Journal tips, spell tooltips and boss frames.", icon = WA.Icons.info, render = RenderSettings },
    { key = "boss-journal", label = "Boss Journal", title = "Boss Journal", subtitle = "Journal tips and abilities for every boss.", icon = WA.Icons.sliders, render = RenderJournal },
}

WA.Host:RegisterModule(info)
