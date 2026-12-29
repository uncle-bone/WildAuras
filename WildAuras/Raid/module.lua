-- WildAuras - raid and dungeon packs: boss timers, callouts and pack settings.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local R = WA.Runtime
local data = WA.RaidData

local raid = {
    id = "raid",
    secondary = true,
    title = "Raid & Dungeon",
    enabled = false,
    available = true,
    timers = {},
    alertQueue = {},
    alertCurrent = nil,
    prewarnQueue = {},
    prewarnCurrent = nil,
    testKey = nil,
    testIndex = 0,
    testOn = false,
}
WA.Raid = raid
WA.Host:RegisterModule(raid)

local BAR_W, BAR_H, BAR_GAP = 300, 32, 4
local TIMER_POOL = 10
local ALERT_MIN_W, ALERT_MAX_W, ALERT_H = 170, 340, 26
local ALERT_TEXT_W, ALERT_TEXT_H = 320, 20
local PREWARN_W, PREWARN_H = BAR_W, BAR_H
local SOUND_DIR = "Interface\\AddOns\\WildAuras\\Sounds\\"
local AUDIO_SET_COUNT = 4
local CLASSIC_SOUNDS = {
    danger = "Alert.ogg",
    warn = "Warn.ogg",
    info = "Info.ogg",
    prewarn = "Prewarn.ogg",
    berserk = "Berserk.ogg",
    berserksoon = "BerserkSoon.ogg",
}
local SOUND_FILES = {
    CLASSIC_SOUNDS,
    CLASSIC_SOUNDS,
    CLASSIC_SOUNDS,
    {
        danger = "Alert5.ogg",
        warn = "PopClick.ogg",
        info = "Pop1.ogg",
        prewarn = "Pop2.ogg",
        berserk = "Berserk.ogg",
        berserksoon = "Berserk Soon.ogg",
    },
}
local SPECIAL = {}

local function FindTimer(self, key)
    for _, def in ipairs(self.timers or {}) do
        if def.key == key then return def end
    end
end

local function ClearPrewarn(def)
    def.prewarnMark = nil
    def.prewarnCount = def.count or 0
end
local ALERT_COLORS = {
    danger = { 0.93, 0.28, 0.24 },
    warn = { 0.96, 0.78, 0.42 },
    info = { 0.31, 0.71, 1.00 },
}
local BAR_COLORS = {
    danger = { 0.82, 0.22, 0.20 },
    warn = { 0.86, 0.62, 0.22 },
    info = { 0.24, 0.52, 0.88 },
}
local BAR_EMPH_COLOR = { 1.00, 0.275, 0.333 }
local ALERT_TEXT_COLOR = { 1.00, 0.82, 0.20 }
local DEFAULT_ICON = "Interface\\ICONS\\INV_Misc_QuestionMark"

local function rnd(v)
    if type(v) == "table" then
        local lo, hi = tonumber(v[1]) or 0, tonumber(v[2]) or tonumber(v[1]) or 0
        return lo + math.random() * (hi - lo)
    end
    return tonumber(v) or 0
end

local function Prof()
    local prof = WA.profile
    if not prof then return { enabled = false, timers = false, alerts = false, prewarns = false, sounds = false, bosses = {} } end
    prof.raid = prof.raid or {}
    local r = prof.raid
    if r.enabled == nil then r.enabled = true end
    if r.timers == nil then r.timers = true end
    if r.alerts == nil then r.alerts = true end
    if r.prewarns == nil then r.prewarns = true end
    if r.sounds == nil then r.sounds = true end
    if r.audioSet == nil then r.audioSet = 1 end
    -- Test mode is session-only. Clear the old saved test flag if present.
    r.test = nil
    if type(r.bosses) ~= "table" then r.bosses = {} end
    return r
end

function raid:AudioSet()
    local n = math.floor(tonumber(Prof().audioSet) or 1)
    if n < 1 or n > AUDIO_SET_COUNT then n = 1 end
    return n
end

function raid:SoundFilePath(file)
    return SOUND_DIR .. "Set" .. tostring(self:AudioSet()) .. "\\" .. tostring(file)
end

function raid:PlayRaidSound(name)
    if not name then return end
    if WA.IsEditMode and WA:IsEditMode() then return end
    local prof = Prof()
    if not prof.sounds or prof.enabled == false then return end
    local files = SOUND_FILES[self:AudioSet()] or SOUND_FILES[1]
    local file = files[name] or files.warn
    local path = file and self:SoundFilePath(file)
    if path and PlaySoundFile then pcall(PlaySoundFile, path, "Master") end
end

function raid:SetAudioSet(n)
    n = math.floor(tonumber(n) or 1)
    if n < 1 or n > AUDIO_SET_COUNT then n = 1 end
    Prof().audioSet = n
    self:PlayRaidSound("danger")
    WA:Print("Raid audio set " .. tostring(n) .. " on.")
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function raid:SpellNameFor(defOrID)
    local id = type(defOrID) == "table" and defOrID.spellNameID or defOrID
    if not id then return nil end
    self.spellNames = self.spellNames or {}
    local n = self.spellNames[id]
    if n then return n end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        if ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "" then n = info.name end
    end
    if not n and C_Spell and C_Spell.GetSpellName then
        local ok, v = pcall(C_Spell.GetSpellName, id)
        if ok and type(v) == "string" and v ~= "" then n = v end
    end
    if not n and GetSpellInfo then
        local ok, v = pcall(GetSpellInfo, id)
        if ok and type(v) == "string" and v ~= "" then n = v end
    end
    n = n or ("Ability " .. tostring(id))
    self.spellNames[id] = n
    return n
end

local function PackByKey(key)
    for _, pack in ipairs(data.packs or {}) do
        if pack.key == key then return pack end
    end
end

