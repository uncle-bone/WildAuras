-- WildAuras - group tools: crowd control chat announce, healer mana panel and co-tank frame.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local R = WA.Runtime

local groupTools = {
    enabled = false,
    ccSeen = {},
    healerPrev = {},
    healerOrder = {},
    drinkKnown = {},
}
WA.GroupTools = groupTools

local HEALER_MAX_ROWS = 8
local HEALER_W = 220
local HEALER_ROW_H = 18
local HEALER_ROW_GAP = 2
local HEALER_PAD = 4
local TANK_W = 180
local TANK_ROW_H = 24
local TANK_ROW_GAP = 4
local TANK_PAD = 4
local MAX_TANKS = 2
local TANK_DEBUFF_MAX = 3
local TANK_DEBUFF_SIZE = 18
local TANK_DEBUFF_GAP = 2
local TANK_DEBUFF_INSET = 3
local TANK_ROW_W = TANK_W - TANK_PAD * 2
local TANK_DEBUFF_W = TANK_DEBUFF_MAX * TANK_DEBUFF_SIZE + (TANK_DEBUFF_MAX - 1) * TANK_DEBUFF_GAP + TANK_DEBUFF_INSET + 4
local TANK_NAME_W = TANK_ROW_W - 6 - TANK_DEBUFF_W
local DRINK_SPELL_ID = 430
local DRINK_ICON = "Interface\\Icons\\INV_Drink_07"
local RIGHTEOUS_FURY = 25780
local TANK_FORMS = { [5] = true, [8] = true, [18] = true }
local CC_MAX_ANNOUNCE = 2
local CC_GENERIC_MIN_GAP = 1.5
local CC_PRIME_GRACE = 0.75

local CLASS_FALLBACK = {
    WARRIOR = { 0.78, 0.61, 0.43 },
    PALADIN = { 0.96, 0.55, 0.73 },
    HUNTER = { 0.67, 0.83, 0.45 },
    ROGUE = { 1.00, 0.96, 0.41 },
    PRIEST = { 1.00, 1.00, 1.00 },
    DEATHKNIGHT = { 0.77, 0.12, 0.23 },
    SHAMAN = { 0.00, 0.44, 0.87 },
    MAGE = { 0.25, 0.78, 0.92 },
    WARLOCK = { 0.53, 0.53, 0.93 },
    MONK = { 0.00, 1.00, 0.59 },
    DRUID = { 1.00, 0.49, 0.04 },
    DEMONHUNTER = { 0.64, 0.19, 0.79 },
    EVOKER = { 0.20, 0.58, 0.50 },
}

local CC_ALLOWED = {
    STUN = true, STUN_MECHANIC = true,
    FEAR = true, FEAR_MECHANIC = true,
    CONFUSE = true, CHARM = true, POSSESS = true,
    ROOT = true, SILENCE = true,
}
local CC_LABELS = {
    STUN = "Stun", STUN_MECHANIC = "Stun",
    FEAR = "Fear", FEAR_MECHANIC = "Fear",
    CONFUSE = "Disorient", CHARM = "Charm", POSSESS = "Possess",
    ROOT = "Root", SILENCE = "Silence",
}

local function Prof()
    local prof = WA.profile
    if not prof then return {} end
    prof.raidTools = prof.raidTools or {}
    local p = prof.raidTools
    if p.enabled == nil then p.enabled = true end
    if p.packHealerMana == nil then p.packHealerMana = true end
    if p.healerManaSelf == nil then p.healerManaSelf = false end
    if p.healerManaDrink == nil then p.healerManaDrink = true end
    if p.packCoTankFrame == nil then p.packCoTankFrame = true end
    if p.announceCC == nil then p.announceCC = true end
    return p
end

local function Secret(v)
    return U.IsSecret and U.IsSecret(v) or false
end

local function Trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function CleanChatText(s, maxBytes)
    s = tostring(s or "")
    s = s:gsub("[%c|]", " ")
    s = s:gsub("%s+", " ")
    s = Trim(s)
    if maxBytes and #s > maxBytes then
        s = s:sub(1, maxBytes):gsub("[\128-\191]+$", "")
        s = Trim(s)
    end
    return s
end

