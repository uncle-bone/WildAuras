-- WildAuras - safe game API helpers (spells, cooldowns, auras, secret values).
local _, WA = ...
local U = {}
WA.Util = U

local function secret(v)
    return issecretvalue and issecretvalue(v) and true or false
end
U.IsSecret = secret

function U.Number(v)
    if secret(v) then return nil end
    if type(v) == "number" and v == v then return v end
    return nil
end

function U.Str(v)
    if secret(v) then return nil end
    if type(v) == "string" and v ~= "" then return v end
    return nil
end

function U.Bool(v)
    if secret(v) then return nil end
    if v == true then return true end
    if v == false then return false end
    return nil
end

function U.Truthy(v)
    if secret(v) then return nil end
    local b = U.Bool(v)
    if b ~= nil then return b end
    if type(v) == "number" then return v ~= 0 end
    return v ~= nil and v ~= false and v ~= 0
end

function U.FormatTime(rem)
    rem = tonumber(rem) or 0
    if rem <= 0 then return "" end
    if rem >= 60 then
        local m = math.floor(rem / 60)
        local s = math.floor(rem % 60)
        return string.format("%d:%02d", m, s)
    elseif rem >= 10 then
        return tostring(math.ceil(rem))
    else
        return string.format("%.1f", rem)
    end
end

function U.FormatDuration(rem)
    rem = tonumber(rem) or 0
    if rem <= 0 then return "" end
    if rem >= 60 then
        return string.format("%d:%02d", math.floor(rem / 60), math.floor(rem % 60))
    elseif rem >= 3 then
        return tostring(math.ceil(rem))
    else
        return string.format("%.1f", rem)
    end
end

-- Spells ---------------------------------------------------------------------
-- In combat spell names can be secret. Remember every readable name so name
-- lookups keep working in combat.
-- The spell tooltip stays readable in combat on Forever. Use its name line when
-- the spell info functions are hidden.
local function TooltipSpellName(id)
    if not (C_TooltipInfo and C_TooltipInfo.GetSpellByID) then return nil end
    local ok, data = pcall(C_TooltipInfo.GetSpellByID, id)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
    -- The first tooltip row is the spell name. Never fall through to the
    -- description rows.
    local first = data.lines[1]
    local txt = type(first) == "table" and U.Str(first.leftText) or nil
    return txt
end

local spellNameCache = {}
local spellNameMiss = {}
local RESTRICTED_RETRY = 30
local MISS_RETRY = 300
-- A tooltip build allocates a full tooltip table. In combat a hidden spell name
-- can need one, but never more than a few per second.
local TOOLTIP_MAX_PER_SEC = 4
local tooltipWindowStart, tooltipWindowCount = 0, 0
local function TakeTooltipSlot(now)
    if now - tooltipWindowStart >= 1 then
        tooltipWindowStart, tooltipWindowCount = now, 0
    end
    if tooltipWindowCount >= TOOLTIP_MAX_PER_SEC then return false end
    tooltipWindowCount = tooltipWindowCount + 1
    return true
end

-- True in combat lockdown, when the client can hide spell data.
local function InCombatNow()
    return (InCombatLockdown and InCombatLockdown()) and true or false
end

function U.SpellName(id)
    if not id then return nil end
    local cached = spellNameCache[id]
    if cached then return cached end
    local now = (GetTime and GetTime()) or 0
    local missAt = spellNameMiss[id]
    if missAt and missAt > now then return nil end
    local hidden = false
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, id)
        if ok then
            local v = U.Str(name)
            if v then spellNameCache[id] = v; return v end
            if secret(name) then hidden = true end
        end
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        if ok and type(info) == "table" then
            local raw = info.name
            local v = U.Str(raw)
            if v then spellNameCache[id] = v; return v end
            if secret(raw) then hidden = true end
        end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, id)
        if ok then
            local v = U.Str(name)
            if v then spellNameCache[id] = v; return v end
            if secret(name) then hidden = true end
        end
    end
    -- Building a tooltip allocates a full tooltip table. Ask for it only when
    -- the spell info functions hide their answer (combat), never for a plain
    -- miss such as an item ID in a buff list.
    if hidden then
        if TakeTooltipSlot(now) then
            local tipName = TooltipSpellName(id)
            if tipName then spellNameCache[id] = tipName; return tipName end
            -- Try again later: a spell ID can become readable after the fight.
            spellNameMiss[id] = now + RESTRICTED_RETRY
            return nil
        end
        -- The tooltip budget for this second is used up: check again shortly.
        spellNameMiss[id] = now + 1
        return nil
    end
    -- A plain miss never builds a tooltip. Check again much later in case the
    -- ID becomes known, for example a spell learned after this call.
    spellNameMiss[id] = now + MISS_RETRY
    return nil
end

local function TextureValue(tex)
    if secret(tex) then return nil end
    -- Modern clients return a fileID number; older ones return a path string.
    if type(tex) == "number" and tex > 0 then return tex end
    if type(tex) == "string" and tex ~= "" then return tex end
    return nil
end
U.TextureValue = TextureValue

-- Accepts a spell ID or a spell name. Tries the icon list, the full spell info
-- and the older global so a missing icon on one path does not show a "?".
local spellTextureCache = {}
local spellTextureMiss = {}
function U.SpellTexture(id)
    if not id then return nil end
    local cached = spellTextureCache[id]
    if cached then return cached end
    local now = (GetTime and GetTime()) or 0
    local missAt = spellTextureMiss[id]
    if missAt and missAt > now then return nil end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, a, b, c = pcall(C_Spell.GetSpellTexture, id)
        if ok then
            local v = TextureValue(a) or TextureValue(b) or TextureValue(c)
            if v then spellTextureCache[id] = v; return v end
        end
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        if ok and type(info) == "table" then
            local v = TextureValue(info.iconID) or TextureValue(info.originalIconID)
            if v then spellTextureCache[id] = v; return v end
        end
    end
    if GetSpellTexture then
        local ok, tex = pcall(GetSpellTexture, id)
        if ok then
            local v = TextureValue(tex)
            if v then spellTextureCache[id] = v; return v end
        end
    end
    if InCombatNow() then
        spellTextureMiss[id] = now + RESTRICTED_RETRY
    else
        spellTextureMiss[id] = now + MISS_RETRY
    end
    return nil
