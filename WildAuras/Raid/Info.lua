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
    title = "Journal & Gear",
    enabled = false,
}
WA.BossInfo = info

local BOSS_W, BOSS_H, BOSS_GAP = 220, 56, 5
local MAX_BOSSES = 5
local TIP_W = 360
local TIP_DURATION = 10
local UNIT_TOKENS = { "target", "focus" }
local FALLBACK_ICON = 134400
local QUEST_ICON = "Interface\\Icons\\INV_Misc_Book_09"

local function SetJournalIcon(tex, value, fallback, wide)
    local src = U.TextureValue(value) or U.TextureValue(fallback) or FALLBACK_ICON
    if not tex then return src end
    tex:SetTexture(src)
    if wide then
        tex:SetTexCoord(0.25, 0.75, 0, 1)
    else
        tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
    return src
end

local function JournalIconTexture(parent, value, size, fallback, wide)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetSize(size, size)
    SetJournalIcon(tex, value, fallback, wide)
    return tex
end

local function JournalBossFor(enc, pack, npc)
    local J = WA.JournalData or {}
    local jp = pack and J[pack.key]
    if not (jp and enc) then return nil end
    local bosses = jp.bosses or {}
    local wantNPC = tonumber(npc)
    if wantNPC and wantNPC > 0 then
        for _, b in ipairs(bosses) do
            if tonumber(b.npc) == wantNPC then return b end
        end
    end
    local encNPC = tonumber(enc.npc)
    if encNPC and encNPC > 0 then
        for _, b in ipairs(bosses) do
            if tonumber(b.npc) == encNPC then return b end
        end
    end
    local name = type(enc.name) == "string" and enc.name:lower() or nil
    if name then
        for _, b in ipairs(bosses) do
            if type(b.name) == "string" and b.name:lower() == name then return b end
        end
    end
    return nil
end

local function ApplyBossIcon(tex, enc, pack, npc)
    if not tex then return end
    local b = JournalBossFor(enc, pack, npc)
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
            SetJournalIcon(tex, b.icon, nil, false)
            return
        end
    end
    SetJournalIcon(tex, nil, nil, false)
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

-- Journal tips ----------------------------------------------------------------
local tipIndex
local journalTips

local function JournalTipMap()
    if journalTips then return journalTips end
    local npcMap, nameMap = {}, {}
    local J = WA.JournalData or {}
    local keys = {}
    for key in pairs(J) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local pack = J[key]
        for _, b in ipairs(pack.bosses or {}) do
            local tip = type(b.tip) == "string" and b.tip ~= "" and b.tip or nil
            if tip then
                local npc = tonumber(b.npc)
                if npc and npc > 0 and not npcMap[npc] then npcMap[npc] = tip end
                if type(b.name) == "string" then
                    local low = b.name:lower()
                    if not nameMap[low] then nameMap[low] = tip end
                end
                for _, a in ipairs(b.aliases or {}) do
                    local al = tostring(a):lower()
                    if al ~= "" and not nameMap[al] then nameMap[al] = tip end
                end
            end
        end
    end
    journalTips = { npc = npcMap, name = nameMap }
    return journalTips
end