local function AllEncounters()
    local out = {}
    for _, pack in ipairs(data.packs or {}) do
        for _, enc in ipairs(pack.encounters or {}) do
            out[#out + 1] = { pack = pack, enc = enc }
        end
    end
    return out
end

local function GetInstanceMapID()
    local instId, instName, inInst
    if GetInstanceInfo then
        local ok, a1, a2, a3, a4, a5, a6, a7, a8 = pcall(GetInstanceInfo)
        if ok then
            instId = U.Number(a8)
            instName = U.Str(a1)
            local instType = U.Str(a2)
            -- "none" means the open world. Zone-name aliases must not pick a pack there.
            inInst = not (instType == "none")
        end
    end
    local mapId
    if C_Map and C_Map.GetBestMapForUnit then
        local okMap, m = pcall(C_Map.GetBestMapForUnit, "player")
        if okMap then mapId = U.Number(m) end
    end
    if (not mapId or mapId <= 0) and GetCurrentMapAreaID then
        local okMap, m = pcall(GetCurrentMapAreaID)
        if okMap then mapId = U.Number(m) end
    end
    if inInst == nil then inInst = true end
    if instId and instId > 0 then return instId, instName, inInst, mapId end
    if mapId and mapId > 0 then return mapId, instName, inInst, nil end
    return nil, instName, inInst, mapId
end

local function InstanceNames(instName, inInst)
    local names = {}
    local function add(v)
        if type(v) == "string" and v ~= "" then names[#names + 1] = v end
    end
    add(instName)
    if inInst then
        if GetRealZoneText then
            local ok, z = pcall(GetRealZoneText)
            if ok then add(z) end
        end
        if GetZoneText then
            local ok, z = pcall(GetZoneText)
            if ok then add(z) end
        end
    end
    return names
end

local function PackNameMatches(pack, name)
    name = U.Str(name)
    if type(name) ~= "string" then return false end
    local low = name:lower()
    if low == "" then return false end
    local cand = { pack.name, pack.short }
    for _, a in ipairs(pack.aliases or {}) do cand[#cand + 1] = a end
    for _, c in ipairs(cand) do
        local cl = tostring(U.Str(c) or ""):lower()
        if cl ~= "" and low:find(cl, 1, true) then return true end
    end
    return false
end

local function PacksForZone(mapID, names, inInst, altMapID)
    local out = {}
    for _, pack in ipairs(data.packs or {}) do
        local match = false
        local function zoneMatch(id)
            return id and ((data.zones and (data.zones[id] == pack.key or data.zones[tostring(id)] == pack.key)) or pack.map == id or pack.zone == id)
        end
        if zoneMatch(mapID) or zoneMatch(altMapID) then
            match = true
        end
        if not match and inInst then
            for _, nm in ipairs(names) do
                if PackNameMatches(pack, nm) then match = true; break end
            end
        end
        if match then out[#out + 1] = pack end
    end
    return out
end

local function NameMatches(enc, name)
    name = U.Str(name)
    if type(name) ~= "string" or name == "" then return false end
    local low = name:lower()
    for _, alias in ipairs(enc.aliases or { enc.name }) do
        local a = tostring(U.Str(alias) or ""):lower()
        if a ~= "" and (low == a or low:find(a, 1, true)) then return true end
    end
    return false
end

local BOSS_TOKENS = { "boss1", "boss2", "boss3", "boss4", "boss5", "target", "focus", "nameplate1", "nameplate2", "nameplate3", "nameplate4", "nameplate5", "nameplate6" }
local function GuidNPCID(unit)
    if not UnitGUID then return nil end
    local ok, raw = pcall(UnitGUID, unit)
    local guid = ok and U.Str(raw) or nil
    if not guid then return nil end
    local prefix, rest = guid:match("^(%a+)%-(.*)$")
    if prefix ~= "Creature" and prefix ~= "Vehicle" then return nil end
    local index = 0
    for part in rest:gmatch("[^-]+") do
        index = index + 1
        if index == 5 then return tonumber(part) end
    end
    return nil
end
local function ScanBossPack(packs)
    for _, token in ipairs(BOSS_TOKENS) do
        local n
        if UnitName then
            local ok, raw = pcall(UnitName, token)
            n = ok and U.Str(raw) or nil
        end
        if type(n) == "string" and n ~= "" then
            for _, pack in ipairs(packs) do
                for _, enc in ipairs(pack.encounters or {}) do
                    if NameMatches(enc, n) then return enc, pack end
                end
            end
        else
            -- UnitName can be secret while UnitGUID still names the NPC.
            local npc = GuidNPCID(token)
            if npc then
                for _, pack in ipairs(packs) do
                    for _, enc in ipairs(pack.encounters or {}) do
                        if tonumber(enc.npc) == npc then return enc, pack end
                    end
                end
            end
        end
    end
    return nil, nil
end

local function WorldPacks()
    local out = {}
    for _, pack in ipairs(data.worldBosses or {}) do
        if type(pack) == "table" then out[#out + 1] = pack end
    end
    return out
end

function raid:CurrentPack()
    local mapID, instName, inInst, altMapID = GetInstanceMapID()
    local names = inInst and InstanceNames(instName, inInst) or {}
    local packs = PacksForZone(mapID, names, inInst, altMapID)
    if #packs == 0 then
        if inInst == false then
            local world = WorldPacks()
            if #world > 0 then
                local enc, pack = ScanBossPack(world)
                if pack then return pack end
            end
        end
        return nil
    end
    for _, pack in ipairs(packs) do
        for _, nm in ipairs(names) do
            local low = tostring(nm):lower()
            if low == tostring(pack.name or ""):lower() or low == tostring(pack.short or ""):lower() then
                return pack
            end
        end
    end
    if #packs == 1 then return packs[1] end
    -- Shared maps (Scarlet Monastery, Dire Maul, Stratholme wings) pick the wing by its boss.
    local enc, pack = ScanBossPack(packs)
    if pack then return pack end
    return nil
end

function raid:FindEncounterByID(id, name)
    for _, row in ipairs(AllEncounters()) do
        local enc = row.enc
        if id and enc.encounterID == id then return enc, row.pack end
        if name and NameMatches(enc, name) then return enc, row.pack end
    end
end

function raid:DetectEncounter()
    local mapID, instName, inInst, altMapID = GetInstanceMapID()
    local names = inInst and InstanceNames(instName, inInst) or {}
    local packs = PacksForZone(mapID, names, inInst, altMapID)
    if #packs == 0 and inInst == false then packs = WorldPacks() end
    if #packs == 0 then return nil, nil end
    local enc, pack = ScanBossPack(packs)
    if enc then return enc, pack end
    if #packs == 1 then return nil, packs[1] end
    -- Several wings share this map and no boss is visible yet.
    return nil, nil
end

local function PackOfEncounter(enc)
    for _, pack in ipairs(data.packs or {}) do
        for _, e in ipairs(pack.encounters or {}) do
            if e == enc then return pack end
        end
    end
    return nil
end

function raid:StartEncounter(enc, now, test)
    if not enc then return end
    self.current = enc
    self.currentPack = PackOfEncounter(enc)
    self.testing = test == true
    self.timers = {}
    self.alertQueue = {}
    self.alertCurrent = nil
    self.prewarnQueue = {}
    self.prewarnCurrent = nil
    self.testRestartAt = nil
    self.pullTime = now
    self.resume = nil
    self.cleuStarted = {}
    local bosses = Prof().bosses or {}
    local maxFirst = 0
    for _, td in ipairs(enc.timers or {}) do
        if test or bosses[enc.key] ~= false then
            local def = {}
            for k, v in pairs(td) do def[k] = v end
            def.count = 0
            if td.noAuto and test then
                local first = 3 + (#self.timers + 1) * 1.2
                def.phase = "cd"
                def.nextAt = now + first
                def.fullDur = math.max(first, 1)
                def.cd = def.cd or 8
                def.cast = math.max(def.cast or 1.5, 1.5)
                if first <= 60 and first > maxFirst then maxFirst = first end
            elseif td.noAuto then
                if td.first then
                    -- A known first cast gets a real countdown. Actual casts
                    -- from the combat log reset the timer after that.
                    local first = rnd(td.first)
                    def.phase = "cd"
                    def.nextAt = now + first
                    def.fullDur = math.max(first, 1)
                    def.cast = math.max(def.cast or 1.5, 0.5)
                    if first <= 60 and first > maxFirst then maxFirst = first end
                else
                    -- Do not invent a repeating pull schedule. Wait for the
                    -- boss cast from the combat log and alert when it happens.
                    def.phase = "wait"
                    def.nextAt = nil
                    def.fullDur = math.max(def.cast or 1.5, 0.5)
                end
            else
                local first
                if td.script then
                    def.scriptIndex = 1
                    first = td.script[1] or 0
                else
                    first = rnd(td.first or 5)
                end
                def.phase = "cd"
                def.nextAt = now + first
                def.fullDur = math.max(first, 1)
                if first <= 60 and first > maxFirst then maxFirst = first end
            end
            self.timers[#self.timers + 1] = def
        end
    end
    if test then
        if maxFirst <= 0 then maxFirst = 6 end
        self.testCycleAt = now + math.min(math.max(maxFirst + 5, 8), 60)
    else
        self.testCycleAt = nil
    end
    if not test and SPECIAL[enc.key] and SPECIAL[enc.key].onStart then
        SPECIAL[enc.key].onStart(self, now, test)
    end
    if WA.BossInfo and WA.BossInfo.OnEncounterStart then
        WA.BossInfo:OnEncounterStart(enc, now, test)
    end
    if not test then
        local tip = (WA.BossInfo and WA.BossInfo.TipFor and WA.BossInfo:TipFor(enc)) or enc.tip
        local onPanel = WA.BossInfo and WA.BossInfo.ShowsTipPanel and WA.BossInfo:ShowsTipPanel(enc)
        if tip and not onPanel then
            self:PushAlert("Tip: " .. tostring(tip), "info", nil)
        end
    end
end

function raid:StopEncounter()
    self.current = nil
    self.currentPack = nil
    self.testing = false
    self.timers = {}
    self.alertQueue = {}
    self.alertCurrent = nil
    self.prewarnQueue = {}
    self.prewarnCurrent = nil
    self.testRestartAt = nil
    self.resume = nil
    self.cleuStarted = nil
    self.sonyaState = nil
    self.delState = nil
    self.onyxiaStage = nil
    self.kingWild = nil
    if WA.BossInfo and WA.BossInfo.OnEncounterStop then
        WA.BossInfo:OnEncounterStop()
    end
end

function raid:ResetTimersFor(spellID, now)
    for _, def in ipairs(self.timers or {}) do
        for _, id in ipairs(def.resetOn or {}) do
            if id == spellID then
                if def.cd then
                    def.circleAlertStart, def.circleAlertEnds = nil, nil
                    local nextCd = rnd(def.cd)
                    def.phase = "cd"
                    def.nextAt = now + nextCd
                    def.fullDur = math.max(nextCd, 1)
                    def.scriptIndex = nil
                    ClearPrewarn(def)
                else
                    def.phase = "done"
                    def.nextAt = nil
                    def.circleAlertStart, def.circleAlertEnds = nil, nil
                end
                break
            end
        end
    end
end

function raid:NextOccurrence(def, triggerAt, now)
    local exhausted = def.maxCount and (def.count or 0) >= def.maxCount
    if exhausted then return nil, nil end
    local nextAt, nextDur
    if def.script and def.scriptIndex then
        local si = def.scriptIndex + 1
        if def.script[si] then
            def.scriptIndex = si
            local pull = self.pullTime or now
            nextAt = pull + def.script[si]
            local prev = def.script[si - 1] or def.script[1] or 0
            nextDur = math.max(nextAt - (pull + prev), 1)
        elseif def.cd then
            def.scriptIndex = nil
            local cdv = rnd(def.cd)
            nextAt = triggerAt + cdv
            nextDur = math.max(cdv, 1)
        end
    elseif def.cd then
        local cdv = rnd(def.cd)
        nextAt = triggerAt + cdv
        nextDur = math.max(cdv, 1)
    end
    return nextAt, nextDur
end

function raid:StepTimer(def, now)
    local alerted = nil
    local triggerAt = def.nextAt
    if def.phase == "cast" and now >= def.castEnds then
        if def.nextAt then
            def.phase = "cd"
            def.fullDur = def.nextFullDur or math.max(def.nextAt - now, 1)
        else
            def.phase = "done"
        end
    end
    if def.phase == "cd" and def.nextAt and now >= def.nextAt then
        triggerAt = def.nextAt
        def.triggerStamp = triggerAt
        def.count = (def.count or 0) + 1
        if def.alerts then
            alerted = def.alerts[((def.count - 1) % #def.alerts) + 1]
        else
            alerted = def.alert
        end
        if not alerted and def.spellNameID then
            alerted = self:SpellNameFor(def)
        end
        local nextAt, nextDur = self:NextOccurrence(def, triggerAt, now)
        if def.cast and def.cast > 0 then
            def.castStart = triggerAt
            def.castEnds = triggerAt + def.cast
            def.phase = "cast"
            def.fullDur = def.cast
            def.nextAt = nextAt
            def.nextFullDur = nextDur
        elseif nextAt then
            def.phase = "cd"
            def.nextAt = nextAt
            def.fullDur = nextDur or math.max(nextAt - now, 1)
        else
            def.phase = "done"
            def.nextAt = nil
        end
        if def.circle and def.circle.alertText and def.circle.alertText ~= "" then
            local dur = tonumber(def.circle.alertDur) or tonumber(def.alertDur) or 3
            def.circleAlertStart = now
            def.circleAlertEnds = now + math.max(dur, 0.1)
        end
        self:OnTimerTriggered(def, now)
    end
    return alerted
end

function raid:OnTimerTriggered(def, now)
    if self.testing then return end
    local enc = self.current
    local sp = enc and SPECIAL[enc.key]
    if sp and sp.onTimer then sp.onTimer(self, def, now) end
end

function raid:OnSpecialSpell(event, id, now)
    if self.testing or not self.current then return end
    for _, def in ipairs(self.timers or {}) do
        if def.triggerOn then
            for _, tid in ipairs(def.triggerOn) do
                if tid == id then
                    local guard = math.max(def.cast or 0, 1.0) + 0.25
                    if not def.triggerStamp or now - def.triggerStamp > guard then
                        def.triggerStamp = now
                        def.circleAlertStart, def.circleAlertEnds = nil, nil
                        def.phase = "cd"
                        def.nextAt = now
                        def.fullDur = def.cast or 0.1
                    end
                    break
                end
            end
        end
    end
    local sp = SPECIAL[self.current.key]
    if sp and sp.onSpell then sp.onSpell(self, event, id, now) end
end

function raid:OnTickSpecial(now)
    if self.testing or not self.current then return end
    local sp = SPECIAL[self.current.key]
    if sp and sp.onTick then sp.onTick(self, now) end
end

function raid:PushAlert(text, kind, icon, sound, style, dur)
    if not text then return end
    self.alertQueue = self.alertQueue or {}
    while #self.alertQueue >= 5 do table.remove(self.alertQueue, 1) end
    self.alertQueue[#self.alertQueue + 1] = {
        text = text,
        kind = kind or "warn",
        icon = icon,
        sound = sound,
        style = style,
        dur = dur or 3.2,
    }
end

function raid:PushPrewarn(def, rem)
    local name = def.name or (def.spellNameID and self:SpellNameFor(def)) or "Ability"
    local label = (def.pwText and def.pwText ~= "") and def.pwText or name
    local secs = math.max(1, math.ceil((rem or (def.pw or 3)) - 0.1))
    self.prewarnQueue = self.prewarnQueue or {}
    while #self.prewarnQueue >= 4 do table.remove(self.prewarnQueue, 1) end
    self.prewarnQueue[#self.prewarnQueue + 1] = {
        name = label,
        secs = secs,
        kind = def.kind or "warn",
        sound = "prewarn",
        dur = 2.4,
        def = def,
    }
end

function raid:TimerIcon(def)
    def = def or {}
    local icon = U.TextureValue(def.icon)
    if icon then return icon end
    if type(def.iconID) == "number" and def.iconID > 100 then
        local tex = U.SpellTexture(def.iconID)
        if tex then return tex end
    end
    for _, id in ipairs(def.ids or {}) do
        if type(id) == "number" and id > 100 then
            local tex = U.SpellTexture(id)
            if tex then return tex end
        end
    end
    return self.fallbackIcon or DEFAULT_ICON
end

local function StartTimer(def, now, delay, dur, count)
    if not def then return end
    def.phase = "cd"
    def.nextAt = now + (delay or 0)
    def.fullDur = math.max(dur or delay or 1, 1)
    def.count = count or 0
    def.prewarnCount = nil
    def.scriptIndex = nil
    def.circleAlertStart, def.circleAlertEnds = nil, nil
end

-- Encounter mechanics that need more than a simple repeat. --------------------
SPECIAL.SonyaDarkhallow = {
    onStart = function(self)
        self.sonyaState = { count = 0, resume = nil, firstKick = true, firstFan = true }
    end,
    onTimer = function(self, def, now)
        local s = self.sonyaState
        if not s then return end
        if def.key == "kick" and s.firstKick then
            s.firstKick = false
            StartTimer(def, now, 15.75, 20.55, def.count)
        elseif def.key == "fan" and s.firstFan then
            s.firstFan = false
            StartTimer(def, now, 25.3, 30.2, def.count)
        elseif def.key == "enveloping" then
            s.count = s.count + 1
            local kick, fan = FindTimer(self, "kick"), FindTimer(self, "fan")
            local mark, avatar = FindTimer(self, "mark"), FindTimer(self, "avatar")
            local barrage = FindTimer(self, "barrage")
            if kick then kick.phase = "done"; kick.nextAt = nil end
            if fan then fan.phase = "done"; fan.nextAt = nil end
            if mark then mark.phase = "done"; mark.nextAt = nil end
            if avatar then avatar.phase = "done"; avatar.nextAt = nil end
            if barrage then
                barrage.cd = 6.05
                barrage.maxCount = 3
                StartTimer(barrage, now, 7.25, 7.25, 0)
            end
            s.resume = {
                kickAt = now + 40.05,
                fanAt = now + 45.8,
                markAt = now + 36.7,
                avatarAt = s.count == 3 and (now + 30.1) or nil,
            }
        end
    end,
    onTick = function(self, now)
        local s = self.sonyaState
        local rs = s and s.resume
        if not rs then return end
        if rs.kickAt and now >= rs.kickAt then
            local kick = FindTimer(self, "kick")
            if kick then kick.cd = 20.55 end
            StartTimer(kick, now, 0, 1, 0)
            rs.kickAt = nil
        end
        if rs.fanAt and now >= rs.fanAt then
            local fan = FindTimer(self, "fan")
            if fan then fan.cd = 30.2 end
            StartTimer(fan, now, 0, 1, 0)
            rs.fanAt = nil
        end
        if rs.markAt and now >= rs.markAt then
            local mark = FindTimer(self, "mark")
            if mark then mark.cd = 25.55 end
            StartTimer(mark, now, 0, 1, 0)
            rs.markAt = nil
        end
        if rs.avatarAt and now >= rs.avatarAt then
            StartTimer(FindTimer(self, "avatar"), now, 0, 1, 0)
            rs.avatarAt = nil
        end
        if not rs.kickAt and not rs.fanAt and not rs.markAt and not rs.avatarAt then
            s.resume = nil
        end
    end,
}

SPECIAL.DellynarSongwood = {
    onStart = function(self)
        self.delState = { lastOrbAt = nil }
    end,
    onTimer = function(self, def, now)
        self.delState = self.delState or { lastOrbAt = nil }
        local st = self.delState
        local orb, tempest = FindTimer(self, "orb"), FindTimer(self, "tempest")
        local advance, cascade = FindTimer(self, "advance"), FindTimer(self, "cascade")
        if def.key == "orb" then
            local last = st.lastOrbAt
            st.lastOrbAt = now
            if not last or now - last >= 27 then
                StartTimer(orb, now, 20.4, 20.4, orb and orb.count or 0)
                StartTimer(tempest, now, 6.1, 6.1, tempest and tempest.count or 0)
                StartTimer(advance, now, 27.7, 27.7, advance and advance.count or 0)
            else
                StartTimer(orb, now, 34.8, 34.8, orb and orb.count or 0)
                StartTimer(advance, now, 6.05, 6.05, advance and advance.count or 0)
            end
        elseif def.key == "advance" then
            StartTimer(orb, now, 29.0, 29.0, orb and orb.count or 0)
            StartTimer(tempest, now, 35.3, 35.3, tempest and tempest.count or 0)
            StartTimer(advance, now, 55.8, 55.8, advance and advance.count or 0)
            StartTimer(cascade, now, 20.9, 20.9, 0)
        end
    end,
}

local function OnyxiaStage3(self, now)
    if self.onyxiaStage ~= 3 then
        self.onyxiaStage = 3
        for _, key in ipairs({ "blastnova", "wingbuffet", "flamebreath" }) do
            local t = FindTimer(self, key)
            if t then t.phase = "done"; t.nextAt = nil end
        end
        self:PushAlert("Phase 3", "danger", nil, "danger", "special")
    end
end

SPECIAL.Onyxia = {
    onStart = function(self)
        self.onyxiaStage = 1
    end,
    onSpell = function(self, event, id, now)
        if event == "UNIT_SPELLCAST_START" and id == 22686 then
            OnyxiaStage3(self, now)
        end
    end,
    onTimer = function(self, def, now)
        if def.key == "roar" then OnyxiaStage3(self, now) end
    end,
    onTick = function(self, now)
        if self.onyxiaStage == 1 and self.pullTime and now >= self.pullTime + 30 then
            self.onyxiaStage = 2
            for _, key in ipairs({ "flamebreath", "wingbuffet" }) do
                local t = FindTimer(self, key)
                if t then t.phase = "done"; t.nextAt = nil end
            end
            StartTimer(FindTimer(self, "blastnova"), now, 28.0, 28.0, 0)
            self:PushAlert("Phase 2", "danger", nil, "danger", "special")
        end
    end,
}

SPECIAL.TheWildKing = {
    onStart = function(self)
        self.kingWild = false
    end,
    onTimer = function(self, def, now)
        if def.key == "wildform" then
            self.kingWild = true
            local form, slam = FindTimer(self, "formchange"), FindTimer(self, "savageslam")
            if form then form.phase = "done"; form.nextAt = nil end
            if slam then slam.phase = "done"; slam.nextAt = nil end
            local screech = FindTimer(self, "screech")
            if screech then
                screech.maxCount = 1
                StartTimer(screech, now, 15.8, 15.8, 0)
            end
            local assim = FindTimer(self, "assimilation")
            if assim then
                assim.cd = 10
                assim.maxCount = 2
                StartTimer(assim, now, 25.8, 25.8, 0)
            end
            local lac = FindTimer(self, "laceration")
            if lac then
                lac.cd = 18.7
                lac.maxCount = 2
                StartTimer(lac, now, 17.0, 17.0, 0)
            end
            local chain = FindTimer(self, "chain")
            if chain then
                chain.cd = 13.6
                chain.maxCount = 2
                StartTimer(chain, now, 28.3, 28.3, 0)
            end
        elseif def.key == "formchange" then
            self.kingWild = false
        end
    end,
    onTick = function(self, now)
        if not self.kingWild then return end
        local wild = FindTimer(self, "wildform")
        if wild and wild.phase == "done" then
            self.kingWild = false
            self:PushAlert("Human Form", "info", nil, "info", "text")
        end
    end,
}

-- Frames ---------------------------------------------------------------------
function raid:CreateFrames()
    if self.frames then return end
    local tf = R:CreateGroupFrame("raidTimers")
    local af = R:CreateGroupFrame("raidAlerts")
    local pf = R:CreateGroupFrame("raidPrewarns")
    WA.Anchors:RegisterGroup("raidTimers", tf, "RAID TIMERS")
    WA.Anchors:RegisterGroup("raidAlerts", af, "RAID ALERTS")
    WA.Anchors:RegisterGroup("raidPrewarns", pf, "RAID PREWARNS")
    self.timerFrame, self.alertFrame, self.prewarnFrame = tf, af, pf
    self.fallbackIcon = M.logo or U.SpellTexture(1978) or DEFAULT_ICON

    self.timerSlots = {}
    for i = 1, TIMER_POOL do
        local f = CreateFrame("Frame", nil, tf)
        f:SetSize(BAR_W, BAR_H)
        f:Hide()
        f:EnableMouse(true)
        f:SetScript("OnEnter", function(self)
            if self.bossDef and WA.BossInfo then
                WA.BossInfo:ShowTimerTooltip(self, self.bossDef, self.bossEnc, self.bossPack)
            end
        end)
        f:SetScript("OnLeave", function() U.HideTooltip() end)
        local bg = f:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(f)
        bg:SetTexture(M.pill)
        W.Slice(bg, 8)
        bg:SetVertexColor(0.025, 0.035, 0.055, 0.98)
        -- Thin track at the bottom: the coloured fill stays below the text so text is always readable.
        local track = f:CreateTexture(nil, "BORDER")
        track:SetPoint("TOPLEFT", 8, -19)
        track:SetPoint("BOTTOMRIGHT", -8, 5)
        track:SetTexture(M.white)
        track:SetVertexColor(0.13, 0.17, 0.24, 1)
        local bar = CreateFrame("StatusBar", nil, f)
        bar:SetPoint("TOPLEFT", 8, -20)
        bar:SetPoint("BOTTOMRIGHT", -8, 6)
        bar:SetStatusBarTexture(M.white)
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(0)
        bar:SetFrameLevel(f:GetFrameLevel() + 1)
        local gloss = f:CreateTexture(nil, "OVERLAY")
        gloss:SetPoint("TOPLEFT", 8, -20)
        gloss:SetPoint("TOPRIGHT", -8, -20)
        gloss:SetHeight(2)
        gloss:SetTexture(M.white)
        gloss:SetVertexColor(1, 1, 1, 0.14)
        local accent = f:CreateTexture(nil, "ARTWORK")
        accent:SetTexture(M.white)
        accent:SetSize(3, 16)
        accent:SetPoint("LEFT", 4, 6)
        accent:SetVertexColor(1, 1, 1, 1)
        local iconBg = f:CreateTexture(nil, "ARTWORK")
        iconBg:SetTexture(M.white)
        iconBg:SetSize(22, 22)
        iconBg:SetPoint("LEFT", 9, 5)
        iconBg:SetVertexColor(0, 0, 0, 0.9)
        local icon = f:CreateTexture(nil, "ARTWORK")
        icon:SetSize(20, 20)
        icon:SetPoint("LEFT", 10, 5)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local name = W.FS(f, "bodySemi", 13, C.white, "", "OUTLINE")
        name:SetPoint("LEFT", 38, 6)
        name:SetWidth(188)
        name:SetJustifyH("LEFT")
        local time = W.FS(f, "displaySemi", 14, C.white, "", "OUTLINE")
        time:SetPoint("RIGHT", -11, 6)
        time:SetJustifyH("RIGHT")
        self.timerSlots[i] = { frame = f, bg = bg, track = track, bar = bar, gloss = gloss, accent = accent, iconBg = iconBg, icon = icon, name = name, time = time, shown = false }
    end

    local abg = af:CreateTexture(nil, "BACKGROUND")
    abg:SetAllPoints(af)
    abg:SetTexture(M.pill)
    W.Slice(abg, 12)
    abg:SetVertexColor(0.05, 0.07, 0.10, 0.58)
    local aaccent = af:CreateTexture(nil, "ARTWORK")
    aaccent:SetTexture(M.white)
    aaccent:SetSize(3, ALERT_H - 14)
    aaccent:SetPoint("LEFT", 6, 0)
    aaccent:SetVertexColor(0.96, 0.78, 0.42, 1)
    local aicon = af:CreateTexture(nil, "ARTWORK")
    aicon:SetSize(16, 16)
    aicon:SetPoint("LEFT", 15, 0)
    aicon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    aicon:SetTexture(self.fallbackIcon)
    local atext = W.FS(af, "bodySemi", 12, C.white, "", "OUTLINE")
    atext:SetPoint("LEFT", 37, 0)
    atext:SetPoint("RIGHT", -9, 0)
    atext:SetJustifyH("LEFT")
    af:SetSize(ALERT_MAX_W, ALERT_H)
    af:Hide()
    self.alertBg, self.alertAccent, self.alertIcon, self.alertText = abg, aaccent, aicon, atext

    local pbg = pf:CreateTexture(nil, "BACKGROUND")
    pbg:SetAllPoints(pf)
    pbg:SetTexture(M.pill)
    W.Slice(pbg, 8)
    pbg:SetVertexColor(0.025, 0.035, 0.055, 0.98)
    local ptrack = pf:CreateTexture(nil, "BORDER")
    ptrack:SetPoint("TOPLEFT", 8, -19)
    ptrack:SetPoint("BOTTOMRIGHT", -8, 5)
    ptrack:SetTexture(M.white)
    ptrack:SetVertexColor(0.13, 0.17, 0.24, 1)
    local paccent = pf:CreateTexture(nil, "ARTWORK")
    paccent:SetTexture(M.white)
    paccent:SetSize(3, 16)
    paccent:SetPoint("LEFT", 4, 6)
    paccent:SetVertexColor(0.96, 0.78, 0.42, 1)
    local piconBg = pf:CreateTexture(nil, "ARTWORK")
    piconBg:SetTexture(M.white)
    piconBg:SetSize(22, 22)
    piconBg:SetPoint("LEFT", 9, 5)
    piconBg:SetVertexColor(0, 0, 0, 0.9)
    local picon = pf:CreateTexture(nil, "ARTWORK")
    picon:SetSize(20, 20)
    picon:SetPoint("LEFT", 10, 5)
    picon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    picon:SetTexture(self.fallbackIcon)
    local ptext = W.FS(pf, "bodySemi", 13, C.white, "", "OUTLINE")
    ptext:SetPoint("LEFT", 38, 6)
    ptext:SetWidth(188)
    ptext:SetJustifyH("LEFT")
    local ptime = W.FS(pf, "displaySemi", 14, C.white, "", "OUTLINE")
    ptime:SetPoint("RIGHT", -11, 6)
    ptime:SetJustifyH("RIGHT")
    pf:SetSize(PREWARN_W, PREWARN_H)
    pf:Hide()
    pf:EnableMouse(true)
    pf:SetScript("OnEnter", function()
        local cur = raid.prewarnCurrent
        if cur and cur.def and WA.BossInfo then
            WA.BossInfo:ShowTimerTooltip(pf, cur.def, raid.current, raid.currentPack)
        end
    end)
    pf:SetScript("OnLeave", function() U.HideTooltip() end)
    self.prewarnIcon, self.prewarnText, self.prewarnTime, self.prewarnAccent = picon, ptext, ptime, paccent

    self.frames = true
    self:RefreshAnchorState()
end

function raid:RefreshAnchorState()
    if not WA.Anchors or not self.frames then return end
    local prof = Prof()
    local on = prof.enabled == true
    WA.Anchors:SetGroupEnabled("raidTimers", on and prof.timers ~= false)
    WA.Anchors:SetGroupEnabled("raidAlerts", on and prof.alerts ~= false)
    WA.Anchors:SetGroupEnabled("raidPrewarns", on and prof.prewarns ~= false)
end

function raid:HideTimers()
    for _, slot in ipairs(self.timerSlots or {}) do
        if slot.shown or slot.frame:IsShown() then
            slot.frame:Hide()
            slot.shown = false
        end
    end
    if self.timerFrame and self.timerFrame:IsShown() then self.timerFrame:Hide() end
    WA.Anchors:SetBounds("raidTimers", 24, 24)
end

function raid:LayoutTimers(active, prof)
    local tf = self.timerFrame
    local show = prof.enabled and prof.timers ~= false and #active > 0
    if not show then
        self:HideTimers()
        return
    end
    if #active > 1 then table.sort(active, function(a, b) return a.rem < b.rem end) end
    local now = GetTime()
    local shownCount = math.min(#active, TIMER_POOL)
    local total = shownCount * BAR_H + math.max(0, shownCount - 1) * BAR_GAP
    local topY = total / 2
    for i = 1, TIMER_POOL do
        local slot = self.timerSlots[i]
        local entry = active[i]
        if entry then
            local def = entry.def
            local emph = def.emphasize and entry.rem <= (def.emphasizeAt or 10)
            local col = emph and BAR_EMPH_COLOR or (BAR_COLORS[def.kind] or BAR_COLORS.warn)
            local frac = math.max(0, math.min(1, entry.rem / entry.dur))
            local isCast = entry.isCast
            slot.bar:SetValue(frac)
            if slot._col ~= col or slot._emph ~= emph or slot._cast ~= isCast then
                slot._col, slot._emph, slot._cast = col, emph, isCast
                slot.bar:SetStatusBarColor(col[1], col[2], col[3], isCast and 0.94 or 0.84)
                slot.accent:SetVertexColor(col[1], col[2], col[3], 1)
                if isCast then
                    slot.time:SetTextColor(1.0, 0.94, 0.78)
                elseif emph then
                    slot.time:SetTextColor(1.0, 0.62, 0.56)
                else
                    slot.time:SetTextColor(1, 1, 1)
                end
            end
            local icon = self:TimerIcon(def)
            if slot._icon ~= icon then slot._icon = icon; slot.icon:SetTexture(icon) end
            local label = def.name or (def.spellNameID and self:SpellNameFor(def)) or "Boss ability"
            if slot._label ~= label then slot._label = label; slot.name:SetText(label) end
            slot.frame.bossDef, slot.frame.bossEnc, slot.frame.bossPack = def, self.current, self.currentPack
            local timeText
            if entry.rem >= 10 then
                timeText = string.format("%d", math.floor(entry.rem + 0.5))
            else
                timeText = string.format("%.1f", math.max(0, entry.rem))
            end
            if slot._timeText ~= timeText then slot._timeText = timeText; slot.time:SetText(timeText) end
            if slot._topY ~= topY then
                slot._topY = topY
                slot.frame:SetSize(BAR_W, BAR_H)
                slot.frame:ClearAllPoints()
                slot.frame:SetPoint("TOPLEFT", tf, "CENTER", -BAR_W / 2, topY)
            end
            local alpha = isCast and (0.85 + 0.15 * math.abs(math.sin(now * 6))) or 1
            if slot._alpha ~= alpha then slot._alpha = alpha; slot.frame:SetAlpha(alpha) end
            if not slot.shown then slot.frame:Show(); slot.shown = true end
            topY = topY - BAR_H - BAR_GAP
        elseif slot.shown then
            slot.frame:Hide()
            slot.shown = false
            slot._topY = nil
        end
    end
    if not tf:IsShown() then tf:Show() end
    WA.Anchors:SetBounds("raidTimers", BAR_W, math.max(BAR_H, total))
end

function raid:UpdateAlerts(now, prof)
    local af = self.alertFrame
    if not af then return end
    local cur = self.alertCurrent
    local started = false
    if cur and now >= cur.endsAt then cur = nil end
    if not cur and self.alertQueue and #self.alertQueue > 0 then
        cur = table.remove(self.alertQueue, 1)
        cur.endsAt = now + (cur.dur or 3.2)
        started = true
    end
    self.alertCurrent = cur
    local show = cur and prof.enabled and prof.alerts ~= false
    if not show then
        if af:IsShown() then af:Hide() end
        WA.Anchors:SetBounds("raidAlerts", 24, 24)
        return
    end
    if started then self:PlayRaidSound(cur.sound or cur.kind) end
    -- Old timer callouts use the icon card. Only explicit "text" callouts use the
    -- compact yellow text line.
    local barStyle = cur.style ~= "text"
    local col = ALERT_COLORS[cur.kind] or ALERT_COLORS.warn
    self.alertText:ClearAllPoints()
    if barStyle then
        af:SetSize(ALERT_MAX_W, ALERT_H)
        self.alertBg:Show()
        self.alertAccent:Show()
        self.alertAccent:SetVertexColor(col[1], col[2], col[3], 1)
        self.alertIcon:Show()
        local icon = U.TextureValue(cur.icon) or self.fallbackIcon
        self.alertIcon:SetTexture(icon)
        self.alertText:SetTextColor(1, 1, 1)
        self.alertText:SetPoint("LEFT", 37, 0)
        self.alertText:SetPoint("RIGHT", -9, 0)
        self.alertText:SetJustifyH("LEFT")
    else
        af:SetSize(ALERT_TEXT_W, ALERT_TEXT_H)
        self.alertBg:Hide()
        self.alertAccent:Hide()
        self.alertIcon:Hide()
        self.alertText:SetTextColor(ALERT_TEXT_COLOR[1], ALERT_TEXT_COLOR[2], ALERT_TEXT_COLOR[3])
        self.alertText:SetPoint("LEFT", 4, 0)
        self.alertText:SetPoint("RIGHT", -4, 0)
        self.alertText:SetJustifyH("CENTER")
    end
    self.alertText:SetText(cur.text or "")
    if barStyle then
        local width = ALERT_MAX_W
        if self.alertText.GetStringWidth then
            local okW, tw = pcall(self.alertText.GetStringWidth, self.alertText)
            tw = okW and U.Number(tw) or nil
            if tw and tw > 0 then
                width = math.max(ALERT_MIN_W, math.min(ALERT_MAX_W, math.ceil(tw) + 50))
            end
        end
        af:SetSize(width, ALERT_H)
    end
    local left = cur.endsAt - now
    af:SetAlpha(left < 0.35 and math.max(0, left / 0.35) or 1)
    if not af:IsShown() then af:Show() end
    WA.Anchors:SetBounds("raidAlerts", af:GetWidth() or ALERT_MAX_W, af:GetHeight() or ALERT_H)
end

function raid:UpdatePrewarns(now, prof)
    local pf = self.prewarnFrame
    if not pf then return end
    local cur = self.prewarnCurrent
    local started = false
    if cur and now >= cur.endsAt then cur = nil end
    if not cur and self.prewarnQueue and #self.prewarnQueue > 0 then
        cur = table.remove(self.prewarnQueue, 1)
        cur.endsAt = now + cur.dur
        started = true
    end
    self.prewarnCurrent = cur
    local show = cur and prof.enabled and prof.prewarns ~= false
    if not show then
        if pf:IsShown() then pf:Hide() end
        WA.Anchors:SetBounds("raidPrewarns", 24, 24)
        return
    end
    if started then self:PlayRaidSound(cur.sound or "prewarn") end
    local col = ALERT_COLORS[cur.kind] or ALERT_COLORS.warn
    self.prewarnAccent:SetVertexColor(col[1], col[2], col[3], 1)
    self.prewarnText:SetText(cur.name or cur.text or "")
    self.prewarnText:SetTextColor(1, 1, 1)
    local secs = tonumber(cur.secs) or 0
    self.prewarnTime:SetText(secs > 0 and ("in " .. tostring(math.floor(secs + 0.5)) .. " s") or "")
    self.prewarnTime:SetTextColor(col[1], col[2], col[3])
    local icon = cur.def and self:TimerIcon(cur.def) or (cur.icon and cur.icon > 100 and U.SpellTexture(cur.icon)) or self.fallbackIcon
    self.prewarnIcon:SetTexture(icon or self.fallbackIcon)
    local left = cur.endsAt - now
    pf:SetAlpha(left < 0.3 and math.max(0, left / 0.3) or 1)
    if not pf:IsShown() then pf:Show() end
    WA.Anchors:SetBounds("raidPrewarns", PREWARN_W, PREWARN_H)
end

function raid:TestList()
    local out = {}
    local key = self.testKey
    for _, pack in ipairs(data.packs or {}) do
        if not key or pack.key == key then
            for _, enc in ipairs(pack.encounters or {}) do out[#out + 1] = { pack = pack, enc = enc } end
        end
    end
    if #out == 0 then
        for _, row in ipairs(AllEncounters()) do out[#out + 1] = row end
    end
    return out
end

function raid:GetTestEncounter(advance)
    local list = self:TestList()
    if #list == 0 then return nil end
    if advance or (self.testIndex or 0) < 1 then
        self.testIndex = ((self.testIndex or 0) % #list) + 1
    end
    local row = list[math.min(self.testIndex, #list)]
    return row and row.enc or nil
end

function raid:Update()
    if not self.frames or not self.enabled then return end
    local now = GetTime()
    local prof = Prof()
    if self.inCombat and not self.current and not self.testOn and not (WA:IsEditMode() == true) then
        self._detectAcc = (self._detectAcc or 0) + 0.1
        if self._detectAcc >= 0.5 then
            self._detectAcc = 0
            local enc = self:DetectEncounter()
            if enc then self:StartEncounter(enc, now, false) end
        end
    else
        self._detectAcc = 0
    end
    self:UpdateAlerts(now, prof)
    self:UpdatePrewarns(now, prof)
    if not prof.enabled then
        self:HideTimers()
        if self.alertFrame and self.alertFrame:IsShown() then self.alertFrame:Hide() end
        return
    end
    local preview = WA:IsEditMode() == true
    if self.testOn or preview then
        if not self.current or not self.testing then
            local enc = self:GetTestEncounter()
            if enc then self:StartEncounter(enc, now, true) end
        end
    elseif self.testing then
        self:StopEncounter()
    end
    if not self.current then
        self:HideTimers()
        return
    end
    local active = {}
    for _, def in ipairs(self.timers) do
        local alerted = self:StepTimer(def, now)
        if alerted then
            local snd = def.kind
            if def.key == "berserk" then
                snd = tostring(alerted):lower():find("soon", 1, true) and "berserksoon" or "berserk"
            end
            self:PushAlert(alerted, def.kind, self:TimerIcon(def), snd, def.alertStyle, def.alertDur)
        end
        local rem, dur, isCast
        if def.phase == "cast" then
            rem, dur, isCast = def.castEnds - now, def.cast, true
        elseif def.phase == "cd" and def.nextAt then
            rem, dur = def.nextAt - now, def.fullDur or 1
        end
        if rem and rem > 0 then
            if def.pw and def.phase == "cd" and rem <= def.pw + 0.1 and def.prewarnCount ~= def.count then
                def.prewarnCount = def.count
                self:PushPrewarn(def, rem)
            end
            active[#active + 1] = { def = def, rem = rem, dur = math.max(dur or rem, 0.1), isCast = isCast }
        end
    end
    self:OnTickSpecial(now)
    self:UpdateAlerts(now, prof)
    self:UpdatePrewarns(now, prof)
    if self.testOn and self.testCycleAt and now >= self.testCycleAt then
        local enc = self:GetTestEncounter(true)
        if enc then self:StartEncounter(enc, now, true) end
        self:UpdateAlerts(now, prof)
        self:UpdatePrewarns(now, prof)
    end
    self:LayoutTimers(active, prof)
end

function raid:OnCombatLogEvent()
    if self.testOn or not self.current then return end
    if type(CombatLogGetCurrentEventInfo) ~= "function" then return end
    local ok, _, subevent, _, srcGUID, _, _, _, _, _, _, _, spellID = pcall(CombatLogGetCurrentEventInfo)
    if not ok then return end
    if subevent ~= "SPELL_CAST_START" and subevent ~= "SPELL_CAST_SUCCESS" then return end
    local guid = U.Str(srcGUID)
    if not guid or not guid:find("^Creature%-") then return end
    local id = U.Number(spellID)
    if not id then return end
    local now = GetTime()
    self.cleuStarted = self.cleuStarted or {}
    if subevent == "SPELL_CAST_START" then
        self.cleuStarted[id] = now
        self:OnSpecialSpell("COMBAT_LOG_EVENT_UNFILTERED", id, now)
        return
    end
    self:ResetTimersFor(id, now)
    local started = self.cleuStarted[id]
    if started then
        self.cleuStarted[id] = nil
        local window = 4.0
        for _, d in ipairs(self.timers or {}) do
            if d.triggerOn then
                for _, tid in ipairs(d.triggerOn) do
                    if tid == id then
                        window = math.max((d.cast or 1.5) + 2.0, 4.0)
                        break
                    end
                end
            end
        end
        if (now - started) <= window then return end
    end
    self:OnSpecialSpell("COMBAT_LOG_EVENT_UNFILTERED", id, now)
end

function raid:OnEvent(event, a1, a2, a3)
    local prof = Prof()
    if event == "ENCOUNTER_START" then
        if self.testOn then return end
        local enc = self:FindEncounterByID(U.Number(a1), U.Str(a2))
        if not enc then enc = self:DetectEncounter() end
        if not enc then
            local mapID, instName, inInst, altMapID = GetInstanceMapID()
            local packs = PacksForZone(mapID, inInst and InstanceNames(instName, inInst) or {}, inInst, altMapID)
            if #packs == 1 and #(packs[1].encounters or {}) == 1 then enc = packs[1].encounters[1] end
        end
        if enc and self.current ~= enc then self:StartEncounter(enc, GetTime(), false) end
        self.inCombat = true
    elseif event == "ENCOUNTER_END" then
        local enc = self:FindEncounterByID(U.Number(a1), U.Str(a2))
        if not enc then enc = self:DetectEncounter() end
        if enc and enc == self.current then self:StopEncounter() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if self.testOn then return end
        self.inCombat = true
        if not self.current then
            local enc = self:DetectEncounter()
            if enc then self:StartEncounter(enc, GetTime(), false) end
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        self.inCombat = false
        if not self.testOn then self:StopEncounter() end
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" then
        if not self.testOn then
            self:StopEncounter()
            self.inCombat = false
        end
    elseif event == "PLAYER_TARGET_CHANGED" then
        if self.inCombat and not self.current and not self.testOn then
            local enc = self:DetectEncounter()
            if enc then self:StartEncounter(enc, GetTime(), false) end
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if self.current and not self.testOn then
            local now = GetTime()
            local id = U.Number(a3) or U.Number(a2)
            if id then
                self:ResetTimersFor(id, now)
                self:OnSpecialSpell(event, id, now)
            end
        end
    elseif event == "UNIT_SPELLCAST_START" then
        if self.current and not self.testOn then
            local id = U.Number(a3) or U.Number(a2)
            if id then self:OnSpecialSpell(event, id, GetTime()) end
        end
    end
end

function raid:TryEnable()
    if self.enabled then return end
    self.enabled = true
    self:CreateFrames()
    for _, ev in ipairs({
        "ENCOUNTER_START", "ENCOUNTER_END", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED",
        "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_START",
    }) do R:AddEvent(ev) end
    R:Hook(function(event, a1, a2, a3, a4)
        self:OnEvent(event, a1, a2, a3, a4)
    end)
    -- Boss cast events can be hidden for other units. The combat log still
    -- reports creature casts, so listen to it on a small dedicated frame.
    if not self.cleuFrame then
        local cf = CreateFrame("Frame")
        self.cleuFrame = cf
        pcall(cf.RegisterEvent, cf, "COMBAT_LOG_EVENT_UNFILTERED")
        cf:SetScript("OnEvent", function(_, event, _, subevent)
            if event ~= "COMBAT_LOG_EVENT_UNFILTERED" then return end
            if subevent ~= nil and subevent ~= "SPELL_CAST_START" and subevent ~= "SPELL_CAST_SUCCESS" then return end
            self:OnCombatLogEvent()
        end)
    end
    local ticker = CreateFrame("Frame", nil, UIParent)
    ticker:SetScript("OnUpdate", function(_, elapsed)
        self._acc = (self._acc or 0) + elapsed
        if self._acc < 0.1 then return end
        self._acc = self._acc - 0.1
        if self._acc > 0.1 then self._acc = 0 end
        self:Update()
    end)
    self.ticker = ticker
    self:Update()
end

function raid:IsTest()
    return self.testOn == true
end

function raid:OnProfileChanged()
    if self.testOn then
        self.testOn = false
        self.testing = false
        self:StopEncounter()
    end
    self.testKey = nil
    self.testIndex = 0
end

-- Test mode lasts for this session only. It is never saved to the profile.
function raid:SetTest(on, packKey)
    on = on == true
    self.testOn = on
    self.testing = false
    self:StopEncounter()
    if packKey then
        self.testKey = packKey
        self.testIndex = 0
    end
    if on then
        local enc = self:GetTestEncounter()
        if enc then self:StartEncounter(enc, GetTime(), true) end
        WA:Print("Raid pack test on. Showing " .. (enc and enc.name or "pack") .. " timers and alerts.")
    else
        WA:Print("Raid pack test off.")
    end
    self:Update()
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function raid:SetEnabled(on)
    on = on == true
    Prof().enabled = on
    if not on then
        self.testOn = false
        self.testing = false
        self:StopEncounter()
    end
    self:RefreshAnchorState()
    self:Update()
    WA:Print(on and "Raid & Dungeon packs on." or "Raid & Dungeon packs off.")
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function raid:SetTimersOn(on)
    Prof().timers = on == true
    self:RefreshAnchorState()
    self:Update()
    WA:Print(on and "Raid boss timers on." or "Raid boss timers off.")
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function raid:SetAlertsOn(on)
    Prof().alerts = on == true
    self:RefreshAnchorState()
    self:Update()
    WA:Print(on and "Raid alerts on." or "Raid alerts off.")
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function raid:SetPrewarnsOn(on)
    Prof().prewarns = on == true
    self:RefreshAnchorState()
    self:Update()
    WA:Print(on and "Raid prewarns on." or "Raid prewarns off.")
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function raid:SetSoundsOn(on)
    Prof().sounds = on == true
    WA:Print(on and "Raid audio warnings on." or "Raid audio warnings off.")
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function raid:SetBossOn(key, on)
    local bosses = Prof().bosses
    bosses[key] = on == true
    if self.current and self.current.key == key and not self.testing then
        self:StartEncounter(self.current, GetTime(), false)
    end
    self:Update()
end

function raid:ZoneStatusText()
    local pack = self:CurrentPack()
    if self:IsTest() then return "Test mode: showing " .. ((self.current and self.current.name) or "raid pack") .. "." end
    if pack then
        if self.current then return "In " .. pack.name .. " - tracking " .. self.current.name .. "." end
        return "In " .. pack.name .. ". Timers start when a boss pull starts."
    end
    return "Not in a supported raid. Use Test to preview the pack anywhere."
end

function raid:PrintStatus()
    local prof = Prof()
    WA:Print("Raid packs: " .. (prof.enabled and "on" or "off") .. ", timers " .. (prof.timers and "on" or "off") .. ", alerts " .. (prof.alerts and "on" or "off") .. ", prewarns " .. (prof.prewarns and "on" or "off") .. ", audio " .. (prof.sounds and "on" or "off") .. ", audio set " .. tostring(self:AudioSet()) .. ", test " .. (self:IsTest() and "on" or "off") .. ". " .. self:ZoneStatusText())
end

-- Options pages --------------------------------------------------------------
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

local function RenderPacks(page, width)
    width = width or 800
    local y = 2
    local prof = Prof()
    y = Heading(page, y, "Raid & Dungeon packs", "Boss timers and callouts", "Raid packs detect the boss you pull, then show ability timers and alert text on screen. Turn packs, timers and alerts on or off here.", width)
    local rowH = 58
    local switches = {
        { title = "Raid & Dungeon packs", desc = "Master switch for all raid and dungeon packs.", on = prof.enabled ~= false, onChange = function(on) raid:SetEnabled(on) end },
        { title = "Boss timers", desc = "Timer bars on screen with icon, ability name and time left.", on = prof.timers ~= false, onChange = function(on) raid:SetTimersOn(on) end },
        { title = "Alert banner", desc = "Callouts for boss abilities, tank hits and raid mechanics. Special alerts use a red bar; text alerts use yellow text.", on = prof.alerts ~= false, onChange = function(on) raid:SetAlertsOn(on) end },
        { title = "Prewarn bar", desc = "Short countdown bar before a boss ability lands, from the pack prewarn data.", on = prof.prewarns ~= false, onChange = function(on) raid:SetPrewarnsOn(on) end },
        { title = "Audio warnings", desc = "Play alert, prewarn, berserk and pull timer sounds. Turn this off for silent timers.", on = prof.sounds ~= false, onChange = function(on) raid:SetSoundsOn(on) end },
    }
    local swCard = Card(page, y, rowH * #switches + 12, M.card, width)
    for i, row in ipairs(switches) do
        local r = W.ToggleRow(swCard, { width = width - 28, height = rowH, title = row.title, desc = row.desc, on = row.on, onChange = row.onChange })
        r:SetPoint("TOPLEFT", 8, -8 - (i - 1) * rowH)
    end
    y = y + rowH * #switches + 12 + 12

    local setCard = Card(page, y, 62, M.card, width)
    local setTitle = W.FS(setCard, "bodySemi", 13, C.text, "Audio set")
    setTitle:SetPoint("TOPLEFT", 18, -13)
    local setDesc = W.FS(setCard, "body", 11.5, C.dim, "Choose the warning and pull countdown sound set. Use the arrows to pick 1, 2, 3 or 4.")
    setDesc:SetPoint("TOPLEFT", 18, -34)
    local function CycleAudioSet(delta)
        local n = raid:AudioSet() + delta
        if n < 1 then n = AUDIO_SET_COUNT elseif n > AUDIO_SET_COUNT then n = 1 end
        raid:SetAudioSet(n)
    end
    local setLeft = W.Button(setCard, "<", { height = 28, width = 34, onClick = function() CycleAudioSet(-1) end })
    setLeft:SetPoint("TOPRIGHT", -118, -17)
    local setValue = W.FS(setCard, "displaySemi", 18, C.white, tostring(raid:AudioSet()), "")
    setValue:SetPoint("LEFT", setLeft, "RIGHT", 6, 0)
    setValue:SetWidth(28)
    setValue:SetJustifyH("CENTER")
    local setRight = W.Button(setCard, ">", { height = 28, width = 34, onClick = function() CycleAudioSet(1) end })
    setRight:SetPoint("LEFT", setValue, "RIGHT", 6, 0)
    y = y + 62 + 18

    y = Heading(page, y, "Preview", "Test the raid packs", "Test mode cycles sample encounters anywhere. Use the button on a pack card to test that pack. You can move the Raid Timers, Raid Alerts and Raid Prewarns groups in edit mode.", width)
    local testCard = Card(page, y, 72, M.card, width)
    local testBtn = W.Button(testCard, raid:IsTest() and "Stop raid test" or "Start raid test", { primary = true, height = 34, width = 160, icon = WA.Icons.play, onClick = function()
        raid:SetTest(not raid:IsTest())
    end })
    testBtn:SetPoint("TOPLEFT", 18, -18)
    local status = W.FS(testCard, "body", 12, C.dim, raid:ZoneStatusText())
    status:SetPoint("LEFT", testBtn, "RIGHT", 14, 0)
    y = y + 72 + 18

    y = Heading(page, y, "Pull timer", "Shared pull countdown", "Use /pull 10 or /pull 30, /rpull, or /wa pull 10. The game countdown starts the WildAuras pull timer and any other add-on that uses the game countdown together.", width)
    local pullCard = Card(page, y, 62, M.card, width)
    local pull10 = W.Button(pullCard, "Pull 10", { height = 30, width = 100, primary = true, onClick = function() if WA.PullTimer then WA.PullTimer:Request(10) end end })
    pull10:SetPoint("TOPLEFT", 18, -16)
    local pull30 = W.Button(pullCard, "Pull 30", { height = 30, width = 100, onClick = function() if WA.PullTimer then WA.PullTimer:Request(30) end end })
    pull30:SetPoint("LEFT", pull10, "RIGHT", 10, 0)
    local pullCancel = W.Button(pullCard, "Cancel", { height = 30, width = 90, onClick = function() if WA.PullTimer then WA.PullTimer:Cancel() end end })
    pullCancel:SetPoint("LEFT", pull30, "RIGHT", 10, 0)
    local pullStatus = W.FS(pullCard, "body", 12, C.dim, WA.PullTimer and WA.PullTimer:StatusText() or "")
    pullStatus:SetPoint("LEFT", pullCancel, "RIGHT", 14, 0)
    y = y + 62 + 18

    for _, pack in ipairs(data.packs or {}) do
        local timerCount, bossCount = 0, #(pack.encounters or {})
        for _, enc in ipairs(pack.encounters or {}) do timerCount = timerCount + #(enc.timers or {}) end
        local cardH = 128
        local card = Card(page, y, cardH, M.card, width)
        local icon = card:CreateTexture(nil, "ARTWORK")
        icon:SetTexture(M.hunter)
        icon:SetSize(48, 48)
        icon:SetPoint("TOPLEFT", 18, -18)
        local name = W.FS(card, "displaySemi", 18, C.text, pack.name)
        name:SetPoint("TOPLEFT", 80, -16)
        local meta = W.FS(card, "bodySemi", 11, C.accent, tostring(bossCount) .. " bosses  ·  " .. tostring(timerCount) .. " timers  ·  Zone " .. tostring(pack.zone))
        meta:SetPoint("TOPLEFT", 80, -42)
        local desc = W.FS(card, "body", 12, C.dim, pack.desc or "")
        desc:SetPoint("TOPLEFT", 80, -64)
        desc:SetWidth(width - 108)
        desc:SetWordWrap(true)
        local hintNames = {}
        for i, enc in ipairs(pack.encounters or {}) do
            if i > 5 then hintNames[#hintNames + 1] = "+" .. tostring(#(pack.encounters or {}) - 5) .. " more"; break end
            hintNames[#hintNames + 1] = enc.name
        end
        local hint = W.FS(card, "body", 11, C.faint, "Bosses: " .. table.concat(hintNames, ", "))
        hint:SetPoint("BOTTOMLEFT", 20, 14)
        hint:SetWidth(width - 240)
        local tbtn = W.Button(card, "Test " .. (pack.short or pack.name), { height = 28, width = 110, onClick = function()
            if raid:IsTest() and raid.testKey == pack.key then raid:SetTest(false) else raid:SetTest(true, pack.key) end
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end })
        if tbtn then tbtn:SetPoint("TOPRIGHT", -16, -16) end
        y = y + cardH + 18
    end

    y = Info(page, y, "Timers start when a boss pull starts in a supported raid or dungeon and clear when combat ends. Packs combine timelines, prewarns, callouts and cooldowns. Timers reset early when a tracked cast succeeds. Dungeon packs alert on boss casts from the journal spell list. Use /pull 10 or /wa pull 10 to share a pull countdown with your group. The pack also works with edit mode anchors.", width)
    return y
end

local function RenderTimers(page, width)
    width = width or 800
    local y = 2
    y = Heading(page, y, "Boss timers", "Encounters and tracked abilities", "Turn a boss on or off for timers and alerts. Bars sort by the next ability to happen. Red is a danger or tank hit, gold is a normal ability and blue is a raid-wide or add event. Key timers turn bright red near landing. Prewarn toggles the short countdown bar.", width)
    local prof = Prof()
    for _, pack in ipairs(data.packs or {}) do
        for _, enc in ipairs(pack.encounters or {}) do
            local on = prof.bosses[enc.key] ~= false
            local names = {}
            for _, td in ipairs(enc.timers or {}) do names[#names + 1] = td.name end
            local cardH = 86
            local card = Card(page, y, cardH, M.card, width)
            local row = W.ToggleRow(card, {
                width = width - 28, height = 52,
                title = enc.name, desc = table.concat(names, ", ") .. ".",
                on = on,
                onChange = function(state) raid:SetBossOn(enc.key, state) end,
            })
            row:SetPoint("TOPLEFT", 8, -8)
            local idText = W.FS(card, "body", 10.5, C.faint, "Encounter " .. tostring(enc.encounterID or "-") .. "  ·  " .. tostring(#(enc.timers or {})) .. " timers")
            idText:SetPoint("BOTTOMLEFT", 20, 10)
            y = y + cardH + 12
        end
    end
    y = Info(page, y, "Boss timers use observed Forever timings. Timings can vary slightly between pulls. Use the Raid Packs page to start or stop a test of the timer bars and alerts.", width)
    return y
end

raid.pages = {
    { key = "raid-packs", label = "Raid & Dungeon", title = "Raid & Dungeon", subtitle = "Dungeon and raid packs, timers and alerts.", icon = WA.Icons.bolt, render = RenderPacks },
    { key = "raid-timers", label = "Raid Bosses", title = "Raid Bosses", subtitle = "Choose which encounters show timers and alerts.", icon = WA.Icons.sliders, render = RenderTimers },
}

function raid:GetSummary()
    local packs = data.packs or {}
    return {
        title = "RAID & DUNGEON",
        pack = "Boss timers and alert packs",
        description = "Boss timers, prewarns, audio warnings and alert text for Forever raids and dungeons. Include Barrow Deeps, Hyjal Summit, Onyxia's Lair and dungeon packs.",
        slotSummary = tostring(#packs) .. " packs",
        slots = tostring(#AllEncounters()) .. " bosses",
        packShort = "Barrow Deeps + Hyjal Summit",
        icon = M.hunter,
    }
end

function raid:DebugInfo()
    local prof = Prof()
    local pack = self:CurrentPack()
    WA:Print("Raid debug: pack=" .. tostring(pack and pack.key) .. " current=" .. tostring(self.current and self.current.key) .. " timers=" .. tostring(#(self.timers or {})) .. " test=" .. tostring(self:IsTest()))
end