end

function U.SpellInfo(id)
    local name = U.SpellName(id)
    local icon = U.SpellTexture(id)
    if not icon and name then icon = U.SpellTexture(name) end
    return name, icon
end

function U.SpellIdByName(name)
    if not name then return nil end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, name)
        if ok and type(info) == "table" then
            local id = U.Number(info.spellID)
            if id and id > 0 then return id end
        end
    end
    return nil
end

local spellBook = {
    byName = {}, rankOf = {}, ids = {}, list = {}, names = {}, ranksByName = {}, entryByName = {},
    dirty = true,
}
local spellBookEpoch = 0
local powerCostCache = {}

function U.InvalidateSpellBook()
    spellBook.dirty = true
    powerCostCache = {}
end

function U.SpellBookEpoch()
    return spellBookEpoch
end

function U.IsSpellBookDirty()
    return spellBook.dirty == true
end

local function PlayerBank()
    if Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player ~= nil then
        return Enum.SpellBookSpellBank.Player
    end
    return "player"
end

local function ParseRank(v)
    if type(v) == "number" then return v end
    if type(v) == "string" then return tonumber(v:match("(%d+)")) end
    return nil
end

-- Read one spellbook slot. Forever exposes the item name through GetSpellBookItemName
-- while the spell ID may come from several APIs.
local function ItemInfo(slot, bank)
    local name, rank, id, passive, offSpec, icon
    if C_SpellBook and C_SpellBook.GetSpellBookItemName then
        local ok, n, sub = pcall(C_SpellBook.GetSpellBookItemName, slot, bank)
        if ok then name = U.Str(n); rank = ParseRank(sub) end
    end
    if C_SpellBook and C_SpellBook.GetSpellBookItemInfo then
        local ok, a, b = pcall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
        if ok and type(a) == "table" then
            id = U.Number(a.spellID)
            icon = TextureValue(a.iconID)
            if a.isPassive == true then passive = true end
            if a.isOffSpec == true then offSpec = true end
            if not name then name = U.Str(a.name) end
            if not rank then rank = ParseRank(a.rank) end
        elseif ok and type(a) ~= "table" then
            id = U.Number(b) or (type(a) == "number" and U.Number(a) or nil)
        end
    end
    if not id and C_SpellBook and C_SpellBook.GetSpellBookItemSpellID then
        local ok, sid = pcall(C_SpellBook.GetSpellBookItemSpellID, slot, bank)
        if ok then id = U.Number(sid) end
    end
    if not id and C_SpellBook and C_SpellBook.GetSpellBookItemType then
        local ok, a, b = pcall(C_SpellBook.GetSpellBookItemType, slot, bank)
        if ok then id = U.Number(b) or U.Number(a) end
    end
    if not name and id then name = U.SpellName(id) end
    return name, rank, id, passive, offSpec, icon
end

local function AddKnown(name, rank, id, skip, lineName, icon)
    if skip then return end
    name = U.Str(name)
    if not name then return end
    spellBook.names[name] = true
    local entry = spellBook.entryByName[name]
    if not entry then
        entry = { name = name, id = id, line = lineName, icon = icon }
        spellBook.entryByName[name] = entry
        spellBook.list[#spellBook.list + 1] = entry
        spellBook.byName[name] = id
        spellBook.rankOf[name] = rank
    elseif id then
        if lineName and not entry.line then entry.line = lineName end
        if icon and not entry.icon then entry.icon = icon end
        local oldRank = spellBook.rankOf[name]
        local replace = false
        if not entry.id then
            replace = true
        elseif rank and oldRank then
            replace = rank >= oldRank
        elseif rank then
            replace = true
        elseif oldRank == nil then
            replace = true
        end
        if replace then
            entry.id = id
            if icon then entry.icon = icon end
            spellBook.byName[name] = id
            if rank then spellBook.rankOf[name] = rank end
        end
    end
    if id then
        spellBook.ids[id] = true
        local ranks = spellBook.ranksByName[name]
        if not ranks then ranks = {}; spellBook.ranksByName[name] = ranks end
        local dup = false
        for _, rid in ipairs(ranks) do if rid == id then dup = true; break end end
        if not dup then ranks[#ranks + 1] = id end
    end
end

-- Expanded rank lists per spell ID, valid for one spellbook epoch.
local expandCache = {}
local function ScanSpellBook()
    if not spellBook.dirty then return end
    -- A spellbook scan in combat is costly and can read hidden data. Keep the
    -- last known spellbook until the fight ends.
    if spellBookEpoch > 0 and InCombatNow() then return end
    spellBook.dirty = false
    spellBook.byName = {}
    spellBook.rankOf = {}
    spellBook.ids = {}
    spellBook.list = {}
    spellBook.names = {}
    spellBook.ranksByName = {}
    spellBook.entryByName = {}
    local found = false
    local add = function(name, rank, id, skip, lineName, icon)
        if skip then return end
        if name or id then found = true end
        AddKnown(name, rank, id, false, lineName, icon)
    end
    local bank = PlayerBank()
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines
        and (C_SpellBook.GetSpellBookItemName or C_SpellBook.GetSpellBookItemInfo) then
        pcall(function()
            local lines = 1
            local okN, n = pcall(C_SpellBook.GetNumSpellBookSkillLines)
            if okN and U.Number(n) then lines = n end
            local scanned = 0
            for line = 1, lines do
                local offset, count = (line - 1) * 12, 12
                local lineName
                if C_SpellBook.GetSpellBookSkillLineInfo then
                    local okL, li = pcall(C_SpellBook.GetSpellBookSkillLineInfo, line)
                    if okL and type(li) == "table" then
                        local off = U.Number(li.itemIndexOffset)
                        if off then offset = off end
                        local c = U.Number(li.numSpellBookItems) or U.Number(li.numSpells)
                        if c and c > 0 then count = c end
                        lineName = U.Str(li.name) or U.Str(li.displayName)
                    end
                end
                for slot = offset + 1, offset + count do
                    if slot > 0 and slot <= 1400 then
                        local name, rank, id, passive, offSpec, icon = ItemInfo(slot, bank)
                        if name or id then
                            add(name, rank, id, offSpec or passive, lineName, icon)
                            scanned = scanned + 1
                        end
                    end
                end
                if scanned > 1200 then break end
            end
        end)
    end
    if not found then
        local legacyNames = GetSpellBookItemName
        if legacyNames then
            pcall(function()
                for i = 1, 1400 do
                    local ok, nm, sub = pcall(legacyNames, i, "spell")
                    if not ok or not U.Str(nm) then break end
                    local id, icon
                    if GetSpellBookItemInfo then
                        local ok2, a, b = pcall(GetSpellBookItemInfo, i, "spell")
                        if ok2 then
                            if type(a) == "table" then id = U.Number(a.spellID); icon = TextureValue(a.iconID)
                            else id = U.Number(b) or (type(a) == "number" and U.Number(a) or nil) end
                        end
                    end
                    if not id and C_SpellBook and C_SpellBook.GetSpellBookItemType then
                        local okT, ta, tb = pcall(C_SpellBook.GetSpellBookItemType, i, bank)
                        if okT then id = U.Number(tb) or U.Number(ta) end
                    end
                    add(nm, ParseRank(sub), id, false, nil, icon)
                end
            end)
        end
    end
    spellBookEpoch = spellBookEpoch + 1
    expandCache = {}
end

-- Run a pending spellbook scan now when combat allows it.
function U.ScanSpellBookNow()
    ScanSpellBook()
end

local function DirectSpellKnown(id)
    if C_SpellBook then
        if C_SpellBook.IsSpellKnownOrOverridesKnown then
            local ok, known = pcall(C_SpellBook.IsSpellKnownOrOverridesKnown, id)
            if ok and U.Bool(known) == true then return true end
        end
        if C_SpellBook.IsSpellKnown then
            local ok, known = pcall(C_SpellBook.IsSpellKnown, id)
            if ok and U.Bool(known) == true then return true end
            local ok2, known2 = pcall(C_SpellBook.IsSpellKnown, id, PlayerBank())
            if ok2 and U.Bool(known2) == true then return true end
        end
        if C_SpellBook.IsSpellKnownIncludingPet then
            local ok, known = pcall(C_SpellBook.IsSpellKnownIncludingPet, id)
            if ok and U.Bool(known) == true then return true end
        end
    end
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, id)
        if ok and U.Bool(known) == true then return true end
    end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, id)
        if ok and U.Bool(known) == true then return true end
    end
    return false
