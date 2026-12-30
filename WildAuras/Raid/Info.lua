-- WildAuras - Boss & Dungeon Info: boss tips, spell tooltips and boss frames.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local R = WA.Runtime

local info = {
    id = "bossinfo",
    secondary = true,
    title = "Boss Info",
    enabled = false,
}
WA.BossInfo = info

local BOSS_W, BOSS_H, BOSS_GAP = 220, 56, 5
local MAX_BOSSES = 5
local TIP_W = 360
local TIP_DURATION = 10
local UNIT_TOKENS = { "target", "focus" }
local FALLBACK_ICON = 134400

local function SetIcon(tex, value, fallback)
    local src = U.TextureValue(value) or U.TextureValue(fallback) or FALLBACK_ICON
    if not tex then return src end
    tex:SetTexture(src)
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    return src
end

local function BossIconFor(enc, npc)
    local data = WA.BossIcons
    if not data then return nil end
    local wantNPC = tonumber(npc)
    if wantNPC and data.npc and data.npc[wantNPC] then return data.npc[wantNPC] end
    if enc then
        local encNPC = tonumber(enc.npc)
        if encNPC and data.npc and data.npc[encNPC] then return data.npc[encNPC] end
        local name = type(enc.name) == "string" and enc.name:lower() or nil
        if name and data.name and data.name[name] then return data.name[name] end
        if enc.key and data.name then
            local key = tostring(enc.key):lower()
            if data.name[key] then return data.name[key] end
        end
    end
    return nil
end

local function ApplyBossIcon(tex, enc, npc)
    if not tex then return end
    local b = BossIconFor(enc, npc)
    if b then
        local portrait = tonumber(b.portrait)
        if portrait and portrait > 0 and type(SetPortraitTextureFromCreatureDisplayID) == "function" then
            tex:SetTexture(nil)
            local ok = pcall(SetPortraitTextureFromCreatureDisplayID, tex, portrait)
            local drawn = ok and tex:GetTexture() or nil
            if drawn and drawn ~= "" and drawn ~= false then
                tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
                return
            end
        end
        if U.TextureValue(b.icon) then
            SetIcon(tex, b.icon, nil)
            return
        end
    end
    SetIcon(tex, nil, nil)
end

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
    return ok and U.Truthy(v) == true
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
    return ok and U.Truthy(v) == true
end

local function UnitIsDeadSafe(unit)
    if not UnitIsDeadOrGhost then return false end
    local ok, v = pcall(UnitIsDeadOrGhost, unit)
    return ok and U.Truthy(v) == true
end

local function UnitIsTargetSafe(unit)
    if not UnitIsUnit then return false end
    local ok, v = pcall(UnitIsUnit, unit, "target")
    return ok and U.Truthy(v) == true
end

local function HasLiveBossUnits()
    for i = 1, MAX_BOSSES do
        if UnitExistsSafe("boss" .. i) then return true end
    end
    return false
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

local function NumOrSecret(v)
    if U.IsSecret(v) then return v end
    return U.Number(v)
end

-- UnitHealth is always secret on Forever and UnitHealthMax can be secret too,
-- so raw values cannot set a bar's range. UnitHealthPercent evaluates the
-- percentage on the client and returns a 0-100 result that status bars and
-- formatted text accept directly, even when the result is secret.
local function UnitHealthFrac(unit)
    if UnitHealthPercent then
        local curve = CurveConstants and CurveConstants.ScaleTo100
        local pct = UnitHealthPercent(unit, true, curve)
        if U.IsSecret(pct) then
            return nil, "", nil, nil, pct
        end
        local pn = U.Number(pct)
        if pn then
            if not curve and pn <= 1 then pn = pn * 100 end
            pn = math.max(0, math.min(100, pn))
            return pn / 100, tostring(math.floor(pn + 0.5)) .. "%", nil, nil, pn
        end
    end
    local hpOk, hp = pcall(UnitHealth, unit)
    local maxOk, max = pcall(UnitHealthMax, unit)
    local hpRaw = hpOk and NumOrSecret(hp) or nil
    local maxRaw = maxOk and NumOrSecret(max) or nil
    local hpN = hpOk and U.Number(hp) or nil
    local maxN = maxOk and U.Number(max) or nil
    if hpN and maxN and maxN > 0 then
        local frac = math.max(0, math.min(1, hpN / maxN))
        local pn = frac * 100
        return frac, tostring(math.floor(pn + 0.5)) .. "%", nil, nil, pn
    end
    if hpRaw ~= nil and maxRaw ~= nil then
        return 0, "", hpRaw, maxRaw, nil
    end
    return 0, "", nil, nil, nil
end