local function CallBool(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok or Secret(v) then return nil end
    if v == true or v == 1 then return true end
    if v == false or v == 0 then return false end
    return nil
end

local function InRaid()
    if CallBool(IsInRaid) == true then return true end
    local category = LE_PARTY_CATEGORY_INSTANCE
    if category == nil then category = 2 end
    return CallBool(IsInRaid, category) == true
end

local function InGroupRaw()
    return CallBool(IsInGroup) == true
end

local function InInstanceGroup()
    local category = LE_PARTY_CATEGORY_INSTANCE
    if category == nil then category = 2 end
    return CallBool(IsInGroup, category) == true
end

local function CallNumber(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok or Secret(v) then return nil end
    return U.Number(v)
end

local function UnitExistsSafe(unit)
    return CallBool(UnitExists, unit) == true
end

local function GroupMemberCount()
    local best = 0
    local total = CallNumber(GetNumGroupMembers)
    if total and total > best then best = total end
    local category = LE_PARTY_CATEGORY_INSTANCE
    if category ~= nil then
        total = CallNumber(GetNumGroupMembers, category)
        if total and total > best then best = total end
    end
    local sub = CallNumber(GetNumSubgroupMembers)
    if sub and sub > 0 and (sub + 1) > best then best = sub + 1 end
    if best > 0 then return best end
    return nil
end

local function InGroupNow()
    if InGroupRaw() or InRaid() or InInstanceGroup() then return true end
    local n = GroupMemberCount()
    return n ~= nil and n > 1
end

local function PreviewState()
    local edit = WA.IsEditMode and WA:IsEditMode() or false
    local testing = WA.Raid and WA.Raid.testing == true
    return edit or testing, edit, testing
end

local function ClassColorFrom(c)
    if type(c) ~= "table" then return nil end
    local r = tonumber(c.r or c[1])
    local g = tonumber(c.g or c[2])
    local b = tonumber(c.b or c[3])
    if r and g and b then return { r, g, b } end
    return nil
end

local function ClassColor(classFile)
    if type(classFile) == "string" then
        local set = (type(C_RAID_CLASS_COLORS) == "table" and C_RAID_CLASS_COLORS)
            or (type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS)
        local c = set and set[classFile]
        local col = c and ClassColorFrom(c)
        if col then return col end
        if C_ClassColor and C_ClassColor.GetClassColor then
            local ok, got = pcall(C_ClassColor.GetClassColor, classFile)
            col = ok and ClassColorFrom(got)
            if col then return col end
        end
        if CLASS_FALLBACK[classFile] then return CLASS_FALLBACK[classFile] end
    end
    return C.text
end

local classCache = {}
local roleCache = {}

local function ClearUnitCache(clearClass, clearRole)
    if clearClass then
        for k in pairs(classCache) do classCache[k] = nil end
    end
    if clearRole then
        for k in pairs(roleCache) do roleCache[k] = nil end
    end
end

local function UnitClassFile(unit)
    if type(unit) ~= "string" then return nil end
    if type(UnitClass) == "function" then
        local ok, _, classFile = pcall(UnitClass, unit)
        if ok and not Secret(classFile) and type(classFile) == "string" and classFile ~= "" then
            classCache[unit] = classFile
            return classFile
        end
    end
    if type(UnitClassBase) == "function" then
        local ok, classFile = pcall(UnitClassBase, unit)
        if ok and not Secret(classFile) and type(classFile) == "string" and classFile ~= "" then
            classCache[unit] = classFile
            return classFile
        end
    end
    return classCache[unit]
end

local function UnitDisplayName(unit)
    if type(UnitName) == "function" then
        local ok, name = pcall(UnitName, unit)
        if ok then
            if Secret(name) then return name, true end
            if type(name) == "string" and name ~= "" then return name, false end
        end
    end
    return unit, false
end

local function IsPlayerUnit(unit)
    if unit == "player" then return true end
    if type(UnitIsUnit) == "function" then
        local ok, same = pcall(UnitIsUnit, unit, "player")
        if ok and not Secret(same) then
            if same == true or same == 1 then return true end
            if same == false or same == 0 then return false end
        end
    end
    return false
end

local function UnitDead(unit)
    return CallBool(UnitIsDeadOrGhost, unit) == true
end

local function UnitOffline(unit)
    return CallBool(UnitIsConnected, unit) == false
end

local function IsDrinking(unit)
    local known = groupTools.drinkKnown or {}
    local cached = known[unit] == true
    if type(C_UnitAuras) == "table" and type(C_UnitAuras.GetUnitAuraBySpellID) == "function" then
        local ok, aura = pcall(C_UnitAuras.GetUnitAuraBySpellID, unit, DRINK_SPELL_ID)
        if ok then
            if Secret(aura) then return cached end
            local on = aura ~= nil
            known[unit] = on
            return on
        end
    end
    if type(AuraUtil) == "table" and type(AuraUtil.FindAuraByName) == "function" then
        local ok, name = pcall(AuraUtil.FindAuraByName, "Drink", unit, "HELPFUL")
        if ok then
            if Secret(name) then return cached end
            local on = name ~= nil
            known[unit] = on
            return on
        end
    end
    if type(UnitBuff) == "function" then
        local ok, name = pcall(UnitBuff, unit, "Drink")
        if ok then
            if Secret(name) then return cached end
            local on = name ~= nil
            known[unit] = on
            return on
        end
    end
    return cached
end

local function ManaCurve()
    if groupTools.manaShareCurve then return groupTools.manaShareCurve end
    if type(C_CurveUtil) == "table" and type(C_CurveUtil.CreateCurve) == "function" then
        local ok, curve = pcall(C_CurveUtil.CreateCurve)
        if ok and curve then
            local linear = Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear
            if linear == nil or pcall(curve.SetType, curve, linear) then
                if pcall(curve.AddPoint, curve, 0, 0) and pcall(curve.AddPoint, curve, 1, 100) then
                    groupTools.manaShareCurve = curve
                    return curve
                end
            end
        end
    end
    if type(CurveConstants) == "table" and CurveConstants.ScaleTo100 then
        groupTools.manaShareCurve = CurveConstants.ScaleTo100
        return groupTools.manaShareCurve
    end
    return nil
end

-- Returns percent and whether the value is secret. A value on the 0-100
-- share curve is already a percent, so only rescale when no curve was passed.
local function ReadMana(unit)
    local curRaw, maxRaw
    if type(UnitPower) == "function" then
        local ok, v = pcall(UnitPower, unit, 0)
        if ok then curRaw = v end
    end
    if type(UnitPowerMax) == "function" then
        local ok, v = pcall(UnitPowerMax, unit, 0)
        if ok then maxRaw = v end
    end
    if curRaw ~= nil and maxRaw ~= nil and not Secret(curRaw) and not Secret(maxRaw) then
        local cur, max = U.Number(curRaw), U.Number(maxRaw)
        if cur and max and max > 0 then
            return math.max(0, math.min(100, cur / max * 100)), false
        end
    end
    if type(UnitPowerPercent) == "function" then
        local curve = ManaCurve()
        local attempts = curve
            and { { unit, 0, false, curve }, { unit, 0, true, curve } }
            or { { unit, 0, false }, { unit, 0, true } }
        for _, args in ipairs(attempts) do
            local ok, v = pcall(UnitPowerPercent, args[1], args[2], args[3], args[4])
            if ok and v ~= nil then
                local n = U.Number(v)
                if n then
                    if not curve and n <= 1 then n = n * 100 end
                    return math.max(0, math.min(100, n)), false
                end
                if Secret(v) then return v, true end
            end
        end
    end
    return nil, false
end

local function UnitRole(unit)
    if type(UnitGroupRolesAssigned) == "function" then
        local ok, r = pcall(UnitGroupRolesAssigned, unit)
        if ok and not Secret(r) and type(r) == "string" and r ~= "" then
            if r == "HEALER" or r == "TANK" or r == "DAMAGER" or r == "NONE" then
                roleCache[unit] = r
            end
            return r
        end
    end
    return roleCache[unit]
end

local function GroupUnits(includeSelf)
    local list = {}
    if InRaid() then
        local n = GroupMemberCount() or 0
        if n <= 1 then
            for i = 1, 40 do
                if UnitExistsSafe("raid" .. i) then n = math.max(n, i) end
            end
        end
        for i = 1, n do
            local unit = "raid" .. i
            if includeSelf or not IsPlayerUnit(unit) then list[#list + 1] = unit end
        end
        return list
    end
    local total = GroupMemberCount()
    local sub = CallNumber(GetNumSubgroupMembers)
    local partyN = 0
    if sub and sub > 0 then partyN = sub end
    if total and total > 1 then partyN = math.max(partyN, total - 1) end
    -- Party tokens are cheap to check and cover stale group counts.
    for i = 1, 4 do
        if UnitExistsSafe("party" .. i) then partyN = math.max(partyN, i) end
    end
    if partyN > 4 then partyN = 4 end
    for i = 1, partyN do list[#list + 1] = "party" .. i end
    if includeSelf then list[#list + 1] = "player" end
    return list
end

local function IsHealerUnit(unit)
    local role = UnitRole(unit)
    if role == "HEALER" then return true end
    if role == "TANK" or role == "DAMAGER" then return false end
    local cls = UnitClassFile(unit)
    return cls == "PRIEST" or cls == "PALADIN" or cls == "DRUID" or cls == "SHAMAN"
end

local function GroupHealerUnits(includeSelf)
    local list = {}
    for _, unit in ipairs(GroupUnits(includeSelf)) do
        if unit ~= "player" or includeSelf then list[#list + 1] = unit end
    end
    return list
end

-- Healer mana panel -----------------------------------------------------------
function groupTools:CreateHealerFrame()
    if self.healerFrame then return end
    local f = R:CreateGroupFrame("raidHealerMana")
    WA.Anchors:RegisterGroup("raidHealerMana", f, "HEALER MANA")
    WA.Anchors:SetBounds("raidHealerMana", HEALER_W, HEALER_ROW_H + HEALER_PAD * 2)
    local rows = {}
    for i = 1, HEALER_MAX_ROWS do
        local row = CreateFrame("Frame", nil, f)
        row:SetSize(HEALER_W - 4, HEALER_ROW_H)
        row:SetPoint("TOPLEFT", 2, -HEALER_PAD - (i - 1) * (HEALER_ROW_H + HEALER_ROW_GAP))
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(row)
        bg:SetTexture(M.white)
        bg:SetVertexColor(0.035, 0.05, 0.075, 0.9)
        local name = W.FS(row, "bodySemi", 11.5, C.text, "")
        name:SetPoint("LEFT", 6, 0)
        name:SetWidth(114)
        name:SetWordWrap(false)
        name:SetJustifyH("LEFT")
        local drink = row:CreateTexture(nil, "ARTWORK")
        drink:SetTexture(DRINK_ICON)
        drink:SetSize(12, 12)
        drink:SetPoint("LEFT", 124, 0)
        drink:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        drink:Hide()
        local pct = W.FS(row, "displaySemi", 11.5, C.text, "")
        pct:SetPoint("RIGHT", -6, 0)
        pct:SetWidth(66)
        pct:SetWordWrap(false)
        pct:SetJustifyH("RIGHT")
        row:Hide()
        rows[i] = { frame = row, bg = bg, name = name, drink = drink, pct = pct }
    end
    f:Hide()
    self.healerFrame = f
    self.healerRows = rows
    self.healerShown = false
    WA.Anchors:SetGroupEnabled("raidHealerMana", false)
end

function groupTools:UpdateHealerMana()
    if not self.healerFrame then return end
    local p = Prof()
    local preview = PreviewState()
    local enabled = p.enabled ~= false and p.packHealerMana ~= false
    local inGroup = InGroupNow()
    local entries = {}
    local prev = self.healerPrev or {}

    if enabled and inGroup then
        local units = GroupHealerUnits(p.healerManaSelf == true)
        for _, unit in ipairs(units) do
            if IsHealerUnit(unit) then
                local name, nameSecret = UnitDisplayName(unit)
                local cls = UnitClassFile(unit)
                local dead = UnitDead(unit)
                local offline = UnitOffline(unit)
                local pct, pctSecret = ReadMana(unit)
                local prevEnt = prev[unit]
                local pctNum, label, uncertain, labelSecret, pctValue
                if pctSecret then
                    uncertain = true
                    labelSecret = true
                    pctValue = pct
                    label = "--"
                    pctNum = prevEnt and prevEnt.pct or nil
                elseif pct ~= nil then
                    pctNum = pct
                    label = string.format("%.0f%%", pct)
                else
                    uncertain = true
                    if prevEnt then
                        pctNum = prevEnt.pct
                        if not prevEnt.secret then label = prevEnt.label end
                    end
                    if label == nil then label = "--" end
                end
                if offline then
                    label = "Offline"
                    labelSecret = false
                    pctNum = nil
                    pctSecret = false
                    pctValue = nil
                elseif dead then
                    label = "Dead"
                    labelSecret = false
                    pctNum = nil
                    pctSecret = false
                    pctValue = nil
                end
                entries[#entries + 1] = {
                    unit = unit,
                    sortKey = unit,
                    name = name,
                    nameSecret = nameSecret,
                    class = cls,
                    pct = pctNum,
                    pctValue = pctValue,
                    pctSecret = pctSecret == true,
                    label = label,
                    labelSecret = labelSecret,
                    uncertain = uncertain and not dead and not offline,
                    dead = dead,
                    offline = offline,
                    drinking = p.healerManaDrink ~= false and IsDrinking(unit),
                }
            end
        end
    end

    if enabled and preview and #entries == 0 then
        entries = {
            { sample = true, sortKey = "a", name = "Healer One", class = "PRIEST", pct = 24, label = "24%", dead = false, offline = false, drinking = false },
            { sample = true, sortKey = "b", name = "Healer Two", class = "SHAMAN", pct = 54, label = "54%", dead = false, offline = false, drinking = true },
            { sample = true, sortKey = "c", name = "Healer Three", class = "DRUID", pct = 78, label = "78%", dead = false, offline = false, drinking = false },
        }
    end

    local prevOrder = self.healerOrder or {}
    local anyUncertain = false
    for _, e in ipairs(entries) do
        if e.uncertain then anyUncertain = true end
    end
    table.sort(entries, function(a, b)
        if a.dead ~= b.dead then return not a.dead end
        if a.offline ~= b.offline then return not a.offline end
        if not anyUncertain then
            local ap, bp = a.pct, b.pct
            if ap and bp and ap ~= bp then return ap < bp end
            if ap and not bp then return true end
            if not ap and bp then return false end
        else
            local ar = prevOrder[a.unit or a.name] or 999
            local br = prevOrder[b.unit or b.name] or 999
            if ar ~= br then return ar < br end
        end
        return (a.sortKey or "") < (b.sortKey or "")
    end)

    if enabled and inGroup then
        local newPrev, newOrder = {}, {}
        for i, e in ipairs(entries) do
            if not e.sample then
                if e.labelSecret then
                    newPrev[e.unit] = { pct = e.pct, label = nil, secret = true }
                else
                    newPrev[e.unit] = { pct = e.pct, label = e.label, secret = false }
                end
                newOrder[e.unit] = i
            end
        end
        self.healerPrev = newPrev
        self.healerOrder = newOrder
    end

    local show = enabled and #entries > 0
    if not show then
        if self.healerShown then
            self.healerShown = false
            self.healerFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidHealerMana", false)
        end
        return
    end

    local shown = math.min(#entries, HEALER_MAX_ROWS)
    for i, row in ipairs(self.healerRows) do
        local e = entries[i]
        if e and i <= HEALER_MAX_ROWS then
            row.frame:Show()
            local nameCol = C.faint
            if not e.dead and not e.offline then nameCol = ClassColor(e.class) end
            if e.nameSecret then
                pcall(row.name.SetText, row.name, e.name)
            else
                U.FitText(row.name, tostring(e.name or "?"), 112)
            end
            pcall(row.name.SetTextColor, row.name, nameCol[1], nameCol[2], nameCol[3], 1)
            if e.drinking then row.drink:Show() else row.drink:Hide() end
            if e.pctSecret and e.pctValue ~= nil then
                local ok = pcall(row.pct.SetFormattedText, row.pct, "%.1f%%", e.pctValue)
                if not ok then pcall(row.pct.SetText, row.pct, e.label or "--") end
            else
                pcall(row.pct.SetText, row.pct, e.label or "--")
            end
            local pctCol = C.text
            if e.dead or e.offline then
                pctCol = C.faint
            elseif e.uncertain then
                pctCol = C.text
            elseif e.pct then
                if e.pct > 60 then pctCol = C.green
                elseif e.pct >= 30 then pctCol = C.gold
                else pctCol = C.red end
            else
                pctCol = C.faint
            end
            pcall(row.pct.SetTextColor, row.pct, pctCol[1], pctCol[2], pctCol[3], 1)
        else
            row.frame:Hide()
        end
    end

    local h = HEALER_PAD * 2 + shown * HEALER_ROW_H + math.max(0, shown - 1) * HEALER_ROW_GAP
    self.healerFrame:SetSize(HEALER_W, h)
    if not self.healerShown or not self.healerFrame:IsShown() then
        self.healerShown = true
        self.healerFrame:Show()
        WA.Anchors:SetGroupEnabled("raidHealerMana", true)
    end
    WA.Anchors:SetBounds("raidHealerMana", HEALER_W, h)
end

-- Co-tank frame ---------------------------------------------------------------
local function ReadAura(ok, value)
    if not ok or Secret(value) then return nil end
    return value ~= nil
end

local function HasRighteousFury()
    local result
    if type(C_UnitAuras) == "table" then
        if type(C_UnitAuras.GetPlayerAuraBySpellID) == "function" then
            local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, RIGHTEOUS_FURY)
            result = ReadAura(ok, aura)
        elseif type(C_UnitAuras.GetUnitAuraBySpellID) == "function" then
            local ok, aura = pcall(C_UnitAuras.GetUnitAuraBySpellID, "player", RIGHTEOUS_FURY)
            result = ReadAura(ok, aura)
        end
    end
    if result == nil and type(AuraUtil) == "table" and type(AuraUtil.FindAuraByName) == "function" then
        local ok, name = pcall(AuraUtil.FindAuraByName, "Righteous Fury", "player", "HELPFUL")
        result = ReadAura(ok, name)
    end
    if result == nil and type(UnitAura) == "function" then
        local ok, name = pcall(UnitAura, "player", "Righteous Fury")
        result = ReadAura(ok, name)
    end
    if result ~= nil then
        groupTools.furyKnown = result
        return result
    end
    return groupTools.furyKnown == true
end

local function PlayerIsTank()
    if UnitRole("player") == "TANK" then return true end
    if type(GetShapeshiftFormID) == "function" then
        local ok, form = pcall(GetShapeshiftFormID)
        if ok and not Secret(form) then
            local n = U.Number(form)
            if n and TANK_FORMS[n] then return true end
        end
    end
    if UnitClassFile("player") == "PALADIN" and HasRighteousFury() then return true end
    return false
end

local function IsMainTank(unit)
    if type(GetPartyAssignment) ~= "function" then return false end
    local ok, v = pcall(GetPartyAssignment, "MAINTANK", unit)
    if not ok or Secret(v) then return false end
    return v == true or v == 1
end

local function FindOtherTanks()
    local out = {}
    for _, unit in ipairs(GroupUnits(false)) do
        local exists = CallBool(UnitExists, unit) ~= false
        if exists then
            if UnitRole(unit) == "TANK" or IsMainTank(unit) then
                out[#out + 1] = unit
                if #out >= MAX_TANKS then break end
            end
        end
    end
    return out
end

local function TankDebuffList(unit, now)
    local out = {}
    if not unit or type(U.CollectAuras) ~= "function" then return out end
    local list = U.CollectAuras(unit, "HARMFUL")
    for _, aura in ipairs(list) do
        local exp = U.Number(aura.expirationTime) or 0
        local rem = exp > 0 and (exp - now) or 0
        if exp <= 0 or rem > 0 then
            out[#out + 1] = {
                order = #out + 1,
                icon = U.TextureValue(aura.icon) or U.SpellTexture(aura.spellId) or M.hunter,
                rem = rem,
                exp = exp,
                stacks = U.Number(aura.stacks) or 1,
            }
        end
    end
    table.sort(out, function(a, b)
        local at, bt = a.exp > 0, b.exp > 0
        if at ~= bt then return at end
        if at and a.rem ~= b.rem then return a.rem < b.rem end
        return a.order < b.order
    end)
    local res = {}
    for i = 1, math.min(#out, TANK_DEBUFF_MAX) do res[i] = out[i] end
    return res
end

local function SampleTankDebuffs(index)
    if index == 1 then
        return {
            { icon = M.hunter, rem = 12, stacks = 1 },
            { icon = M.hunter, rem = 5, stacks = 3 },
        }
    end
    return { { icon = M.hunter, rem = 8, stacks = 1 } }
end

function groupTools:CreateCoTankFrame()
    if self.tankFrame then return end
    local f = R:CreateGroupFrame("raidCoTankFrame")
    WA.Anchors:RegisterGroup("raidCoTankFrame", f, "CO-TANK FRAME")
    WA.Anchors:SetBounds("raidCoTankFrame", TANK_W, TANK_ROW_H + TANK_PAD * 2)
    local rows = {}
    for i = 1, MAX_TANKS do
        local row = CreateFrame("Button", nil, f, "SecureUnitButtonTemplate")
        row:SetSize(TANK_W - TANK_PAD * 2, TANK_ROW_H)
        row:SetPoint("TOPLEFT", TANK_PAD, -TANK_PAD - (i - 1) * (TANK_ROW_H + TANK_ROW_GAP))
        if row.RegisterForClicks then pcall(row.RegisterForClicks, row, "AnyUp") end
        row:SetAttribute("type1", nil)
        row:SetAttribute("unit", nil)
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(row)
        bg:SetTexture(M.white)
        bg:SetVertexColor(0.02, 0.03, 0.05, 0.95)
        local bar = CreateFrame("StatusBar", nil, row)
        bar:SetPoint("TOPLEFT", 1, -1)
        bar:SetPoint("BOTTOMRIGHT", -1, 1)
        bar:SetStatusBarTexture(M.white)
        bar:SetMinMaxValues(0, 100)
        bar:SetValue(0)
        bar:SetStatusBarColor(0.45, 0.6, 0.8, 0.9)
        -- The name sits on the bar so the bar fill never covers it.
        local name = W.FS(bar, "bodySemi", 12, C.white, "", "OUTLINE")
        name:SetPoint("LEFT", bar, "LEFT", 6, 0)
        name:SetWidth(TANK_NAME_W)
        name:SetWordWrap(false)
        name:SetJustifyH("LEFT")
        if name.SetDrawLayer then name:SetDrawLayer("OVERLAY", 7) end
        local debuffs = {}
        for j = 1, TANK_DEBUFF_MAX do
            local sf = CreateFrame("Frame", nil, bar)
            sf:SetSize(TANK_DEBUFF_SIZE, TANK_DEBUFF_SIZE)
            sf:SetPoint("RIGHT", bar, "RIGHT", -(TANK_DEBUFF_INSET + (TANK_DEBUFF_MAX - j) * (TANK_DEBUFF_SIZE + TANK_DEBUFF_GAP)), 0)
            local dbg = sf:CreateTexture(nil, "BACKGROUND")
            dbg:SetAllPoints(sf)
            dbg:SetTexture(M.white)
            dbg:SetVertexColor(0.03, 0.045, 0.065, 0.95)
            local icon = sf:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", 1, -1)
            icon:SetPoint("BOTTOMRIGHT", -1, 1)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local time = W.FS(sf, "displaySemi", 9, C.white, "", "OUTLINE")
            time:SetPoint("BOTTOMRIGHT", -2, 1)
            time:SetJustifyH("RIGHT")
            if time.SetDrawLayer then time:SetDrawLayer("OVERLAY", 5) end
            sf:Hide()
            debuffs[j] = { frame = sf, icon = icon, time = time, shown = false }
        end
        row:Hide()
        rows[i] = { frame = row, bg = bg, bar = bar, name = name, debuffs = debuffs, unit = nil, sample = nil }
    end
    f:Hide()
    self.tankFrame = f
    self.tankRows = rows
    self.tankShown = false
    self.tankRosterKey = nil
    WA.Anchors:SetGroupEnabled("raidCoTankFrame", false)
end

function groupTools:ApplyTankRoster(roster, sample)
    if not self.tankRows then return end
    local n = 0
    for i, row in ipairs(self.tankRows) do
        local unit = roster and roster[i] or nil
        if unit then
            n = n + 1
            row.sample = sample == true
            row.unit = (sample == true) and nil or unit
            if sample == true then
                row.frame:SetAttribute("type1", nil)
                row.frame:SetAttribute("unit", nil)
            else
                row.frame:SetAttribute("type1", "target")
                row.frame:SetAttribute("unit", unit)
            end
            row.frame:Show()
        else
            row.sample = nil
            row.unit = nil
            row.frame:SetAttribute("type1", nil)
            row.frame:SetAttribute("unit", nil)
            for _, s in ipairs(row.debuffs or {}) do
                if s.shown then s.frame:Hide(); s.shown = false end
            end
            row.frame:Hide()
        end
    end
    self.tankRosterKey = sample and "sample" or table.concat(roster or {}, ",")
    local h = TANK_PAD * 2 + math.max(1, n) * TANK_ROW_H + math.max(0, math.max(1, n) - 1) * TANK_ROW_GAP
    self.tankFrame:SetSize(TANK_W, h)
    WA.Anchors:SetBounds("raidCoTankFrame", TANK_W, h)
end

function groupTools:StyleTankRow(row, name, nameSecret, col, pct, dead, offline, secretBar)
    local bar = row.bar
    if Secret(pct) then
        bar:SetMinMaxValues(0, 100)
        bar:SetValue(pct)
    elseif pct then
        pcall(bar.SetMinMaxValues, bar, 0, 100)
        pcall(bar.SetValue, bar, math.max(0, math.min(100, pct)))
    elseif secretBar then
        pcall(bar.SetMinMaxValues, bar, 0, secretBar.max)
        pcall(bar.SetValue, bar, secretBar.cur)
    else
        pcall(bar.SetMinMaxValues, bar, 0, 100)
        pcall(bar.SetValue, bar, 0)
    end
    if dead or offline then
        pcall(bar.SetStatusBarColor, bar, 0.25, 0.28, 0.33, 0.9)
    else
        local c = col or C.text
        pcall(bar.SetStatusBarColor, bar, c[1], c[2], c[3], 0.92)
    end
    if nameSecret then
        pcall(row.name.SetText, row.name, name)
    else
        local text = name
        if not text or text == "" then text = "?" end
        if offline then text = tostring(text) .. " (Offline)"
        elseif dead then text = tostring(text) .. " (Dead)" end
        U.FitText(row.name, tostring(text), TANK_NAME_W)
    end
    local tcol = (dead or offline) and C.faint or C.white
    pcall(row.name.SetTextColor, row.name, tcol[1], tcol[2], tcol[3], 1)
end

function groupTools:UpdateTankDebuffs(row, list)
    local slots = row.debuffs
    if not slots then return end
    local n = math.min(#(list or {}), TANK_DEBUFF_MAX)
    for i, s in ipairs(slots) do
        local e = i <= n and list[i] or nil
        if e then
            s.icon:SetTexture(e.icon or M.hunter)
            local label = ""
            if (e.stacks or 1) > 1 then
                label = tostring(e.stacks)
            elseif e.rem and e.rem > 0 then
                label = U.FormatDuration(e.rem)
            end
            s.time:SetText(label)
            if not s.shown then s.frame:Show(); s.shown = true end
        elseif s.shown then
            s.frame:Hide()
            s.shown = false
        end
    end
end

function groupTools:UpdateCoTankRows()
    local now = (type(GetTime) == "function" and GetTime()) or 0
    for i, row in ipairs(self.tankRows) do
        if row.sample then
            local cls = i == 1 and "WARRIOR" or "PALADIN"
            local name = i == 1 and "Tank One" or "Tank Two"
            local pct = i == 1 and 86 or 63
            self:StyleTankRow(row, name, false, ClassColor(cls), pct, false, false, nil)
            self:UpdateTankDebuffs(row, SampleTankDebuffs(i))
        elseif row.unit then
            local unit = row.unit
            local name, nameSecret = UnitDisplayName(unit)
            local col = ClassColor(UnitClassFile(unit))
            local dead = UnitDead(unit)
            local offline = UnitOffline(unit)
            local pct, secretBar
            if not dead and not offline then
                local havePct = false
                if type(UnitHealthPercent) == "function" then
                    local curve = CurveConstants and CurveConstants.ScaleTo100
                    local ok, v = pcall(UnitHealthPercent, unit, true, curve)
                    if ok and v ~= nil then
                        if Secret(v) then
                            pct, havePct = v, true
                        else
                            local pn = U.Number(v)
                            if pn then
                                if not curve and pn <= 1 then pn = pn * 100 end
                                pct, havePct = math.max(0, math.min(100, pn)), true
                            end
                        end
                    end
                end
                if not havePct then
                    local curRaw, maxRaw
                    if type(UnitHealth) == "function" then
                        local ok, v = pcall(UnitHealth, unit)
                        if ok then curRaw = v end
                    end
                    if type(UnitHealthMax) == "function" then
                        local ok, v = pcall(UnitHealthMax, unit)
                        if ok then maxRaw = v end
                    end
                    local cur, max = U.Number(curRaw), U.Number(maxRaw)
                    if cur and max and max > 0 then
                        pct = cur / max * 100
                    elseif curRaw ~= nil and maxRaw ~= nil and (Secret(curRaw) or Secret(maxRaw)) then
                        secretBar = { cur = curRaw, max = maxRaw }
                    else
                        pct = 0
                    end
                end
            end
            self:StyleTankRow(row, name, nameSecret, col, pct, dead, offline, secretBar)
            self:UpdateTankDebuffs(row, TankDebuffList(unit, now))
        end
    end
end

function groupTools:UpdateCoTank()
    if not self.tankFrame then return end
    local p = Prof()
    local enabled = p.enabled ~= false and p.packCoTankFrame ~= false
    local inCombat = type(InCombatLockdown) == "function" and InCombatLockdown()
    -- Tank state and unit attributes cannot be changed in combat. Keep the
    -- frame as it was when the fight started and only refresh the health bars.
    if inCombat then
        if not enabled then
            if self.tankShown then
                self.tankShown = false
                self.tankFrame:Hide()
                WA.Anchors:SetGroupEnabled("raidCoTankFrame", false)
            end
            return
        end
        if self.tankShown then self:UpdateCoTankRows() end
        return
    end

    local preview = PreviewState()
    local tanking = enabled and PlayerIsTank()
    local tanks = {}
    if enabled and not preview and tanking then tanks = FindOtherTanks() end
    local wantShow = enabled and (preview or (tanking and #tanks > 0))
    if not wantShow then
        if self.tankShown then
            self.tankShown = false
            self.tankFrame:Hide()
            WA.Anchors:SetGroupEnabled("raidCoTankFrame", false)
        end
        return
    end

    local roster = preview and { "sample1", "sample2" } or tanks
    local key = preview and "sample" or table.concat(tanks, ",")
    if key ~= self.tankRosterKey then
        self:ApplyTankRoster(roster, preview)
    end

    if not self.tankShown or not self.tankFrame:IsShown() then
        self.tankShown = true
        self.tankFrame:Show()
        WA.Anchors:SetGroupEnabled("raidCoTankFrame", true)
    end
    self:UpdateCoTankRows()
end

-- Crowd control chat announce -------------------------------------------------
local function IsAllowedCC(info)
    return type(info.locType) == "string" and CC_ALLOWED[info.locType] == true
end

local function ReadLOCData(index)
    local api = C_LossOfControl
    if type(api) ~= "table" or type(api.GetActiveLossOfControlData) ~= "function" then return nil end
    local ok, data = pcall(api.GetActiveLossOfControlData, index)
    if not ok or data == nil or type(data) ~= "table" or Secret(data) then return nil end
    local function field(key)
        local okF, v = pcall(function() return data[key] end)
        if not okF or v == nil or Secret(v) then return nil end
        return v
    end
    local info = {
        index = index,
        locType = field("locType"),
        displayText = field("displayText"),
    }
    if type(info.locType) ~= "string" or info.locType == "" then return nil end
    info.spellID = U.Number(field("spellID"))
    info.startTime = U.Number(field("startTime"))
    info.duration = U.Number(field("duration"))
    info.timeRemaining = U.Number(field("timeRemaining"))
    info.auraInstanceID = U.Number(field("auraInstanceID"))
    if type(info.displayText) ~= "string" then info.displayText = nil end
    return info
end

function groupTools:ReadActiveLOC()
    local api = C_LossOfControl
    if type(api) ~= "table" or type(api.GetActiveLossOfControlData) ~= "function" then return {} end
    local count
    if type(api.GetActiveLossOfControlDataCount) == "function" then
        local ok, v = pcall(api.GetActiveLossOfControlDataCount)
        if ok and not Secret(v) then count = U.Number(v) end
    end
    local limit = count and math.max(1, math.floor(count)) or 16
    if limit > 64 then limit = 64 end
    local list = {}
    for i = 1, limit do
        local info = ReadLOCData(i)
        if info then list[#list + 1] = info end
    end
    return list
end

local function CCKey(info)
    local aura = info.auraInstanceID
    if aura and aura > 0 then return string.format("a:%.0f", aura) end
    local spell = info.spellID
    if spell and spell > 0 then
        if info.startTime then return string.format("s:%.0f:%.2f", spell, info.startTime) end
        return "p:" .. string.format("%.0f", spell) .. ":" .. tostring(info.locType or "")
    end
    if info.startTime then return string.format("t:%s:%.2f", tostring(info.locType or ""), info.startTime) end
    return "l:" .. tostring(info.locType or "") .. ":" .. tostring(info.displayText or "")
end

function groupTools:PrimeCC()
    local active = self:ReadActiveLOC()
    local seen = {}
    for _, info in ipairs(active) do seen[CCKey(info)] = true end
    self.ccSeen = seen
    self.ccPrimed = true
    self.ccPrimedAt = (type(GetTime) == "function" and GetTime()) or 0
end

local function FormatCCMessage(info, now)
    if info.generic then return "I'm CC'd." end
    local ability
    local spellID = info.spellID
    if spellID and spellID > 0 then
        local n = U.SpellName(spellID)
        if n then
            ability = CleanChatText(n, 80)
            if ability == "" then ability = nil end
        end
    end
    local label = CC_LABELS[info.locType] or "Crowd control"
    local rem = info.timeRemaining
    if rem == nil and info.startTime and info.duration then
        rem = info.startTime + info.duration - now
    end
    if rem == nil and info.duration then rem = info.duration end
    local dur
    if rem and rem > 0.05 then
        if rem >= 3 then
            dur = tostring(math.ceil(rem)) .. "s"
        else
            dur = string.format("%.1fs", math.max(0.1, rem))
        end
    end
    local body
    if ability then
        body = "I'm CC'd by " .. ability
    else
        body = "I'm CC'd (" .. label .. ")"
    end
    if dur then body = body .. " for " .. dur .. "." else body = body .. "." end
    return CleanChatText(body, 250)
end

local function InstanceType()
    local instanceType
    if type(GetInstanceInfo) == "function" then
        local ok, _, itype = pcall(GetInstanceInfo)
        if ok and not Secret(itype) and type(itype) == "string" and itype ~= "" then instanceType = itype end
    end
    if not instanceType and type(IsInInstance) == "function" then
        local ok, inside, itype = pcall(IsInInstance)
        if ok and not Secret(inside) and inside and not Secret(itype) and type(itype) == "string" then instanceType = itype end
    end
    return instanceType
end

local function CCChannel()
    if not InGroupNow() then return nil end
    local channel = WA.GroupChannel and WA.GroupChannel()
    if channel then return channel end
    local instanceType = InstanceType()
    -- Fallback when the shared helper is not loaded yet.
    if instanceType == "pvp" or instanceType == "arena" then return "INSTANCE_CHAT" end
    if InRaid() then return "RAID" end
    return "PARTY"
end

function groupTools:AnnounceCC(info, now)
    local p = Prof()
    if p.enabled == false or p.announceCC == false then return false end
    local msg = FormatCCMessage(info, now)
    if not msg or msg == "" then return false end
    local channel = CCChannel()
    if not channel then return false end
    local chat = C_ChatInfo
    if type(chat) == "table" and type(chat.InChatMessagingLockdown) == "function" then
        local ok, locked = pcall(chat.InChatMessagingLockdown)
        if ok and not Secret(locked) and locked == true then return false end
    end
    local sent = false
    if type(chat) == "table" and type(chat.SendChatMessage) == "function" then
        local ok, res = pcall(chat.SendChatMessage, msg, channel)
        sent = ok and res ~= false
    elseif type(SendChatMessage) == "function" then
        local ok, res = pcall(SendChatMessage, msg, channel)
        sent = ok and res ~= false
    end
    if sent then self.lastCC = { message = msg, channel = channel, at = now } end
    return sent
end

function groupTools:HandleLossOfControl(event, rawIndex)
    local now = (type(GetTime) == "function" and GetTime()) or 0
    local active = self:ReadActiveLOC()
    local activeKeys = {}
    for _, info in ipairs(active) do activeKeys[CCKey(info)] = true end
    if not self.ccPrimed then
        self.ccSeen = activeKeys
        self.ccPrimed = true
        self.ccPrimedAt = now
        return
    end

    local candidates = {}
    local idx
    if type(rawIndex) == "number" then idx = math.floor(rawIndex) end
    if event == "LOSS_OF_CONTROL_ADDED" and idx then
        for _, info in ipairs(active) do
            if info.index == idx and IsAllowedCC(info) then
                candidates[#candidates + 1] = info
                break
            end
        end
    end
    if #candidates == 0 then
        for _, info in ipairs(active) do
            if IsAllowedCC(info) then candidates[#candidates + 1] = info end
        end
    end

    local p = Prof()
    local canAnnounce = p.enabled ~= false and p.announceCC ~= false
    local announced = 0
    for _, info in ipairs(candidates) do
        local key = CCKey(info)
        if not self.ccSeen[key] then
            self.ccSeen[key] = true
            if canAnnounce and announced < CC_MAX_ANNOUNCE then
                if self:AnnounceCC(info, now) then announced = announced + 1 end
            end
        end
    end

    -- The client can mark loss-of-control fields as secret. When there is
    -- no readable entry for a new effect, send a short generic message so
    -- the group still knows that the player cannot act.
    if event == "LOSS_OF_CONTROL_ADDED" and canAnnounce and announced == 0 then
        local readableForIndex = false
        if idx then
            for _, info in ipairs(active) do
                if info.index == idx then readableForIndex = true; break end
            end
        else
            readableForIndex = #active > 0
        end
        local fresh = (now - (self.ccPrimedAt or 0)) >= CC_PRIME_GRACE
        local gapOk = not self.lastCC or (now - (self.lastCC.at or 0)) >= CC_GENERIC_MIN_GAP
        if not readableForIndex and fresh and gapOk then
            self:AnnounceCC({ generic = true }, now)
        end
    end
    self.ccSeen = activeKeys
end

-- Events and update loop ------------------------------------------------------
function groupTools:Update()
    if not self.enabled then return end
    self:UpdateHealerMana()
    self:UpdateCoTank()
end

function groupTools:OnEvent(event, a1, a2)
    if event == "LOSS_OF_CONTROL_ADDED" or event == "LOSS_OF_CONTROL_UPDATE" then
        if not self.ccUnitFiltered then
            local unit = U.Str(a1)
            if unit ~= nil and unit ~= "player" then return end
        end
        self:HandleLossOfControl(event, a2)
    elseif event == "PLAYER_ENTERING_WORLD" then
        if not (type(InCombatLockdown) == "function" and InCombatLockdown()) then
            ClearUnitCache(true, true)
        end
        self:PrimeCC()
        self.tankRosterKey = nil
        self:Update()
    elseif event == "PLAYER_REGEN_ENABLED" then
        self.tankRosterKey = nil
        self:UpdateCoTank()
    elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ROLES_ASSIGNED"
        or event == "UPDATE_SHAPESHIFT_FORM" or event == "PLAYER_TALENT_UPDATE"
        or event == "SPELLS_CHANGED" then
        if event == "PLAYER_ROLES_ASSIGNED" then
            ClearUnitCache(false, true)
        elseif event == "GROUP_ROSTER_UPDATE" and not (type(InCombatLockdown) == "function" and InCombatLockdown()) then
            ClearUnitCache(true, true)
        end
        self:Update()
    end
end

function groupTools:SetEditMode(on)
    if on == true then
        if not self.healerFrame then self:CreateHealerFrame() end
        if not self.tankFrame then self:CreateCoTankFrame() end
    end
    self:Update()
end

function groupTools:TryEnable()
    if self.enabled then return end
    self.enabled = true
    self:CreateHealerFrame()
    self:CreateCoTankFrame()

    local ev = CreateFrame("Frame")
    self.eventFrame = ev
    -- Some client builds do not know every event name. Never let one missing
    -- event stop the frames, ticker and startup update from running.
    local function reg(name)
        pcall(ev.RegisterEvent, ev, name)
    end
    for _, name in ipairs({
        "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE",
        "PLAYER_ROLES_ASSIGNED", "UPDATE_SHAPESHIFT_FORM", "PLAYER_TALENT_UPDATE", "SPELLS_CHANGED",
    }) do
        reg(name)
    end
    local function regUnit(name)
        if ev.RegisterUnitEvent then
            local ok = pcall(ev.RegisterUnitEvent, ev, name, "player")
            if ok then return true end
        end
        reg(name)
        return false
    end
    local addedFiltered = regUnit("LOSS_OF_CONTROL_ADDED")
    local updateFiltered = regUnit("LOSS_OF_CONTROL_UPDATE")
    self.ccUnitFiltered = addedFiltered and updateFiltered
    ev:SetScript("OnEvent", function(_, event, a1, a2) self:OnEvent(event, a1, a2) end)

    local ticker = CreateFrame("Frame", nil, UIParent)
    ticker:SetSize(1, 1)
    self._acc = 0
    ticker:SetScript("OnUpdate", function(_, elapsed)
        self._acc = (self._acc or 0) + (tonumber(elapsed) or 0)
        if self._acc < 0.1 then return end
        self._acc = self._acc - 0.1
        if self._acc > 0.1 then self._acc = 0 end
        self:Update()
    end)
    self.ticker = ticker

    self:PrimeCC()
    self:Update()
end

-- Options page ----------------------------------------------------------------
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
    local h = math.max(66, (fs:GetHeight() or 16) + 26)
    card:SetHeight(h)
    return y + h + 16
end

local function RenderGroupTools(page, width)
    width = width or 800
    local y = 2
    local p = Prof()
    y = Heading(page, y, "Group tools", "Healer mana, co-tank frame and crowd control chat", "These tools add to the Raid Tools module: a healer mana list, a co-tank health frame and chat messages for your own crowd control.", width)
    local rowH = 66
    local rows = {
        { title = "Healer mana panel", desc = "Lists group healers and their mana, lowest first. Move it with the HEALER MANA anchor in edit mode.", field = "packHealerMana", on = p.packHealerMana ~= false },
        { title = "Include my own mana", desc = "Also show your own row when you are a healer.", field = "healerManaSelf", on = p.healerManaSelf == true },
        { title = "Mark drinking healers", desc = "Shows a drink icon next to healers who are drinking.", field = "healerManaDrink", on = p.healerManaDrink ~= false },
        { title = "Co-tank frame", desc = "Shows a health bar, name and debuffs for the other tank while you are tanking. Click a bar to target that tank. Move it with the CO-TANK FRAME anchor in edit mode.", field = "packCoTankFrame", on = p.packCoTankFrame ~= false },
        { title = "Announce my crowd control", desc = "Sends a short chat message with the ability and time left when you are stunned, feared, rooted, silenced, charmed, confused or possessed. Uses party, raid or battleground chat automatically.", field = "announceCC", on = p.announceCC ~= false },
    }
    local swCard = Card(page, y, #rows * rowH + 12, M.card, width)
    for i, row in ipairs(rows) do
        local r = W.ToggleRow(swCard, { width = width - 28, height = rowH, title = row.title, desc = row.desc, on = row.on, onChange = function(on)
            p[row.field] = on == true
            if row.field == "announceCC" and on then groupTools:PrimeCC() end
            groupTools:Update()
        end })
        r:SetPoint("TOPLEFT", 8, -8 - (i - 1) * rowH)
    end
    y = y + #rows * rowH + 12 + 12
    y = Info(page, y, "The healer panel lists group healers from lowest mana to highest. The co-tank frame shows while tanking and fits two other tanks with up to three debuffs each; click a bar to target. Edit mode and raid test mode show samples. Chat example: I'm CC'd by Polymorph for 8s.", width)
    return y
end

local tools = WA.RaidTools
if tools and type(tools.pages) == "table" then
    local page = {
        key = "raid-group",
        label = "Group Tools",
        title = "Group Tools",
        subtitle = "Healer mana, co-tank frame and crowd control chat.",
        icon = WA.Icons.sliders or WA.Icons.bolt,
        render = RenderGroupTools,
    }
    local found = false
    for i, pg in ipairs(tools.pages) do
        if pg.key == page.key then
            tools.pages[i] = page
            found = true
            break
        end
    end
    if not found then tools.pages[#tools.pages + 1] = page end
end

if tools and tools.DisableGroup then
    local baseDisableGroup = tools.DisableGroup
    tools.DisableGroup = function(self, key)
        if key == "raidHealerMana" then
            Prof().packHealerMana = false
            groupTools:Update()
            return true
        elseif key == "raidCoTankFrame" then
            Prof().packCoTankFrame = false
            groupTools:Update()
            return true
        end
        return baseDisableGroup(self, key)
    end
end
