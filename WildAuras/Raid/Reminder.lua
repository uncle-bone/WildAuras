-- WildAuras - Raid Reminder: missing class buffs, stances and tracked buffs.
local _, WA = ...
local U = WA.Util
local M = WA.Media

local reminders = {}
WA.Reminders = reminders

local SCOPES = {
    { key = "always", label = "Anywhere", desc = "Icons show all the time, in and out of combat, anywhere." },
    { key = "combat", label = "In combat", desc = "Icons show only while you are in combat, anywhere." },
    { key = "instance", label = "Dungeons & raids", desc = "Icons show inside dungeons and raids, in and out of combat." },
    { key = "boss", label = "Combat or boss", desc = "Icons show in combat anywhere, and during boss encounters." },
}
reminders.SCOPES = SCOPES

local function EnsureScope(p)
    if not p then return end
    if p.reminderScope == nil then p.reminderScope = "always" end
    if p.reminderScopeMigrated ~= true then
        if p.reminderScope == "boss" then p.reminderScope = "always" end
        p.reminderScopeMigrated = true
    end
end

local function Prof()
    local prof = WA.profile
    if not prof then return nil end
    prof.raidTools = prof.raidTools or {}
    local p = prof.raidTools
    EnsureScope(p)
    if type(p.trackedBuffs) ~= "table" then p.trackedBuffs = {} end
    return p
end