local function UnitCastInfo(unit, now)
    local nowMs = (now or GetTime()) * 1000
    local function Read(fn)
        if not fn then return nil end
        local ok, name, _, tex, startMs, endMs = pcall(fn, unit)
        name = ok and U.Str(name) or nil
        tex = ok and U.TextureValue(tex) or nil
        startMs = ok and U.Number(startMs) or nil
        endMs = ok and U.Number(endMs) or nil
        if name and startMs and endMs and endMs > startMs then
            local rem = (endMs - nowMs) / 1000
            if rem > 0.05 then
                local frac = math.max(0, math.min(1, (nowMs - startMs) / (endMs - startMs)))
                return name, rem, frac, tex
            end
        end
        return nil
    end
    local name, rem, frac, icon = Read(UnitCastingInfo)
    if not name then name, rem, frac, icon = Read(UnitChannelInfo) end
    return name, rem, frac, icon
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

local npcEncounterCache = {}
local function EncounterForNPC(npc)
    if not npc then return nil, nil end
    local hit = npcEncounterCache[npc]
    if hit ~= nil then
        if hit then return hit.enc, hit.pack end
        return nil, nil
    end
    local D = WA.RaidData
    for _, pack in ipairs(D and D.packs or {}) do
        for _, e in ipairs(pack.encounters or {}) do
            if tonumber(e.npc) == npc then
                npcEncounterCache[npc] = { enc = e, pack = pack }
                return e, pack
            end
        end
    end
    npcEncounterCache[npc] = false
    return nil, nil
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

-- Boss tips ------------------------------------------------------------------
local tipIndex
local bossTips

local function BossTipMap()
    if bossTips then return bossTips end
    bossTips = WA.BossTips or { npc = {}, name = {} }
    return bossTips
end