end

function U.IsSpellKnownExact(id)
    id = tonumber(id)
    if not id then return false end
    if spellBook.dirty then ScanSpellBook() end
    if spellBook.ids[id] then return true end
    return DirectSpellKnown(id)
end

local function CleanSpellName(name)
    if type(name) ~= "string" then return nil end
    local s = name
    s = s:gsub("%s*%[[^%]]*%]%s*$", "")
    s = s:gsub("^%s*%d+%.%s*", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" or s == name then return nil end
    return s
end

local function NameCandidates(id, names)
    local out, seen = {}, {}
    local function add(n)
        if type(n) ~= "string" then return end
        n = n:gsub("^%s+", ""):gsub("%s+$", "")
        if n == "" or seen[n] then return end
        seen[n] = true
        out[#out + 1] = n
    end
    if id then
        add(U.SpellName(id))
    end
    if names then
        for _, n in ipairs(names) do
            add(n)
            add(CleanSpellName(n))
        end
        if id then
            local real = U.SpellName(id)
            local cleaned = CleanSpellName(real)
            if cleaned then add(cleaned) end
        end
    end
    return out
end

-- Returns the spell ID to use (highest known rank with the same name), or nil.
-- names: optional list of fallback spell names (used when an unlearned rank has no spell data yet).
function U.FindKnownSpell(id, names)
    if not id and not (names and #names > 0) then return nil end
    if spellBook.dirty then ScanSpellBook() end
    local candidates = NameCandidates(id, names)
    for _, n in ipairs(candidates) do
        local known = spellBook.byName[n]
        if known then return known end
    end
    if id and spellBook.ids[id] then return id end
    for _, n in ipairs(candidates) do
        if spellBook.names[n] then
            if id then return id end
            break
        end
    end
    if id and DirectSpellKnown(id) then return id end
    return nil
end

function U.KnownRanks(name)
    if spellBook.dirty then ScanSpellBook() end
    if not name then return {} end
    return spellBook.ranksByName[name] or {}
end

function U.ExpandSpellIds(ids)
    if spellBook.dirty then ScanSpellBook() end
    local epoch = spellBookEpoch
    local now = (GetTime and GetTime()) or 0
    local out, seen = {}, {}
    for _, id in ipairs(ids or {}) do
        if id and not seen[id] then
            local entry = expandCache[id]
            -- A name that was not readable yet is retried after 30 s, or at
            -- once when another caller fills the name cache.
            if not entry or entry.epoch ~= epoch
                or (not entry.final and (spellNameCache[id] or (entry.retryAt and now >= entry.retryAt))) then
                local list = { id }
                local name = spellNameCache[id] or U.SpellName(id)
                if name then
                    local ranks = spellBook.ranksByName[name]
                    if ranks then
                        for _, rid in ipairs(ranks) do
                            if rid ~= id then list[#list + 1] = rid end
                        end
                    end
                end
                entry = { epoch = epoch, ids = list, final = name ~= nil, retryAt = (not name) and (now + 30) or nil }
                expandCache[id] = entry
            end
            for _, rid in ipairs(entry.ids) do
                if not seen[rid] then seen[rid] = true; out[#out + 1] = rid end
            end
        end
    end
    return out
end

-- Map a cast spell ID (any rank) to a tracked spell ID with the same name.
function U.MatchTrackedId(castId, ids)
    if not castId then return nil end
    for _, id in ipairs(ids or {}) do
        if id == castId then return id end
    end
    local name = U.SpellName(castId)
    if not name then return nil end
    for _, id in ipairs(ids or {}) do
        local other = U.SpellName(id)
        if other and other == name then return id end
    end
    return nil
end

function U.IsSpellKnown(id, names)
    return U.FindKnownSpell(id, names) ~= nil
end

-- Set text on a FontString and cut it with an ellipsis when it is wider than maxWidth.
-- The result is cached on the FontString so repeated updates of the same text are cheap.
function U.FitText(fs, text, maxWidth)
    if not fs then return text end
    -- Midnight secret values cannot be measured or compared. Show the text as-is.
    if secret(maxWidth) then
        fs._waFitCache = nil
        if fs.SetText then pcall(fs.SetText, fs, text or "") end
        fs._waFitShown = text or ""
        return text
    end
    if secret(text) then
        fs._waFitCache = nil
        if fs.SetText then pcall(fs.SetText, fs, text) end
        return text
    end
    text = tostring(text or "")
    if secret(text) then
        fs._waFitCache = nil
        if fs.SetText then pcall(fs.SetText, fs, text) end
        return text
    end
    if not maxWidth or maxWidth <= 0 then
        if fs.SetText then pcall(fs.SetText, fs, text) end
        fs._waFitShown = text
        return text
    end
    local cache = fs._waFitCache
    if cache and not secret(cache.raw) and cache.raw == text and cache.max == maxWidth then
        -- Truncated text is written again because the same FontString can also
        -- be filled by SetFormattedText. Plain text is written only when needed.
        if cache.out ~= cache.raw then
            if fs.SetText then pcall(fs.SetText, fs, cache.out) end
            fs._waFitShown = cache.out
        elseif fs.SetText and fs._waFitShown ~= cache.out then
            pcall(fs.SetText, fs, cache.out)
            fs._waFitShown = cache.out
        end
        return cache.out
    end
    if not fs.SetText then return text end
    pcall(fs.SetText, fs, text)
    fs._waFitShown = text
    local okW, sw = pcall(fs.GetStringWidth, fs)
    if secret(sw) then
        fs._waFitCache = nil
        return text
    end
    local width = okW and tonumber(sw) or nil
    if secret(width) then
        fs._waFitCache = nil
        return text
    end
    if not width or width <= maxWidth then
        fs._waFitCache = { raw = text, max = maxWidth, out = text }
        return text
    end
    local ellipsis = "..."
    local function Measure(str)
        pcall(fs.SetText, fs, str)
        local ok, w = pcall(fs.GetStringWidth, fs)
        if not ok or secret(w) then return nil end
        w = tonumber(w)
        if secret(w) then return nil end
        return w
    end
    local ellipsisWidth = Measure(ellipsis)
    if not ellipsisWidth then
        pcall(fs.SetText, fs, text)
        fs._waFitCache = nil
        return text
    end
    if ellipsisWidth > maxWidth then
        pcall(fs.SetText, fs, "")
        fs._waFitShown = ""
        fs._waFitCache = { raw = text, max = maxWidth, out = "" }
        return ""
    end
    local lo, hi = 0, #text
    while lo < hi do
        local mid = math.ceil((lo + hi) / 2)
        local w = Measure(text:sub(1, mid) .. ellipsis)
        if not w then
            pcall(fs.SetText, fs, text)
            fs._waFitCache = nil
            return text
        end
        if w <= maxWidth then lo = mid else hi = mid - 1 end
    end
    local out = text:sub(1, lo):gsub("%s+$", "") .. ellipsis
    pcall(fs.SetText, fs, out)
    fs._waFitShown = out
    fs._waFitCache = { raw = text, max = maxWidth, out = out }
    return out
end

function U.SpellbookList()
    if spellBook.dirty then ScanSpellBook() end
    return spellBook.list
end

function U.FindSpellIdByName(text)
    if type(text) ~= "string" then return nil end
    local query = text:lower():gsub("^%s+", ""):gsub("%s+$", "")
    if query == "" then return nil end
    if spellBook.dirty then ScanSpellBook() end
    for name, id in pairs(spellBook.byName) do
        if name:lower() == query then return id, name end
    end
    for name, id in pairs(spellBook.byName) do
        if name:lower():find(query, 1, true) then return id, name end
    end
    return nil
end

-- Cooldowns ------------------------------------------------------------------
function U.Cooldown(id, fallbackName)
    local start, dur, enabled, modRate = 0, 0, nil, 1
    local name = U.SpellName(id) or fallbackName
    local blocked = false
    -- "blocked" means the modern call returned hidden numbers; the name retry
    -- and the older globals would only repeat that hidden answer.
    if C_Spell and C_Spell.GetSpellCooldown then
        for pass = 1, 2 do
            local arg = (pass == 1) and id or name
            if not arg or (pass == 2 and blocked) then break end
            local ok, cd = pcall(C_Spell.GetSpellCooldown, arg)
            if ok and type(cd) == "table" then
                if issecrettable and issecrettable(cd) then
                    blocked = true
                elseif secret(cd.startTime) or secret(cd.duration) then
                    blocked = true
                else
                    local s0, d0 = U.Number(cd.startTime), U.Number(cd.duration)
                    if d0 and d0 > 0 then
                        start, dur = s0 or 0, d0
                        enabled = U.Bool(cd.isEnabled) or enabled
                        modRate = U.Number(cd.modRate) or modRate
                        break
                    end
                end
            end
        end
    end
    if dur == 0 and not blocked and GetSpellCooldown then
        local ok, s0, d0, e0, r0 = pcall(GetSpellCooldown, id)
        if ok then
            start = U.Number(s0) or start
            dur = U.Number(d0) or dur
            enabled = U.Bool(e0) or enabled
            modRate = U.Number(r0) or modRate
        end
        if dur == 0 and name then
            local ok2, s1, d1, e1, r1 = pcall(GetSpellCooldown, name)
            if ok2 then
                start = U.Number(s1) or start
                dur = U.Number(d1) or dur
                enabled = U.Bool(e1) or enabled
                modRate = U.Number(r1) or modRate
            end
        end
    end
    local now = GetTime()
    local remaining = 0
    if start and dur and dur > 0 then
        remaining = math.max(0, start + dur - now)
    end
    local obj = nil
    -- Short cooldowns (and the GCD, where the duration reads 0) need the
    -- duration object for the swipe. In combat the numbers are secret, so ask
    -- for the object there too.
    if C_Spell and C_Spell.GetSpellCooldownDuration and (dur <= 1.5 or blocked) then
        for pass = 1, 2 do
            local arg = (pass == 1) and id or name
            if not arg then break end
            local okD, o = pcall(C_Spell.GetSpellCooldownDuration, arg, true)
            if okD and o then
                local running = true
                local okZ, z = pcall(o.IsZero, o)
                if okZ and not secret(z) then running = (z == false) end
                if running then obj = o; break end
            end
        end
    end
    return start, dur, enabled, remaining, modRate, obj
end

-- Spell duration in seconds, read from the spell tooltip (works for every rank).
local durationCache = {}
local durationMiss = {}
function U.SpellDuration(id)
    if not id then return nil end
    if durationCache[id] ~= nil then return durationCache[id] or nil end
    local now = (GetTime and GetTime()) or 0
    local missAt = durationMiss[id]
    if missAt and missAt > now then return nil end
    local secs = nil
    if C_TooltipInfo and C_TooltipInfo.GetSpellByID then
        local ok, data = pcall(C_TooltipInfo.GetSpellByID, id)
        if ok and type(data) == "table" and type(data.lines) == "table" then
            local best = nil
            for _, line in ipairs(data.lines) do
                local txt = U.Str(line and line.leftText)
                if txt then
                    local low = txt:lower()
                    -- Skip only the tooltip header rows ("3 sec cast", "Instant",
                    -- "Channelled, 15 sec", "2 min cooldown", "10 sec recharge").
                    -- A description may mention casting time or a cooldown and
                    -- still hold the effect duration.
                    local header = low:match("^%d+%.?%d*%s*sec%s*cast") or low:match("^instant")
                        or low:match("^channel") or low:match("^%d+%.?%d*%s*min%s*cooldown")
                        or low:match("^%d+%.?%d*%s*sec%s*cooldown")
                        or low:match("^%d+%.?%d*%s*min%s*recharge")
                        or low:match("^%d+%.?%d*%s*sec%s*recharge")
                    if not header then
                        -- A bleed can name the tick period first ("every 3 sec for 15 sec").
                        -- The effect length is the longest time on the line.
                        for num in txt:gmatch("(%d+%.?%d*)%s*sec") do
                            local v = tonumber(num)
                            if v and v > 0 and (not best or v > best) then best = v end
                        end
                        for num in txt:gmatch("(%d+%.?%d*)%s*min") do
                            local v = tonumber(num)
                            if v and v > 0 then
                                v = v * 60
                                if not best or v > best then best = v end
                            end
                        end
                    end
                end
            end
            secs = best
        end
    end
    if not secs then
        local defaults = { [1978] = 15, [3043] = 15, [3044] = 15, [3045] = 15, [14269] = 15 }
        secs = defaults[id]
    end
    -- Only a real duration is cached. A miss is checked again later, because
    -- spell data can still load after this call.
    if secs then
        durationCache[id] = secs
    elseif InCombatLockdown and InCombatLockdown() then
        durationMiss[id] = now + RESTRICTED_RETRY
    else
        durationMiss[id] = now + MISS_RETRY
    end
    return secs
end

-- True when the spell can be cast on hostile targets. Nil when the client has no such API.
function U.IsHarmfulSpell(id)
    if not id then return nil end
    if C_Spell and C_Spell.IsSpellHarmful then
        local ok, value = pcall(C_Spell.IsSpellHarmful, id)
        if ok then
            local b = U.Bool(value)
            if b ~= nil then return b end
        end
    end
    if IsHarmfulSpell then
        local ok, value = pcall(IsHarmfulSpell, id)
        if ok then
            local b = U.Bool(value)
            if b ~= nil then return b end
        end
    end
    return nil
end

function U.Charges(id, fallbackName)
    local charges, maxCharges, start, dur
    local name = U.SpellName(id) or fallbackName
    local blocked = false
    if C_Spell and C_Spell.GetSpellCharges then
        for pass = 1, 2 do
            local arg = (pass == 1) and id or name
            if not arg or (pass == 2 and blocked) then break end
            local ok, tbl = pcall(C_Spell.GetSpellCharges, arg)
            if ok and type(tbl) == "table" then
                if issecrettable and issecrettable(tbl) then
                    blocked = true
                elseif secret(tbl.currentCharges) or secret(tbl.maxCharges)
                    or secret(tbl.cooldownStartTime) or secret(tbl.cooldownDuration) then
                    blocked = true
                else
                    charges = U.Number(tbl.currentCharges)
                    maxCharges = U.Number(tbl.maxCharges)
                    start = U.Number(tbl.cooldownStartTime)
                    dur = U.Number(tbl.cooldownDuration)
                    if charges ~= nil then break end
                end
            end
        end
    end
    if charges == nil and not blocked and GetSpellCharges then
        local ok, c, m, s, d = pcall(GetSpellCharges, id)
        if ok then
            charges, maxCharges, start, dur = U.Number(c), U.Number(m), U.Number(s), U.Number(d)
        end
        if charges == nil and name then
            local ok2, c1, m1, s1, d1 = pcall(GetSpellCharges, name)
            if ok2 then
                charges, maxCharges, start, dur = U.Number(c1), U.Number(m1), U.Number(s1), U.Number(d1)
            end
        end
    end
    return charges, maxCharges, start, dur
end

local POWER_TYPE_TOKENS = {
    MANA = 0, RAGE = 1, FOCUS = 2, ENERGY = 3, RUNIC_POWER = 6, LUNAR_POWER = 8,
    MAELSTROM = 11, INSANITY = 13, FURY = 17, PAIN = 18, ESSENCE = 19,
}
local POWER_TYPE_NAMES = {
    mana = 0, rage = 1, focus = 2, energy = 3, ["runic power"] = 6, ["lunar power"] = 8,
    maelstrom = 11, insanity = 13, fury = 17, pain = 18, essence = 19,
}

local function NormalizePowerType(v)
    if type(v) == "number" then return v end
    if type(v) == "string" then
        local up = v:upper():gsub("%s+", "_")
        if POWER_TYPE_TOKENS[up] ~= nil then return POWER_TYPE_TOKENS[up] end
        local mapped = POWER_TYPE_NAMES[v:lower()]
        if mapped ~= nil then return mapped end
    end
    return 0
end

local function ReadPowerCostTable(arg)
    if arg == nil then return nil end
    local cost
    if C_Spell and C_Spell.GetSpellPowerCost then
        local ok, v = pcall(C_Spell.GetSpellPowerCost, arg)
        if ok and type(v) == "table" and not (issecrettable and issecrettable(v)) then cost = v end
    end
    if type(cost) ~= "table" and GetSpellPowerCost then
        local ok, v = pcall(GetSpellPowerCost, arg)
        if ok and type(v) == "table" and not (issecrettable and issecrettable(v)) then cost = v end
    end
    return cost
end

-- Power cost list for a spell. Handles plain cost, minCost, costPercent (for example
-- Druid shapeshift costs that are a percent of base mana) and costPerSec channels.
-- Cached for a short time so aura/talent cost changes on procs show up quickly.
function U.PowerCosts(id, fallbackName)
    if not id and not fallbackName then return {} end
    local epoch = spellBookEpoch
    local now = (GetTime and GetTime()) or 0
    local key = tostring(id) .. "|" .. tostring(fallbackName or "")
    local cached = powerCostCache[key]
    if cached and cached.epoch == epoch and (now - (cached.at or 0)) < 0.25 then return cached.list end
    local raw = ReadPowerCostTable(id)
    if (type(raw) ~= "table" or #raw == 0) and fallbackName then
        local other = ReadPowerCostTable(fallbackName)
        if type(other) == "table" and #other > 0 then raw = other end
    end
    local list, seen = {}, {}
    if type(raw) == "table" then
        for _, e in ipairs(raw) do
            if type(e) == "table" and not (issecrettable and issecrettable(e)) then
                local req, has = e.requiredAuraID, e.hasRequiredAura
                if (req == nil and has == nil) or req == 0 or has == true then
                    local ptype = NormalizePowerType(e.type or e.powerType or e.name)
                    local cost = U.Number(e.cost) or 0
                    local minCost = U.Number(e.minCost) or 0
                    if cost <= 0 and minCost > 0 then cost = minCost end
                    local pct = U.Number(e.costPercent) or 0
                    local perSec = U.Number(e.costPerSec) or 0
                    if cost > 0 or pct > 0 or perSec > 0 then
                        local dedup = tostring(ptype) .. "|" .. string.format("%.4f", cost) .. "|" .. string.format("%.4f", pct) .. "|" .. string.format("%.4f", perSec)
                        if not seen[dedup] then
                            seen[dedup] = true
                            list[#list + 1] = { powerType = ptype, cost = cost, percent = pct, costPerSec = perSec }
                        end
                    end
                end
            elseif type(e) == "number" and e > 0 then
                local dedup = "0|" .. string.format("%.4f", e) .. "|0.0000|0.0000"
                if not seen[dedup] then
                    seen[dedup] = true
                    list[#list + 1] = { powerType = 0, cost = e, percent = 0, costPerSec = 0 }
                end
            end
        end
    end
    powerCostCache[key] = { epoch = epoch, at = now, list = list }
    return list
end

-- Maximum power pool used to turn a costPercent into a real amount.
function U.CostPowerMax(ptype)
    ptype = NormalizePowerType(ptype or 0)
    local max
    if UnitPowerMax then
        local ok, v = pcall(UnitPowerMax, "player", ptype)
        local n = ok and U.Number(v) or nil
        if n and n > 0 then max = n end
    end
    if not max then return nil end
    if ptype == 0 and UnitStat then
        local okI, rawInt = pcall(UnitStat, "player", 4)
        local int = okI and U.Number(rawInt) or nil
        if int and int > 20 then
            -- Base mana = maximum mana minus the bonus from Intellect.
            local base = max - 15 * (int - 20)
            if base and base > 0 and base <= max then return base end
        end
    end
    return max
end
function U.PowerCostAmount(entry)
    if type(entry) ~= "table" then return 0 end
    local req = tonumber(entry.cost) or 0
    if req <= 0 and (tonumber(entry.percent) or 0) > 0 then
        local max = U.CostPowerMax(entry.powerType or 0)
        if max then req = max * (tonumber(entry.percent) or 0) / 100 end
    end
    if req <= 0 and (tonumber(entry.costPerSec) or 0) > 0 then
        -- Check that the player has at least one second of channel cost.
        req = tonumber(entry.costPerSec) or 0
    end
    if req > 0 then return req end
    return 0
end
function U.ManaCost(id, fallbackName)
    for _, e in ipairs(U.PowerCosts(id, fallbackName)) do
        if (e.powerType or 0) == 0 then
            local amt = U.PowerCostAmount(e)
            if amt > 0 then return amt end
        end
    end
    return nil
end
-- True when the player does not have enough of a power for the spell.
-- Checks every power type in the cost list: mana, rage, energy, focus and so on.
function U.NotEnoughResource(id, fallbackName)
    local list = U.PowerCosts(id, fallbackName)
    if not list or #list == 0 then return false end
    for _, e in ipairs(list) do
        local amt = U.PowerCostAmount(e)
        if amt > 0 and UnitPower then
            local ptype = e.powerType or 0
            local ok, v = pcall(UnitPower, "player", ptype)
            local cur = ok and U.Number(v) or nil
            if cur and cur + 0.01 < amt then
                return true, ptype, amt, cur
            end
        end
    end
    return false
end

function U.IsUsable(id, fallbackName)
    local name = U.SpellName(id) or fallbackName
    -- An answered secret value means asking again by name or through the older
    -- global cannot help.
    for pass = 1, 2 do
        local arg = (pass == 1) and id or name
        if arg then
            local answered = false
            if C_Spell and C_Spell.IsSpellUsable then
                local ok, usable, noMana = pcall(C_Spell.IsSpellUsable, arg)
                if ok then
                    if secret(usable) or secret(noMana) then
                        answered = true
                    else
                        local u = U.Bool(usable)
                        if u ~= nil then return u, U.Bool(noMana) end
                    end
                end
            end
            if not answered and IsUsableSpell then
                local ok, usable, noMana = pcall(IsUsableSpell, arg)
                if ok then
                    if secret(usable) or secret(noMana) then
                        answered = true
                    else
                        local u = U.Bool(usable)
                        if u ~= nil then return u, U.Bool(noMana) end
                    end
                end
            end
            if answered then return true, false end
        end
    end
    return true, false
end

function U.InRange(id, fallbackName)
    local name = U.SpellName(id) or fallbackName
    for pass = 1, 2 do
        local arg = (pass == 1) and id or name
        if arg then
            local answered = false
            if C_Spell and C_Spell.IsSpellInRange then
                local ok, res = pcall(C_Spell.IsSpellInRange, arg, "target")
                if ok then
                    if secret(res) then
                        answered = true
                    else
                        local value = U.Bool(res)
                        if value ~= nil then return value end
                    end
                end
            end
            if not answered and IsSpellInRange then
                local ok, res = pcall(IsSpellInRange, arg, "target")
                if ok then
                    if secret(res) then
                        answered = true
                    else
                        local value = U.Bool(res)
                        if value ~= nil then return value end
                    end
                end
            end
            if answered then return nil end
        end
    end
    return nil
end

function U.HasTarget()
    if not UnitExists then return false end
    local ok, exists = pcall(UnitExists, "target")
    return ok and U.Truthy(exists) == true
end

function U.HasPet()
    if not UnitExists then return false end
    local ok, exists = pcall(UnitExists, "pet")
    if not (ok and U.Truthy(exists)) then return false end
    if UnitIsDeadOrGhost then
        local ok2, dead = pcall(UnitIsDeadOrGhost, "pet")
        if ok2 and U.Bool(dead) then return false end
    end
    return true
end

-- A refused aura read throws in C and costs far more than a skipped read.
-- After a refusal, stop asking for that unit and filter for a few seconds.
local auraBlindUntil = {}
local AURA_PROBE_SECONDS = 5
local function AuraBlindKey(unit, filter)
    return tostring(unit) .. "|" .. tostring(filter)
end
local function IsAuraBlind(unit, filter)
    local until_ = auraBlindUntil[AuraBlindKey(unit, filter)]
    if not until_ then return false end
    local now = (GetTime and GetTime()) or 0
    if now >= until_ then
        auraBlindUntil[AuraBlindKey(unit, filter)] = nil
        return false
    end
    return true
end
local function MarkAuraBlind(unit, filter)
    auraBlindUntil[AuraBlindKey(unit, filter)] = ((GetTime and GetTime()) or 0) + AURA_PROBE_SECONDS
end
function U.ResetAuraBlind()
    auraBlindUntil = {}
end

-- Auras ----------------------------------------------------------------------
local function ReadableAura(aura)
    if type(aura) ~= "table" then return nil end
    if secret(aura) then return nil end
    if issecrettable and issecrettable(aura) then return nil end
    local spellId = U.Number(aura.spellId)
    if not spellId then return nil end
    local expiration = U.Number(aura.expirationTime) or 0
    local duration = U.Number(aura.duration) or 0
    local now = GetTime()
    if expiration > 0 then
        -- Midnight can return large "secret-safe" timestamps; ignore absurd values.
        if expiration > now + 86400 * 30 then expiration = 0 end
    end
    local stack = U.Number(aura.applications) or 0
    local charges = U.Number(aura.charges) or 0
    return {
        spellId = spellId,
        name = U.Str(aura.name),
        icon = TextureValue(aura.icon),
        expirationTime = expiration,
        duration = duration,
        stacks = stack > 0 and stack or charges,
        sourceUnit = U.Str(aura.sourceUnit),
        isHelpful = U.Bool(aura.isHelpful),
    }
end

-- Raw aura list (may hold secret fields); used for name matching in combat.
local rawCache = {}
local rawSecret = {}
function U.GetRawAuras(unit, filter)
    local key = tostring(unit) .. "|" .. tostring(filter)
    if rawCache[key] ~= nil then return rawCache[key] or nil end
    local list = nil
    if IsAuraBlind(unit, filter) then
        rawSecret[key] = true
        rawCache[key] = false
        return nil
    end
    if C_UnitAuras and C_UnitAuras.GetUnitAuras then
        local ok, res = pcall(C_UnitAuras.GetUnitAuras, unit, filter)
        if not ok then
            rawSecret[key] = true
            MarkAuraBlind(unit, filter)
        elseif type(res) == "table" then
            if issecrettable and issecrettable(res) then
                rawSecret[key] = true
                MarkAuraBlind(unit, filter)
            else
                list = res
            end
        end
    end
    rawCache[key] = list or false
    return rawCache[key] or nil
end

-- True when the raw aura list contains fields that cannot be read in combat.
-- In that state a missing match cannot prove that a buff is absent.
local AURA_SECRET_FIELDS = { "spellId", "name", "icon", "expirationTime", "duration", "applications", "charges", "sourceUnit" }
function U.AuraFieldsSecret(unit, filter)
    local key = tostring(unit) .. "|" .. tostring(filter)
    if rawSecret[key] then return true end
    local raw = U.GetRawAuras(unit, filter)
    if type(raw) ~= "table" then return false end
    for _, aura in ipairs(raw) do
        if type(aura) == "table" then
            if (issecrettable and issecrettable(aura)) or secret(aura) then return true end
            for _, field in ipairs(AURA_SECRET_FIELDS) do
                if secret(aura[field]) then return true end
            end
            local sid = aura.spellId
            if sid ~= nil and U.Number(sid) == nil then return true end
        end
    end
    return false
end

function U.CollectAuras(unit, filter)
    local out = {}
    local seen = {}
    if not unit then return out end
    if IsAuraBlind(unit, filter) then return out end
    local got = false
    local refused = false
    if C_UnitAuras and C_UnitAuras.GetUnitAuras then
        local ok, list = pcall(C_UnitAuras.GetUnitAuras, unit, filter)
        if not ok then
            refused = true
        elseif type(list) == "table" then
            if issecrettable and issecrettable(list) then
                refused = true
            else
                got = true
                for _, aura in ipairs(list) do
                    local a = ReadableAura(aura)
                    if a and not seen[a.spellId] then
                        seen[a.spellId] = true
                        out[#out + 1] = a
                    end
                end
            end
        end
    end
    if refused then
        MarkAuraBlind(unit, filter)
        return out
    end
    if not got then
        local getter = (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) or UnitAura
        if getter then
            for i = 1, 255 do
                local ok, aura = pcall(getter, unit, i, filter)
                if not ok then MarkAuraBlind(unit, filter); break end
                if aura == nil then break end
                local a = ReadableAura(aura)
                if a and not seen[a.spellId] then
                    seen[a.spellId] = true
                    out[#out + 1] = a
                end
            end
        end
    end
    return out
end

-- Cache of active auras per unit/filter, rebuilt once per refresh pass.
local auraCache = {}
function U.ResetAuraCache()
    auraCache = {}
    rawCache = {}
    rawSecret = {}
end

local function AuraEarlier(a, b)
    local ea = a.expirationTime > 0 and a.expirationTime or math.huge
    local eb = b.expirationTime > 0 and b.expirationTime or math.huge
    if ea ~= eb then return ea < eb end
    return (a.spellId or 0) < (b.spellId or 0)
end

function U.GetAuraMap(unit, filter)
    local key = tostring(unit) .. "|" .. tostring(filter)
    local map = auraCache[key]
    if map then return map end
    map = {}
    local playerOnly = filter:find("|PLAYER") ~= nil
    local list = U.CollectAuras(unit, filter)
    if playerOnly and #list == 0 then
        -- Some clients reject combined filters; scan the base filter and filter by source below.
        list = U.CollectAuras(unit, (filter:gsub("|PLAYER", "")))
    end
    for _, aura in ipairs(list) do
        if not playerOnly or aura.sourceUnit == nil or aura.sourceUnit == "player" then
            map[aura.spellId] = map[aura.spellId] or {}
            table.insert(map[aura.spellId], aura)
        end
    end
    for _, entries in pairs(map) do
        if #entries > 1 then table.sort(entries, AuraEarlier) end
    end
    auraCache[key] = map
    return map
end

function U.AuraRemaining(aura)
    if not aura or not aura.expirationTime or aura.expirationTime <= 0 then return 0, 0 end
    local now = GetTime()
    local rem = math.max(0, aura.expirationTime - now)
    local dur = aura.duration or 0
    if dur <= 0 and rem > 0 then dur = rem end
    return rem, dur
end

-- Tooltip helpers ------------------------------------------------------------
function U.ShowSpellTooltip(owner, spellID)
    if not spellID or not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    local shown = false
    if GameTooltip.SetSpellByID then
        local ok = pcall(GameTooltip.SetSpellByID, GameTooltip, spellID)
        shown = ok
    end
    if not shown then
        local name = U.SpellName(spellID) or ("Spell #" .. tostring(spellID))
        GameTooltip:SetText(name, 1, 1, 1)
    end
    GameTooltip:Show()
end

function U.HideTooltip()
    if GameTooltip then GameTooltip:Hide() end
end

-- Items (consumables, ammo, shards) -------------------------------------------
function U.ItemCount(id)
    if not id then return 0 end
    if C_Item and C_Item.GetItemCount then
        local ok, n = pcall(C_Item.GetItemCount, id)
        n = ok and U.Number(n) or nil
        if n then return n end
    end
    if GetItemCount then
        local ok, n = pcall(GetItemCount, id, true)
        n = ok and U.Number(n) or nil
        if n then return n end
    end
    return 0
end

function U.ItemName(id)
    if not id then return nil end
    if C_Item and C_Item.GetItemNameByID then
        local ok, n = pcall(C_Item.GetItemNameByID, id)
        if ok and U.Str(n) then return U.Str(n) end
    end
    if C_Item and C_Item.GetItemInfo then
        local ok, n = pcall(C_Item.GetItemInfo, id)
        if ok and U.Str(n) then return U.Str(n) end
    end
    if GetItemInfo then
        local ok, n = pcall(GetItemInfo, id)
        if ok and U.Str(n) then return U.Str(n) end
    end
    return nil
end

function U.ItemIcon(id)
    if not id then return nil end
    if C_Item and C_Item.GetItemIconByID then
        local ok, tex = pcall(C_Item.GetItemIconByID, id)
        if ok then
            local v = TextureValue(tex)
            if v then return v end
        end
    end
    if GetItemIcon then
        local ok, tex = pcall(GetItemIcon, id)
        if ok then
            local v = TextureValue(tex)
            if v then return v end
        end
    end
    if GetItemInfo then
        local ok, _, _, _, _, _, _, _, _, _, tex = pcall(GetItemInfo, id)
        if ok then
            local v = TextureValue(tex)
            if v then return v end
        end
    end
    return nil
end

function U.ItemCooldown(id)
    if not id then return nil end
    local now = GetTime()
    local function Check(ok, start, dur)
        if not ok then return nil end
        start, dur = U.Number(start), U.Number(dur)
        if start and dur and dur > 1.5 and start + dur > now then return start, dur end
        return nil
    end
    if C_Container and C_Container.GetItemCooldown then
        local s, d = Check(pcall(C_Container.GetItemCooldown, id))
        if s then return s, d end
    end
    if C_Item and C_Item.GetItemCooldown then
        local s, d = Check(pcall(C_Item.GetItemCooldown, id))
        if s then return s, d end
    end
    if GetItemCooldown then
        local s, d = Check(pcall(GetItemCooldown, id))
        if s then return s, d end
    end
    return nil
end

function U.ShowItemTooltip(owner, itemID)
    if not itemID or not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    local shown = false
    if GameTooltip.SetItemByID then
        shown = pcall(GameTooltip.SetItemByID, GameTooltip, itemID)
    end
    if not shown then
        local name = nil
        if C_Item and C_Item.GetItemNameByID then
            local ok, n = pcall(C_Item.GetItemNameByID, itemID)
            if ok then name = U.Str(n) end
        end
        GameTooltip:SetText(name or ("Item #" .. tostring(itemID)), 1, 1, 1)
    end
    GameTooltip:Show()
end