-- castMode: "player" casts on you only, "friendly" casts on your friendly target
-- or on you when the target is not friendly, "target" uses the normal target cast.
local function Def(name, ids, extra, specs, castMode)
    local lookup = { name }
    for _, n in ipairs(extra or {}) do lookup[#lookup + 1] = n end
    return { name = name, spells = ids, lookup = lookup, specs = specs, castMode = castMode }
end

local HUNTER_ASPECTS = {
    Def("Aspect of the Hawk", { 13165 }),
    Def("Aspect of the Monkey", { 13163 }),
    Def("Aspect of the Cheetah", { 5118 }),
    Def("Aspect of the Pack", { 13159 }),
    Def("Aspect of the Beast", { 13161 }),
    Def("Aspect of the Wild", { 20043 }),
    Def("Aspect of the Viper", { 415423 }),
}
local PALADIN_AURAS = {
    Def("Devotion Aura", { 465, 10290, 643, 10291, 1032, 10292, 10293 }),
    Def("Retribution Aura", { 7294, 10298, 10299, 10300, 10301 }),
    Def("Concentration Aura", { 19746 }),
    Def("Shadow Resistance Aura", { 19876, 19895, 19896 }),
    Def("Frost Resistance Aura", { 19888, 19897, 19898 }),
    Def("Fire Resistance Aura", { 19891, 19899, 19900 }),
}
local WARRIOR_STANCES = {
    Def("Battle Stance", { 2457 }),
    Def("Defensive Stance", { 71 }),
    Def("Berserker Stance", { 2458 }),
}
local ROGUE_POISONS = {
    Def("Deadly Poison", { 2823 }),
    Def("Instant Poison", { 8679 }),
    Def("Wound Poison", { 13219 }),
    Def("Crippling Poison", { 3408 }),
    Def("Mind-numbing Poison", { 5761 }),
}
local SHAMAN_SHIELDS = {
    Def("Lightning Shield", { 324 }),
    Def("Water Shield", { 408510 }),
}
local SHAMAN_IMBUES = {
    Def("Rockbiter Weapon", { 8017 }),
    Def("Flametongue Weapon", { 8024 }),
    Def("Frostbrand Weapon", { 8033 }),
    Def("Windfury Weapon", { 8232 }),
}
local MAGE_ARMORS = {
    Def("Frost Armor", { 168, 7300, 7301 }),
    Def("Ice Armor", { 7302, 7320, 10219, 10220 }),
    Def("Mage Armor", { 6117, 22782, 22783 }),
}
local WARLOCK_ARMORS = {
    Def("Demon Armor", { 706, 1086, 11733, 11734, 11735 }),
    Def("Demon Skin", { 687, 696 }),
}

-- Weapon coatings and imbues are not player auras in Forever. Read their
-- enchant IDs from C_Item.GetWeaponEnchantInfo instead.
local WEAPON_ENCHANTS = {
    ["Deadly Poison"] = { [7] = true, [8] = true, [626] = true, [627] = true, [2630] = true },
    ["Instant Poison"] = { [323] = true, [324] = true, [325] = true, [623] = true, [624] = true, [625] = true },
    ["Wound Poison"] = { [703] = true, [704] = true, [705] = true, [706] = true },
    ["Crippling Poison"] = { [22] = true, [603] = true },
    ["Mind-numbing Poison"] = { [35] = true, [23] = true, [643] = true },
    ["Rockbiter Weapon"] = { [29] = true, [6] = true, [1] = true, [503] = true, [1663] = true, [683] = true, [1664] = true },
    ["Flametongue Weapon"] = { [5] = true, [4] = true, [3] = true, [523] = true, [1665] = true, [1666] = true },
    ["Frostbrand Weapon"] = { [2] = true, [12] = true, [524] = true, [1667] = true, [1668] = true },
    ["Windfury Weapon"] = { [283] = true, [284] = true, [525] = true, [1669] = true },
}

-- Item IDs by rank, highest first, for the click macro that applies a poison.
local POISON_ITEMS = {
    ["Deadly Poison"] = { 20844, 8985, 8984, 2893, 2892 },
    ["Instant Poison"] = { 8928, 8927, 8926, 6950, 6949, 6947 },
    ["Wound Poison"] = { 10922, 10921, 10920, 10918 },
    ["Crippling Poison"] = { 3776, 3775 },
    ["Mind-numbing Poison"] = { 9186, 6951, 5237 },
}

-- Rule kinds:
--   any:     show the pick icon when none of the defs is active on you
--   stance:  show the pick icon when the spec pick is not active on you
--   all:     show one icon per missing def (spec gated)
--   mark:    Hunter's Mark missing on the current target
local RULES = {
    HUNTER = {
        { kind = "any", label = "Any Hunter aspect", defs = HUNTER_ASPECTS, pick = { [1] = 13165, [2] = 13165, [3] = 13165 }, mode = "player" },
        { kind = "all", specs = { [2] = true }, defs = { Def("Trueshot Aura", { 19506 }, nil, nil, "player") } },
        { kind = "mark", label = "Hunter's Mark on your target" },
    },
    PALADIN = {
        { kind = "any", label = "Any Paladin aura", defs = PALADIN_AURAS, pick = { [1] = 465, [2] = 465, [3] = 465 }, mode = "player" },
        { kind = "all", specs = { [2] = true }, defs = { Def("Righteous Fury", { 25780 }, nil, nil, "player") } },
        { kind = "all", defs = {
            Def("Blessing of Might", { 19740 }, nil, { [3] = true }, "friendly"),
            Def("Blessing of Wisdom", { 19742 }, nil, { [1] = true }, "friendly"),
            Def("Blessing of Kings", { 20217 }, nil, { [2] = true, [3] = true }, "friendly"),
        } },
    },
    WARRIOR = {
        { kind = "stance", label = "Your spec stance (Battle for Arms, Berserker for Fury, Defensive for Protection)", defs = WARRIOR_STANCES, pick = { [1] = 2457, [2] = 2458, [3] = 71 }, fallback = 2457, mode = "player" },
        { kind = "any", label = "Battle Shout", defs = {
            Def("Battle Shout", { 6673 }),
        }, pick = { [1] = 6673, [2] = 6673, [3] = 6673 }, fallback = 6673, mode = "friendly" },
    },
    ROGUE = {
        { kind = "any", label = "Any weapon poison", defs = ROGUE_POISONS, pick = { [1] = 2823, [2] = 2823, [3] = 2823 }, fallback = 8679, mode = "player" },
        { kind = "all", defs = {
            Def("Slice and Dice", { 6774 }, nil, { [1] = true, [2] = true }, "player"),
        } },
    },
    PRIEST = {
        { kind = "all", defs = {
            Def("Inner Fire", { 588 }, nil, nil, "player"),
            Def("Power Word: Fortitude", { 1243, 21562 }, { "Prayer of Fortitude" }, nil, "friendly"),
            Def("Shadow Protection", { 976, 27683 }, { "Prayer of Shadow Protection" }, nil, "friendly"),
            Def("Divine Spirit", { 14752 }, { "Prayer of Spirit" }, nil, "friendly"),
            Def("Shadowform", { 15473 }, nil, { [3] = true }, "player"),
        } },
    },
    SHAMAN = {
        { kind = "any", label = "Any shield (Lightning or Water Shield)", defs = SHAMAN_SHIELDS, pick = { [1] = 324, [2] = 324, [3] = 408510 }, fallback = 324, mode = "player" },
        { kind = "any", label = "Any weapon imbue", defs = SHAMAN_IMBUES, pick = { [1] = 8024, [2] = 8232, [3] = 8024 }, fallback = 8017, mode = "player" },
    },
    MAGE = {
        { kind = "any", label = "Any armor spell (Mage, Ice or Frost Armor)", defs = MAGE_ARMORS, pick = { [1] = 6117, [2] = 6117, [3] = 7302 }, fallback = 168, mode = "player" },
        { kind = "all", defs = {
            Def("Arcane Intellect", { 1459, 23028 }, { "Arcane Brilliance" }, nil, "friendly"),
            Def("Amplify Magic", { 1008 }, nil, nil, "friendly"),
            Def("Dampen Magic", { 604 }, nil, nil, "friendly"),
            Def("Ice Barrier", { 11426, 13031, 13032, 13033 }, nil, { [3] = true }, "player"),
        } },
    },
    WARLOCK = {
        { kind = "any", label = "Any armor spell (Demon Armor or Demon Skin)", defs = WARLOCK_ARMORS, pick = { [1] = 706, [2] = 706, [3] = 706 }, fallback = 687, mode = "player" },
        { kind = "all", defs = {
            Def("Soul Link", { 19028 }, nil, { [2] = true }, "player"),
            Def("Unending Breath", { 5697 }, nil, nil, "friendly"),
            Def("Detect Invisibility", { 132 }, nil, nil, "friendly"),
        } },
    },
    DRUID = {
        { kind = "all", defs = {
            Def("Mark of the Wild", { 1126, 21849 }, { "Gift of the Wild" }, nil, "friendly"),
            Def("Thorns", { 467, 8914 }, nil, nil, "friendly"),
            Def("Moonkin Form", { 24858 }, nil, { [1] = true }, "player"),
        } },
    },
}

local function DefKnown(def)
    if not def or not def.spells then return false end
    if not U.IsSpellKnown then return true end
    for _, id in ipairs(def.spells) do
        if U.IsSpellKnown(id, def.lookup) then return true end
    end
    return false
end

-- Some clients hide aura spell IDs in combat. The raw aura list still carries the name, so
-- match names there too. This is the same fallback the buffs bar uses.
local function RawAuraActive(unit, filter, names)
    if not names or next(names) == nil or not U.GetRawAuras then return false end
    local raw = U.GetRawAuras(unit, filter)
    if type(raw) ~= "table" then return false end
    for _, aura in ipairs(raw) do
        if type(aura) == "table" then
            local nm = U.Str(aura.name)
            if nm and names[nm:lower()] then return true end
        end
    end
    return false
end

local function IsSecretValue(v)
    if type(secret) ~= "function" then return false end
    local ok, isSecret = pcall(secret, v)
    return ok and isSecret == true
end

local function WeaponEnchantActive(def)
    local enchants = def and WEAPON_ENCHANTS[def.name]
    local query = C_Item and C_Item.GetWeaponEnchantInfo
    if not enchants or type(query) ~= "function" then return false, false end
    local slots = { 0, 1, 2 }
    if Enum and Enum.WeaponSlot then
        slots = {
            Enum.WeaponSlot.MainHand or 0,
            Enum.WeaponSlot.OffHand or 1,
            Enum.WeaponSlot.Ranged or 2,
        }
    end
    local uncertain = false
    for _, slot in ipairs(slots) do
        local ok, list = pcall(query, slot)
        if not ok then
            uncertain = true
        elseif type(list) == "table" then
            for _, info in pairs(list) do
                if type(info) == "table" then
                    local has, id = info.hasEnchant, info.enchantID
                    if IsSecretValue(has) or IsSecretValue(id) or IsSecretValue(info) then
                        uncertain = true
                    elseif has == true then
                        local enchantID = tonumber(id)
                        if enchantID and enchants[enchantID] then return true, false end
                    end
                end
            end
        end
    end
    return false, uncertain
end

-- In combat the client can make aura names and spell IDs secret. Keep the last
-- readable list from out of combat so active buffs do not turn into false reminders.
local function RefreshRemembered()
    local fresh = { ids = {}, names = {} }
    local now = GetTime()
    local function add(id, nm, exp)
        if exp and exp > 0 and exp <= now then return end
        if id then fresh.ids[id] = (exp and exp > 0) and exp or true end
        if nm then fresh.names[nm:lower()] = (exp and exp > 0) and exp or true end
    end
    local raw = U.GetRawAuras("player", "HELPFUL")
    if type(raw) == "table" then
        for _, aura in ipairs(raw) do
            if type(aura) == "table" then
                add(U.Number(aura.spellId), U.Str(aura.name), U.Number(aura.expirationTime))
            end
        end
    end
    if next(fresh.ids) == nil and next(fresh.names) == nil and U.CollectAuras then
        for _, aura in ipairs(U.CollectAuras("player", "HELPFUL")) do
            add(aura.spellId, aura.name, aura.expirationTime)
        end
    end
    if next(fresh.ids) == nil and next(fresh.names) == nil and U.GetAuraMap then
        for id, entries in pairs(U.GetAuraMap("player", "HELPFUL")) do
            for _, aura in ipairs(entries) do
                add(aura.spellId or id, aura.name, aura.expirationTime)
            end
        end
    end
    local inCombat = (InCombatLockdown and InCombatLockdown()) and true or false
    local old = reminders._remembered
    local freshHas = next(fresh.ids) ~= nil or next(fresh.names) ~= nil
    local oldHas = old and old.ids and old.names and (next(old.ids) ~= nil or next(old.names) ~= nil)
    if inCombat and not freshHas and oldHas then
        -- Combat can return an empty aura list. Keep the readable scan.
        return
    end
    reminders._remembered = fresh
end

local function MemoryLive(mem, ids, names)
    if not mem then return false end
    local now = GetTime()
    local function live(v)
        if v == true then return true end
        if type(v) == "number" and v > 0 then return v > now end
        return false
    end
    for _, id in ipairs(ids or {}) do if live(mem.ids and mem.ids[id]) then return true end end
    for name in pairs(names or {}) do if live(mem.names and mem.names[name]) then return true end end
    return false
end

local function RememberedActive(ids, names)
    return MemoryLive(reminders._remembered, ids, names) or MemoryLive(reminders._castMemory, ids, names)
end

-- Player casts are readable in combat even when aura fields are secret. Remember
-- each reminder spell the player cast, so a buff cast in combat hides its reminder.
local function PrewarmDurations()
    if reminders._durationsPrimed then return end
    if InCombatLockdown and InCombatLockdown() then return end
    reminders._durationsPrimed = true
    reminders._castNames = reminders._castNames or {}
    local function prime(id)
        U.SpellDuration(id)
        U.SpellTexture(id)
        local nm = U.SpellName(id)
        if nm then reminders._castNames[id] = nm end
    end
    for _, rules in pairs(RULES) do
        for _, rule in ipairs(rules) do
            if rule.kind == "mark" then prime(14325) end
            for _, def in ipairs(rule.defs or {}) do
                for _, id in ipairs(U.ExpandSpellIds(def.spells or {})) do prime(id) end
            end
        end
    end
end

local function EnsureCastMemory()
    PrewarmDurations()
    if reminders._castHooked or not WA.Runtime or not WA.Runtime.Hook then return end
    reminders._castHooked = true
    reminders._castMemory = reminders._castMemory or { ids = {}, names = {} }
    local function remember(sid, name)
        local dur = sid and U.SpellDuration(sid) or nil
        local exp = true
        if dur and dur > 0 and dur <= 86400 then exp = GetTime() + dur end
        local mem = reminders._castMemory
        if sid then mem.ids[sid] = exp end
        if name then mem.names[name:lower()] = exp end
    end
    WA.Runtime:Hook(function(event, a1, a2, a3)
        if event == "UNIT_SPELLCAST_SUCCEEDED" and a1 == "player" then
            local locked = (InCombatLockdown and InCombatLockdown()) and true or false
            if not locked and UnitAffectingCombat then
                local ok, v = pcall(UnitAffectingCombat, "player")
                locked = ok and U.Bool(v) == true
            end
            if not locked then return end
            local sid = U.Number(a3) or U.Number(a2)
            local name = sid and ((reminders._castNames and reminders._castNames[sid]) or U.SpellName(sid)) or nil
            if sid or name then remember(sid, name) end
        elseif event == "PLAYER_TARGET_CHANGED" then
            local mem = reminders._castMemory
            if mem and mem.names then mem.names["hunter's mark"] = nil end
        elseif event == "PLAYER_REGEN_ENABLED" then
            reminders._castMemory = { ids = {}, names = {} }
        end
    end)
end

local function DefActive(def)
    local enchantActive, enchantUncertain = WeaponEnchantActive(def)
    if enchantActive then return true end
    local map = U.GetAuraMap("player", "HELPFUL")
    local ids = {}
    for _, id in ipairs(def.spells or {}) do ids[#ids + 1] = id end
    local expanded = U.ExpandSpellIds(ids)
    for _, id in ipairs(expanded) do
        if map[id] then return true end
    end
    local names = {}
    for _, n in ipairs(def.lookup or {}) do names[tostring(n):lower()] = true end
    if def.name then names[def.name:lower()] = true end
    for _, entries in pairs(map) do
        for _, aura in ipairs(entries) do
            local nm = U.Str(aura.name)
            if nm and names[nm:lower()] then return true end
        end
    end
    if RawAuraActive("player", "HELPFUL", names) then return true end
    if RememberedActive(expanded, names) then return true end
    -- Aura fields can be secret in combat. If the buff is not in the readable
    -- scan, the raw name list or the cast memory, show the reminder.
    if enchantUncertain then return true end
    return false
end

local function FindDef(defs, id)
    if not id then return nil end
    for _, def in ipairs(defs or {}) do
        for _, sid in ipairs(def.spells or {}) do
            if sid == id then return def end
        end
    end
    return nil
end

local function PickDef(rule, spec)
    local defs = rule.defs or {}
    local wanted = rule.pick and spec and rule.pick[spec]
    local def = FindDef(defs, wanted)
    if def and DefKnown(def) then return def end
    def = FindDef(defs, rule.fallback)
    if def and DefKnown(def) then return def end
    for _, d in ipairs(defs) do
        if DefKnown(d) then return d end
    end
    return nil
end

local function IconFor(def)
    local id = def and def.spells and def.spells[1]
    return (id and U.SpellTexture(id)) or M.hunter
end

local function HasAuraName(unit, filter, lowerName)
    local map = U.GetAuraMap(unit, filter)
    for _, entries in pairs(map) do
        for _, aura in ipairs(entries) do
            local nm = U.Str(aura.name)
            if nm and nm:lower() == lowerName then return true end
        end
    end
    if RawAuraActive(unit, filter, { [lowerName] = true }) then return true end
    if RememberedActive({}, { [lowerName] = true }) then return true end
    return false
end

local function CurrentSpec()
    local spec = 1
    if WA.module and WA.module.SpecIndex then
        local ok, v = pcall(WA.module.SpecIndex, WA.module)
        if ok and type(v) == "number" and v >= 1 then spec = v end
    end
    return spec
end

local function BuiltinKey(rule, def)
    if rule.kind == "all" then return "def:" .. tostring(def and def.name or "?") end
    if rule.kind == "mark" then return "mark:huntersmark" end
    local base = rule.label or (rule.defs and rule.defs[1] and rule.defs[1].name) or rule.kind
    return rule.kind .. ":" .. tostring(base)
end

local function CustomKey(e)
    return "custom:" .. tostring(e and (e.id or e.name) or "?")
end

-- All reminder rows for a class and spec, in display order. Built-in rows come
-- from the class rules; custom rows come from trackedBuffs. A hidden row stays
-- in the list so the edit page can show a Restore button.
function reminders:Rows(classToken, spec)
    classToken = classToken or (WA.module and WA.module.classToken)
    spec = spec or CurrentSpec()
    local p = Prof()
    local hidden = p and type(p.reminderHidden) == "table" and p.reminderHidden or nil
    local out = {}
    for _, rule in ipairs(RULES[classToken] or {}) do
        local ruleAllowed = rule.specs == nil or rule.specs[spec] == true
        if ruleAllowed then
            if rule.kind == "any" or rule.kind == "stance" then
                local def = PickDef(rule, spec)
                local shown = def or FindDef(rule.defs, rule.fallback) or (rule.defs and rule.defs[1])
                if shown then
                    local key = BuiltinKey(rule, shown)
                    out[#out + 1] = {
                        key = key, kind = rule.kind, rule = rule, def = def, name = shown.name or rule.label or "Reminder",
                        spell = shown.spells and shown.spells[1] or nil, icon = IconFor(def or shown),
                        castMode = rule.mode or shown.castMode or (rule.kind == "stance" and "player" or "friendly"),
                        known = def ~= nil, builtin = true, hidden = hidden and hidden[key] == true or false,
                    }
                end
            elseif rule.kind == "all" then
                for _, def in ipairs(rule.defs or {}) do
                    if def.specs == nil or def.specs[spec] then
                        local key = BuiltinKey(rule, def)
                        out[#out + 1] = {
                            key = key, kind = "all", rule = rule, def = def, name = def.name or "Reminder",
                            spell = def.spells and def.spells[1] or nil, icon = IconFor(def),
                            castMode = def.castMode or rule.mode or "friendly",
                            known = DefKnown(def), builtin = true, hidden = hidden and hidden[key] == true or false,
                        }
                    end
                end
            elseif rule.kind == "mark" then
                local key = BuiltinKey(rule, nil)
                out[#out + 1] = {
                    key = key, kind = "mark", rule = rule, name = "Hunter's Mark", spell = 14325,
                    icon = U.SpellTexture(14325) or U.SpellTexture(1130) or M.hunter, castMode = "target",
                    known = U.IsSpellKnown(14325, { "Hunter's Mark" }), builtin = true,
                    hidden = hidden and hidden[key] == true or false,
                }
            end
        end
    end
    for i, e in ipairs((p and p.trackedBuffs) or {}) do
        if type(e) == "table" then
            local key = CustomKey(e)
            local nm = type(e.name) == "string" and e.name ~= "" and e.name or (e.id and U.SpellName(e.id)) or nil
            out[#out + 1] = {
                key = key, kind = "custom", name = nm or "Spell", spell = e.id,
                icon = (e.id and U.SpellTexture(e.id)) or M.hunter, castMode = e.castMode or "player",
                entry = e, trackIndex = i, custom = true, hidden = false,
            }
        end
    end
    local order = p and type(p.reminderOrder) == "table" and p.reminderOrder or nil
    if order and next(order) ~= nil then
        local byKey, sorted, used = {}, {}, {}
        for _, r in ipairs(out) do byKey[r.key] = r end
        for _, key in ipairs(order) do
            local r = byKey[key]
            if r and not used[key] then used[key] = true; sorted[#sorted + 1] = r end
        end
        for _, r in ipairs(out) do
            if not used[r.key] then used[r.key] = true; sorted[#sorted + 1] = r end
        end
        out = sorted
    end
    return out
end

local function VisiblePositions(rows)
    local keys, posIdx = {}, {}
    for i, r in ipairs(rows) do
        keys[i] = r.key
        if not r.hidden then posIdx[#posIdx + 1] = i end
    end
    return keys, posIdx
end

function reminders:MoveRow(classToken, spec, key, dir)
    local p = Prof()
    if not p or type(key) ~= "string" then return false end
    local step = dir == -1 and -1 or 1
    local order, vis = VisiblePositions(self:Rows(classToken, spec))
    local at
    for j, i in ipairs(vis) do if order[i] == key then at = j; break end end
    if not at then return false end
    local other = vis[at + step]
    if not other then return false end
    order[vis[at]], order[other] = order[other], order[vis[at]]
    p.reminderOrder = order
    return true
end

function reminders:MoveRowTo(classToken, spec, fromKey, toKey)
    local p = Prof()
    if not p or type(fromKey) ~= "string" or type(toKey) ~= "string" or fromKey == toKey then return false end
    local order, vis = VisiblePositions(self:Rows(classToken, spec))
    local fromPos, toPos
    for j, i in ipairs(vis) do
        if order[i] == fromKey then fromPos = j elseif order[i] == toKey then toPos = j end
    end
    if not fromPos or not toPos then return false end
    local keys = {}
    for j, i in ipairs(vis) do keys[j] = order[i] end
    table.remove(keys, fromPos)
    local insertAt = #keys + 1
    for j, k in ipairs(keys) do if k == toKey then insertAt = j; break end end
    if fromPos < toPos then insertAt = insertAt + 1 end
    table.insert(keys, math.min(insertAt, #keys + 1), fromKey)
    for j, i in ipairs(vis) do order[i] = keys[j] end
    p.reminderOrder = order
    return true
end

function reminders:SetHidden(key, hidden)
    local p = Prof()
    if not p or type(key) ~= "string" then return false end
    if hidden then
        p.reminderHidden = p.reminderHidden or {}
        p.reminderHidden[key] = true
    elseif type(p.reminderHidden) == "table" then
        p.reminderHidden[key] = nil
        if next(p.reminderHidden) == nil then p.reminderHidden = {} end
    end
    return true
end

function reminders:HasEdits()
    local p = Prof()
    if not p then return false end
    return (type(p.reminderHidden) == "table" and next(p.reminderHidden) ~= nil)
        or (type(p.reminderOrder) == "table" and next(p.reminderOrder) ~= nil)
end

function reminders:ResetRows()
    local p = Prof()
    if not p then return false end
    p.reminderHidden = {}
    p.reminderOrder = {}
    return true
end

function reminders:ScopeInfo(key)
    for _, s in ipairs(SCOPES) do
        if s.key == key then return s end
    end
    return SCOPES[#SCOPES]
end

function reminders:Scope()
    local p = Prof()
    return (p and p.reminderScope) or "always"
end

function reminders:SetScope(key)
    local valid = false
    for _, s in ipairs(SCOPES) do
        if s.key == key then valid = true; break end
    end
    if not valid then return false end
    local p = Prof()
    if not p then return false end
    p.reminderScope = key
    p.reminderScopeMigrated = true
    return true
end

function reminders:InInstance()
    if not GetInstanceInfo then return false end
    local ok, _, itype = pcall(GetInstanceInfo)
    return ok and (itype == "party" or itype == "raid")
end

function reminders:IsTesting()
    local raid = WA.Raid
    if WA.IsEditMode and WA:IsEditMode() then return true end
    if raid and (raid.testing or raid.testOn) then return true end
    if WA.profile and WA.profile.hud and WA.profile.hud.test == true then return true end
    return false
end

function reminders:InCombat()
    if InCombatLockdown and InCombatLockdown() then return true end
    if UnitAffectingCombat then
        local ok, v = pcall(UnitAffectingCombat, "player")
        return ok and U.Bool(v) == true
    end
    return false
end

function reminders:ShouldShow()
    local p = Prof()
    if not p then return false end
    local tools = WA.RaidTools
    if (tools and tools.enabled == false) or p.enabled == false or p.packReminder == false then return false end
    if self:IsTesting() then return true end
    local scope = p.reminderScope or "always"
    local raid = WA.Raid
    local boss = raid and raid.enabled and raid.current ~= nil
    if scope == "always" then return true end
    if scope == "combat" then return self:InCombat() end
    if scope == "instance" then return self:InInstance() or boss == true end
    return self:InCombat() or boss == true
end

function reminders:TrackedActive(entry)
    if type(entry) ~= "table" then return false end
    local map = U.GetAuraMap("player", "HELPFUL")
    local ids = {}
    if type(entry.id) == "number" then ids[#ids + 1] = entry.id end
    local expanded = U.ExpandSpellIds(ids)
    for _, id in ipairs(expanded) do
        if map[id] then return true end
    end
    local name = type(entry.name) == "string" and entry.name ~= "" and entry.name:lower() or nil
    if not name and type(entry.id) == "number" then
        local n = U.SpellName(entry.id)
        name = n and n:lower() or nil
    end
    local names = {}
    if name then names[name] = true end
    if type(entry.id) == "number" then
        local n = U.SpellName(entry.id)
        if n then names[n:lower()] = true end
    end
    if name then
        for _, entries in pairs(map) do
            for _, aura in ipairs(entries) do
                local nm = U.Str(aura.name)
                if nm and names[nm:lower()] then return true end
            end
        end
    end
    if RawAuraActive("player", "HELPFUL", names) then return true end
    if RememberedActive(expanded, names) then return true end
    return false
end

function reminders:SampleIcon(classToken, spec)
    for _, rule in ipairs(RULES[classToken] or {}) do
        if rule.kind == "any" or rule.kind == "stance" then
            local def = PickDef(rule, spec)
            if def then return IconFor(def) end
        elseif rule.kind == "all" then
            for _, def in ipairs(rule.defs or {}) do
                if (rule.specs == nil or rule.specs[spec]) and (def.specs == nil or def.specs[spec]) then
                    return IconFor(def)
                end
            end
        end
    end
    if WA.module and WA.module.StanceDefs then
        local ok, defs = pcall(WA.module.StanceDefs, WA.module)
        if ok and type(defs) == "table" and defs[1] and defs[1].spells and defs[1].spells[1] then
            return U.SpellTexture(defs[1].spells[1]) or M.hunter
        end
    end
    return M.hunter
end

function reminders:MissingEntries(now)
    EnsureCastMemory()
    RefreshRemembered()
    local out, seen = {}, {}
    if not self:ShouldShow() then return out end
    local p = Prof()
    local classToken = WA.module and WA.module.classToken
    local spec = CurrentSpec()
    local function Add(icon, key, name, spell, castMode)
        if not icon then return end
        key = key or icon
        if seen[key] then return end
        seen[key] = true
        out[#out + 1] = { icon = icon, key = key, name = name, spell = spell, castMode = castMode or "friendly" }
    end
    for _, r in ipairs(self:Rows(classToken, spec)) do
        if not r.hidden then
            if r.custom then
                if not self:TrackedActive(r.entry) then
                    Add(r.icon, "track:" .. tostring(r.entry and (r.entry.id or r.entry.name) or r.key), r.name, r.spell, r.castMode)
                end
            elseif r.kind == "any" then
                local def = r.def
                if def then
                    local active = false
                    for _, d in ipairs(r.rule.defs or {}) do
                        if d.specs == nil or d.specs[spec] then
                            if DefActive(d) then active = true; break end
                        end
                    end
                    if not active then Add(r.icon, r.name, r.name, r.spell, r.castMode) end
                end
            elseif r.kind == "stance" then
                if r.def and not DefActive(r.def) then Add(r.icon, r.name, r.name, r.spell, r.castMode) end
            elseif r.kind == "all" then
                if r.known and not DefActive(r.def) then Add(r.icon, r.name, r.name, r.spell, r.castMode) end
            elseif r.kind == "mark" then
                if U.HasTarget() and U.IsSpellKnown(14325, { "Hunter's Mark" }) and not HasAuraName("target", "HARMFUL", "hunter's mark") then
                    Add(r.icon, "hunter's mark", r.name, r.spell, r.castMode)
                end
            end
        end
    end
    if #out == 0 and self:IsTesting() then
        Add(self:SampleIcon(classToken, spec), "sample", nil, nil, "friendly")
    end
    return out
end

-- Click-to-cast macro for a reminder icon. This override applies only to Raid Reminder.
function reminders:BuildCastMacro(name, castMode)
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil end
    local items = POISON_ITEMS[name]
    if items then
        local lines = {}
        for _, id in ipairs(items) do lines[#lines + 1] = "/use " .. id end
        return table.concat(lines, "\n")
    end
    if castMode == "player" then
        return "/cast [@player] " .. name
    elseif castMode == "target" then
        return nil
    end
    return "/cast [help,nodead] " .. name .. "; [@player] " .. name
end

function reminders:CastModeHint(castMode, name)
    if name and POISON_ITEMS[name] then return "Left Click: apply this poison from your bags." end
    if castMode == "player" then return "Left Click: cast on yourself." end
    if castMode == "target" then return "Left Click: cast on your target." end
    return "Left Click: cast on your friendly target, or on yourself when you have no friendly target."
end

function reminders:Missing(now)
    local entries = self:MissingEntries(now)
    local icons = {}
    for i = 1, #entries do icons[i] = entries[i].icon end
    return icons
end

local SPEC_LABELS = {
    WARRIOR = { "Arms", "Fury", "Protection" },
    PALADIN = { "Holy", "Protection", "Retribution" },
    HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
    ROGUE = { "Assassination", "Combat", "Subtlety" },
    PRIEST = { "Discipline", "Holy", "Shadow" },
    SHAMAN = { "Elemental", "Enhancement", "Restoration" },
    MAGE = { "Arcane", "Fire", "Frost" },
    WARLOCK = { "Affliction", "Demonology", "Destruction" },
    DRUID = { "Balance", "Feral Combat", "Restoration" },
}

local function SpecLabel(classToken, index)
    local names = SPEC_LABELS[classToken]
    return names and names[index] or nil
end

local function JoinDefNames(defs)
    local parts = {}
    for _, def in ipairs(defs or {}) do
        local label = def.name or ""
        local alts = {}
        for _, n in ipairs(def.lookup or {}) do
            if type(n) == "string" and n ~= "" and n ~= def.name and not n:find("[", 1, true) then
                local dup = false
                for _, old in ipairs(alts) do if old == n then dup = true; break end end
                if not dup then alts[#alts + 1] = n end
            end
        end
        if #alts > 0 then label = label .. " or " .. table.concat(alts, " or ") end
        parts[#parts + 1] = label
    end
    return table.concat(parts, ", ")
end

-- Explicit list of every spell/ability that can produce a built-in reminder for a class and spec.
function reminders:ClassReminderLines(classToken, spec)
    local out = {}
    for _, rule in ipairs(RULES[classToken] or {}) do
        if rule.specs == nil or (spec and rule.specs[spec]) then
            if rule.kind == "any" then
                local defs = {}
                for _, def in ipairs(rule.defs or {}) do
                    if def.specs == nil or (spec and def.specs[spec]) then defs[#defs + 1] = def end
                end
                if #defs > 0 then
                    out[#out + 1] = "Any one active: " .. JoinDefNames(defs) .. ". Shows a suggested icon while none is active."
                end
            elseif rule.kind == "stance" then
                local parts, used = {}, {}
                for i = 1, 3 do
                    local def = rule.pick and FindDef(rule.defs, rule.pick[i])
                    if def and not used[def] then
                        used[def] = true
                        local sn = SpecLabel(classToken, i)
                        parts[#parts + 1] = (def.name or "Stance") .. (sn and (" (" .. sn .. ")") or "")
                    end
                end
                for _, def in ipairs(rule.defs or {}) do
                    if not used[def] then
                        used[def] = true
                        parts[#parts + 1] = def.name or "Stance"
                    end
                end
                out[#out + 1] = "Stance: " .. table.concat(parts, ", ") .. ". Shows when your spec stance is not active."
            elseif rule.kind == "all" then
                for _, def in ipairs(rule.defs or {}) do
                    if def.specs == nil or (spec and def.specs[spec]) then
                        local gates = {}
                        for i = 1, 3 do
                            if (rule.specs and rule.specs[i]) or (def.specs and def.specs[i]) then
                                gates[#gates + 1] = SpecLabel(classToken, i) or ("Spec " .. i)
                            end
                        end
                        local suffix = #gates > 0 and (" (" .. table.concat(gates, ", ") .. " only)") or ""
                        out[#out + 1] = JoinDefNames({ def }) .. suffix .. ": shows while it is not active on you."
                    end
                end
            elseif rule.kind == "mark" then
                out[#out + 1] = "Hunter's Mark: shows while your target does not have Hunter's Mark."
            end
        end
    end
    return out
end

function reminders:ClassSummary(classToken, spec)
    local lines = self:ClassReminderLines(classToken, spec)
    if #lines == 0 then return "No built-in reminders for this class. Add tracked self buffs below." end
    return table.concat(lines, " ")
end

function reminders:AddTracked(raw)
    local p = Prof()
    if not p then return false, "No character profile is loaded." end
    raw = tostring(raw or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if raw == "" then return false, "Type a buff name or spell ID first." end
    local id, name
    local num = tonumber(raw)
    if num then
        id = math.floor(num)
        if id <= 0 then return false, "Spell ID must be a positive number." end
        name = U.SpellName(id)
        if not name and not U.SpellTexture(id) then return false, "No spell found for ID " .. tostring(id) .. "." end
    else
        local foundId, foundName = U.FindSpellIdByName(raw)
        if not foundId then
            return false, "Spell not found in your spellbook. Type the spell name or its spell ID."
        end
        id, name = foundId, foundName or U.SpellName(foundId)
    end
    name = name or ("Spell " .. tostring(id))
    local classToken = WA.module and WA.module.classToken
    for _, r in ipairs(self:Rows(classToken)) do
        if r.builtin then
            local sameName = r.name and r.name:lower() == name:lower()
            local sameId = r.spell == id or (r.def and FindDef({ r.def }, id) ~= nil)
            if sameName or sameId then
                return false, name .. " is already in Raid Reminder."
            end
        end
    end
    for _, e in ipairs(p.trackedBuffs) do
        if (e.id and e.id == id) or (type(e.name) == "string" and e.name:lower() == name:lower()) then
            return false, name .. " is already tracked."
        end
    end
    p.trackedBuffs[#p.trackedBuffs + 1] = { id = id, name = name }
    return true, "Tracking " .. name .. " in Raid Reminder."
end

function reminders:RemoveTracked(index)
    local p = Prof()
    if not p or type(index) ~= "number" then return false, "Nothing to remove." end
    local e = p.trackedBuffs[index]
    if not e then return false, "Nothing to remove." end
    table.remove(p.trackedBuffs, index)
    return true, "Removed " .. tostring(e.name or e.id) .. " from Raid Reminder."
end

return reminders