local function BuildTipIndex()
    if tipIndex then return tipIndex end
    local byNPC, byName = {}, {}
    local journal = JournalTipMap()
    for npc, tip in pairs(journal.npc) do byNPC[npc] = tip end
    for name, tip in pairs(journal.name) do byName[name] = tip end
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
    local journal = JournalTipMap()
    local npc = tonumber(enc.npc)
    if npc and journal.npc[npc] then return journal.npc[npc] end
    local keys = {}
    if type(enc.name) == "string" then keys[#keys + 1] = enc.name:lower() end
    if enc.key then keys[#keys + 1] = tostring(enc.key):lower() end
    for _, a in ipairs(enc.aliases or {}) do keys[#keys + 1] = tostring(a):lower() end
    for _, key in ipairs(keys) do
        if key ~= "" and journal.name[key] then return journal.name[key] end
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
    local kicker = W.FS(tf, "bodySemi", 9.5, C.accent, "BOSS JOURNAL", "OUTLINE")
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
            ApplyBossIcon(slot.bossIcon, entry.enc, entry.pack, entry.npc)
            if entry.castName then
                local castTex = entry.castTexture
                if not castTex and entry.enc then
                    for _, td in ipairs(entry.enc.timers or {}) do
                        if AbilityName(td) == entry.castName then castTex = U.SpellTexture(FirstSpellID(td)); break end
                    end
                end
                SetJournalIcon(slot.castIcon, castTex, nil, false)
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
    ApplyBossIcon(tf.icon, enc, pack, enc.npc)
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
        if WA:OpenUI("dungeonjournal") then return end
        if WA.Options then WA.Options:ShowPage("boss-info") end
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

-- Boss Journal: dungeons, raids, bosses, loot and quests ----------------------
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

local function JournalChance(chance, source)
    chance = tonumber(chance)
    if not chance or chance <= 0 then return nil end
    local text = string.format("%g%%", chance)
    if source and source ~= "observed" then text = "~" .. text end
    return text
end

local function JournalChanceNote(source, sample)
    if source == "wowhead" then return "Estimated from Wowhead Forever tooltip data." end
    if source == "icyveins" then return "Estimated from Icy Veins Forever loot data." end
    if source == "community" or source == "estimate" then return "Estimated from community loot data." end
    if source == "observed" then
        sample = tonumber(sample)
        if sample and sample > 0 then return "Observed in " .. tostring(sample) .. " kills (LibForeverLoot)." end
        return "Observed drop data."
    end
    return nil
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
        if item[6] then
            local estimated = item[8] and item[8] ~= "observed"
            local label = estimated and "Estimated drop chance: " or "Drop chance: "
            GameTooltip:AddLine(label .. tostring(JournalChance(item[6], item[8]) or item[6]), 0.62, 0.70, 0.80)
            local note = JournalChanceNote(item[8], item[7])
            if note then GameTooltip:AddLine(note, 0.50, 0.58, 0.68, true) end
        end
        if sourceName and sourceName ~= "" then GameTooltip:AddLine((sourceLabel or "Drops from") .. ": " .. tostring(sourceName), 0.62, 0.70, 0.80, true) end
        if WA.BiS and WA.BiS.AppendTooltipLines then WA.BiS:AppendTooltipLines(GameTooltip, item[1]) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function JournalItemIcon(row, itemID, size)
    size = size or 14
    local tex = JournalIconTexture(row, U.ItemIcon(itemID), size)
    tex:SetPoint("LEFT", 0, 0)
    return tex
end

local function JournalPortraitTexture(parent, displayID, size, x, y, fallbackIcon, wide)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetSize(size, size)
    tex:SetPoint("TOPLEFT", x, -y)
    local done = false
    if displayID and tonumber(displayID) and tonumber(displayID) > 0 then
        if type(SetPortraitTextureFromCreatureDisplayID) == "function" then
            done = pcall(SetPortraitTextureFromCreatureDisplayID, tex, tonumber(displayID))
        end
    end
    if not done then
        SetJournalIcon(tex, nil, fallbackIcon, wide == true)
    end
    return tex
end

local function JournalButtonRow(parent, text, width, opts)
    opts = opts or {}
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, opts.height or 22)
    btn:EnableMouse(true)
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(btn)
    local function paint(selected, hover)
        if selected then
            bg:SetTexture(M.btnHover)
            W.SetColor(bg, C.accent, 0.16)
        elseif hover then
            bg:SetTexture(M.btnHover)
            W.SetColor(bg, C.white, 0.40)
        else
            bg:SetTexture(M.white)
            W.SetColor(bg, C.white, 0.0)
        end
    end
    paint(opts.selected, false)
    local padLeft = opts.padLeft or 6
    local padRight = opts.padRight or 6
    local iconSize = opts.icon and (opts.iconSize or 16) or 0
    if opts.icon then
        local tex = JournalIconTexture(btn, opts.icon, iconSize, opts.iconFallback, opts.iconWide == true)
        tex:SetPoint("LEFT", padLeft, 0)
    end
    local textLeft = padLeft + (iconSize > 0 and (iconSize + 5) or 0)
    local labelText = JournalFit(text, math.floor((width - textLeft - padRight) / 5.9))
    local fs = W.FS(btn, opts.font or "body", opts.size or 11.5, opts.color or C.text, labelText)
    fs:SetPoint("LEFT", textLeft, 0)
    fs:SetWidth(width - textLeft - padRight)
    fs:SetWordWrap(false)
    btn.label = fs
    if opts.onClick then
        btn:SetScript("OnClick", function(self) opts.onClick(self) end)
    else
        btn:EnableMouse(false)
    end
    btn:SetScript("OnEnter", function(self)
        if opts.onClick then paint(opts.selected, true) end
        if opts.tip and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(opts.tip, 0.95, 0.97, 1, true)
            if opts.tipDesc and opts.tipDesc ~= "" then GameTooltip:AddLine(opts.tipDesc, 0.62, 0.70, 0.80, true) end
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function()
        paint(opts.selected, false)
        if opts.tip and GameTooltip then GameTooltip:Hide() end
    end)
    return btn
end

local function JournalState()
    local s = info.journal
    if type(s) ~= "table" then s = { pack = nil, tab = "overview" }; info.journal = s end
    return s
end

local function JournalHome()
    local h = info.journalHome
    if type(h) ~= "table" then h = { kind = "all", filter = "all", query = "" }; info.journalHome = h end
    if h.kind ~= "dungeon" and h.kind ~= "raid" then h.kind = "all" end
    if h.filter ~= "level" then h.filter = "all" end
    h.query = type(h.query) == "string" and h.query or ""
    return h
end

local function JournalRefresh()
    if WA:OpenUI("dungeonjournal") then return end
    if WA.Options then WA.Options:ShowPage("boss-info") end
end

local function JournalOpen(packKey, tab, extra)
    local state = { pack = packKey, tab = tab or "overview" }
    if type(extra) == "table" then for k, v in pairs(extra) do state[k] = v end end
    info.journal = state
    JournalRefresh()
end

local function LootBrowserState()
    local b = info.lootBrowser
    if type(b) ~= "table" then b = { query = "", kind = "all", quality = "all" }; info.lootBrowser = b end
    if b.kind ~= "dungeon" and b.kind ~= "raid" and b.kind ~= "tier" then b.kind = "all" end
    if b.quality ~= "epic" and b.quality ~= "rare" and b.quality ~= "uncommon" and b.quality ~= "other" then b.quality = "all" end
    b.bis = b.bis == true
    b.upgrades = b.upgrades == true
    b.query = type(b.query) == "string" and b.query or ""
    if type(b.queryDraft) ~= "string" then b.queryDraft = b.query end
    if type(b.setIndex) ~= "number" then b.setIndex = nil end
    return b
end

local function LootBrowserRefresh()
    if WA:OpenUI("codex") then return end
    if WA.Options then WA.Options:ShowPage("boss-info") end
end

local function JournalPackCounts(j)
    local bosses, entries, loot = 0, 0, 0
    for _, b in ipairs(j.bosses or {}) do
        entries = entries + 1
        if not b.trash then bosses = bosses + 1 end
        loot = loot + #(b.loot or {})
    end
    return bosses, entries, loot, #(j.quests or {})
end

local function JournalPackRange(pack, j)
    local lo, hi = tonumber(j.minLevel), tonumber(j.maxLevel)
    if not lo or not hi then
        local a, b = tostring(j.level or ""):match("^(%d+)%s*%-%s*(%d+)")
        if a and b then lo, hi = tonumber(a), tonumber(b) else lo = tonumber(j.level) or 1; hi = lo end
    end
    return lo, hi
end

local function JournalPlayerLevel()
    if type(UnitLevel) == "function" then
        local ok, level = pcall(UnitLevel, "player")
        if ok and tonumber(level) and tonumber(level) > 0 then return tonumber(level) end
    end
    return nil
end

local function JournalLockoutText(pack, j)
    if j.kind ~= "raid" then return nil end
    if type(GetNumSavedInstances) ~= "function" or type(GetSavedInstanceInfo) ~= "function" then return nil end
    local ok, count = pcall(GetNumSavedInstances)
    if not ok or type(count) ~= "number" then return nil end
    local baseName = tostring(pack.name or j.name or "")
    local targets = { JournalNorm(pack.name), JournalNorm(j.name), JournalNorm((baseName:gsub("^The%s+", ""))) }
    for i = 1, count do
        local ok2, name, id, reset, difficulty, locked = pcall(GetSavedInstanceInfo, i)
        if ok2 and type(name) == "string" and locked ~= false then
            local nn = JournalNorm(name)
            local match = false
            for _, tn in ipairs(targets) do
                if tn ~= "" and (nn == tn or nn:find(tn, 1, true) or tn:find(nn, 1, true)) then match = true; break end
            end
            if match then
                reset = tonumber(reset)
                if reset and reset > 0 and type(U.FormatTime) == "function" then
                    return "Raid lockout active  \194\183  resets in " .. tostring(U.FormatTime(reset))
                end
                return "Raid lockout active"
            end
        end
    end
    return nil
end

local function JournalQuestStatus(q)
    local id = tonumber(q and q.id)
    if not id then return nil, nil end
    local log = C_QuestLog
    if log and type(log.IsQuestFlaggedCompleted) == "function" then
        local ok, done = pcall(log.IsQuestFlaggedCompleted, id)
        if ok and done == true then return "Completed", C.faint end
        if ok and done == false then
            if type(log.IsOnQuest) == "function" then
                local ok2, on = pcall(log.IsOnQuest, id)
                if ok2 and on == true then return "In quest log", C.accent end
            end
            return "Not completed", C.dim
        end
    elseif type(IsQuestFlaggedCompleted) == "function" then
        local ok, done = pcall(IsQuestFlaggedCompleted, id)
        if ok and done == true then return "Completed", C.faint end
    end
    return nil, nil
end

local function JournalRosterTag(b)
    if type(b.tag) == "string" and b.tag ~= "" then return "  (" .. string.lower(b.tag) .. ")" end
    if b.trash then return "  (trash)" end
    if b.rare then return "  (" .. string.lower(tostring(b.rareLabel or "rare spawn")) .. ")" end
    if b.optional then return "  (optional)" end
    if b.chest then return "  (" .. string.lower(tostring(b.chestLabel or "tribute chest")) .. ")" end
    return ""
end

local function JournalBossFlags(b)
    local flags = {}
    if b.level then flags[#flags + 1] = "Level " .. tostring(b.level) end
    if b.trash and not b.tag then flags[#flags + 1] = "Trash drops" end
    if type(b.tag) == "string" and b.tag ~= "" then flags[#flags + 1] = b.tag end
    if b.chest then flags[#flags + 1] = b.chestLabel or "Tribute chest" end
    if b.rare then flags[#flags + 1] = b.rareLabel or "Rare spawn" end
    if b.optional then flags[#flags + 1] = "Optional" end
    if b.npc then flags[#flags + 1] = "NPC " .. tostring(b.npc) end
    return flags
end

-- Search ----------------------------------------------------------------------
local function JournalSearchMatches(query, packs, J, allowed)
    local qlow = tostring(query or ""):lower()
    local qnorm = JournalNorm(query)
    local numeric = qlow:match("^%d+$") ~= nil
    local function matches(text)
        if type(text) ~= "string" or text == "" then return false end
        if text:lower():find(qlow, 1, true) then return true end
        if #qnorm >= 3 and JournalNorm(text):find(qnorm, 1, true) then return true end
        return false
    end
    local results, matchingPacks = {}, {}
    local function add(kind, pack, name, sub, extra, color, icon, wide)
        if #results < 200 then
            results[#results + 1] = { kind = kind, packKey = pack.key, packName = pack.name or "", name = name, sub = sub, extra = extra, color = color, icon = icon, iconWide = wide }
        end
    end
    for _, pack in ipairs(packs) do
        local j = J[pack.key]
        if j and (not allowed or allowed[pack.key]) then
            local hitPack = matches(pack.name) or matches(j.name) or matches(j.location) or matches(j.description)
            local kindName = j.kind == "raid" and "Raid" or "Dungeon"
            for idx, b in ipairs(j.bosses or {}) do
                local hit = matches(b.name)
                if not hit then
                    for _, a in ipairs(b.aliases or {}) do if matches(a) then hit = true; break end end
                end
                if hit then
                    add("Boss", pack, b.name or "Boss", kindName, { boss = idx }, C.accent, b.icon, false)
                    hitPack = true
                end
                for _, row in ipairs(b.loot or {}) do
                    local itemHit = matches(row[2]) or (numeric and (tostring(row[1]) == qlow or tostring(row[1]):find(qlow, 1, true) ~= nil))
                    if itemHit then
                        local sub = tostring(b.name or "Drops")
                        if row[6] then sub = sub .. "  \194\183  " .. tostring(JournalChance(row[6], row[8])) end
                        local qcol = JournalQualityColor(row[4])
                        add("Item", pack, row[2] or ("Item " .. tostring(row[1])), sub, { boss = idx }, qcol, U.ItemIcon(row[1]), false)
                        hitPack = true
                    end
                end
            end
            for _, q in ipairs(j.quests or {}) do
                if matches(q.name) then
                    local sub = "Quest " .. tostring(q.id or "")
                    if q.level then sub = sub .. "  \194\183  Level " .. tostring(q.level) end
                    add("Quest", pack, q.name or "Quest", sub, { quest = tonumber(q.id) }, C.gold, QUEST_ICON, false)
                    hitPack = true
                end
            end
            if hitPack then matchingPacks[#matchingPacks + 1] = pack end
        end
    end
    return results, matchingPacks
end

-- Home ------------------------------------------------------------------------
local function RenderJournalHomeCard(page, y, width, pack, j)
    local bc, entries, drops, quests = JournalPackCounts(j)
    local descText = j.description or "No overview text is listed for this instance yet."
    local textX = 88
    local buttonW = 126
    local descW = width - textX - buttonW - 28
    local descH = JournalWrappedHeight(descText, descW, 11.5)
    local cardH = math.max(112, 54 + descH + 6 + 22 + 10)
    local card = Card(page, y, cardH, M.card, width)
    local packIcon = U.TextureValue(j.icon) or U.TextureValue(pack.icon)
    if packIcon then
        local icon = JournalIconTexture(card, packIcon, 54, nil, j.iconWide == true or pack.iconWide == true)
        icon:SetPoint("TOPLEFT", 18, -18)
    else
        local ph = card:CreateTexture(nil, "ARTWORK")
        ph:SetSize(54, 54); ph:SetPoint("TOPLEFT", 18, -18)
        ph:SetTexture(M.white); W.SetColor(ph, C.accent, 0.18)
    end
    local nm = W.FS(card, "displaySemi", 17, C.text, pack.name or j.name or "Instance")
    nm:SetPoint("TOPLEFT", textX, -11)
    nm:SetWidth(descW + 10)
    nm:SetWordWrap(false)
    local bits = { j.kind == "raid" and "Raid" or "Dungeon" }
    if j.kind == "raid" and j.size then bits[#bits + 1] = tostring(j.size) .. "-player" end
    if j.level then bits[#bits + 1] = "Level " .. tostring(j.level) end
    if j.location then bits[#bits + 1] = j.location end
    local meta = W.FS(card, "bodySemi", 10.5, C.accent, table.concat(bits, "  \194\183  "))
    meta:SetPoint("TOPLEFT", textX, -35)
    meta:SetWidth(descW + 10)
    meta:SetWordWrap(false)
    local desc = W.FS(card, "body", 11.5, C.dim, descText)
    desc:SetPoint("TOPLEFT", textX, -54)
    desc:SetWidth(descW)
    desc:SetWordWrap(true)
    desc:SetJustifyH("LEFT")
    local counts = W.FS(card, "body", 10.5, C.faint, tostring(bc) .. " bosses  \194\183  " .. tostring(drops) .. " drops  \194\183  " .. tostring(quests) .. " quests")
    counts:SetPoint("TOPLEFT", textX, -(54 + descH + 6))
    local open = W.Button(card, "Open journal", { primary = false, height = 32, width = buttonW, fontSize = 12, onClick = function()
        JournalOpen(pack.key, "overview")
    end })
    open:SetPoint("RIGHT", -16, 0)
    card:EnableMouse(true)
    card:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then JournalOpen(pack.key, "overview") end
    end)
    card:SetScript("OnEnter", function()
        card.bg:SetTexture(M.cardSoft)
        W.Slice(card.bg, 14)
    end)
    card:SetScript("OnLeave", function()
        card.bg:SetTexture(M.card)
        W.Slice(card.bg, 14)
    end)
    return y + cardH + 8
end

local function RenderJournalHomeSearch(card, width, home, hint, refresh)
    refresh = refresh or JournalRefresh
    local box = CreateFrame("EditBox", nil, card)
    local btnW, clearW = 82, 66
    local boxW = width - 36 - btnW - clearW - 16
    box:SetSize(boxW, 30)
    box:SetPoint("TOPLEFT", 18, -10)
    box:SetAutoFocus(false)
    box:EnableKeyboard(true)
    box:SetMaxLetters(60)
    local fontOk = pcall(box.SetFont, box, M.fonts.body, 12, "")
    if not fontOk then box:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "") end
    box:SetTextInsets(10, 10, 0, 0)
    box:SetText(home.query or "")
    box:SetTextColor(0.92, 0.95, 1)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetTexture(M.white)
    W.SetColor(bg, C.white, 0.06)
    if hint then
        hint:SetPoint("LEFT", box, "LEFT", 12, 0)
        if (home.query or "") == "" and (box:GetText() or "") == "" then hint:Show() else hint:Hide() end
        box:SetScript("OnEditFocusGained", function() hint:Hide() end)
        box:SetScript("OnEditFocusLost", function(self)
            if (self:GetText() or "") == "" then hint:Show() end
        end)
    end
    local function commit()
        home.query = box:GetText() or ""
        home.queryDraft = home.query
        refresh()
    end
    local searchBtn = W.Button(card, "Search", { primary = true, height = 30, width = btnW, fontSize = 12, onClick = commit })
    searchBtn:SetPoint("TOPLEFT", 18 + boxW + 8, -10)
    local clearBtn = W.Button(card, "Clear", { height = 30, width = clearW, fontSize = 12, onClick = function()
        home.query = ""
        home.queryDraft = ""
        box:SetText("")
        if hint then hint:Show() end
        refresh()
    end })
    clearBtn:SetPoint("TOPLEFT", 18 + boxW + 8 + btnW + 6, -10)
    box:SetScript("OnTextChanged", function(self)
        home.queryDraft = self:GetText() or ""
        if hint then
            if home.queryDraft == "" then hint:Show() else hint:Hide() end
        end
    end)
    box:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        commit()
    end)
    box:SetScript("OnEscapePressed", function(self)
        home.query = ""
        home.queryDraft = ""
        self:SetText("")
        if hint then hint:Show() end
        refresh()
    end)
    return box
end

local function RenderJournalHome(page, width)
    local y = 2
    local J = WA.JournalData or {}
    local home = JournalHome()
    local packs, bosses, loot, quests = info:JournalCounts()
    local raidCount, dungeonCount = 0, 0
    for _, pack in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
        local j = J[pack.key]
        if j then
            if j.kind == "raid" then raidCount = raidCount + 1 else dungeonCount = dungeonCount + 1 end
        end
    end
    y = Heading(page, y, "Boss Journal", "Dungeons, raids, bosses, loot and quests", tostring(packs) .. " instances: " .. tostring(raidCount) .. " raids and " .. tostring(dungeonCount) .. " dungeons with " .. tostring(bosses) .. " bosses, " .. tostring(loot) .. " drops and " .. tostring(quests) .. " quests. Search everything, browse by instance, or open the loot browser.", width)
    local statCard = Card(page, y, 56, M.cardSoft, width)
    local stats = {
        { tostring(packs), "Instances" },
        { tostring(raidCount), "Raids" },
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
    y = y + 56 + 12

    local searchCard = Card(page, y, 94, M.card, width)
    local hint = W.FS(searchCard, "body", 12, C.faint, "Search dungeons, bosses, loot or quests...")
    local box = RenderJournalHomeSearch(searchCard, width, home, hint)
    local function commitDraft()
        local text = box:GetText() or ""
        if text ~= "" then home.query = text end
    end
    local fx = 18
    local function filterButton(label, selected, w, onClick)
        local btn = W.Button(searchCard, label, { primary = selected, height = 28, width = w, fontSize = 11.5, onClick = function()
            commitDraft()
            onClick()
            JournalRefresh()
        end })
        btn:SetPoint("TOPLEFT", fx, -52)
        fx = fx + w + 6
    end
    filterButton("All", home.kind == "all", 56, function() home.kind = "all" end)
    filterButton("Dungeons", home.kind == "dungeon", 86, function() home.kind = "dungeon" end)
    filterButton("Raids", home.kind == "raid", 68, function() home.kind = "raid" end)
    fx = fx + 14
    filterButton("All levels", home.filter ~= "level", 88, function() home.filter = "all" end)
    filterButton("My level", home.filter == "level", 82, function() home.filter = "level" end)
    local lootBtn = W.Button(searchCard, "Loot browser", { height = 28, width = 142, fontSize = 11.5, onClick = function()
        commitDraft()
        if WA:OpenUI("codex") then return end
        if WA.Options then WA.Options:ShowPage("boss-info") end
    end })
    lootBtn:SetPoint("TOPLEFT", width - 18 - 142, -52)
    y = y + 94 + 14

    local allPacks = {}
    for _, pack in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
        if J[pack.key] then allPacks[#allPacks + 1] = pack end
    end
    local playerLevel = JournalPlayerLevel()
    local function passes(pack, j)
        if home.kind == "raid" and j.kind ~= "raid" then return false end
        if home.kind == "dungeon" and j.kind == "raid" then return false end
        if home.filter == "level" and playerLevel then
            local lo, hi = JournalPackRange(pack, j)
            if playerLevel < lo or playerLevel > hi then return false end
        end
        return true
    end
    local allowed = {}
    for _, pack in ipairs(allPacks) do
        local j = J[pack.key]
        if passes(pack, j) then allowed[pack.key] = true end
    end
    local query = tostring(home.query or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if query ~= "" then
        local results, matchingPacks = JournalSearchMatches(query, allPacks, J, allowed)
        if #results > 0 then
            local showN = math.min(#results, 20)
            local hasMore = #results > showN
            local resH = 34 + showN * 22 + (hasMore and 18 or 0) + 8
            local resCard = Card(page, y, resH, M.card, width)
            local hd = W.FS(resCard, "bodySemi", 9.5, C.accent, "SEARCH RESULTS (" .. tostring(#results) .. ")")
            hd:SetPoint("TOPLEFT", 18, -12)
            local sub = W.FS(resCard, "bodySemi", 9.5, C.dim, "Bosses, items and quests matching \"" .. query .. "\"")
            sub:SetPoint("TOPRIGHT", -18, -12)
            sub:SetJustifyH("RIGHT")
            for i = 1, showN do
                local r = results[i]
                local label = r.kind .. ": " .. tostring(r.name) .. "  \194\183  " .. tostring(r.packName)
                if r.sub and r.sub ~= "" then label = label .. "  \194\183  " .. tostring(r.sub) end
                local row = JournalButtonRow(resCard, label, width - 36, {
                    height = 20, size = 11.5, padLeft = 4, color = r.color or C.text,
                    icon = r.icon, iconSize = 14, iconWide = r.iconWide == true,
                    onClick = function()
                        if r.kind == "Quest" then
                            JournalOpen(r.packKey, "quests", { quest = r.extra and r.extra.quest })
                        elseif r.kind == "Boss" or r.kind == "Item" then
                            JournalOpen(r.packKey, "bosses", { boss = r.extra and r.extra.boss })
                        else
                            JournalOpen(r.packKey, "overview")
                        end
                    end,
                })
                row:SetPoint("TOPLEFT", 18, -(30 + (i - 1) * 22))
            end
            if hasMore then
                local more = W.FS(resCard, "body", 10.5, C.faint, "Showing the first " .. tostring(showN) .. " matches. Add more text to narrow the search.")
                more:SetPoint("TOPLEFT", 22, -(30 + showN * 22))
            end
            y = y + resH + 10
        end
        if #matchingPacks == 0 and #results == 0 then
            y = Info(page, y, "No instances, bosses, items or quests match \"" .. query .. "\". Try another word or clear the search.", width)
        else
            local heading = query ~= "" and ("Instances matching \"" .. query .. "\"") or "Instances"
            local countInfo = W.FS(page, "bodySemi", 10, C.accent, "INSTANCES (" .. tostring(#matchingPacks) .. ")")
            countInfo:SetPoint("TOPLEFT", 2, -y)
            y = y + 20
            for _, pack in ipairs(matchingPacks) do
                local j = J[pack.key]
                if j then y = RenderJournalHomeCard(page, y, width, pack, j) end
            end
        end
    else
        local groups
        if home.kind == "raid" then
            groups = { { kind = "raid", kicker = "Raid journal", title = "Raids", blurb = "Raid bosses, drops, tier sets and quests." } }
        elseif home.kind == "dungeon" then
            groups = { { kind = "dungeon", kicker = "Dungeon journal", title = "Dungeons", blurb = "Dungeon bosses, rare spawns, chests, shared drops, trash drops and quests." } }
        else
            groups = {
                { kind = "raid", kicker = "Raid journal", title = "Raids", blurb = "Raid bosses, drops, tier sets and quests." },
                { kind = "dungeon", kicker = "Dungeon journal", title = "Dungeons", blurb = "Dungeon bosses, rare spawns, chests, shared drops, trash drops and quests." },
            }
        end
        local anyShown = false
        for _, group in ipairs(groups) do
            local list = {}
            for _, pack in ipairs(allPacks) do
                local j = J[pack.key]
                if j and j.kind == group.kind and allowed[pack.key] then list[#list + 1] = { pack = pack, j = j } end
            end
            if #list > 0 then
                anyShown = true
                y = Heading(page, y, group.kicker, group.title, group.blurb .. " " .. tostring(#list) .. (group.kind == "raid" and " raids." or " dungeons."), width)
                for _, entry in ipairs(list) do
                    y = RenderJournalHomeCard(page, y, width, entry.pack, entry.j)
                end
                y = y + 6
            end
        end
        if not anyShown then
            y = Info(page, y, "No instances match this filter.", width)
        end
    end
    y = Info(page, y, "Drop chance rows marked with ~ are estimates from community loot data. Hover a drop for its chance, source and sample. All loot rows and quests are local data and need no internet connection.", width)
    return y
end

-- Boss detail ------------------------------------------------------------------
local function RenderJournalDrops(card, cy, x0, innerW, loot, bossName)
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
        JournalItemIcon(row, item[1], 14)
        local colr = JournalQualityColor(item[4])
        local chanceW = item[6] and 50 or 0
        local nameW = colW - 18 - chanceW - 4
        local nameText = JournalFit(item[2] or "Item", math.max(6, math.floor(nameW / 6.0)))
        local fs = W.FS(row, "body", 11, colr, nameText)
        fs:SetPoint("LEFT", 19, 0)
        fs:SetWidth(math.max(20, nameW))
        fs:SetWordWrap(false)
        if item[6] then
            local ch = W.FS(row, "bodySemi", 10, C.dim, tostring(JournalChance(item[6], item[8]) or item[6]))
            ch:SetPoint("RIGHT", -2, 0)
            ch:SetWidth(48)
            ch:SetJustifyH("RIGHT")
        end
        JournalItemTooltip(row, item, bossName)
    end
    return cy + rows * 17 + 4
end

local function RenderJournalBoss(parent, width, pack, jboss)
    local card = Card(parent, 0, 80, M.card, width)
    local hasPortrait = (tonumber(jboss.portrait) and tonumber(jboss.portrait) > 0) or U.TextureValue(jboss.icon) ~= nil
    local contentX = 18
    if hasPortrait then
        JournalPortraitTexture(card, jboss.portrait, 56, 16, 12, jboss.icon, false)
        contentX = 82
    end
    local innerW = width - contentX - 18
    local cy = 12
    local title = W.FS(card, "bodySemi", 15, C.text, tostring(jboss.name or "Boss"))
    title:SetPoint("TOPLEFT", contentX, -cy)
    title:SetWidth(innerW)
    title:SetWordWrap(true)
    title:SetJustifyH("LEFT")
    cy = cy + 21
    local flags = JournalBossFlags(jboss)
    if #flags > 0 then
        local flagText = table.concat(flags, "  \194\183  ")
        local flagColor = jboss.rare and C.gold or (jboss.optional and C.accent2 or C.faint)
        local fl = W.FS(card, "bodySemi", 10, flagColor, flagText)
        fl:SetPoint("TOPLEFT", contentX, -cy)
        fl:SetWidth(innerW)
        fl:SetWordWrap(true)
        fl:SetJustifyH("LEFT")
        cy = cy + math.max(14, JournalWrappedHeight(flagText, innerW, 10)) + 5
    else
        cy = cy + 2
    end
    local desc = jboss.desc
    if type(desc) == "string" and desc ~= "" then
        local fs = W.FS(card, "body", 12, C.dim, desc)
        fs:SetPoint("TOPLEFT", contentX, -cy)
        fs:SetWidth(innerW)
        fs:SetWordWrap(true)
        fs:SetJustifyH("LEFT")
        cy = cy + JournalWrappedHeight(desc, innerW, 12) + 5
    end
    local enc = JournalEncounter(pack, jboss)
    local journalTip = type(jboss.tip) == "string" and jboss.tip ~= "" and jboss.tip or nil
    local tip = journalTip or JournalBossTip(pack, jboss, enc)
    if tip and tip ~= desc then
        local k = W.FS(card, "bodySemi", 9.5, C.accent, "BOSS TIP")
        k:SetPoint("TOPLEFT", contentX, -cy)
        cy = cy + 14
        local fs = W.FS(card, "body", 12, C.text, tip)
        fs:SetPoint("TOPLEFT", contentX, -cy)
        fs:SetWidth(innerW)
        fs:SetWordWrap(true)
        fs:SetJustifyH("LEFT")
        cy = cy + JournalWrappedHeight(tip, innerW, 12) + 6
    end
    if jboss.spells and #jboss.spells > 0 then
        local k = W.FS(card, "bodySemi", 9.5, C.accent, "ABILITIES (" .. tostring(#jboss.spells) .. ")")
        k:SetPoint("TOPLEFT", contentX, -cy)
        cy = cy + 14
        for _, spellID in ipairs(jboss.spells) do
            local spellName = JournalSpellName(spellID)
            local lineText = spellName .. "  \194\183  ID " .. tostring(spellID)
            local textW = innerW - 12 - 19
            local rowH = math.max(18, JournalWrappedHeight(lineText, textW, 11.5))
            local row = CreateFrame("Frame", nil, card)
            row:SetSize(innerW - 4, rowH)
            row:SetPoint("TOPLEFT", contentX + 4, -cy)
            local icon = JournalIconTexture(row, U.SpellTexture(spellID), 14)
            icon:SetPoint("TOPLEFT", 0, -1)
            local fs = W.FS(row, "body", 11.5, C.dim, lineText)
            fs:SetPoint("TOPLEFT", 19, 0)
            fs:SetWidth(textW)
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
        k:SetPoint("TOPLEFT", contentX, -cy)
        cy = cy + 14
        for _, td in ipairs(timers) do
            local line = JournalAbilityLine(td)
            local spellID = FirstSpellID(td)
            local textW = innerW - 12 - 19
            local rowH = math.max(18, JournalWrappedHeight(line, textW, 11.5))
            local row = CreateFrame("Frame", nil, card)
            row:SetSize(innerW - 4, rowH)
            row:SetPoint("TOPLEFT", contentX + 4, -cy)
            local icon = JournalIconTexture(row, U.SpellTexture(spellID), 14)
            icon:SetPoint("TOPLEFT", 0, -1)
            local fs = W.FS(row, "body", 11.5, C.dim, line)
            fs:SetPoint("TOPLEFT", 19, 0)
            fs:SetWidth(textW)
            fs:SetWordWrap(true)
            fs:SetJustifyH("LEFT")
            if spellID then JournalSpellTooltip(row, spellID, AbilityName(td)) end
            cy = cy + rowH + 1
        end
        cy = cy + 5
    end
    if type(jboss.note) == "string" and jboss.note ~= "" then
        local fs = W.FS(card, "bodySemi", 11, C.gold, jboss.note)
        fs:SetPoint("TOPLEFT", contentX, -cy)
        fs:SetWidth(innerW)
        fs:SetWordWrap(true)
        fs:SetJustifyH("LEFT")
        cy = cy + JournalWrappedHeight(jboss.note, innerW, 11) + 5
    end
    local loot = jboss.loot or {}
    if #loot > 0 then
        cy = RenderJournalDrops(card, cy, contentX, innerW, loot, jboss.name)
    elseif not jboss.trash then
        local fs = W.FS(card, "body", 11, C.faint, "No drops listed.")
        fs:SetPoint("TOPLEFT", contentX, -cy)
        cy = cy + 17
    end
    local cardH = cy + 7
    card:SetHeight(cardH)
    return cardH
end

local function JournalSelectBoss(j, state)
    local bosses = j.bosses or {}
    local idx = tonumber(state and state.boss)
    if idx and bosses[idx] then return idx, bosses[idx] end
    for i, b in ipairs(bosses) do if not b.trash then return i, b end end
    if bosses[1] then return 1, bosses[1] end
    return nil, nil
end

local function RenderJournalBossList(parent, width, pack, j, state, selectedIdx)
    local bosses = j.bosses or {}
    local listH = 38 + #bosses * 31 + 8
    local card = Card(parent, 0, listH, M.card, width)
    local hd = W.FS(card, "bodySemi", 9.5, C.accent, "BOSS LIST (" .. tostring(#bosses) .. ")")
    hd:SetPoint("TOPLEFT", 10, -12)
    for i, b in ipairs(bosses) do
        local selected = i == selectedIdx
        local row = CreateFrame("Button", nil, card)
        row:SetSize(width - 12, 30)
        row:SetPoint("TOPLEFT", 6, -(36 + (i - 1) * 31))
        row:EnableMouse(true)
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(row)
        local function paint(hover)
            if selected then
                bg:SetTexture(M.btnHover); W.SetColor(bg, C.accent, 0.18)
            elseif hover then
                bg:SetTexture(M.btnHover); W.SetColor(bg, C.white, 0.38)
            else
                bg:SetTexture(M.white); W.SetColor(bg, C.white, 0.0)
            end
        end
        paint(false)
        local ptex = row:CreateTexture(nil, "ARTWORK")
        ptex:SetSize(24, 24)
        ptex:SetPoint("LEFT", 5, 0)
        local shown = false
        if tonumber(b.portrait) and tonumber(b.portrait) > 0 and type(SetPortraitTextureFromCreatureDisplayID) == "function" then
            shown = pcall(SetPortraitTextureFromCreatureDisplayID, ptex, tonumber(b.portrait))
        end
        if not shown then
            SetJournalIcon(ptex, b.icon, nil, false)
        end
        local nameColor = selected and C.text or (b.trash and C.dim or (b.rare and C.gold or C.text))
        local dropCount = #(b.loot or {})
        local rightBits = {}
        if dropCount > 0 then rightBits[#rightBits + 1] = tostring(dropCount) .. " items" end
        if b.level then rightBits[#rightBits + 1] = tostring(b.level) end
        local rightText = table.concat(rightBits, "  \194\183  ")
        local levelW = rightText ~= "" and (math.max(30, #rightText * 5 + 6)) or 0
        local nameW = width - 12 - 36 - levelW - 8
        local fs = W.FS(row, "body", 11, nameColor, JournalFit(b.name or "Boss", math.floor(nameW / 5.4)))
        fs:SetPoint("LEFT", 36, 0)
        fs:SetWidth(nameW)
        fs:SetWordWrap(false)
        if rightText ~= "" then
            local lf = W.FS(row, "bodySemi", 9.5, C.faint, rightText)
            lf:SetPoint("RIGHT", -7, 0)
            lf:SetJustifyH("RIGHT")
        end
        row:SetScript("OnEnter", function() paint(true) end)
        row:SetScript("OnLeave", function() paint(false) end)
        row:SetScript("OnClick", function()
            local st = JournalState()
            st.boss = i
            JournalRefresh()
        end)
    end
    return listH
end

local function RenderJournalBossTab(page, y, width, pack, j, state)
    local selectedIdx, selectedBoss = JournalSelectBoss(j, state)
    local leftW = 236
    local gap = 12
    local rightW = width - leftW - gap
    local left = CreateFrame("Frame", nil, page)
    left:SetPoint("TOPLEFT", 0, -y)
    left:SetSize(leftW, 10)
    local right = CreateFrame("Frame", nil, page)
    right:SetPoint("TOPLEFT", leftW + gap, -y)
    right:SetSize(rightW, 10)
    local leftY = RenderJournalBossList(left, leftW, pack, j, state, selectedIdx)
    local rightY = 0
    if selectedBoss then
        rightY = RenderJournalBoss(right, rightW, pack, selectedBoss)
    else
        rightY = 60
    end
    return y + math.max(leftY, rightY) + 8
end

-- Loot browser -----------------------------------------------------------------
local function JournalLootFilterName(key)
    if key == "epic" then return "Epic" end
    if key == "rare" then return "Rare" end
    if key == "uncommon" then return "Uncommon" end
    if key == "other" then return "Other" end
    return "All"
end

local function JournalLootPasses(row, filter)
    local q = tonumber(row[4]) or 1
    if filter == "epic" then return q >= 4 end
    if filter == "rare" then return q == 3 end
    if filter == "uncommon" then return q == 2 end
    if filter == "other" then return q <= 1 end
    return true
end

local function RenderJournalLootTab(page, y, width, pack, j, state)
    local filter = state.lootQuality
    if filter == "all" then filter = nil end
    local entries = {}
    for bi, b in ipairs(j.bosses or {}) do
        for _, row in ipairs(b.loot or {}) do
            if JournalLootPasses(row, filter) then
                entries[#entries + 1] = { bossIndex = bi, bossName = b.name or "Boss", row = row, quality = tonumber(row[4]) or 1 }
            end
        end
    end
    table.sort(entries, function(a, b)
        if a.quality ~= b.quality then return a.quality > b.quality end
        local an, bn = tostring(a.row[2] or ""), tostring(b.row[2] or "")
        if an ~= bn then return an < bn end
        return tostring(a.bossName) < tostring(b.bossName)
    end)
    local filterCard = Card(page, y, 86, M.cardSoft, width)
    local title = W.FS(filterCard, "bodySemi", 9.5, C.accent, "LOOT BROWSER")
    title:SetPoint("TOPLEFT", 18, -11)
    local count = W.FS(filterCard, "body", 10.5, C.dim, tostring(#entries) .. " items  \194\183  " .. tostring(#(j.bosses or {})) .. " sources")
    count:SetPoint("TOPRIGHT", -18, -11)
    count:SetJustifyH("RIGHT")
    local hint = W.FS(filterCard, "body", 11.5, C.dim, "All drops in this instance, best quality first. Click an item to open its source. Hover for its tooltip.")
    hint:SetPoint("TOPLEFT", 18, -27)
    hint:SetWidth(width - 36)
    hint:SetWordWrap(false)
    local fx = 18
    local function filterBtn(label, key, w)
        local btn = W.Button(filterCard, label, { primary = (filter == key) or (key == nil and filter == nil), height = 26, width = w, fontSize = 11, onClick = function()
            local st = JournalState()
            st.lootQuality = key
            JournalRefresh()
        end })
        btn:SetPoint("TOPLEFT", fx, -50)
        fx = fx + w + 6
    end
    filterBtn("All", nil, 54)
    filterBtn("Epic", "epic", 60)
    filterBtn("Rare", "rare", 60)
    filterBtn("Uncommon", "uncommon", 88)
    filterBtn("Other", "other", 62)
    y = y + 86 + 10
    if #entries == 0 then
        return Info(page, y, "No items match this loot filter.", width)
    end
    local innerW = width - 36
    local gap = 14
    local colW = math.floor((innerW - gap) / 2)
    local rows = math.ceil(#entries / 2)
    local cardH = 36 + rows * 28 + 8
    local card = Card(page, y, cardH, M.card, width)
    local hd = W.FS(card, "bodySemi", 9.5, C.accent, "LOOT (" .. tostring(#entries) .. ")  \194\183  " .. string.upper(JournalLootFilterName(filter or "all")))
    hd:SetPoint("TOPLEFT", 18, -12)
    for idx, e in ipairs(entries) do
        local col, r
        if idx <= rows then col, r = 0, idx - 1 else col, r = 1, idx - rows - 1 end
        local row = CreateFrame("Button", nil, card)
        row:SetSize(colW, 26)
        row:SetPoint("TOPLEFT", 18 + col * (colW + gap), -(36 + r * 28))
        row:EnableMouse(true)
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(row)
        bg:SetTexture(M.white)
        W.SetColor(bg, C.white, 0.0)
        JournalItemIcon(row, e.row[1], 14)
        local chanceText = e.row[6] and tostring(JournalChance(e.row[6], e.row[8]) or "") or ""
        local chanceW = 52
        local nameW = colW - 24 - chanceW - 6
        local nameText = JournalFit(e.row[2] or "Item", math.max(6, math.floor(nameW / 6.0)))
        local fs = W.FS(row, "body", 11.5, JournalQualityColor(e.row[4]), nameText)
        fs:SetPoint("TOPLEFT", 20, -3)
        fs:SetWidth(math.max(20, nameW))
        fs:SetWordWrap(false)
        row.label = fs
        local catalog = WA.Catalog
        local info = catalog and catalog.Info(e.row[1]) or nil
        local line2 = tostring(e.bossName or "")
        if info and info.requiredLevel and info.requiredLevel > 0 then
            line2 = line2 .. "  \194\183  Level " .. tostring(info.requiredLevel)
        end
        local src = W.FS(row, "body", 9, C.faint, JournalFit(line2, math.max(8, math.floor((colW - 24) / 5.2))))
        src:SetPoint("TOPLEFT", 20, -16)
        src:SetWidth(math.max(20, colW - 24))
        src:SetWordWrap(false)
        if chanceText ~= "" then
            local ch = W.FS(row, "bodySemi", 10, C.dim, chanceText)
            ch:SetPoint("TOPRIGHT", -2, -3)
            ch:SetWidth(chanceW - 2)
            ch:SetJustifyH("RIGHT")
            local chance = tonumber(e.row[6])
            if chance and chance > 0 then
                local track = row:CreateTexture(nil, "ARTWORK")
                track:SetTexture(M.white)
                track:SetSize(44, 3)
                track:SetPoint("TOPRIGHT", -2, -19)
                W.SetColor(track, C.white, 0.12)
                local fill = row:CreateTexture(nil, "ARTWORK")
                fill:SetTexture(M.white)
                fill:SetHeight(3)
                fill:SetWidth(math.max(2, 44 * math.min(100, chance) / 100))
                fill:SetPoint("LEFT", track, "LEFT", 0, 0)
                W.SetColor(fill, C.accent, 0.9)
            end
        end
        row:SetScript("OnEnter", function() W.SetColor(bg, C.white, 0.07) end)
        row:SetScript("OnLeave", function() W.SetColor(bg, C.white, 0.0) end)
        JournalItemTooltip(row, e.row, e.bossName)
        row:SetScript("OnClick", function()
            local st = JournalState()
            st.boss = e.bossIndex
            st.tab = "bosses"
            JournalRefresh()
        end)
    end
    return y + cardH + 8
end

-- Quests -----------------------------------------------------------------------
local function JournalQuestRewardRow(card, cy, innerW, item, source)
    local row = CreateFrame("Frame", nil, card)
    row:SetSize(innerW, 16)
    row:SetPoint("TOPLEFT", 22, -cy)
    JournalItemIcon(row, item[1], 14)
    local col = JournalQualityColor(item[3])
    local text = JournalFit(tostring(item[2] or "Item") .. "  (item " .. tostring(item[1]) .. ")", math.floor((innerW - 22) / 6.0))
    local fs = W.FS(row, "body", 11.5, col, text)
    fs:SetPoint("LEFT", 19, 0)
    fs:SetWidth(innerW - 19)
    fs:SetWordWrap(false)
    JournalItemTooltip(row, { item[1], item[2], "", item[3] }, source, "Reward for")
    return cy + 17
end

local function RenderJournalQuest(parent, width, pack, q)
    local card = Card(parent, 0, 80, M.card, width)
    local innerW = width - 36
    local cy = 11
    local nameText = tostring(q.name or "Quest")
    local meta = {}
    if q.faction and q.faction ~= "Both" then meta[#meta + 1] = q.faction end
    if q.level then meta[#meta + 1] = "Level " .. tostring(q.level) .. (q.requires and (" (needs " .. tostring(q.requires) .. ")") or "") end
    if q.repeatable then meta[#meta + 1] = "Repeatable" end
    if q.id then meta[#meta + 1] = "Quest " .. tostring(q.id) end
    local metaText = table.concat(meta, "  \194\183  ")
    local metaW = math.min(innerW, math.max(120, #metaText * 6))
    local nameW = math.max(100, innerW - 26 - metaW - 12)
    local nameLines = EstimateLines(nameText, JournalChars(nameW, 14))
    local questIcon = JournalIconTexture(card, QUEST_ICON, 20)
    questIcon:SetPoint("TOPLEFT", 18, -(cy - 1))
    local title = W.FS(card, "bodySemi", 14, C.text, nameText)
    title:SetPoint("TOPLEFT", 44, -cy)
    title:SetWidth(nameW)
    title:SetWordWrap(true)
    title:SetJustifyH("LEFT")
    local metaFS = W.FS(card, "bodySemi", 10, C.accent, metaText)
    metaFS:SetPoint("TOPRIGHT", -18, -(cy + 2))
    metaFS:SetWidth(metaW)
    metaFS:SetJustifyH("RIGHT")
    metaFS:SetWordWrap(true)
    cy = cy + math.max(20, nameLines * 17 + 2)
    local status, statusColor = JournalQuestStatus(q)
    if status then
        local sfs = W.FS(card, "bodySemi", 10, statusColor or C.dim, "Status: " .. status)
        sfs:SetPoint("TOPLEFT", 18, -cy)
        cy = cy + 17
    end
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
        local chainText
        if #names <= 4 then
            chainText = table.concat(names, " \226\134\146 ")
        else
            local a = math.max(1, #names - 2)
            chainText = "..." .. tostring(#names - 3) .. " earlier \226\134\146 " .. names[a] .. " \226\134\146 " .. names[a + 1] .. " \226\134\146 " .. names[a + 2]
        end
        AddRow("Story chain", chainText, C.gold)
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
    return cardH
end

local function JournalSelectQuest(j, state)
    local quests = j.quests or {}
    local id = tonumber(state and state.quest)
    if id then
        for i, q in ipairs(quests) do if tonumber(q.id) == id then return i, q end end
    end
    if quests[1] then return 1, quests[1] end
    return nil, nil
end

local function RenderJournalQuestList(parent, width, pack, j, state, selectedIdx)
    local quests = j.quests or {}
    local listH = 38 + #quests * 31 + 8
    local card = Card(parent, 0, listH, M.card, width)
    local hd = W.FS(card, "bodySemi", 9.5, C.accent, "QUESTS (" .. tostring(#quests) .. ")")
    hd:SetPoint("TOPLEFT", 10, -12)
    if #quests == 0 then
        local none = W.FS(card, "body", 11, C.faint, "No quests are listed for this instance.")
        none:SetPoint("TOPLEFT", 10, -36)
        return listH
    end
    for i, q in ipairs(quests) do
        local selected = i == selectedIdx
        local row = CreateFrame("Button", nil, card)
        row:SetSize(width - 12, 30)
        row:SetPoint("TOPLEFT", 6, -(36 + (i - 1) * 31))
        row:EnableMouse(true)
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(row)
        local function paint(hover)
            if selected then bg:SetTexture(M.btnHover); W.SetColor(bg, C.accent, 0.18)
            elseif hover then bg:SetTexture(M.btnHover); W.SetColor(bg, C.white, 0.38)
            else bg:SetTexture(M.white); W.SetColor(bg, C.white, 0.0) end
        end
        paint(false)
        local qicon = JournalIconTexture(row, QUEST_ICON, 14)
        qicon:SetPoint("LEFT", 8, 0)
        local status = JournalQuestStatus(q)
        local label = q.name or "Quest"
        if status == "Completed" then label = label .. "  \194\183  done"
        elseif status == "In quest log" then label = label .. "  \194\183  active" end
        local levelW = q.level and 24 or 0
        local nameW = width - 12 - 27 - levelW - 8
        local fs = W.FS(row, "body", 11.5, selected and C.text or (status == "Completed" and C.dim or C.text), JournalFit(label, math.floor(nameW / 6.2)))
        fs:SetPoint("LEFT", 27, 0)
        fs:SetWidth(nameW)
        fs:SetWordWrap(false)
        if q.level then
            local lf = W.FS(row, "bodySemi", 9.5, C.faint, tostring(q.level))
            lf:SetPoint("RIGHT", -7, 0)
            lf:SetJustifyH("RIGHT")
        end
        row:SetScript("OnEnter", function() paint(true) end)
        row:SetScript("OnLeave", function() paint(false) end)
        row:SetScript("OnClick", function()
            local st = JournalState()
            st.quest = q.id
            JournalRefresh()
        end)
    end
    return listH
end

local function RenderJournalQuestsTab(page, y, width, pack, j, state)
    local selectedIdx, selectedQuest = JournalSelectQuest(j, state)
    local leftW = 224
    local gap = 12
    local rightW = width - leftW - gap
    local left = CreateFrame("Frame", nil, page)
    left:SetPoint("TOPLEFT", 0, -y)
    left:SetSize(leftW, 10)
    local right = CreateFrame("Frame", nil, page)
    right:SetPoint("TOPLEFT", leftW + gap, -y)
    right:SetSize(rightW, 10)
    local leftY = RenderJournalQuestList(left, leftW, pack, j, state, selectedIdx)
    local rightY = 0
    if selectedQuest then
        rightY = RenderJournalQuest(right, rightW, pack, selectedQuest)
    else
        rightY = 60
    end
    return y + math.max(leftY, rightY) + 8
end

-- Wishlist tab ------------------------------------------------------------------
local function JournalWishlistEntries(j)
    local entries, seen = {}, {}
    local bisAPI = WA.BiS
    if not bisAPI then return entries end
    for bi, boss in ipairs(j.bosses or {}) do
        for _, row in ipairs(boss.loot or {}) do
            local id = tonumber(row[1])
            if id and not seen[id] then
                local pick = bisAPI:PickInfo(id)
                if pick then
                    seen[id] = true
                    entries[#entries + 1] = {
                        id = id, row = row, bossIndex = bi, bossName = boss.name or "Boss",
                        pick = pick, owned = bisAPI:IsOwned(id),
                    }
                end
            end
        end
    end
    return entries
end

local function RenderJournalWishlistTab(page, y, width, pack, j, state)
    local entries = JournalWishlistEntries(j)
    local bisAPI = WA.BiS
    if not bisAPI then return Info(page, y, "The BiS Manager is not loaded.", width) end
    table.sort(entries, function(a, b)
        if a.owned ~= b.owned then return not a.owned end
        local as = bisAPI.SlotOrder and bisAPI:SlotOrder(a.pick.slot) or 99
        local bs = bisAPI.SlotOrder and bisAPI:SlotOrder(b.pick.slot) or 99
        if as ~= bs then return as < bs end
        local an, bn = tostring(a.row[2] or ""), tostring(b.row[2] or "")
        if an ~= bn then return an < bn end
        return tostring(a.bossName) < tostring(b.bossName)
    end)
    if #entries == 0 then
        local text = "No BiS Manager picks drop in this instance. Open the BiS Manager to choose picks; they show here, in the Loot Browser Wishlist and in item tooltips."
        return Info(page, y, text, width)
    end
    local owned = 0
    for _, e in ipairs(entries) do if e.owned then owned = owned + 1 end end
    local cardH = 40 + #entries * 32 + 6
    local card = Card(page, y, cardH, M.card, width)
    local hd = W.FS(card, "bodySemi", 9.5, C.accent, "WISHLIST (" .. tostring(#entries) .. ")  \194\183  " .. tostring(owned) .. " owned  \194\183  " .. tostring(#entries - owned) .. " missing")
    hd:SetPoint("TOPLEFT", 18, -12)
    local sub = W.FS(card, "body", 10, C.dim, "BiS Manager picks that drop in " .. tostring(pack.name or j.name or "this instance"))
    sub:SetPoint("TOPRIGHT", -18, -12)
    sub:SetJustifyH("RIGHT")
    local rowW = width - 36
    for i, e in ipairs(entries) do
        local row = CreateFrame("Button", nil, card)
        row:SetSize(rowW, 30)
        row:SetPoint("TOPLEFT", 18, -(40 + (i - 1) * 32))
        row:EnableMouse(true)
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(row)
        bg:SetTexture(M.white)
        W.SetColor(bg, C.white, 0.0)
        JournalItemIcon(row, e.id, 16)
        local chanceText = e.row[6] and tostring(JournalChance(e.row[6], e.row[8]) or "") or ""
        local nameW = rowW - 26 - 130 - 56
        local nfs = W.FS(row, "body", 12, JournalQualityColor(e.row[4]), JournalFit(e.row[2] or "Item", math.max(8, math.floor(nameW / 6.0))))
        nfs:SetPoint("TOPLEFT", 22, -3)
        nfs:SetWidth(nameW)
        nfs:SetWordWrap(false)
        local catalog = WA.Catalog
        local info = catalog and catalog.Info(e.id) or nil
        local line2 = bisAPI:SlotName(e.pick.slot) .. "  \194\183  " .. e.bossName
        if info and info.itemLevel and info.itemLevel > 0 then
            line2 = "iLvl " .. tostring(info.itemLevel) .. "  \194\183  " .. line2
        end
        local line2W = rowW - 26 - 130
        local sfs = W.FS(row, "body", 9.5, C.faint, JournalFit(line2, math.max(8, math.floor(line2W / 5.4))))
        sfs:SetPoint("TOPLEFT", 22, -17)
        sfs:SetWidth(line2W)
        sfs:SetWordWrap(false)
        if chanceText ~= "" then
            local ch = W.FS(row, "bodySemi", 10, C.dim, chanceText)
            ch:SetPoint("TOPRIGHT", -66, -3)
            ch:SetWidth(50)
            ch:SetJustifyH("RIGHT")
            local chance = tonumber(e.row[6])
            if chance and chance > 0 then
                local track = row:CreateTexture(nil, "ARTWORK")
                track:SetTexture(M.white)
                track:SetSize(44, 3)
                track:SetPoint("TOPRIGHT", -66, -19)
                W.SetColor(track, C.white, 0.12)
                local fill = row:CreateTexture(nil, "ARTWORK")
                fill:SetTexture(M.white)
                fill:SetHeight(3)
                fill:SetWidth(math.max(2, 44 * math.min(100, chance) / 100))
                fill:SetPoint("LEFT", track, "LEFT", 0, 0)
                W.SetColor(fill, C.accent, 0.9)
            end
        end
        local st = W.FS(row, "bodySemi", 10, e.owned and C.accent or C.gold, e.owned and "Owned" or "Missing")
        st:SetPoint("RIGHT", -4, 0)
        st:SetWidth(60)
        st:SetJustifyH("RIGHT")
        row:SetScript("OnEnter", function() W.SetColor(bg, C.white, 0.07) end)
        row:SetScript("OnLeave", function() W.SetColor(bg, C.white, 0.0) end)
        JournalItemTooltip(row, e.row, e.bossName)
        row:SetScript("OnClick", function()
            local stt = JournalState()
            stt.boss = e.bossIndex
            stt.tab = "bosses"
            JournalRefresh()
        end)
    end
    y = y + cardH + 8
    return Info(page, y, "Click a row to open its boss. Change picks in the BiS Manager.", width)
end

-- Overview ---------------------------------------------------------------------
local function RenderJournalOverview(page, y, width, pack, j)
    local bosses = j.bosses or {}
    local quests = j.quests or {}
    local totalBosses, _, totalLoot = JournalPackCounts(j)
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
    if j.kind == "raid" and j.size then table.insert(facts, 3, { "Players", tostring(j.size) .. "-player" }) end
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
        local rh = 36 + rows * 21 + 8
        local roster = Card(page, y, rh, M.card, width)
        local hd = W.FS(roster, "bodySemi", 9.5, C.accent, "BOSSES (" .. tostring(totalBosses) .. ")")
        hd:SetPoint("TOPLEFT", 18, -12)
        local bcolW = math.floor((innerW - 16) / 2)
        for i, b in ipairs(bosses) do
            local col, r
            if i <= rows then col, r = 0, i - 1 else col, r = 1, i - rows - 1 end
            local x = 18 + col * (bcolW + 16)
            local text = tostring(b.name or "Boss") .. JournalRosterTag(b)
            local row = JournalButtonRow(roster, text, bcolW, {
                height = 19, size = 11.5, padLeft = 4, padRight = 4,
                icon = b.icon, iconSize = 14, iconWide = false,
                color = b.trash and C.dim or C.text,
                selected = false,
                onClick = function() JournalOpen(pack.key, "bosses", { boss = i }) end,
            })
            row:SetPoint("TOPLEFT", x, -(35 + r * 21))
        end
        y = y + rh + 14
    end
    if #quests > 0 then
        local rows = math.ceil(#quests / 2)
        local rh = 36 + rows * 21 + 8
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
            local row = JournalButtonRow(roster, text, qcolW, {
                height = 19, size = 11.5, padLeft = 4, padRight = 4, color = C.text,
                icon = QUEST_ICON, iconSize = 14,
                onClick = function() JournalOpen(pack.key, "quests", { quest = tonumber(q.id) }) end,
            })
            row:SetPoint("TOPLEFT", x, -(35 + r * 21))
        end
        y = y + rh + 14
    end
    if j.kind == "raid" and WA.JournalTierSets and #WA.JournalTierSets > 0 then
        local sets = WA.JournalTierSets
        local rows = math.ceil(#sets / 2)
        local rh = 36 + rows * 22 + 8
        local tierCard = Card(page, y, rh, M.card, width)
        local hd = W.FS(tierCard, "bodySemi", 9.5, C.accent, "RAID TIER SETS (" .. tostring(#sets) .. ")")
        hd:SetPoint("TOPLEFT", 18, -12)
        local tcolW = math.floor((innerW - 16) / 2)
        for i, set in ipairs(sets) do
            local col, r
            if i <= rows then col, r = 0, i - 1 else col, r = 1, i - rows - 1 end
            local x = 18 + col * (tcolW + 16)
            local parts = {}
            for _, p in ipairs(set.pieces or {}) do parts[#parts + 1] = tostring(p[2]) end
            local craftedParts = {}
            for _, p in ipairs(set.crafted or {}) do craftedParts[#craftedParts + 1] = tostring(p[2]) end
            local tipDesc = table.concat(parts, ", ")
            if #craftedParts > 0 then tipDesc = tipDesc .. "\nCrafted: " .. table.concat(craftedParts, ", ") end
            local text = tostring(set.name or "Tier set") .. "  \194\183  " .. tostring(set.class or "") .. "  \194\183  " .. tostring(set.role or "")
            local setIcon = set.pieces and set.pieces[1] and U.ItemIcon(set.pieces[1][1]) or FALLBACK_ICON
            local row = JournalButtonRow(tierCard, text, tcolW, {
                height = 20, size = 11, padLeft = 4, padRight = 4, color = C.gold,
                icon = setIcon, iconSize = 14,
                tip = set.name, tipDesc = tipDesc,
            })
            row:SetPoint("TOPLEFT", x, -(35 + r * 22))
        end
        y = y + rh + 14
    end
    return y
end

-- Detail -----------------------------------------------------------------------
local function RenderJournalDetail(page, y, width, pack, j)
    local state = JournalState()
    local tab = state.tab
    if tab ~= "bosses" and tab ~= "loot" and tab ~= "quests" and tab ~= "wishlist" then tab = "overview" end
    local wishCount = #JournalWishlistEntries(j)
    local totalBosses, totalEntries, totalLoot, questCount = JournalPackCounts(j)
    local header = Card(page, y, 124, M.card, width)
    local back = W.Button(header, "All instances", { height = 30, width = 118, fontSize = 12, onClick = function()
        info.journal = nil
        JournalRefresh()
    end })
    back:SetPoint("TOPLEFT", 18, -14)
    local headerIcon = JournalIconTexture(header, j.icon or pack.icon, 42, nil, j.iconWide == true or pack.iconWide == true)
    headerIcon:SetPoint("TOPLEFT", 148, -10)
    local title = W.FS(header, "displaySemi", 21, C.text, pack.name or j.name or "Instance")
    title:SetPoint("TOPLEFT", 202, -9)
    title:SetWidth(width - 202 - 214)
    title:SetWordWrap(false)
    local bits = { j.kind == "raid" and "Raid" or "Dungeon" }
    if j.kind == "raid" and j.size then bits[#bits + 1] = tostring(j.size) .. "-player" end
    if j.level then bits[#bits + 1] = "Level " .. tostring(j.level) end
    if j.location then bits[#bits + 1] = j.location end
    local meta = W.FS(header, "bodySemi", 10.5, C.accent, table.concat(bits, "  \194\183  "))
    meta:SetPoint("TOPLEFT", 202, -37)
    meta:SetWidth(width - 202 - 200)
    meta:SetWordWrap(true)
    local countFS = W.FS(header, "body", 10.5, C.faint, tostring(totalBosses) .. " bosses  \194\183  " .. tostring(totalLoot) .. " drops  \194\183  " .. tostring(questCount) .. " quests")
    countFS:SetPoint("TOPRIGHT", -18, -16)
    countFS:SetJustifyH("RIGHT")
    local lockText = JournalLockoutText(pack, j)
    if lockText then
        local lf = W.FS(header, "bodySemi", 10, C.gold, lockText)
        lf:SetPoint("TOPRIGHT", -18, -34)
        lf:SetJustifyH("RIGHT")
    end
    local tabs = {
        { key = "overview", label = "Overview", w = 98 },
        { key = "bosses", label = "Bosses", w = 92 },
        { key = "loot", label = "Loot (" .. tostring(totalLoot) .. ")", w = 112 },
        { key = "quests", label = "Quests (" .. tostring(questCount) .. ")", w = 122 },
        { key = "wishlist", label = "Wishlist (" .. tostring(wishCount) .. ")", w = 116 },
    }
    local tx = 18
    for _, t in ipairs(tabs) do
        local key = t.key
        local btn = W.Button(header, t.label, { primary = tab == key, height = 30, width = t.w, fontSize = 12, onClick = function()
            info.journal = { pack = pack.key, tab = key }
            JournalRefresh()
        end })
        btn:SetPoint("TOPLEFT", tx, -84)
        tx = tx + t.w + 8
    end
    y = y + 124 + 12
    if tab == "bosses" then
        return RenderJournalBossTab(page, y, width, pack, j, state)
    elseif tab == "loot" then
        return RenderJournalLootTab(page, y, width, pack, j, state)
    elseif tab == "quests" then
        return RenderJournalQuestsTab(page, y, width, pack, j, state)
    elseif tab == "wishlist" then
        return RenderJournalWishlistTab(page, y, width, pack, j, state)
    end
    return RenderJournalOverview(page, y, width, pack, j)
end

local function RenderJournal(page, width)
    width = width or 800
    local J = WA.JournalData or {}
    local state = info.journal
    if type(state) == "table" and state.pack then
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

-- Loot browser ----------------------------------------------------------------
local function JournalTierSetTooltip(row, set)
    if not row or not set then return end
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.ClearLines then GameTooltip:ClearLines() end
        local col = JournalQualityColor(4)
        GameTooltip:AddLine(tostring(set.name or "Tier set"), col[1], col[2], col[3], true)
        GameTooltip:AddLine(tostring(set.class or "") .. "  \194\183  " .. tostring(set.role or ""), 0.62, 0.70, 0.80, true)
        GameTooltip:AddLine("Set pieces", 0.95, 0.97, 1)
        for _, p in ipairs(set.pieces or {}) do
            local pc = JournalQualityColor(p[4])
            GameTooltip:AddLine("  " .. tostring(p[2] or "Item") .. (p[3] and ("  \194\183  " .. tostring(p[3])) or ""), pc[1], pc[2], pc[3], true)
        end
        if #(set.crafted or {}) > 0 then
            GameTooltip:AddLine("Crafted alternatives", 0.95, 0.97, 1)
            for _, p in ipairs(set.crafted) do
                local pc = JournalQualityColor(p[4])
                GameTooltip:AddLine("  " .. tostring(p[2] or "Item") .. (p[3] and ("  \194\183  " .. tostring(p[3])) or ""), pc[1], pc[2], pc[3], true)
            end
        end
        GameTooltip:AddLine("Click to view the set pieces.", 0.62, 0.70, 0.80, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function LootBrowserSetQuality(set, filter)
    if filter == "all" then return true end
    for _, p in ipairs(set.pieces or {}) do if JournalLootPasses(p, filter) then return true end end
    for _, p in ipairs(set.crafted or {}) do if JournalLootPasses(p, filter) then return true end end
    return false
end

local function LootBrowserSetHit(set, matches, query)
    if query == "" then return true end
    if matches(set.name) or matches(set.class) or matches(set.role) then return true end
    for _, p in ipairs(set.pieces or {}) do if matches(p[2]) then return true end end
    for _, p in ipairs(set.crafted or {}) do if matches(p[2]) then return true end end
    return false
end

local function LootBrowserTierSetBis(bisAPI, set)
    if not bisAPI then return false, 0 end
    local picks, missing = 0, 0
    for _, p in ipairs(set.pieces or {}) do
        local id = p and p[1]
        if id and bisAPI:PickInfo(id) then
            picks = picks + 1
            if not bisAPI:IsOwned(id) then missing = missing + 1 end
        end
    end
    return picks > 0, missing
end

local function LootBrowserDrawItemRow(card, width, e, onClick)
    local row = CreateFrame("Button", nil, card)
    row:SetSize(width, 30)
    row:EnableMouse(true)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    bg:SetTexture(M.white)
    W.SetColor(bg, C.white, 0.0)
    JournalItemIcon(row, e.row[1], 14)
    local id = e.row[1]
    local chanceText = e.chanceText or ""
    local chanceW = 52
    local tagText = e.tag or ""
    local labelText = e.bisSlot and ("Wishlist: " .. (e.name or "Item")) or (e.name or "Item")
    local nameW = width - 24 - chanceW - 6
    local fs = W.FS(row, "body", 11.5, e.bisSlot and C.gold or JournalQualityColor(e.row[4]),
        JournalFit(labelText, math.max(6, math.floor(nameW / 6.0))))
    fs:SetPoint("TOPLEFT", 20, -3)
    fs:SetWidth(math.max(20, nameW))
    fs:SetWordWrap(false)
    row.label = fs
    if chanceText ~= "" then
        local ch = W.FS(row, "bodySemi", 10, C.dim, chanceText)
        ch:SetPoint("TOPRIGHT", -2, -3)
        ch:SetWidth(chanceW - 2)
        ch:SetJustifyH("RIGHT")
        local chance = tonumber(e.row[6])
        if chance and chance > 0 then
            local track = row:CreateTexture(nil, "ARTWORK")
            track:SetTexture(M.white)
            track:SetSize(44, 3)
            track:SetPoint("TOPRIGHT", -2, -19)
            W.SetColor(track, C.white, 0.12)
            local fill = row:CreateTexture(nil, "ARTWORK")
            fill:SetTexture(M.white)
            fill:SetHeight(3)
            fill:SetWidth(math.max(2, 44 * math.min(100, chance) / 100))
            fill:SetPoint("LEFT", track, "LEFT", 0, 0)
            W.SetColor(fill, C.accent, 0.9)
        end
    end
    local catalog = WA.Catalog
    local info = catalog and catalog.Info(id) or nil
    local bits = {}
    local slotText = info and info.slotText
    if (not slotText or slotText == "") and catalog and catalog.SlotText then slotText = catalog.SlotText(id) end
    if slotText and slotText ~= "" then bits[#bits + 1] = slotText end
    if info then
        if info.itemLevel and info.itemLevel > 0 then bits[#bits + 1] = "iLvl " .. tostring(info.itemLevel) end
        if info.requiredLevel and info.requiredLevel > 0 then bits[#bits + 1] = "Level " .. tostring(info.requiredLevel) end
    end
    bits[#bits + 1] = tostring(e.source or "")
    local line2 = table.concat(bits, "  \194\183  ")
    local line2W = width - 24 - (tagText ~= "" and 68 or 4)
    local src = W.FS(row, "body", 9, C.faint, JournalFit(line2, math.max(8, math.floor(line2W / 5.2))))
    src:SetPoint("TOPLEFT", 20, -16)
    src:SetWidth(math.max(20, line2W))
    src:SetWordWrap(false)
    if tagText ~= "" then
        local tg = W.FS(row, "bodySemi", 10, e.tagColor or C.green, tagText)
        tg:SetPoint("TOPRIGHT", -2, -16)
        tg:SetWidth(64)
        tg:SetJustifyH("RIGHT")
        tg:SetWordWrap(false)
    end
    row:SetScript("OnEnter", function() W.SetColor(bg, C.white, 0.07) end)
    row:SetScript("OnLeave", function() W.SetColor(bg, C.white, 0.0) end)
    JournalItemTooltip(row, e.row, e.bossName)
    if onClick then
        row:SetScript("OnClick", function() onClick() end)
    end
    return row
end

local function RenderLootBrowser(page, width)
    local y = 2
    local J = WA.JournalData or {}
    local b = LootBrowserState()
    local packs, totalLoot, uniqueItems = {}, 0, 0
    local seen = {}
    for _, pack in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
        local j = J[pack.key]
        if j then
            packs[#packs + 1] = pack
            for _, boss in ipairs(j.bosses or {}) do
                for _, row in ipairs(boss.loot or {}) do
                    totalLoot = totalLoot + 1
                    local id = row[1]
                    if id and not seen[id] then seen[id] = true; uniqueItems = uniqueItems + 1 end
                end
            end
        end
    end
    local tierSets = WA.JournalTierSets or {}
    local bisAPI = b.bis == true and WA.BiS or nil
    y = Heading(page, y, "Loot Browser", "Every drop in one catalog", tostring(#packs) .. " instances, " .. tostring(totalLoot) .. " item rows, " .. tostring(uniqueItems) .. " unique items and " .. tostring(#tierSets) .. " raid tier sets. Search everything, filter Wishlist picks, turn on Upgrades to see items with a higher item level than your worn gear, browse an instance source, or open an item set to see its pieces. Use Loot Finder for slot, armor and stat filters.", width)
    local searchCard = Card(page, y, 122, M.card, width)
    local hint = W.FS(searchCard, "body", 12, C.faint, "Search items, bosses, instances or item IDs...")
    local box = RenderJournalHomeSearch(searchCard, width, b, hint, LootBrowserRefresh)
    local function commitDraft()
        b.query = box:GetText() or ""
        b.queryDraft = b.query
    end
    local fx = 18
    local function filterButton(label, selected, w, onClick)
        local btn = W.Button(searchCard, label, { primary = selected, height = 28, width = w, fontSize = 11.5, onClick = function()
            commitDraft()
            onClick()
            LootBrowserRefresh()
        end })
        btn:SetPoint("TOPLEFT", fx, -50)
        fx = fx + w + 6
    end
    filterButton("All", b.kind == "all", 56, function() b.kind = "all" end)
    filterButton("Dungeons", b.kind == "dungeon", 86, function() b.kind = "dungeon" end)
    filterButton("Raids", b.kind == "raid", 68, function() b.kind = "raid" end)
    filterButton("Item sets", b.kind == "tier", 88, function() b.kind = "tier" end)
    filterButton("Wishlist", b.bis == true, 80, function() b.bis = not b.bis end)
    if WA.Catalog then
        filterButton("Upgrades", b.upgrades == true, 84, function() b.upgrades = not b.upgrades end)
    end
    fx = 18
    local function qualityButton(label, key, w)
        local btn = W.Button(searchCard, label, { primary = (b.quality == key) or (key == "all" and b.quality == "all"), height = 26, width = w, fontSize = 11, onClick = function()
            commitDraft()
            b.quality = key
            b.setIndex = nil
            LootBrowserRefresh()
        end })
        btn:SetPoint("TOPLEFT", fx, -84)
        fx = fx + w + 6
    end
    qualityButton("All qualities", "all", 98)
    qualityButton("Epic", "epic", 60)
    qualityButton("Rare", "rare", 60)
    qualityButton("Uncommon", "uncommon", 88)
    qualityButton("Other", "other", 62)
    y = y + 122 + 12

    local query = tostring(b.query or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local qlow = query:lower()
    local qnorm = JournalNorm(query)
    local numeric = qlow:match("^%d+$") ~= nil
    local function matches(text)
        if type(text) ~= "string" or text == "" then return false end
        if text:lower():find(qlow, 1, true) then return true end
        if #qnorm >= 3 and JournalNorm(text):find(qnorm, 1, true) then return true end
        return false
    end

    if b.kind == "tier" and not b.upgrades then
        local list = {}
        for si, set in ipairs(tierSets) do
            local hasPick, missing = LootBrowserTierSetBis(bisAPI, set)
            if LootBrowserSetQuality(set, b.quality) and LootBrowserSetHit(set, matches, query)
                and (not b.bis or hasPick) then
                list[#list + 1] = { set = set, index = si, missing = missing }
            end
        end
        if b.bis then
            table.sort(list, function(a, b)
                local am, bm = a.missing or 0, b.missing or 0
                if am ~= bm then return am > bm end
                return tostring(a.set.name or "") < tostring(b.set.name or "")
            end)
        end
        if #list == 0 then
            y = Info(page, y, b.bis and "No tier sets with wishlist picks match this search or quality filter. Clear the filters or choose another quality." or "No tier sets match this search or quality filter. Clear the filters or choose another quality.", width)
        else
            local rows = math.ceil(#list / 2)
            local cardH = 36 + rows * 24 + 8
            local card = Card(page, y, cardH, M.card, width)
            local hd = W.FS(card, "bodySemi", 9.5, C.accent, "TIER SETS (" .. tostring(#list) .. ")")
            hd:SetPoint("TOPLEFT", 18, -12)
            local sub = W.FS(card, "body", 10.5, C.dim, "Click a set to view its pieces and crafted alternatives")
            sub:SetPoint("TOPRIGHT", -18, -12)
            sub:SetJustifyH("RIGHT")
            local innerW = width - 36
            local gap = 14
            local colW = math.floor((innerW - gap) / 2)
            for i, item in ipairs(list) do
                local col, r
                if i <= rows then col, r = 0, i - 1 else col, r = 1, i - rows - 1 end
                local set = item.set
                local label = tostring(set.name or "Tier set") .. "  \194\183  " .. tostring(set.class or "") .. "  \194\183  " .. tostring(set.role or "")
                local setIcon = set.pieces and set.pieces[1] and U.ItemIcon(set.pieces[1][1]) or FALLBACK_ICON
                local row = JournalButtonRow(card, label, colW, {
                    height = 22, size = 11, padLeft = 4, padRight = 4, color = C.gold,
                    icon = setIcon, iconSize = 14,
                    selected = (b.setIndex == item.index),
                    onClick = function()
                        local st = LootBrowserState()
                        if st.setIndex == item.index then st.setIndex = nil else st.setIndex = item.index end
                        LootBrowserRefresh()
                    end,
                })
                row:SetPoint("TOPLEFT", 18 + col * (colW + gap), -(36 + r * 24))
                JournalTierSetTooltip(row, set)
            end
            y = y + cardH + 10
            local selected = b.setIndex and tierSets[b.setIndex] or nil
            if selected then
                local innerW = width - 36
                local gap = 14
                local colW = math.floor((innerW - gap) / 2)
                local pieceCount = math.max(#(selected.pieces or {}), #(selected.crafted or {}))
                local setH = 92 + pieceCount * 22 + 10
                local setCard = Card(page, y, setH, M.cardSoft, width)
                local kicker = W.FS(setCard, "bodySemi", 9.5, C.accent, "SET PIECES")
                kicker:SetPoint("TOPLEFT", 18, -12)
                local nm = W.FS(setCard, "displaySemi", 16, C.gold, selected.name or "Tier set")
                nm:SetPoint("TOPLEFT", 18, -28)
                local meta = W.FS(setCard, "bodySemi", 10.5, C.accent, tostring(selected.class or "") .. "  \194\183  " .. tostring(selected.role or ""))
                meta:SetPoint("TOPLEFT", 18, -52)
                local function pieceColumn(title, items, col)
                    local x = 18 + col * (colW + gap)
                    local h = W.FS(setCard, "bodySemi", 9.5, C.dim, title .. " (" .. tostring(#items) .. ")")
                    h:SetPoint("TOPLEFT", x, -74)
                    for i, item in ipairs(items) do
                        local row = CreateFrame("Frame", nil, setCard)
                        row:SetSize(colW, 20)
                        row:SetPoint("TOPLEFT", x, -(92 + (i - 1) * 22))
                        JournalItemIcon(row, item[1], 14)
                        local text = tostring(item[2] or "Item") .. (item[3] and ("  \194\183  " .. tostring(item[3])) or "")
                        local fs = W.FS(row, "body", 11.5, JournalQualityColor(item[4]), JournalFit(text, math.max(8, math.floor((colW - 22) / 6.0))))
                        fs:SetPoint("LEFT", 20, 0)
                        fs:SetWidth(colW - 20)
                        fs:SetWordWrap(false)
                        JournalItemTooltip(row, item)
                    end
                end
                pieceColumn("Set pieces", selected.pieces or {}, 0)
                pieceColumn("Crafted alternatives", selected.crafted or {}, 1)
                y = y + setH + 10
            end
        end
        return y
    end

    local activeSearch = query ~= "" or b.quality ~= "all" or b.bis == true or b.upgrades == true
    if not activeSearch then
        local list = {}
        for _, pack in ipairs(packs) do
            local j = J[pack.key]
            if j and (b.kind == "all" or (b.kind == "raid" and j.kind == "raid") or (b.kind == "dungeon" and j.kind ~= "raid")) then
                list[#list + 1] = { pack = pack, j = j }
            end
        end
        table.sort(list, function(a, bb)
            local ar, br = a.j.kind == "raid", bb.j.kind == "raid"
            if ar ~= br then return ar end
            return tostring(a.pack.name or "") < tostring(bb.pack.name or "")
        end)
        if #list == 0 then
            return Info(page, y, "No instances match this filter.", width)
        end
        local rows = math.ceil(#list / 2)
        local cardH = 36 + rows * 24 + 8
        local card = Card(page, y, cardH, M.card, width)
        local hd = W.FS(card, "bodySemi", 9.5, C.accent, "SOURCES (" .. tostring(#list) .. ")")
        hd:SetPoint("TOPLEFT", 18, -12)
        local sub = W.FS(card, "body", 10.5, C.dim, "Open an instance's loot list in the Boss Journal")
        sub:SetPoint("TOPRIGHT", -18, -12)
        sub:SetJustifyH("RIGHT")
        local innerW = width - 36
        local gap = 14
        local colW = math.floor((innerW - gap) / 2)
        for i, entry in ipairs(list) do
            local col, r
            if i <= rows then col, r = 0, i - 1 else col, r = 1, i - rows - 1 end
            local pack, j = entry.pack, entry.j
            local _, _, drops = JournalPackCounts(j)
            local bits = { j.kind == "raid" and "Raid" or "Dungeon" }
            if j.level then bits[#bits + 1] = "Level " .. tostring(j.level) end
            bits[#bits + 1] = tostring(drops) .. " drops"
            local label = tostring(pack.name or j.name or "Instance") .. "  \194\183  " .. table.concat(bits, "  \194\183  ")
            local row = JournalButtonRow(card, label, colW, {
                height = 22, size = 11, padLeft = 4, padRight = 4, color = C.text,
                icon = j.icon or pack.icon, iconWide = j.iconWide == true or pack.iconWide == true, iconSize = 16,
                onClick = function() JournalOpen(pack.key, "loot") end,
            })
            row:SetPoint("TOPLEFT", 18 + col * (colW + gap), -(36 + r * 24))
        end
        y = y + cardH + 10
        y = Info(page, y, "Type a name, boss, instance or item ID to search all sources. Quality filters build a list without text. Drop chances marked with ~ are estimates from community loot data.", width)
        return y
    end

    if b.bis and not bisAPI then
        return Info(page, y, "The BiS Module is not loaded.", width)
    end
    if b.upgrades and not WA.Catalog then
        return Info(page, y, "The item catalog is not loaded, so upgrades are not available. Clear the Upgrades filter or reload the interface.", width)
    end
    if bisAPI and not bisAPI:ActiveSpec() then
        return Info(page, y, "No BiS list is available for this character.", width)
    end
    local entries = {}
    local seenBis = {}
    for _, pack in ipairs(packs) do
        local j = J[pack.key]
        if j and (b.kind == "all" or (b.kind == "tier" and b.upgrades) or (b.kind == "raid" and j.kind == "raid") or (b.kind == "dungeon" and j.kind ~= "raid")) then
            for bi, boss in ipairs(j.bosses or {}) do
                local bossName = boss.name or "Boss"
                local hitBoss = query ~= "" and (matches(bossName) or matches(pack.name) or matches(j.name))
                for _, row in ipairs(boss.loot or {}) do
                    if JournalLootPasses(row, b.quality) then
                        local hit = false
                        if query == "" then hit = true
                        elseif hitBoss or matches(row[2]) or matches(pack.name) then hit = true
                        elseif numeric and (tostring(row[1]) == qlow or tostring(row[1]):find(qlow, 1, true) ~= nil) then hit = true end
                        local bisPick = WA.BiS and WA.BiS:PickInfo(row[1]) or nil
                        if (not b.bis or bisPick) and hit then
                            local gain
                            if b.upgrades and WA.Catalog then gain = WA.Catalog.Upgrade(row[1]) end
                            local gainOk = not b.upgrades or (type(gain) == "number" and gain >= 1)
                            if gainOk and #entries < 4500 then
                                local key = tonumber(row[1]) or row[1]
                                local dup = false
                                if (b.bis or b.upgrades) and seenBis[key] then dup = true end
                                if not dup then
                                    if b.bis or b.upgrades then seenBis[key] = true end
                                    entries[#entries + 1] = {
                                        kind = "item", name = row[2] or ("Item " .. tostring(row[1])),
                                        source = tostring(pack.name or "") .. " \194\183 " .. tostring(bossName),
                                        quality = tonumber(row[4]) or 1, row = row, packKey = pack.key,
                                        bossIndex = bi, bossName = bossName,
                                        chanceText = row[6] and tostring(JournalChance(row[6], row[8]) or "") or "",
                                        bisSlot = bisPick and bisPick.slot or nil,
                                        bisOwned = bisPick and bisAPI and bisAPI:IsOwned(row[1]) or nil,
                                        gain = gain,
                                        tag = b.upgrades and type(gain) == "number" and ("+" .. tostring(gain) .. " iLvl") or nil,
                                        tagColor = C.green,
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if b.kind == "all" and not b.upgrades then
        for si, set in ipairs(tierSets) do
            local hasPick, missing = LootBrowserTierSetBis(bisAPI, set)
            if LootBrowserSetQuality(set, b.quality) and LootBrowserSetHit(set, matches, query)
                and (not b.bis or hasPick) then
                entries[#entries + 1] = {
                    kind = "tierset", name = set.name or "Tier set",
                    source = "Tier set \194\183 " .. tostring(set.class or "") .. " \194\183 " .. tostring(set.role or ""),
                    quality = 4, set = set, setIndex = si, chanceText = "Set",
                    bisOwned = b.bis and missing == 0 or nil,
                }
            end
        end
    end
    table.sort(entries, function(a, bb)
        if b.upgrades then
            local ag, bg = tonumber(a.gain) or 0, tonumber(bb.gain) or 0
            if ag ~= bg then return ag > bg end
        end
        if b.bis then
            local ao, bo = a.bisOwned == true, bb.bisOwned == true
            if ao ~= bo then return not ao end
            local as = (a.bisSlot and bisAPI and bisAPI:SlotOrder(a.bisSlot)) or 999
            local bs = (bb.bisSlot and bisAPI and bisAPI:SlotOrder(bb.bisSlot)) or 999
            if as ~= bs then return as < bs end
        end
        if a.quality ~= bb.quality then return a.quality > bb.quality end
        local an, bn = tostring(a.name or ""), tostring(bb.name or "")
        if an ~= bn then return an < bn end
        return tostring(a.source or "") < tostring(bb.source or "")
    end)
    local total = #entries
    if total == 0 then
        if b.upgrades then
            return Info(page, y, "No upgrades over your worn gear match this search or filter. Clear a filter or raise the quality.", width)
        end
        if b.bis then
            return Info(page, y, "No wishlist picks match this search or filter. Open the BiS Manager to choose picks, or clear the search, kind and quality filters.", width)
        end
        return Info(page, y, "No items or item sets match \"" .. query .. "\". Try another word, quality or group filter.", width)
    end
    local showN = math.min(total, 160)
    local rows = math.ceil(showN / 2)
    local cardH = 42 + rows * 32
    local card = Card(page, y, cardH, M.card, width)
    local groupName = b.upgrades and "UPGRADES" or (b.bis and "WISHLIST" or (b.kind == "dungeon" and "DUNGEONS" or (b.kind == "raid" and "RAIDS" or (b.kind == "tier" and "ITEM SETS" or "ALL GROUPS"))))
    local hd = W.FS(card, "bodySemi", 9.5, C.accent, "RESULTS (" .. tostring(total) .. ")  \194\183  " .. groupName)
    hd:SetPoint("TOPLEFT", 18, -12)
    local ownedCount, pickCount = 0, 0
    if b.bis then
        for i = 1, total do
            if entries[i].kind == "item" then
                pickCount = pickCount + 1
                if entries[i].bisOwned then ownedCount = ownedCount + 1 end
            end
        end
    end
    local subText
    if b.upgrades then
        subText = "Upgrades at level " .. tostring(WA.Catalog and WA.Catalog.Level() or 60) .. "  \194\183  Best item level gain first"
        if total > showN then subText = subText .. "  \194\183  showing " .. tostring(showN) end
    elseif total > showN then
        subText = "Showing the first " .. tostring(showN)
        if b.bis then subText = subText .. "  \194\183  " .. tostring(pickCount - ownedCount) .. " missing picks" end
    elseif b.bis then
        subText = "Wishlist picks  \194\183  " .. tostring(ownedCount) .. " owned, " .. tostring(pickCount - ownedCount) .. " missing"
    else
        subText = b.quality == "all" and "Best quality first" or ("Quality: " .. JournalLootFilterName(b.quality))
    end
    local sub = W.FS(card, "body", 10.5, C.dim, subText)
    sub:SetPoint("TOPRIGHT", -18, -12)
    sub:SetJustifyH("RIGHT")
    local innerW = width - 36
    local gap = 14
    local colW = math.floor((innerW - gap) / 2)
    for i = 1, showN do
        local e = entries[i]
        local col, r
        if i <= rows then col, r = 0, i - 1 else col, r = 1, i - rows - 1 end
        local row
        if e.kind == "tierset" then
            local setIcon = e.set.pieces and e.set.pieces[1] and U.ItemIcon(e.set.pieces[1][1]) or FALLBACK_ICON
            row = JournalButtonRow(card, e.name .. "  \194\183  " .. tostring(e.set.class or "") .. "  \194\183  " .. tostring(e.set.role or ""), colW, {
                height = 28, size = 11, padLeft = 4, padRight = 4, color = C.gold,
                icon = setIcon, iconSize = 14,
                onClick = function()
                    local st = LootBrowserState()
                    st.kind = "tier"; st.query = ""; st.queryDraft = ""; st.quality = "all"; st.setIndex = e.setIndex
                    LootBrowserRefresh()
                end,
            })
            JournalTierSetTooltip(row, e.set)
        else
            row = LootBrowserDrawItemRow(card, colW, e, function()
                JournalOpen(e.packKey, "bosses", { boss = e.bossIndex })
            end)
        end
        row:SetPoint("TOPLEFT", 18 + col * (colW + gap), -(36 + r * 32))
    end
    y = y + cardH + 10
    if total > showN then
        y = Info(page, y, "Showing the first " .. tostring(showN) .. " of " .. tostring(total) .. " results. Add more text or pick a quality to narrow the list.", width)
    else
        y = Info(page, y, "Click an item to open its source boss in the Boss Journal. Click an item set to view its pieces.", width)
    end
    return y
end

-- Loot Finder ---------------------------------------------------------------
local FINDER_SLOTS = {
    ["Head"] = true, ["Neck"] = true, ["Shoulder"] = true, ["Back"] = true, ["Chest"] = true,
    ["Wrist"] = true, ["Hands"] = true, ["Waist"] = true, ["Legs"] = true, ["Feet"] = true,
    ["Finger"] = true, ["Trinket"] = true, ["One-Hand"] = true, ["Main Hand"] = true,
    ["Two-Hand"] = true, ["Off Hand"] = true, ["Shield"] = true, ["Held In Off-hand"] = true,
    ["Ranged"] = true, ["Relic"] = true, ["Thrown"] = true,
}
local FINDER_WEAPON_SLOTS = {
    ["One-Hand"] = true, ["Main Hand"] = true, ["Two-Hand"] = true, ["Off Hand"] = true,
    ["Shield"] = true, ["Held In Off-hand"] = true, ["Ranged"] = true, ["Relic"] = true, ["Thrown"] = true,
}
local FINDER_INV_SLOT = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs",
    [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Finger", [12] = "Trinket",
    [13] = "One-Hand", [14] = "Off Hand", [15] = "Ranged", [16] = "Back", [17] = "Two-Hand",
    [20] = "Chest", [21] = "Main Hand", [22] = "Off Hand", [23] = "Held In Off-hand",
    [25] = "Thrown", [26] = "Ranged", [27] = "Relic",
}
local LOOT_FINDER_GROUPS = {
    { key = "slot", kind = "slot", title = "Slot", all = false, hint = "Lists loot that fits any picked slot.", picks = {
        { key = "head", label = "Head", slots = { Head = true } },
        { key = "neck", label = "Neck", slots = { Neck = true } },
        { key = "shoulder", label = "Shoulder", slots = { Shoulder = true } },
        { key = "back", label = "Cloak", slots = { Back = true } },
        { key = "chest", label = "Chest", slots = { Chest = true } },
        { key = "wrist", label = "Wrist", slots = { Wrist = true } },
        { key = "hands", label = "Hands", slots = { Hands = true } },
        { key = "waist", label = "Waist", slots = { Waist = true } },
        { key = "legs", label = "Legs", slots = { Legs = true } },
        { key = "feet", label = "Feet", slots = { Feet = true } },
        { key = "finger", label = "Finger", slots = { Finger = true } },
        { key = "trinket", label = "Trinket", slots = { Trinket = true } },
        { key = "onehand", label = "One-Hand", slots = { ["One-Hand"] = true, ["Main Hand"] = true } },
        { key = "twohand", label = "Two-Hand", slots = { ["Two-Hand"] = true } },
        { key = "offhand", label = "Off Hand / Shield", slots = { ["Off Hand"] = true, ["Shield"] = true, ["Held In Off-hand"] = true } },
        { key = "ranged", label = "Ranged / Relic", slots = { Ranged = true, Relic = true, Thrown = true } },
    } },
    { key = "armor", kind = "armor", title = "Armor", all = false, hint = "Lists armor that fits any picked type. Items without an armor type are included; weapons are left out.", picks = {
        { key = "cloth", label = "Cloth", armor = "Cloth" },
        { key = "leather", label = "Leather", armor = "Leather" },
        { key = "mail", label = "Mail", armor = "Mail" },
        { key = "plate", label = "Plate", armor = "Plate" },
    } },
    { key = "stats", kind = "stat", title = "Stats", all = true, hint = "Lists loot that has every picked stat.", picks = {
        { key = "strength", label = "Strength", stats = { [4] = true } },
        { key = "agility", label = "Agility", stats = { [3] = true } },
        { key = "stamina", label = "Stamina", stats = { [7] = true } },
        { key = "intellect", label = "Intellect", stats = { [5] = true } },
        { key = "spirit", label = "Spirit", stats = { [6] = true } },
        { key = "attack", label = "Attack Power", stats = { [38] = true, [39] = true } },
        { key = "spell", label = "Spell Power", stats = { [45] = true, [42] = true, [85] = true, [86] = true, [87] = true, [88] = true, [89] = true } },
        { key = "healing", label = "Healing", stats = { [41] = true, [45] = true } },
        { key = "crit", label = "Crit", stats = { [32] = true } },
        { key = "hit", label = "Hit", stats = { [31] = true } },
        { key = "mana", label = "Mana per 5", stats = { [43] = true } },
        { key = "defense", label = "Defense", stats = { [12] = true } },
    } },
    { key = "resist", kind = "stat", title = "Resistances", all = true, hint = "Lists loot that has every picked resistance.", picks = {
        { key = "fire", label = "Fire", stats = { [51] = true } },
        { key = "frost", label = "Frost", stats = { [52] = true } },
        { key = "nature", label = "Nature", stats = { [55] = true } },
        { key = "shadow", label = "Shadow", stats = { [54] = true } },
        { key = "arcane", label = "Arcane", stats = { [56] = true } },
    } },
}

local function LootFinderState()
    local s = info.lootFinder
    if type(s) ~= "table" then s = { picked = {} }; info.lootFinder = s end
    if type(s.picked) ~= "table" then s.picked = {} end
    s.upgrades = s.upgrades == true
    s.wished = s.wished == true
    return s
end

local function LootFinderSlot(row)
    local text = type(row[3]) == "string" and row[3] or ""
    local first, second = text:match("^%s*([^,]+)%s*,%s*(.-)$")
    if not first then first, second = text, "" end
    first = tostring(first or ""):match("^%s*(.-)%s*$")
    second = tostring(second or ""):match("^%s*(.-)%s*$")
    if FINDER_SLOTS[first] then return first, second end
    local stats = WA.ItemStats and WA.ItemStats[tonumber(row[1]) or -1]
    if stats then
        local mapped = FINDER_INV_SLOT[tonumber(stats[1]) or -1]
        if mapped then return mapped, "" end
    end
    return nil, ""
end

local function LootFinderGroupFits(chosen, group, slot, armor, stats)
    if type(chosen) ~= "table" then return true end
    local any = false
    for _, pick in ipairs(group.picks) do
        if chosen[pick.key] then
            any = true
            local fit = false
            if group.kind == "slot" then
                fit = slot ~= nil and pick.slots[slot] == true
            elseif group.kind == "armor" then
                fit = slot ~= nil and not FINDER_WEAPON_SLOTS[slot] and (armor == "" or armor == pick.armor)
            elseif stats then
                fit = true
                for statID in pairs(pick.stats) do
                    local has = false
                    for i = 2, #stats do
                        if stats[i] == statID then has = true; break end
                    end
                    if not has then fit = false; break end
                end
            end
            if group.all then
                if not fit then return false end
            elseif fit then
                return true
            end
        end
    end
    if not any then return true end
    return group.all == true
end

local function LootFinderFitsAll(picked, slot, armor, stats)
    for _, group in ipairs(LOOT_FINDER_GROUPS) do
        if not LootFinderGroupFits(picked[group.key], group, slot, armor, stats) then return false end
    end
    return true
end

local function RenderLootFinder(page, width)
    width = width or 800
    local y = 2
    local J = WA.JournalData or {}
    local s = LootFinderState()
    local activePicks = 0
    for _, group in ipairs(LOOT_FINDER_GROUPS) do
        local chosen = s.picked[group.key]
        if type(chosen) == "table" then
            for _, on in pairs(chosen) do if on then activePicks = activePicks + 1 end end
        end
    end
    y = Heading(page, y, "Loot Finder", "Find loot by slot, armor type or stats",
        "Pick any filters, then see every boss, trash and chest drop that fits across all dungeons and raids. Slot and armor picks match any selected choice; stat and resistance picks match items that have every selected stat. Wishlist picks come first. Turn on Only upgrades to see items with a higher item level than your worn gear, or Wish listed to see your BiS Manager picks. Click a result to open its source boss in the Boss Journal.", width)
    local catalog = WA.Catalog
    local useUpgrades = s.upgrades == true
    local useWished = s.wished == true
    if catalog then
        local levelCard = Card(page, y, 80, M.cardSoft, width)
        local lk = W.FS(levelCard, "bodySemi", 9.5, C.accent, "FOR YOU")
        lk:SetPoint("TOPLEFT", 18, -12)
        local classToken = catalog.PlayerClass()
        local armor = catalog.ArmorForClass(classToken)
        local text = "Every drop is checked against your class"
            .. (armor and (" (" .. armor .. " armor)") or "")
            .. " at level " .. tostring(catalog.Level())
            .. ". Turn on Only upgrades to list items with a higher item level than what you wear, or Wish listed to see your BiS Manager picks."
        local desc = W.FS(levelCard, "body", 11, C.dim, text)
        desc:SetPoint("TOPLEFT", 18, -28)
        desc:SetWidth(width - 36 - 200)
        desc:SetWordWrap(true)
        desc:SetJustifyH("LEFT")
        local upBtn = W.Button(levelCard, useUpgrades and "Only upgrades: on" or "Only upgrades", {
            height = 28, width = 168, fontSize = 11.5, primary = useUpgrades,
            onClick = function()
                local st = LootFinderState()
                st.upgrades = not st.upgrades
                if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
            end,
        })
        upBtn:SetPoint("TOPRIGHT", -18, -12)
        local wishBtn = W.Button(levelCard, useWished and "Wish listed: on" or "Wish listed", {
            height = 28, width = 168, fontSize = 11.5, primary = useWished,
            onClick = function()
                local st = LootFinderState()
                st.wished = not st.wished
                if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
            end,
        })
        wishBtn:SetPoint("TOPRIGHT", -18, -44)
        y = y + 80 + 10
    end
    if activePicks > 0 or useUpgrades or useWished then
        local clear = W.Button(page, "Clear filters", { height = 28, width = 108, fontSize = 11.5, onClick = function()
            local st = LootFinderState()
            st.picked = {}
            st.upgrades = false
            st.wished = false
            if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
        end })
        clear:SetPoint("TOPRIGHT", -2, -2)
    end
    local innerW = width - 36
    for _, group in ipairs(LOOT_FINDER_GROUPS) do
        local chosen = s.picked[group.key]
        if type(chosen) ~= "table" then chosen = {} end
        local chipH, gapX, gapY = 26, 6, 6
        local widths, rows, x = {}, 1, 0
        for i, pick in ipairs(group.picks) do
            local w = math.max(48, math.min(180, math.floor(#(pick.label or pick.key) * 6.6 + 22)))
            widths[i] = w
            if x > 0 and x + w > innerW then rows = rows + 1; x = 0 end
            x = x + w + gapX
        end
        local cardH = 34 + rows * (chipH + gapY) + 8
        local card = Card(page, y, cardH, M.card, width)
        local title = W.FS(card, "bodySemi", 11.5, C.text, group.title)
        title:SetPoint("TOPLEFT", 18, -12)
        local hint = W.FS(card, "body", 10.5, C.faint, group.hint or "")
        hint:SetPoint("TOPRIGHT", -18, -12)
        hint:SetJustifyH("RIGHT")
        local cx, row = 18, 0
        for i, pick in ipairs(group.picks) do
            local w = widths[i]
            if cx > 18 and cx + w > 18 + innerW then cx = 18; row = row + 1 end
            local groupKey, pickKey = group.key, pick.key
            local on = chosen[pickKey] == true
            local btn = W.Button(card, pick.label or pick.key, {
                height = chipH, width = w, fontSize = 11, primary = on,
                onClick = function()
                    local st = LootFinderState()
                    local byGroup = st.picked[groupKey]
                    if type(byGroup) ~= "table" then byGroup = {}; st.picked[groupKey] = byGroup end
                    byGroup[pickKey] = not byGroup[pickKey] or nil
                    if WA.Options and WA.Options.RefreshPage then WA.Options:RefreshPage() end
                end,
            })
            btn:SetPoint("TOPLEFT", cx, -(34 + row * (chipH + gapY)))
            cx = cx + w + gapX
        end
        y = y + cardH + 10
    end
    if activePicks == 0 and not useUpgrades and not useWished then
        return Info(page, y, "Pick a slot, an armor type or a stat to find loot from every dungeon and raid."
            .. (catalog and " Or turn on Only upgrades to see items that beat your worn gear." or ""), width)
    end
    local bisAPI = WA.BiS
    if bisAPI then bisAPI:RequestAll() end
    local statsData = WA.ItemStats or {}
    local entries = {}
    for _, pack in ipairs(WA.RaidData and WA.RaidData.packs or {}) do
        local j = J[pack.key]
        if j then
            for bi, boss in ipairs(j.bosses or {}) do
                local bossName = boss.name or "Boss"
                for _, row in ipairs(boss.loot or {}) do
                    local slot, armor = LootFinderSlot(row)
                    if slot then
                        local stats = statsData[tonumber(row[1]) or -1]
                        if LootFinderFitsAll(s.picked, slot, armor, stats) then
                            local wished = useWished and bisAPI and bisAPI:IsPick(row[1]) or false
                            if not useWished or wished then
                                local gain
                                if useUpgrades and catalog then gain = catalog.Upgrade(row[1]) end
                                if not useUpgrades or (type(gain) == "number" and gain >= 1) then
                                    local bisPick = bisAPI and bisAPI:PickInfo(row[1]) or nil
                                    entries[#entries + 1] = {
                                        kind = "item", name = row[2] or ("Item " .. tostring(row[1])),
                                        source = tostring(pack.name or "") .. " \194\183 " .. tostring(bossName),
                                        quality = tonumber(row[4]) or 1, row = row, packKey = pack.key,
                                        bossIndex = bi, bossName = bossName,
                                        chanceText = row[6] and tostring(JournalChance(row[6], row[8]) or "") or "",
                                        bisSlot = bisPick and bisPick.slot or nil,
                                        bisOwned = bisPick and bisAPI and bisAPI:IsOwned(row[1]) or nil,
                                        gain = gain, wished = wished,
                                        tag = useUpgrades and type(gain) == "number" and ("+" .. tostring(gain) .. " iLvl") or nil,
                                        tagColor = C.green,
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(entries, function(a, b)
        if useUpgrades then
            local ag, bg = tonumber(a.gain) or 0, tonumber(b.gain) or 0
            if ag ~= bg then return ag > bg end
        end
        if useWished and a.wished ~= b.wished then return a.wished == true end
        local ap, bp = a.bisSlot ~= nil, b.bisSlot ~= nil
        if ap ~= bp then return ap end
        if ap then
            local ao, bo = a.bisOwned == true, b.bisOwned == true
            if ao ~= bo then return not ao end
        end
        if a.quality ~= b.quality then return a.quality > b.quality end
        local ac, bc = tonumber(a.row[6]) or -1, tonumber(b.row[6]) or -1
        if ac ~= bc then return ac > bc end
        local an, bn = tostring(a.name or ""), tostring(b.name or "")
        if an ~= bn then return an < bn end
        return tostring(a.source or "") < tostring(b.source or "")
    end)
    local total = #entries
    if total == 0 then
        return Info(page, y, "No loot matches all picked filters. Clear a pick or choose fewer stats.", width)
    end
    local showN = math.min(total, 160)
    local rows = math.ceil(showN / 2)
    local cardH = 42 + rows * 32
    local card = Card(page, y, cardH, M.card, width)
    local hd = W.FS(card, "bodySemi", 9.5, C.accent, "RESULTS (" .. tostring(total) .. ")  \194\183  LOOT FINDER")
    hd:SetPoint("TOPLEFT", 18, -12)
    local subText
    if useUpgrades then
        subText = total > showN and ("Showing the first " .. tostring(showN) .. "  \194\183  best item level gain first") or "Best item level gain first"
    elseif total > showN then
        subText = "Showing the first " .. tostring(showN)
    else
        subText = "BiS picks first, then quality and drop chance"
    end
    local sub = W.FS(card, "body", 10.5, C.dim, subText)
    sub:SetPoint("TOPRIGHT", -18, -12)
    sub:SetJustifyH("RIGHT")
    local gap = 14
    local colW = math.floor((innerW - gap) / 2)
    for i = 1, showN do
        local e = entries[i]
        local col, r
        if i <= rows then col, r = 0, i - 1 else col, r = 1, i - rows - 1 end
        local         row = LootBrowserDrawItemRow(card, colW, e, function()
            JournalOpen(e.packKey, "bosses", { boss = e.bossIndex })
        end)
        row:SetPoint("TOPLEFT", 18 + col * (colW + gap), -(36 + r * 32))
    end
    y = y + cardH + 10
    if total > showN then
        y = Info(page, y, "Showing the first " .. tostring(showN) .. " of " .. tostring(total) .. " results. Pick more filters or fewer stats to narrow the list.", width)
    else
        y = Info(page, y, "Click an item to open its source boss in the Boss Journal.", width)
    end
    return y
end

-- The BiS Manager, Codex and Dungeon Journal come from the WildAuras UI layer and are built
-- inside this window, so everything stays in one WildAuras window.
local function EmbedNewModule(kind)
    return function(host)
        local A = _G.WildAurasNS
        if kind == "journal" then
            if A and A.EmbedDungeonJournal then return A.EmbedDungeonJournal(host, 0) end
        elseif kind == "codex" then
            if A and A.CreateCodexPage then return A.CreateCodexPage(host) end
        elseif kind == "bis" then
            if A and A.CreateGearPage then return A.CreateGearPage(host) end
        end
        error("the WildAuras UI layer is not loaded")
    end
end

info.pages = {
    { key = "boss-info", label = "Boss Info", title = "Boss & Dungeon Info", subtitle = "Journal tips, spell tooltips and boss frames.", icon = WA.Icons.info, render = RenderSettings },
    { key = "boss-journal", label = "Journal", title = "WildAuras Journal", subtitle = "Every dungeon and raid: bosses, abilities, drops and quests.", icon = WA.Icons.sliders, searchTitleOnly = true, render = function(page, width) return WA.Library and WA.Library.RenderJournal(page, width) or 60 end },
    { key = "boss-loot", label = "Loot Codex", title = "WildAuras Codex", subtitle = "Dungeons, raids, reputations, PvP, vendors, world bosses, item sets and wishlist, all searchable.", icon = WA.Icons.info, searchTitleOnly = true, render = function(page, width) return WA.Library and WA.Library.RenderCodex(page, width) or 60 end },
    { key = "boss-bis", label = "BiS Manager", title = "WildAuras BiS Manager", subtitle = "Gear plans for your character and leveling lists for every class and spec.", icon = WA.Icons.check, searchTitleOnly = true, render = function(page, width) return WA.Library and WA.Library.RenderBiS(page, width) or 60 end },
}

WA.Host:RegisterModule(info)
