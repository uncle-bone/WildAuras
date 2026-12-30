-- WildAuras - core bootstrap, theme, saved data and slash commands.
local addonName, WA = ...
_G.WildAuras = WA
WA.name = addonName
WA.version = "2.1.27"
-- One window only: the WildAuras options window hosts the BiS Manager, Codex and Dungeon Journal pages.
WA.NoStandaloneOptions = true
WA.SAOCore = WA.SAOCore or {}

local MEDIA = "Interface\\AddOns\\WildAuras\\Media\\"
local TEX = MEDIA .. "textures\\"
WA.Media = {
    backdrop = TEX .. "backdrop.tga",
    logo = TEX .. "logo.tga",
    minimap = TEX .. "minimap.tga",
    hunter = TEX .. "hunter.tga",
    card = TEX .. "card.tga",
    cardSoft = TEX .. "card_soft.tga",
    cardHero = TEX .. "card_hero.tga",
    hero = TEX .. "hero.tga",
    btn = TEX .. "btn.tga",
    btnHover = TEX .. "btn_hover.tga",
    btnPrimary = TEX .. "btn_primary.tga",
    btnPrimaryHover = TEX .. "btn_primary_hover.tga",
    btnDanger = TEX .. "btn_danger.tga",
    pill = TEX .. "pill.tga",
    pillSoft = TEX .. "pill_soft.tga",
    chip = TEX .. "chip.tga",
    switchOff = TEX .. "switch_off.tga",
    switchOn = TEX .. "switch_on.tga",
    knob = TEX .. "knob.tga",
    checkOff = TEX .. "check_off.tga",
    checkOn = TEX .. "check_on.tga",
    sliderBg = TEX .. "slider_bg.tga",
    sliderFill = TEX .. "slider_fill.tga",
    sliderThumb = TEX .. "slider_thumb.tga",
    scrollThumb = TEX .. "scroll_thumb.tga",
    accentBar = TEX .. "accent_bar.tga",
    divider = TEX .. "divider.tga",
    glow = TEX .. "glow.tga",
    glowViolet = TEX .. "glow_violet.tga",
    ring = TEX .. "ring.tga",
    anchorBox = TEX .. "anchor_box.tga",
    anchorBar = TEX .. "anchor_bar.tga",
    white = "Interface\\Buttons\\WHITE8X8",
    fonts = {
        display = MEDIA .. "fonts\\Rajdhani-Bold.ttf",
        displaySemi = MEDIA .. "fonts\\Rajdhani-SemiBold.ttf",
        body = MEDIA .. "fonts\\Barlow-Regular.ttf",
        bodySemi = MEDIA .. "fonts\\Barlow-SemiBold.ttf",
    },
}

WA.Colors = {
    bg = { 0.031, 0.039, 0.055 },
    panel = { 0.067, 0.102, 0.149 },
    panelSoft = { 0.055, 0.086, 0.125 },
    field = { 0.043, 0.067, 0.098 },
    text = { 0.910, 0.933, 0.969 },
    dim = { 0.510, 0.580, 0.663 },
    faint = { 0.353, 0.427, 0.510 },
    accent = { 0.310, 0.706, 1.000 },
    accent2 = { 0.486, 0.420, 1.000 },
    gold = { 0.961, 0.784, 0.420 },
    green = { 0.400, 0.870, 0.620 },
    red = { 0.960, 0.420, 0.420 },
    blueTint = { 0.320, 0.520, 1.000 },
    redTint = { 1.000, 0.514, 0.494 },
    white = { 1, 1, 1 },
}

WA.GROUPS = { "main", "buffs", "cooldown", "healing", "aspects", "totems", "consumables", "ranged", "melee", "resource", "cast", "targetcast", "pet" }
WA.GROUP_LABELS = {
    main = "Main Bar",
    cooldown = "Cooldown Bar",
    healing = "Healing Bar",
    buffs = "Buffs & Procs",
    aspects = "Stances & Auras",
    totems = "Totem Bar",
    consumables = "Items & Consumables",
    ranged = "Ranged Swing Timer",
    melee = "Melee Swing Timer",
    resource = "Mana & Health Bar",
    cast = "Cast Bar",
    targetcast = "Target Cast Bar",
    pet = "Pet Info",
    procglow = "Spell Activation Overlay",
}