local function BuildTipIndex()
    if tipIndex then return tipIndex end
    local byNPC, byName = {}, {}
    local stored = BossTipMap()
    for npc, tip in pairs(stored.npc) do byNPC[npc] = tip end
    for name, tip in pairs(stored.name) do byName[name] = tip end
    local data = WA.BossInfoData or {}
    local D = WA.RaidData
    for _, pack in ipairs(D and D.packs or {}) do
        for _, enc in ipairs(pack.encounters or {}) do
            local tip = info:TipFor(enc)
            if tip then
                local npc = tonumber(enc.npc)
                if npc and npc > 0 and not byNPC[npc] then byNPC[npc] = tip end
                if type(enc.name) == "string" and not byName[enc.name:lower()] then byName[enc.name:lower()] = tip end
                for _, a in ipairs(enc.aliases or {}) do
                    local al = tostring(a):lower()
                    if al ~= "" and not byName[al] then byName[al] = tip end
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
    local stored = BossTipMap()
    local npc = tonumber(enc.npc)
    if npc and stored.npc[npc] then return stored.npc[npc] end
    local keys = {}
    if type(enc.name) == "string" then keys[#keys + 1] = enc.name:lower() end
    if enc.key then keys[#keys + 1] = tostring(enc.key):lower() end
    for _, a in ipairs(enc.aliases or {}) do keys[#keys + 1] = tostring(a):lower() end
    for _, key in ipairs(keys) do
        if key ~= "" and stored.name[key] then return stored.name[key] end
    end
    if type(enc.tip) == "string" and enc.tip ~= "" then return enc.tip end
    local data = WA.BossInfoData
    if data then
        if type(data.encounter) == "table" and enc.key and data.encounter[enc.key] then
            return data.encounter[enc.key]
        end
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
    -- Tooltip unit data can be secret. Only compare and pass on non-secret strings.
    local unit, name
    if tooltip.GetUnit then
        local ok, a, b = pcall(tooltip.GetUnit, tooltip)
        if ok then
            local unitToken = U.Str(b)
            if unitToken then
                unit = unitToken
                name = U.Str(a)
            else
                unit = U.Str(a)
            end
        end
    end
    if type(data) == "table" then
        local dataUnit = U.Str(data.unit)
        if dataUnit then
            unit = dataUnit
            local dataName = U.Str(data.name)
            if dataName then name = dataName end
        end
    end
    if not unit and tooltip == GameTooltip then
        local okExists, exists = pcall(UnitExists, "mouseover")
        if okExists and U.Truthy(exists) == true then
            unit = "mouseover"
            name = UnitNameSafe(unit)
        end
    end
    if not unit then return false end
    if not name then name = UnitNameSafe(unit) end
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
        local bossIcon = f:CreateTexture(nil, "ARTWORK")
        bossIcon:SetSize(14, 14)
        bossIcon:SetPoint("TOPLEFT", 7, -5)
        bossIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        local name = W.FS(f, "bodySemi", 12.5, C.white, "", "OUTLINE")
        name:SetPoint("TOPLEFT", 24, -6)
        name:SetWidth(BOSS_W - 78)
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
            frame = f, hpBar = hpBar, name = name, pct = pct, bossIcon = bossIcon,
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
    local kicker = W.FS(tf, "bodySemi", 9.5, C.accent, "BOSS TIP", "OUTLINE")
    kicker:SetPoint("TOPLEFT", 24, -10)
    local pack = W.FS(tf, "bodySemi", 10, C.dim, "")
    pack:SetPoint("TOPRIGHT", -16, -10)
    pack:SetJustifyH("RIGHT")
    local tipIcon = tf:CreateTexture(nil, "ARTWORK")
    tipIcon:SetSize(22, 22)
    tipIcon:SetPoint("TOPRIGHT", -16, -26)
    tipIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local tipName = W.FS(tf, "displaySemi", 17, C.text, "Boss")
    tipName:SetPoint("TOPLEFT", 24, -24)
    tipName:SetWidth(TIP_W - 76)
    tipName:SetJustifyH("LEFT")
    tipName:SetWordWrap(false)
    local tipText = W.FS(tf, "body", 12.5, C.white, "")
    tipText:SetPoint("TOPLEFT", 24, -50)
    tipText:SetWidth(TIP_W - 48)
    tipText:SetWordWrap(true)
    tipText:SetJustifyH("LEFT")
    tf.name, tf.pack, tf.text, tf.icon = tipName, pack, tipText, tipIcon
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
                entry.castTexture = U.SpellTexture(FirstSpellID(def))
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
    local function FallbackName(unit, npc)
        if npc then return "Boss #" .. tostring(npc) end
        local idx = type(unit) == "string" and unit:match("^boss(%d+)$")
        if idx then
            if idx == "1" and enc and enc.name then return enc.name end
            return "Boss " .. idx
        end
        if enc and enc.name then return enc.name end
        return "Boss"
    end
    local function Add(unit, acceptAny)
        if #entries >= MAX_BOSSES then return end
        if not UnitExistsSafe(unit) then return end
        if not acceptAny and UnitIsPlayerSafe(unit) then return end
        if UnitIsDeadSafe(unit) then return end
        local npc, guid = UnitNPC(unit)
        local foundEnc, foundPack = EncounterForNPC(npc)
        local name = UnitNameSafe(unit)
        if not acceptAny then
            if not enc and not foundEnc then return end
            local npcMatch = npc and enc and tonumber(enc.npc) == npc
            local encMatch = (foundEnc and ((not enc) or foundEnc == enc)) or (name and enc and NameMatches(enc, name))
            if not (npcMatch or encMatch) then return end
        end
        if not name and foundEnc and foundEnc.name then name = foundEnc.name end
        if not name then name = FallbackName(unit, npc) end
        local key = guid or name:lower()
        if seen[key] then return end
        seen[key] = true
        local useEnc, usePack = enc, pack
        if foundEnc and (not enc or foundEnc == enc) then
            useEnc, usePack = foundEnc, foundPack
            if not UnitNameSafe(unit) then name = foundEnc.name or name end
        end
        entries[#entries + 1] = {
            unit = unit, name = name, npc = npc, enc = useEnc, pack = usePack,
            isTarget = UnitIsTargetSafe(unit),
        }
    end
    local function UnitIsElite(unit)
        if not UnitClassification then return false end
        local ok, cls = pcall(UnitClassification, unit)
        if not ok or U.IsSecret(cls) then return false end
        return cls == "worldboss" or cls == "elite" or cls == "rareelite"
    end

    local function Hostility(unit)
        if not UnitCanAttack then return true end
        local ok, can = pcall(UnitCanAttack, "player", unit)
        if not ok or U.IsSecret(can) then return nil end
        return U.Truthy(can) == true
    end

    -- Fallback for dungeons whose boss has no boss1-boss5 token: show the
    -- player's hostile target, or an elite hostile nameplate, even when the
    -- client hides the unit's name or GUID.
    local function AddLoose(unit, requireElite)
        if #entries >= MAX_BOSSES then return end
        if not UnitExistsSafe(unit) then return end
        if UnitIsPlayerSafe(unit) or UnitIsDeadSafe(unit) then return end
        local hostile = Hostility(unit)
        if hostile == false then return end
        -- A secret UnitCanAttack result still lets the player's own target
        -- show, but a nameplate fallback must stay a known hostile elite.
        if hostile == nil and (requireElite or unit ~= "target") then return end
        if requireElite and not UnitIsElite(unit) then return end
        local npc, guid = UnitNPC(unit)
        local name = UnitNameSafe(unit)
        if not name then name = (enc and enc.name) or FallbackName(unit, npc) end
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
    if #entries == 0 and enc then
        AddLoose("target", false)
        if #entries == 0 then
            for i = 1, 8 do
                local before = #entries
                AddLoose("nameplate" .. i, true)
                if #entries > before then break end
            end
        end
    end
    for _, entry in ipairs(entries) do
        if entry.unit then
            entry.hpFrac, entry.hpText, entry.hpCur, entry.hpMax, entry.hpPct = UnitHealthFrac(entry.unit)
            entry.castName, entry.castRemain, entry.castFrac, entry.castTexture = UnitCastInfo(entry.unit, now)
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
            -- Status bars take secret percent values directly. Keep the range
            -- at 0-100 and pass UnitHealthPercent's result without a pcall so
            -- the widget keeps the value's capability.
            if entry.hpPct ~= nil then
                slot.hpBar:SetMinMaxValues(0, 100)
                slot.hpBar:SetValue(entry.hpPct)
            elseif entry.hpCur ~= nil and entry.hpMax ~= nil then
                local okMax = pcall(slot.hpBar.SetMinMaxValues, slot.hpBar, 0, entry.hpMax)
                local okVal = okMax and pcall(slot.hpBar.SetValue, slot.hpBar, entry.hpCur)
                if not okVal then
                    slot.hpBar:SetMinMaxValues(0, 1)
                    slot.hpBar:SetValue(entry.hpFrac or 0)
                end
            else
                slot.hpBar:SetMinMaxValues(0, 1)
                slot.hpBar:SetValue(entry.hpFrac or 0)
            end
            if entry.isTarget then
                slot.hpBar:SetStatusBarColor(0.90, 0.30, 0.26, 0.95)
            else
                slot.hpBar:SetStatusBarColor(0.70, 0.22, 0.20, 0.92)
            end
            slot.name:SetText(tostring(entry.name or "Boss"))
            if entry.hpText and entry.hpText ~= "" then
                slot.pct:SetText(entry.hpText)
            elseif entry.hpPct ~= nil then
                slot.pct:SetFormattedText("%d%%", entry.hpPct)
            else
                slot.pct:SetText("")
            end
            ApplyBossIcon(slot.bossIcon, entry.enc, entry.npc)
            if entry.castName then
                local castTex = entry.castTexture
                if not castTex and entry.enc then
                    for _, td in ipairs(entry.enc.timers or {}) do
                        if AbilityName(td) == entry.castName then castTex = U.SpellTexture(FirstSpellID(td)); break end
                    end
                end
                SetIcon(slot.castIcon, castTex, nil)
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
    ApplyBossIcon(tf.icon, enc, enc.npc)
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
    local liveBosses = HasLiveBossUnits()
    if on and (edit or testing) then
        mode = "sample"
    elseif on and ((raid and raid.current) or liveBosses) then
        mode = "live"
    end
    if mode ~= "hide" and p.frames ~= false then
        local entries
        if mode == "sample" then
            entries = self:SampleEntries()
        else
            entries = self:LiveEntries(raid and raid.current, raid and raid.currentPack, now)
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
        "boss tips in unit tooltips " .. (p.unitTips ~= false and "on" or "off"),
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
    y = Heading(page, y, "Boss & Dungeon Info", "Boss tips, spell tooltips and boss frames", "Boss tips for Forever raid and dungeon bosses, compact boss frames with health and casts, and extra details when you hover boss ability bars, the boss cast bar or a boss creature.", width)
    local rows = {
        { field = "enabled", title = "Boss & Dungeon Info", desc = "Master switch for boss frames, the boss tip panel and boss tooltips.", on = p.enabled ~= false },
        { field = "frames", title = "Boss frames", desc = "Up to 5 compact boss frames with health, cast bar and boss tip. Left-click a frame to target the boss.", on = p.frames ~= false },
        { field = "tip", title = "Boss tip panel", desc = "Shows the boss tip on screen for 10 seconds when an encounter starts.", on = p.tip ~= false },
        { field = "spellTooltips", title = "Spell tooltips", desc = "Hover a raid timer bar, a prewarn bar or the BOSS CAST bar to see ability details, callout, timings and the boss tip.", on = p.spellTooltips ~= false },
        { field = "unitTips", title = "Boss tips in unit tooltips", desc = "Hover a boss creature in the world to add its tip to the game tooltip.", on = p.unitTips ~= false },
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

    y = Heading(page, y, "Coverage", "Boss tips and timed bars", tostring(tips) .. " of " .. tostring(total) .. " encounter bosses have a boss tip. " .. tostring(timed) .. " bosses have timed ability bars.", width)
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
        if WA.StartEditMode then WA:StartEditMode() elseif WA.SetEditMode then WA:SetEditMode(true) end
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

info.pages = {
    { key = "boss-info", label = "Boss Info", title = "Boss & Dungeon Info", subtitle = "Boss tips, spell tooltips and boss frames.", icon = WA.Icons.info, render = RenderSettings },
}

WA.Host:RegisterModule(info)