local function CopyDefaults(src)
    if type(src) ~= "table" then return src end
    local out = {}
    for k, v in pairs(src) do out[k] = CopyDefaults(v) end
    return out
end
WA.CopyDefaults = CopyDefaults

local function DefaultProfile()
    return {
        hud = { scale = 1.0, test = false, previewMax = false, barTooltips = true },
        specOverride = "",
        vertical = false,
        verticalBars = {},
        barScales = {},
        swingOpts = { off = true, slam = true, queue = true, shield = true, slice = true },
        swingStyle = "basic",
        swingPreset = "classic",
        swingLook = { width = 240, rangedHeight = 24, mainHeight = 18, offHeight = 14, textSize = 12, opacity = 1, readyAlpha = 0.75, stopWindow = 0.5, icon = true, text = true, tags = true, color = { 0.96, 0.78, 0.42 } },
        castStyle = "slim",
        castLook = { width = 260, height = 16, icon = true, iconSize = 12, textSize = 11, opacity = 1, fillAlpha = 0.85, bgAlpha = 0.85, color = { 0.25, 0.52, 0.95 }, channelColor = { 0.56, 0.42, 0.95 }, bgColor = { 0.03, 0.045, 0.065 } },
        targetStyle = "slim",
        targetLook = { width = 260, height = 14, icon = true, iconSize = 10, textSize = 10, opacity = 1, fillAlpha = 0.88, bgAlpha = 0.88, color = { 0.95, 0.62, 0.25 }, uninterruptibleColor = { 0.78, 0.24, 0.24 }, channelColor = { 0.56, 0.42, 0.95 }, bgColor = { 0.03, 0.045, 0.065 } },
        resource = { health = true, power = true },
        anchors = {
            main = { x = 0, y = 126 },
            buffs = { x = 0, y = 190 },
            cooldown = { x = 0, y = 80 },
            healing = { x = 0, y = 32 },
            aspects = { x = 0, y = 228 },
            totems = { x = 0, y = 272 },
            consumables = { x = 0, y = -134 },
            ranged = { x = 0, y = -8 },
            melee = { x = 0, y = 158 },
            bossFrames = { x = -340, y = -120 },
            bossTip = { x = 0, y = -210 },
            raidTimers = { x = 300, y = -40 },
            raidAlerts = { x = 0, y = 80 },
            raidPrewarns = { x = 0, y = 42 },
            pullTimer = { x = 0, y = 150 },
            raidTools = { x = 0, y = 470 },
            breakTimer = { x = 0, y = 204 },
            raidNote = { x = 320, y = -150 },
            raidAssign = { x = -320, y = -150 },
            raidCast = { x = 300, y = 120 },
            raidPower = { x = 300, y = 164 },
            raidShield = { x = 300, y = 204 },
            raidBerserk = { x = 0, y = -132 },
            raidReminder = { x = 0, y = 380 },
            raidWarn = { x = 0, y = 178 },
            raidCircle = { x = 0, y = -10 },
            raidIcons = { x = -134, y = -75 },
            raidLargeIcons = { x = -134, y = 15 },
            raidCoTank = { x = -324, y = -75 },
            raidHealerMana = { x = 620, y = 60 },
            raidCoTankFrame = { x = 620, y = -80 },
            raidCooldowns = { x = -400, y = 64 },
            raidKick = { x = -400, y = 16 },
            raidRequests = { x = 0, y = 240 },
            resource = { x = 0, y = -46 },
            cast = { x = 0, y = -88 },
            targetcast = { x = 0, y = -122 },
            gearSets = { x = 0, y = -236 },
            gearTrinkets = { x = 0, y = -190 },
            pet = { x = 0, y = 268 },
            saowidget = { x = 0, y = 0 },
        },
        anchorsLocked = {},
        groups = { main = true, buffs = true, cooldown = true, healing = true, aspects = true, totems = true, consumables = true, ranged = true, melee = true, resource = true, cast = true, targetcast = true, pet = true, procglow = true },
        click = { enabled = false, main = true, cooldown = true, healing = true, aspects = true, ranged = true, consumables = true, totems = true, pet = true },
        bars = {},
        items = { custom = {} },
        raid = { enabled = true, timers = true, alerts = true, prewarns = true, sounds = true, audioSet = 1, bosses = {} },
        bossInfo = { enabled = true, frames = true, tip = true, spellTooltips = true, unitTips = true },
        gear = {
            enabled = true, bar = true, trinketBar = true, size = 32, spacing = 4,
            trinketSize = 36, trinketSpacing = 4, trinketSlots = "trinkets",
            trinketCooldown = true, trinketCountdown = true, clickOff = false, previous = {}, autoState = {},
            auto = {
                enabled = true, mounted = "", drinking = "", dungeon = "", raid = "",
                battleground = "", profession = "", gathering = "", resting = "",
                primary = "", secondary = "", world = "", forms = {},
            },
        },
        bis = { spec = "", picks = {}, levelPicks = {}, tooltip = true, alert = true, alertSound = true, alertLeveling = true, mode = "", onlyMissing = false },
        pull = { enabled = true, sounds = true },
        raidTools = {
            enabled = true, showBar = true, hideSolo = false,
            toolbar = { pull = 10 }, breakSeconds = 300,
            note = "", noteShow = true, assigns = {}, assignKind = 1,
            invites = {}, consumables = {},
            packCast = true, packPower = true, packShield = true, packBerserk = true,
            packBerserkBar = true,
            packReminder = true, packWarn = true, packCircle = true,
            packIcons = true, packLargeIcons = true, packCoTank = true,
            packHealerMana = true, healerManaSelf = false, healerManaDrink = true,
            packCoTankFrame = true, announceCC = true,
            packCooldowns = true, packKick = true, packRequests = true, packTaunt = true,
            autoCooldowns = true, autoKick = true, targetSwap = true, requestSound = true,
            kickOrder = {}, kickIndex = 1,
            announceRole = false,
            reminderScope = "always", reminderScopeMigrated = true, trackedBuffs = {},
            reminderHidden = {}, reminderOrder = {},
        },
        buffs = { hidden = {}, hiddenAuras = {}, watched = {} },
        barText = {
            cast = { show = true, color = { 1, 1, 1 } },
            resource = { show = true, color = { 1, 1, 1 } },
            swing = { show = true, color = { 1, 1, 1 } },
        },
    }
end
WA.DefaultProfile = DefaultProfile

local function DefaultDB()
    return {
        dbVersion = 1,
        global = {
            minimap = { hide = false, angle = 215 },
            lastPage = "overview",
            windowScale = 1,
        },
        profiles = {},
        chars = {},
        shared = { class = {}, spec = {} },
    }
end

-- A table or another object has no chat text: tostring() would only show
-- "table: 0x...". Skip that line and keep a short stack in the saved
-- variables, so a bad caller can be found.
function WA.DropChatObject(where, value)
    local kind = type(value)
    if kind ~= "table" and kind ~= "function" and kind ~= "userdata" and kind ~= "thread" then return false end
    if type(debugstack) == "function" then
        local ok, stack = pcall(debugstack, 3, 8)
        local db = WildAurasUIDB
        if ok and type(stack) == "string" and type(db) == "table" then
            local log = db.chatObjectLog
            if type(log) ~= "table" then log = {}; db.chatObjectLog = log end
            local stamp = tostring(where or "print")
            if type(date) == "function" then
                local okD, text = pcall(date, "%Y-%m-%d %H:%M:%S")
                if okD and type(text) == "string" then stamp = text .. " " .. stamp end
            end
            log[#log + 1] = stamp .. ": " .. stack:sub(1, 400)
            if #log > 5 then table.remove(log, 1) end
        end
    end
    return true
end

function WA:Print(msg)
    if WA.DropChatObject("WA:Print", msg) then return end
    DEFAULT_CHAT_FRAME:AddMessage("|cff4fb4ffWild|r|cffffffffAuras|r: " .. tostring(msg))
end

local function ResolveCharKey()
    local name = UnitName and UnitName("player")
    local realm = GetRealmName and GetRealmName()
    if type(name) ~= "string" or name == "" then return nil end
    return name .. " - " .. (type(realm) == "string" and realm ~= "" and realm or "Unknown")
end

local function FillProfileDefaults(profile)
    -- Raid Reminder used to default to Combat or boss. Move old profiles to Anywhere once.
    local oldTools = profile and profile.raidTools
    if type(oldTools) == "table" and oldTools.reminderScopeMigrated ~= true then
        if oldTools.reminderScope == nil or oldTools.reminderScope == "boss" then
            oldTools.reminderScope = "always"
        end
        oldTools.reminderScopeMigrated = true
    end
    local def = DefaultProfile()
    for section, values in pairs(def) do
        if type(values) == "table" then
            profile[section] = type(profile[section]) == "table" and profile[section] or {}
            for k, v in pairs(values) do
                if profile[section][k] == nil then
                    profile[section][k] = CopyDefaults(v)
                end
            end
        elseif profile[section] == nil then
            profile[section] = values
        end
    end
    return profile
end

local function EnsureProfile(DB, key, pendingProfile, sharedProfile)
    local profile = DB.profiles[key]
    if type(profile) == "table" then return profile end
    if type(DB.profiles["Default"]) == "table" then
        -- Adopt the old shared Default profile once for the first character that logs in.
        profile = DB.profiles["Default"]
        DB.profiles["Default"] = nil
    elseif type(sharedProfile) == "table" then
        profile = CopyDefaults(sharedProfile)
    elseif type(pendingProfile) == "table" then
        profile = pendingProfile
    else
        profile = DefaultProfile()
    end
    DB.profiles[key] = profile
    return profile
end

-- Class and spec of the current character. Used by import/export scopes.
function WA:CurrentCharInfo()
    local U = self.Util or WA.Util
    local function SafeStr(v)
        if U and U.Str then return U.Str(v) end
        return type(v) == "string" and v or nil
    end
    local className, classToken
    if UnitClass then
        local ok, c1, c2 = pcall(UnitClass, "player")
        if ok then
            className = SafeStr(c1)
            classToken = SafeStr(c2)
        end
    end
    if classToken then classToken = classToken:upper() end
    local mod = self.module
    local spec, specName
    if not classToken and mod and mod.classToken then classToken = mod.classToken end
    if not className and mod and mod.title and (not classToken or mod.classToken == classToken) then className = mod.title end
    if mod and classToken and mod.SpecForClass then
        local okC, idx, name = pcall(mod.SpecForClass, mod, classToken)
        if okC and type(idx) == "number" and idx >= 1 then
            spec = idx
            if type(name) == "string" and name ~= "" then specName = name end
        end
    end
    if mod and mod.enabled and mod.classToken == classToken and not spec then
        if mod.SpecIndex then
            local okS, idx = pcall(mod.SpecIndex, mod)
            if okS and type(idx) == "number" then spec = idx end
        end
        if mod.SpecName then
            local okN, name = pcall(mod.SpecName, mod)
            if okN and type(name) == "string" and name ~= "" then specName = name end
        end
    end
    if not spec and GetSpecialization then
        local okS, idx = pcall(GetSpecialization)
        if okS and type(idx) == "number" and idx >= 1 then spec = idx end
    end
    if spec and not specName and GetSpecializationInfo then
        local okI, _, name = pcall(GetSpecializationInfo, spec)
        if okI and type(name) == "string" and name ~= "" then specName = name end
    end
    if classToken and (not spec or spec < 1) then spec = 1 end
    if classToken and not specName then specName = "Spec " .. tostring(spec or 1) end
    return {
        class = classToken,
        className = className or classToken,
        spec = spec,
        specName = specName or "Spec",
    }
end

-- Remember the class and spec each saved character last logged in with.
function WA:UpdateCharMeta(key)
    key = key or self.charKey
    local DB = self.db
    if not key or not DB or type(DB.profiles) ~= "table" or type(DB.profiles[key]) ~= "table" then return nil end
    local info = self:CurrentCharInfo()
    if not info.class then return nil end
    if type(DB.chars) ~= "table" then DB.chars = {} end
    local meta = { class = info.class, spec = info.spec or 1, specName = info.specName or "Spec" }
    DB.chars[key] = meta
    return meta
end

-- Starting settings for a new character: spec preset, then class, then account.
function WA:SharedStartProfile(info)
    local DB = self.db
    local shared = DB and DB.shared
    if type(shared) ~= "table" or not info then return nil end
    local cls, spec = info.class, info.spec
    local base
    if cls and spec and type(shared.spec) == "table" then
        local p = shared.spec[cls .. ":" .. tostring(spec)]
        if type(p) == "table" then base = CopyDefaults(p) end
    end
    if not base and cls and type(shared.class) == "table" then
        local p = shared.class[cls]
        if type(p) == "table" then base = CopyDefaults(p) end
    end
    if not base and type(shared.account) == "table" then base = CopyDefaults(shared.account) end
    if type(shared.layout) == "table" then
        if not base then base = DefaultProfile() end
        if self.ProfileShare and self.ProfileShare.ApplyLayoutTo then
            self.ProfileShare:ApplyLayoutTo(base, shared.layout)
        end
    end
    return base
end

function WA:CurrentProfileKey()
    return ResolveCharKey() or self.charKey or "Unknown"
end

function WA:LoadDB()
    WildAurasDB = WildAurasDB or {}
    local defaults = DefaultDB()
    for k, v in pairs(defaults) do
        if WildAurasDB[k] == nil then WildAurasDB[k] = v end
    end
    if type(WildAurasDB.global) ~= "table" then WildAurasDB.global = defaults.global end
    if type(WildAurasDB.global.minimap) ~= "table" then WildAurasDB.global.minimap = defaults.global.minimap end
    if type(WildAurasDB.profiles) ~= "table" then WildAurasDB.profiles = {} end
    if type(WildAurasDB.chars) ~= "table" then WildAurasDB.chars = {} end
    if type(WildAurasDB.shared) ~= "table" then WildAurasDB.shared = { class = {}, spec = {} } end
    if type(WildAurasDB.shared.class) ~= "table" then WildAurasDB.shared.class = {} end
    if type(WildAurasDB.shared.spec) ~= "table" then WildAurasDB.shared.spec = {} end
    self.db = WildAurasDB
    local key = ResolveCharKey()
    self.charKey = key
    if key then
        local shared = self:SharedStartProfile(self:CurrentCharInfo())
        local profile = EnsureProfile(WildAurasDB, key, nil, shared)
        self.profile = FillProfileDefaults(profile)
        self.profileBound = true
        self.pendingProfile = nil
        self:UpdateCharMeta(key)
    else
        -- The player name is not ready yet. Keep a temporary profile in memory.
        -- It is bound to the real character key on PLAYER_LOGIN.
        self.profile = DefaultProfile()
        self.profileBound = false
        self.pendingProfile = self.profile
    end
end

-- Bind the profile to the real character key. Safe to call more than once.
function WA:RefreshProfileKey()
    local key = ResolveCharKey()
    if not key then return false end
    local DB = self.db or WildAurasDB
    if not DB or type(DB.profiles) ~= "table" then return false end
    if self.charKey == key and self.profileBound and DB.profiles[key] == self.profile then
        self:UpdateCharMeta(key)
        return false
    end
    local shared = self:SharedStartProfile(self:CurrentCharInfo())
    local profile = EnsureProfile(DB, key, (not self.profileBound) and self.pendingProfile or nil, shared)
    FillProfileDefaults(profile)
    local changed = self.profile ~= profile or self.charKey ~= key or not self.profileBound
    self.charKey = key
    self.profile = profile
    self.profileBound = true
    self.pendingProfile = nil
    self:UpdateCharMeta(key)
    if changed then self:OnProfileChanged() end
    return changed
end

function WA:Profile()
    return self.profile
end

function WA:OnProfileChanged()
    if self.Anchors and self.Anchors.ApplyAll then self.Anchors:ApplyAll() end
    if self.SAO and self.SAO.ApplyState then self.SAO:ApplyState() end
    if self.RaidTools then
        self.RaidTools.barShown = nil
        if self.RaidTools.RefreshBar then self.RaidTools:RefreshBar() end
        if self.RaidTools.RefreshAssign then self.RaidTools:RefreshAssign() end
        if self.RaidTools.ShowNote then self.RaidTools:ShowNote() end
    end
    if self.Raid and self.Raid.OnProfileChanged then self.Raid:OnProfileChanged() end
    if self.BossInfo and self.BossInfo.OnProfileReset then self.BossInfo:OnProfileReset() end
    if self.Gear and self.Gear.OnProfileChanged then self.Gear:OnProfileChanged() end
    if self.BiS and self.BiS.OnProfileChanged then self.BiS:OnProfileChanged() end
    if self.module and self.module.enabled and self.module.RebuildSpellBars then self.module:RebuildSpellBars() end
    if self.Runtime then self.Runtime:RequestFullRefresh() end
    if self.Click then self.Click:RequestRebuild() end
    if self.Options and self.Options.RefreshPage and self.Options:IsOpen() then self.Options:RefreshPage() end
end

function WA:ResetProfile()
    self:RefreshProfileKey()
    if self.db and self.charKey then
        self.db.profiles[self.charKey] = DefaultProfile()
    end
    self.profile = self.db and self.charKey and self.db.profiles[self.charKey] or DefaultProfile()
    self.profileBound = self.charKey ~= nil
    if self.OnProfileReset then self:OnProfileReset() end
    if self.Anchors and self.Anchors.ApplyAll then self.Anchors:ApplyAll() end
    if self.Runtime then self.Runtime:RequestFullRefresh() end
    if self.Click then self.Click:RequestRebuild() end
end

function WA:ClickEnabled()
    return self.profile and self.profile.click and self.profile.click.enabled == true
end

function WA:GetScale()
    return (self.profile and self.profile.hud and self.profile.hud.scale) or 1
end

function WA:IsEditMode()
    return self.editMode == true
end

-- Open the WildAuras window on one of its built-in pages (Dungeon Journal, Codex, BiS Manager).
local UI_PAGES = {
    bis = "boss-bis", leveling = "boss-bis", bisleveling = "boss-bis",
    codex = "boss-loot", loot = "boss-loot",
    dungeonjournal = "boss-journal", journal = "boss-journal", dj = "boss-journal",
}
function WA:OpenUI(page)
    if not WA.Options then return false end
    local key = type(page) == "string" and (UI_PAGES[page] or page) or nil
    if key then WA.Options:Open(key) else WA.Options:Toggle() end
    return true
end

-- Slash commands -------------------------------------------------------------
local function OnSlash(msg)
    local cmd = (msg or ""):match("^%s*(%S+)")
    cmd = cmd and cmd:lower() or ""
    local rawArgs = ((msg or ""):gsub("^%s*%S+%s*", ""))
    local arg1, arg2 = (msg or ""):match("^%s*%S+%s+(%S+)%s*(%S*)")
    arg1 = arg1 and arg1:lower() or ""
    arg2 = arg2 and arg2:lower() or ""
    if cmd == "" then
        if not WA:OpenUI() and WA.Options then WA.Options:Toggle() end
    elseif cmd == "hud" or cmd == "settings" then
        if WA.Options then WA.Options:Toggle() end
    elseif cmd == "ui" then
        if not WA:OpenUI() then WA:Print("The WildAuras UI is not loaded.") end
    elseif cmd == "edit" then
        WA:ToggleEditMode()
    elseif cmd == "click" then
        if arg1 == "on" then
            WA:SetClickEnabled(true)
        elseif arg1 == "off" then
            WA:SetClickEnabled(false)
        else
            WA:SetClickEnabled(not WA:ClickEnabled())
        end
    elseif cmd == "test" then
        WA:SetTest(not (WA.profile and WA.profile.hud.test))
    elseif cmd == "maxlevel" or cmd == "max" then
        local on
        if arg1 == "on" then on = true
        elseif arg1 == "off" then on = false
        else on = not (WA.module and WA.module.MaxPreview and WA.module:MaxPreview()) end
        if WA.module and WA.module.SetMaxPreview then WA.module:SetMaxPreview(on) end
    elseif cmd == "vertical" then
        if WA.module and WA.module.SetBarVertical then
            if arg1 == "" or arg1 == "on" or arg1 == "off" then
                WA.module:SetAllVertical(arg1 == "on")
            else
                local on
                if arg2 == "on" then on = true
                elseif arg2 == "off" then on = false
                else on = not WA.module:BarVertical(arg1) end
                WA.module:SetBarVertical(arg1, on)
            end
        end
    elseif cmd == "reset" then
        WA:ResetProfile()
        if WA.Options and WA.Options.ResetWindow then WA.Options:ResetWindow() end
        WA:Print("Settings and window position reset to defaults.")
    elseif cmd == "raid" then
        if WA.Raid then
            if arg1 == "test" then
                WA.Raid:SetTest(not WA.Raid:IsTest())
            elseif arg1 == "on" or arg1 == "off" then
                WA.Raid:SetEnabled(arg1 == "on")
            elseif arg1 == "timers" then
                WA.Raid:SetTimersOn(arg2 ~= "off")
            elseif arg1 == "alerts" then
                WA.Raid:SetAlertsOn(arg2 ~= "off")
            elseif arg1 == "prewarns" then
                WA.Raid:SetPrewarnsOn(arg2 ~= "off")
            elseif arg1 == "sounds" or arg1 == "sound" or arg1 == "audio" then
                WA.Raid:SetSoundsOn(arg2 ~= "off")
            elseif arg1 == "set" or arg1 == "audioset" then
                WA.Raid:SetAudioSet(tonumber(arg2) or 1)
            else
                WA.Raid:PrintStatus()
            end
        else
            WA:Print("Raid packs are not loaded.")
        end
    elseif cmd == "pull" then
        if WA.PullTimer then WA.PullTimer:Request(tonumber(arg1) or 10)
        else WA:Print("Pull timer is not loaded.") end
    elseif cmd == "rpull" then
        if WA.PullTimer then WA.PullTimer:Request(30)
        else WA:Print("Pull timer is not loaded.") end
    elseif cmd == "rt" or cmd == "tools" then
        if WA.RaidTools then WA.RaidTools:Slash(rawArgs)
        else WA:Print("Raid Tools are not loaded.") end
    elseif cmd == "buffs" then
        if WA.module and WA.module.ToggleBuffGroup then WA.module:ToggleBuffGroup(arg1, arg2) end
    elseif cmd == "gear" then
        if WA.Gear then WA.Gear:Slash(rawArgs) else WA:Print("Gear & Trinkets is not loaded.") end
    elseif cmd == "bis" then
        if not WA:OpenUI("bis") and WA.BiS then WA.BiS:Slash(rawArgs) end
    elseif cmd == "debug" then
        if WA.module and WA.module.DebugInfo then WA.module:DebugInfo() else WA:Print("No module debug available.") end
    else
        WA:Print("Commands: /wa (open UI), /wa hud (HUD & raid settings), /wa ui, /wa edit, /wa click on|off, /wa test, /wa maxlevel on|off, /wa vertical <bar> on|off, /wa raid on|off|test|timers|alerts|prewarns|sounds|set <1-4>, /wa rt, /wa pull <sec>, /rpull, /pull <sec>, /wbreak <min>, /wa gear, /wa bis, /wa reset, /wa debug")
    end
end

SLASH_WILDAURAS1 = "/wa"
SLASH_WILDAURAS2 = "/wildauras"
SlashCmdList["WILDAURAS"] = OnSlash

-- Global state changes -------------------------------------------------------
function WA:SetClickEnabled(enabled)
    enabled = enabled == true
    if enabled ~= (self.profile.click.enabled == true) and InCombatLockdown and InCombatLockdown() then
        self:Print("Cannot change click-to-cast in combat.")
        return
    end
    self.profile.click.enabled = enabled
    if self.OnClickSettingChanged then self:OnClickSettingChanged() end
    if self.Hud then self.Hud:RefreshClickState() end
end

function WA:SetTest(on, silent)
    on = on == true
    self.profile.hud.test = on
    self.testExpires = on and (GetTime() + 15) or nil
    local anchors = self.Anchors
    local guard = anchors and anchors.BeginSuppressReflow and anchors.EndSuppressReflow
    if guard then anchors:BeginSuppressReflow() end
    local ok, err = pcall(function()
        if self.module and self.module.SetTest then self.module:SetTest(on) end
        if self.SAO and self.SAO.Preview then self.SAO:Preview(on) end
    end)
    if guard then anchors:EndSuppressReflow() end
    if not ok then error(err, 0) end
    if not silent then
        WA:Print(on and "Test mode on. All trackers show sample icons for 15 seconds." or "Test mode off.")
    end
    if self.Options and self.Options.RefreshPage and self.Options:IsOpen() then
        self.Options:RefreshPage()
    end
end

function WA:StartEditMode(pageKey)
    local restore = pageKey
    if restore == nil and self.Options and self.Options.IsOpen and self.Options:IsOpen() then
        restore = self.Options.currentPage
    end
    self.editReturnPage = restore
    self:SetEditMode(true)
    if not self.editMode then self.editReturnPage = nil end
end

function WA:OpenSettingsFromEdit(pageKey)
    self.editReturnPage = nil
    if self.editMode then self:SetEditMode(false) end
    if self.Options and self.Options.Open then
        self.Options:Open(pageKey or "overview")
    end
end

function WA:SetEditMode(on)
    on = on == true
    if on and InCombatLockdown and InCombatLockdown() then
        self:Print("Cannot open edit mode in combat.")
        return
    end
    if on and not (self.module and self.module.enabled) then
        self:Print("Hunter HUD is not active on this character.")
        return
    end
    if self.editMode == on then return end
    if on and self.editReturnPage == nil and self.Options and self.Options.IsOpen and self.Options:IsOpen() then
        self.editReturnPage = self.Options.currentPage
    end
    self.editMode = on
    -- Sample sizes change on enter and on exit. Hold reflow for the whole toggle
    -- so saved anchors never move when edit mode opens or closes.
    local anchors = self.Anchors
    local guard = anchors and anchors.BeginSuppressReflow and anchors.EndSuppressReflow
    if guard then anchors:BeginSuppressReflow() end
    local ok, err = pcall(function()
        if self.GroupTools and self.GroupTools.SetEditMode then pcall(self.GroupTools.SetEditMode, self.GroupTools, on) end
        if self.module and self.module.SetEditMode then self.module:SetEditMode(on) end
        if self.SAO and self.SAO.SetEditMode then self.SAO:SetEditMode(on) end
        if self.Gear and self.Gear.SetEditMode then self.Gear:SetEditMode(on) end
    end)
    if guard then anchors:EndSuppressReflow() end
    if not ok then error(err, 0) end
    if self.Hud then self.Hud:RefreshClickState() end
    if not on then
        if self.db then self.db.global.editMode = nil end
    end
    if self.Options and on and self.Options:IsOpen() then
        self.Options:Close()
    end
    if not on then
        local restore = self.editReturnPage
        self.editReturnPage = nil
        if restore and self.Options and self.Options.Open then
            self.Options:Open(restore)
        end
    end
end

function WA:ToggleEditMode()
    self:SetEditMode(not self.editMode)
end

function WA:OnProfileReset()
    if self.Anchors and self.Anchors.ApplyAll then self.Anchors:ApplyAll() end
    if self.module and self.module.OnProfileReset then self.module:OnProfileReset() end
    if self.SAO and self.SAO.ApplyState then self.SAO:ApplyState() end
    if self.RaidTools then
        self.RaidTools.barShown = nil
        if self.RaidTools.RefreshBar then self.RaidTools:RefreshBar() end
        if self.RaidTools.RefreshAssign then self.RaidTools:RefreshAssign() end
        if self.RaidTools.ShowNote then self.RaidTools:ShowNote() end
    end
    if self.BossInfo and self.BossInfo.OnProfileReset then self.BossInfo:OnProfileReset() end
    if self.Gear and self.Gear.OnProfileReset then self.Gear:OnProfileReset() end
    if self.BiS and self.BiS.OnProfileReset then self.BiS:OnProfileReset() end
    if self.Options and self.Options.RefreshPage and self.Options:IsOpen() then
        self.Options:RefreshPage()
    end
end

-- Events ---------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
local pendingInit = false

function WA:Init()
    if self.initialized then return end
    self.initialized = true
    self:LoadDB()
    if self.Host then self.Host:Init() end
    if self.Minimap then self.Minimap:Init() end
    if self.SAO and self.SAO.Init then self.SAO:Init() end
    local starters = {
        { name = "class HUD", obj = self.module },
        { name = "raid packs", obj = WA.Raid },
        { name = "pull timer", obj = WA.PullTimer },
        { name = "raid tools", obj = WA.RaidTools },
        { name = "raid extras", obj = WA.RaidExtras },
        { name = "group tools", obj = WA.GroupTools },
        { name = "boss info", obj = WA.BossInfo },
        { name = "gear", obj = WA.Gear },
    }
    -- Give each module its own timer callback so a blocked call in one
    -- module cannot stop the modules after it.
    for _, starter in ipairs(starters) do
        local obj = starter.obj
        if obj and obj.TryEnable then
            C_Timer.After(0, function()
                local ok, err = pcall(obj.TryEnable, obj)
                if not ok then self:Print("Startup error (" .. starter.name .. "): " .. tostring(err)) end
            end)
        end
    end
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == addonName then
            if not WA.initialized then WA:Init() end
        end
    elseif event == "PLAYER_LOGIN" then
        if not WA.initialized then WA:Init() end
        WA:RefreshProfileKey()
    elseif event == "PLAYER_ENTERING_WORLD" then
        WA:RefreshProfileKey()
        if WA.Minimap and WA.Minimap.OnEnteringWorld then WA.Minimap:OnEnteringWorld() end
    end
end)
