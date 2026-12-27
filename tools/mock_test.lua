-- Minimal WoW API mock to smoke-test WildAuras outside the game client.
local ROOT = "WildAuras/"
local NOW = 1000
local errors = {}

local function noop() end
local function newScripts()
    return {}
end

local regionMethods = {}
local function makeRegion(obj, kind)
    obj._kind = kind or "region"
    obj._shown = true
    obj._points = {}
    obj._w, obj._h = 0, 0
    obj._text = ""
    obj._alpha = 1
    obj._children = {}
    return obj
end

local function baseRegion(obj, kind)
    makeRegion(obj, kind)
    function obj:SetPoint(...) self._points[#self._points + 1] = { ... } end
    function obj:ClearAllPoints() self._points = {} end
    function obj:SetAllPoints() self._allPoints = true end
    function obj:SetSize(w, h) self._w, self._h = w, h end
    function obj:SetWidth(w) self._w = w end
    function obj:SetHeight(h) self._h = h end
    function obj:GetWidth() return self._w or 0 end
    function obj:GetHeight() return self._h or 0 end
    function obj:GetSize() return self._w or 0, self._h or 0 end
    function obj:Show() self._shown = true end
    function obj:Hide() self._shown = false end
    function obj:SetShown(v) self._shown = v and true or false end
    function obj:IsShown() return self._shown end
    function obj:SetAlpha(a) self._alpha = a end
    function obj:GetAlpha() return self._alpha end
    function obj:SetScale(s) self._scale = s end
    function obj:GetScale() return self._scale or 1 end
    function obj:SetParent(p) self._parent = p end
    function obj:GetParent() return self._parent end
    function obj:GetStringWidth() return #(tostring(self._text or "")) * 7 end
    function obj:GetText() return self._text end
    function obj:GetLeft() return 0 end
    function obj:GetRight() return 200 end
    function obj:GetTop() return 200 end
    function obj:GetBottom() return 0 end
    function obj:GetCenter() return 100, 100 end
    function obj:GetEffectiveScale() return 1 end
    function obj:SetTextColor(...) self._color = { ... } end
    return obj
end

local function makeTexture()
    local t = baseRegion({}, "texture")
    function t:SetTexture(tex) self._tex = tex end
    function t:GetTexture() return self._tex end
    function t:SetVertexColor(...) self._vcolor = { ... } end
    function t:SetTexCoord(...) self._coords = { ... } end
    function t:SetDesaturated(v) self._desat = v end
    function t:SetTextureSliceMargins() end
    function t:SetTextureSliceMode() end
    function t:SetBlendMode() end
    return t
end

local function makeFontString()
    local f = baseRegion({}, "fontstring")
    function f:SetFont(path, size, flags) self._font, self._size, self._flags = path, size, flags; return true end
    function f:SetText(text) self._text = tostring(text or "") end
    function f:SetJustifyH(j) self._justify = j end
    function f:SetWordWrap(w) self._wrap = w end
    function f:SetShadowOffset() end
    function f:SetSpacing() end
    function f:GetStringWidth() return #(self._text or "") * 6.5 end
    function f:GetHeight() return 16 end
    return f
end

_G.UIParent = baseRegion({}, "frame")
function UIParent:GetEffectiveScale() return 1 end
function UIParent:GetCenter() return 500, 400 end
_G.Minimap = baseRegion({}, "frame")
Minimap:SetSize(140, 140)
function Minimap:GetCenter() return 500, 400 end
function Minimap:GetWidth() return 140 end
function Minimap:GetEffectiveScale() return 1 end
_G.GameTooltip = {
    lines = {}, shown = false, owner = nil,
    SetOwner = function(self, owner, anchor) self.owner, self.anchor = owner, anchor; self.lines = {}; self.shown = false end,
    AddLine = function(self, text) self.lines[#self.lines + 1] = tostring(text) end,
    SetText = function(self, text) self.lines[#self.lines + 1] = tostring(text) end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    GetUnit = function(self) return self.unitName, self.unitToken end,
    SetSpellByID = noop,
}
_G.UISpecialFrames = {}
_G.tinsert = table.insert
_G.SlashCmdList = {}
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) print("[CHAT] " .. msg) end }
_G.GameFontNormal = "Fonts\\FRIZQT__.TTF"
_G.GameFontHighlight = _G.GameFontNormal
_G.IsMouseButtonDown = function() return false end
_G.GetCursorPosition = function() return 500, 400 end
_G.GetTime = function() return NOW end
COMBAT = false
_G.InCombatLockdown = function() return COMBAT end
_G.GetLocale = function() return "enUS" end
_G.GetBuildInfo = function() return "11.2.0", "50000", "Dec 1", 16001 end

local frames = {}
local function newFrame(kind, name, parent, template)
    local f = baseRegion({}, kind or "frame")
    f._name = name
    f._parent = parent
    f._scripts = {}
    f._events = {}
    f._attributes = {}
    f._children = {}
    f._strata = nil
    f._level = 1
    if parent and parent._children then parent._children[#parent._children + 1] = f end
    function f:SetScript(ev, fn) self._scripts[ev] = fn end
    function f:GetScript(ev) return self._scripts[ev] end
    function f:RegisterEvent(ev) self._events[ev] = true end
    function f:UnregisterEvent(ev) self._events[ev] = nil end
    function f:RegisterForClicks() end
    function f:RegisterForDrag() end
    function f:EnableMouse(v) self._mouse = v end
    function f:EnableMouseWheel(v) self._wheel = v end
    function f:EnableKeyboard() end
    function f:SetFrameStrata(s) self._strata = s end
    function f:SetFrameLevel(l) self._level = l end
    function f:GetFrameLevel() return self._level or 1 end
    function f:SetToplevel() end
    function f:SetMovable(m) self._movable = m end
    function f:StartMoving() end
    function f:StopMovingOrSizing() end
    function f:GetPoint() return "CENTER", UIParent, "CENTER", 0, 0 end
    function f:SetClampedToScreen() end
    function f:SetHitRectInsets() end
    function f:SetAttribute(k, v) self._attributes[k] = v end
    function f:GetAttribute(k) return self._attributes[k] end
    function f:SetCooldown() end
    function f:SetDrawEdge() end
    function f:SetSwipeColor() end
    function f:SetHideCountdownNumbers() end
    function f:SetReverse() end
    function f:SetScrollChild(child) self._scrollChild = child end
    function f:SetVerticalScroll(v) self._scroll = v end
    function f:GetVerticalScroll() return self._scroll or 0 end
    function f:CreateTexture() local t = makeTexture(); self._children[#self._children + 1] = t; return t end
    function f:CreateFontString() local fs = makeFontString(); self._children[#self._children + 1] = fs; function fs:SetFormattedText(fmt, ...) self._text = string.format(fmt, ...) end
    return fs end
    function f:GetChildren() return self._children end
    function f:SetAutoFocus(v) self._autofocus = v end
    function f:SetTextInsets(l, r, t, b) end
    function f:SetMaxLetters(n) end
    function f:SetText(t) self._text = t end
    function f:GetText() return self._text or "" end
    function f:SetMultiLine(v) self._multiline = v end
    function f:ClearFocus() end
    function f:SetFont(p, sz, fl) self._font = p; return true end
    function f:SetSize(w, h) self._w, self._h = w, h end
    function f:GetHeight() return self._h or 0 end
    function f:GetWidth() return self._w or 0 end
    function f:SetStatusBarTexture(t) self._sbtex = t end
    function f:SetStatusBarColor(r, g, b, a) self._sbcolor = { r, g, b, a } end
    function f:SetMinMaxValues(a, b) self._min, self._max = a, b end
    function f:SetValue(v) self._value = v end
    function f:GetValue() return self._value or 0 end
    frames[#frames + 1] = f
    return f
end

function _G.CreateFrame(kind, name, parent, template)
    return newFrame(kind, name, parent, template)
end

-- Timer queue
local timers = {}
_G.C_Timer = {
    After = function(delay, fn) timers[#timers + 1] = fn end,
    NewTicker = function() return { Cancel = noop } end,
}

-- RegisterStateDriver
_G.RegisterStateDriver = function(btn, t, v) btn._vis = v end

-- Unit + class
_G.UnitName = function(u) if u == "player" then return "Tester" end if _G.MOCK_UNIT_NAMES and _G.MOCK_UNIT_NAMES[u] then return _G.MOCK_UNIT_NAMES[u] end return nil end
_G.GetRealmName = function() return "TestRealm" end
_G.UnitClass = function() return "Hunter", "HUNTER" end
_G.UnitExists = function(u) return true end
_G.GetCursorInfo = function() return nil end
if C_Spell and not C_Spell.GetSpellCooldownDuration then C_Spell.GetSpellCooldownDuration = function() return nil end end
_G.UnitGUID = _G.UnitGUID or function() return "Target-1" end
_G.GetInventoryItemTexture = function() return nil end
_G.INVSLOT_AMMO = 0
_G.MOCK_ITEM_COUNTS = {}
_G.MOCK_AMMO_ID = nil
_G.MOCK_AMMO_COUNT = 0
_G.C_Item = {
    GetItemCount = function(id) return _G.MOCK_ITEM_COUNTS[id] or 0 end,
    GetItemIconByID = function(id) return "Interface\\Icons\\Item_" .. tostring(id) end,
    GetItemNameByID = function(id) return "Item " .. tostring(id) end,
    GetItemCooldown = function() return 0, 0 end,
}
_G.C_Container = { GetItemCooldown = function() return 0, 0 end }
_G.GetInventoryItemID = function(unit, slot)
    if unit == "player" and slot == 0 then return _G.MOCK_AMMO_ID end
    return nil
end
_G.GetInventoryItemCount = function(unit, slot)
    if unit == "player" and slot == 0 then return _G.MOCK_AMMO_COUNT end
    return 0
end
_G.ClearCursor = function() end
_G.GetMouseFocus = function() return nil end
_G.UnitHealth = function() return 100 end
_G.UnitHealthMax = function() return 120 end
_G.UnitPower = function() return 80 end
_G.UnitPowerMax = function() return 100 end
_G.UnitPowerType = function() return 0, "MANA" end
_G.UnitRangedDamage = function() return 2.4, 0 end
_G.UnitCastingInfo = function() return nil end
_G.UnitChannelInfo = function() return nil end
_G.UnitIsDeadOrGhost = function() return false end
SPEC = 2
_G.GetSpecialization = function() return SPEC end
_G.GetSpecializationInfo = function(i) return ({ 254, "Marksmanship" })[1], ({ "Beast Mastery", "Marksmanship", "Survival" })[i] end

-- Spells
local KNOWN_EXCEPT = { [1310786] = false, [1317257] = false, [19574] = false }
_G.C_Spell = {
    GetSpellName = function(id) return "Spell " .. tostring(id) end,
    GetSpellTexture = function(id) return "Interface\\Icons\\Spell_" .. tostring(id) end,
    GetSpellCooldown = function(id)
        if id == 20904 or id == 2643 then return { startTime = NOW - 2, duration = 6, isEnabled = true, modRate = 1 } end
        if id == 5384 then return { startTime = NOW - 5, duration = 30, isEnabled = true, modRate = 1 } end
        return { startTime = NOW, duration = 0, isEnabled = true, modRate = 1 }
    end,
    GetSpellCharges = function(id) return nil end,
    IsSpellUsable = function(id)
        if id == 14287 then return true, false end
        return true, false
    end,
    IsSpellInRange = function(id) return true end,
    GetSpellInfo = function(id) return { name = "Spell " .. tostring(id), iconID = 1 } end,
    DoesSpellExist = function() return true end,
}
_G.C_SpellBook = {
    IsSpellKnown = function(id) return KNOWN_EXCEPT[id] ~= false end,
    IsSpellKnownIncludingPet = function(id) return false end,
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpells = 0 } end,
    GetSpellBookItemInfo = function() return nil end,
    GetSpellBookItemName = function() return nil end,
    GetSpellBookItemType = function() return nil, nil end,
}
_G.IsPlayerSpell = function(id) return KNOWN_EXCEPT[id] ~= false end

local function makeAura(spellId, unit, duration, rem, stacks, source)
    return { spellId = spellId, name = "Aura " .. spellId, icon = "Interface\\Icons\\Aura_" .. spellId,
        duration = duration, expirationTime = NOW + rem, applications = stacks, sourceUnit = source or "player",
        isHelpful = unit == "player" }
end
local playerAuras = { makeAura(3045, "player", 15, 12, 0), makeAura(6150, "player", 12, 5, 1) }
local targetAuras = { makeAura(14315, "target", 15, 9, 0, "player"), makeAura(13810, "target", 15, 7, 0, "player") }
_G.C_UnitAuras = {
    GetUnitAuras = function(unit, filter)
        if unit == "player" then return playerAuras end
        if unit == "target" then return targetAuras end
        return {}
    end,
    GetAuraDataByIndex = function() return nil end,
}

-- Dispatch helpers
local function FireEvent(event, ...)
    for _, f in ipairs(frames) do
                    if f._events and f._events[event] and f._scripts and f._scripts.OnEvent then
            local ok, err = pcall(f._scripts.OnEvent, f, event, ...)
            if not ok then errors[#errors + 1] = event .. ": " .. tostring(err); print("EVENT ERROR:", event, err) end
        end
    end
end

local function Pump(dt)
    for _, f in ipairs(frames) do
        if f._scripts and f._scripts.OnUpdate and f._shown and f._parent and (f._parent == UIParent or f._parent._shown or f._parent == nil) then
            local ok, err = pcall(f._scripts.OnUpdate, f, dt or 0.1)
            if not ok then errors[#errors + 1] = "OnUpdate: " .. tostring(err) end
        end
    end
end

local function RunTimers()
    local list = timers
    timers = {}
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn)
        if not ok then errors[#errors + 1] = "timer: " .. tostring(err); print("TIMER ERROR:", err) end
    end
end

function Pump(dt, steps)
    for i = 1, (steps or 1) do
        for _, f in ipairs(frames) do
            if f._scripts and f._scripts.OnUpdate then
                local ok, err = pcall(f._scripts.OnUpdate, f, dt or 0.1)
                if not ok then errors[#errors + 1] = "OnUpdate: " .. tostring(err) end
            end
        end
    end
end

_G.AddonCompartmentFrame = {
    registeredAddons = {},
    RegisterAddon = function(self, data) self.registeredAddons[#self.registeredAddons + 1] = data end,
    UpdateDisplay = function(self) self.updated = (self.updated or 0) + 1 end,
}

-- Load addon files in TOC order
local WA = {}
_G.MOCK_SOUNDS = {}
_G.MOCK_COUNTDOWN = nil
_G.PlaySoundFile = function(path, channel)
    _G.MOCK_SOUNDS[#_G.MOCK_SOUNDS + 1] = { path = tostring(path), channel = channel }
end
_G.C_PartyInfo = _G.C_PartyInfo or {}
_G.C_PartyInfo.DoCountdown = function(seconds) _G.MOCK_COUNTDOWN = seconds end
_G.C_PartyInfo.DoReadyCheck = function() _G.MOCK_READYCHECK = (_G.MOCK_READYCHECK or 0) + 1 end
_G.C_PartyInfo.InviteUnit = function(name)
    _G.MOCK_INVITES = _G.MOCK_INVITES or {}
    _G.MOCK_INVITES[#_G.MOCK_INVITES + 1] = name
end
_G.ConfirmReadyCheck = function(v) _G.MOCK_CONFIRMED = v end
_G.IsInGroup = function() return _G.MOCK_IN_GROUP == true end
_G.IsInRaid = function() return _G.MOCK_IN_RAID == true end
_G.UnitIsGroupLeader = function() return _G.MOCK_IS_LEADER ~= false end
_G.UnitIsGroupAssistant = function() return _G.MOCK_IS_ASSIST == true end
_G.GetNumGroupMembers = function() return _G.MOCK_GROUP_SIZE or 1 end
_G.GetReadyCheckStatus = function(unit)
    if _G.MOCK_RC_STATUS then return _G.MOCK_RC_STATUS[unit] end
    return "ready"
end
_G.GetRaidRosterInfo = function(i) return "Player" .. tostring(i), 0, 1 end
_G.UnitGroupRolesAssigned = function() return "DAMAGER" end
_G.GetRaidDifficultyID = function() return 14 end
_G.GetDifficultyInfo = function() return "Normal" end
_G.GetUnitPowerBarInfo = function() return nil end
_G.GetUnitPowerBarStrings = function() return "Test Power" end
_G.UnitGetTotalAbsorbs = function() return 0 end
_G.C_ChatInfo = {
    RegisterAddonMessagePrefix = function(prefix) _G.MOCK_PREFIX = prefix end,
    SendAddonMessage = function(prefix, text, channel)
        _G.MOCK_ADDON_MSGS = _G.MOCK_ADDON_MSGS or {}
        _G.MOCK_ADDON_MSGS[#_G.MOCK_ADDON_MSGS + 1] = { prefix = prefix, text = text, channel = channel }
    end,
}
-- Minimal Spell Activation Overlay engine stub (the real engine is bundled in WildAuras/WildAurasSAO).
local saoCore = {
    Shutdown = { IsAddonDisabled = function() return false end, calls = 0 },
    TexName = { imp_empowerment = 101, genericarc_02 = 102, brain_freeze = 103 },
    applied = { all = 0, opacity = 0, glow = 0, sound = 0, overlaysHidden = 0, activated = 0, deactivated = 0 },
    OptionsPanel = { category = { GetID = function() return "WildAurasSAO" end } },
}
function saoCore:ApplySpellAlertOpacity(changed)
    self.applied.opacity = self.applied.opacity + 1
    local db = WildAurasSAODB
    local on = type(db) == "table" and type(db.alert) == "table" and db.alert.enabled ~= false
    if _G.WildAurasSAOContainerFrame then _G.WildAurasSAOContainerFrame:SetShown(on == true) end
end
function saoCore:ApplyAllVariables()
    self.applied.all = self.applied.all + 1
    self:ApplySpellAlertOpacity(false)
end
function saoCore:ApplySpellAlertSound() self.applied.sound = self.applied.sound + 1 end
function saoCore:ApplyGlowingButtonsToggle() self.applied.glow = self.applied.glow + 1 end
function saoCore:HideAllOverlays(frame) self.applied.overlaysHidden = self.applied.overlaysHidden + 1 end
function saoCore:ActivateOverlay(hash, spellID, tex, pos, scale, r, g, b, a, pulse, force, endTime, combatOnly, extra)
    self.applied.activated = self.applied.activated + 1
    self.applied.lastSpell = spellID
    self.applied.lastEndTime = endTime
end
function saoCore:DeactivateOverlay(spellID) self.applied.deactivated = self.applied.deactivated + 1 end
function saoCore:HasMidnightUI() return true end
WA.SAOCore = saoCore
_G.WildAurasSAODB = {
    alert = { enabled = true, opacity = 1, offset = 0, sound = 1, countdown = { visual = 1, text = 0 }, center = { x = 0, y = 0 }, scale = 1 },
    glow = { enabled = true },
}
local saoContainer = newFrame("Frame", "WildAurasSAOContainerFrame", UIParent, nil)
local saoAddonFrame = newFrame("Frame", "WildAurasSAOAddonFrame", saoContainer, nil)
saoCore.Frame = saoAddonFrame
_G.WildAurasSAOContainerFrame = saoContainer
_G.WildAurasSAOAddonFrame = saoAddonFrame
_G.WildAurasSAO_ShowAllOverlays = function() end
_G.WildAurasSAO_OnChangeGeometry = function(frame) frame._geom = (frame._geom or 0) + 1 end
_G.Settings = { OpenToCategory = function(id) _G.MOCK_SETTINGS_OPENED = id end }
local files = {
    "Core/Init.lua", "Core/ProfileShare.lua", "Core/Util.lua", "Core/Widgets.lua", "Core/Click.lua", "Core/Runtime.lua",
    "Core/Anchors.lua", "Core/Host.lua", "Core/Options.lua", "Core/Minimap.lua",
    "Classes/Hunter/data.lua", "Classes/ClassData.lua", "Classes/Hunter/module.lua",
    "Raid/RaidData.lua", "Raid/DungeonData.lua", "Raid/InfoData.lua", "Raid/JournalData.lua", "Raid/module.lua", "Raid/Pull.lua",
    "Raid/Reminder.lua", "Raid/Tools.lua", "Raid/Extras.lua", "Raid/Info.lua", "Core/SAO.lua",
}
for _, f in ipairs(files) do
    local chunk, err = loadfile(ROOT .. f)
    if not chunk then error("load " .. f .. ": " .. err) end
    local ok, runErr = xpcall(function() chunk("WildAuras", WA) end, debug.traceback)
    if not ok then print("LOAD ERROR " .. f .. ": " .. tostring(runErr)); os.exit(1) end
end
ASSERT_T = function(cond, msg) if not cond then errors[#errors + 1] = "assert: " .. msg end end


-- Asset paths: every media path must resolve to a real file in the addon folder.
local function assetExists(path)
    local rel = tostring(path):gsub("\\", "/"):match("^Interface/AddOns/(WildAuras/.+)$")
    if not rel then return false end
    local f = io.open(rel, "rb")
    if f then f:close() return true end
    return false
end
local missingAssets = {}
local function checkAsset(path, label)
    if not assetExists(path) then missingAssets[#missingAssets + 1] = label .. " = " .. tostring(path) end
end
ASSERT_T(WA.Media.white == "Interface\\Buttons\\WHITE8X8", "white texture path")
ASSERT_T(WA.Media.fonts.display == "Interface\\AddOns\\WildAuras\\Media\\fonts\\Rajdhani-Bold.ttf", "display font path")
ASSERT_T(WA.Media.fonts.displaySemi == "Interface\\AddOns\\WildAuras\\Media\\fonts\\Rajdhani-SemiBold.ttf", "semi font path")
ASSERT_T(WA.Media.fonts.body == "Interface\\AddOns\\WildAuras\\Media\\fonts\\Barlow-Regular.ttf", "body font path")
ASSERT_T(WA.Media.fonts.bodySemi == "Interface\\AddOns\\WildAuras\\Media\\fonts\\Barlow-SemiBold.ttf", "bodySemi font path")
for k, v in pairs(WA.Media) do
    if type(v) == "string" and v ~= WA.Media.white then checkAsset(v, "Media." .. k)
    elseif type(v) == "table" then for k2, v2 in pairs(v) do checkAsset(v2, "Media." .. k .. "." .. k2) end end
end
for k, v in pairs(WA.Icons) do checkAsset(v, "Icons." .. k) end
if WA.HunterData then checkAsset(WA.HunterData.icon, "HunterData.icon") end
ASSERT_T(#missingAssets == 0, "missing assets: " .. table.concat(missingAssets, "; "))

FireEvent("ADDON_LOADED", "WildAuras")
RunTimers()
FireEvent("PLAYER_LOGIN")
-- The game adds compartment entries from the .toc metadata at PLAYER_ENTERING_WORLD.
_G.AddonCompartmentFrame.registeredAddons = { {
    text = "WildAuras", icon = WA.Media.minimap,
    func = _G.WildAuras_OnAddonCompartmentClick,
    funcOnEnter = _G.WildAuras_OnAddonCompartmentEnter,
    funcOnLeave = _G.WildAuras_OnAddonCompartmentLeave,
} }
FireEvent("PLAYER_ENTERING_WORLD")
Pump(0.1, 3)

local mod = WA.module
ASSERT_T(mod and mod.enabled, "hunter module enabled")
ASSERT_T(mod and #mod.mainNormal == 10 and #mod.mainSurvival == 8 and #mod.cooldownSlots == 14, "slot counts")
ASSERT_T(#mod.aspectSlots == 7 and #mod.rangedSlots == 1, "aspect and ranged slots")
ASSERT_T(WA:ClickEnabled() == false, "click defaults off")

-- HUD visibility checks
local visibleMain = 0
for _, slot in ipairs(mod.mainNormal) do if slot.shown then visibleMain = visibleMain + 1 end end
print("visible main slots (MM):", visibleMain)
ASSERT_T(visibleMain == 7, "MM main bar shows 7 known slots (locked talents hidden), got " .. visibleMain)
local visibleBuffs, visibleDebuffs = 0, 0
for _, s in ipairs(mod.buffSlots) do if s.shown then visibleBuffs = visibleBuffs + 1 end end
print("visible buffs:", visibleBuffs)
ASSERT_T(visibleBuffs >= 2, "buff auras shown")
ASSERT_T(mod.debuffSlots == nil and WA.GROUP_LABELS.debuffs == nil and mod.groups.debuffs == nil and string.find("," .. table.concat(WA.GROUPS, ",") .. ",", ",debuffs,") == nil, "Target Debuffs group is removed")

-- UI: create and render every page
local allPages = { "overview", "class-overview", "class-layout", "class-bars", "class-click", "raid-packs", "raid-timers", "raid-tools", "raid-extras", "profiles", "about" }
WA.Options:Open("overview")
for _, key in ipairs(allPages) do
    local ok, err = xpcall(function() WA.Options:ShowPage(key) end, debug.traceback)
    if not ok then errors[#errors + 1] = "page " .. key .. ": " .. tostring(err) else print("page ok:", key) end
end
WA.Options:Close()

-- Spell Activation Overlay: bundled engine bridge, separate widget anchor and master switch.
;(function()
    local core = WA.SAOCore
    local container = _G.WildAurasSAOContainerFrame
    ASSERT_T(WA.SAO and WA.SAO:IsAvailable() == true, "Spell Activation Overlay engine is detected")
    ASSERT_T(saoCore.applied.all >= 1 and container:IsShown() == true, "Spell Activation Overlay applies its settings on load")
    local saoGrp = WA.Anchors.groups[WA.SAO.anchorKey]
    ASSERT_T(saoGrp and saoGrp.frame == container, "Spell Activation Overlay widget has its own anchor")
    ASSERT_T(WA.profile.anchors.saowidget ~= nil, "Spell Activation Overlay anchor default exists")
    local last = container._points[#container._points]
    ASSERT_T(last and last[1] == "CENTER" and last[2] == _G.UIParent and saoGrp.w == 205 and saoGrp.h == 205, "Spell Activation Overlay anchor places and sizes the widget")
    -- geometry changes inside the engine keep the WildAuras anchor position
    container:ClearAllPoints()
    WildAurasSAO_OnChangeGeometry(_G.WildAurasSAOAddonFrame)
    last = container._points[#container._points]
    ASSERT_T(last and last[1] == "CENTER" and last[2] == _G.UIParent, "Spell Activation Overlay anchor wins after engine geometry changes")
    ASSERT_T(_G.WildAurasSAOAddonFrame._geom == 1, "engine geometry function still runs")
    -- master switch off disables the engine and hides the widget and edit anchor
    mod:SetGroupEnabled("procglow", false)
    ASSERT_T(WA.SAO:IsEnabled() == false, "Spell Activation Overlay off when its group is disabled")
    ASSERT_T(core.Shutdown:IsAddonDisabled() == true, "engine shutdown follows the WildAuras master switch")
    ASSERT_T(container:IsShown() == false and saoGrp.edit:IsShown() == false, "overlay widget and edit anchor hide when the group is off")
    mod:SetGroupEnabled("procglow", true)
    ASSERT_T(WA.SAO:IsEnabled() == true and core.Shutdown:IsAddonDisabled() == false, "Spell Activation Overlay on again when the group is enabled")
    ASSERT_T(container:IsShown() == true, "overlay widget shows again")
    -- settings toggles drive the engine
    WA.SAO:SetAlertEnabled(false)
    ASSERT_T(WildAurasSAODB.alert.enabled == false and WildAurasSAODB.alert.opacity == 0 and container:IsShown() == false, "spell alert icons toggle updates the engine")
    WA.SAO:SetAlertEnabled(true)
    ASSERT_T(WildAurasSAODB.alert.enabled == true and WildAurasSAODB.alert.opacity > 0 and container:IsShown() == true, "spell alert icons toggle back on")
    local beforeGlow = core.applied.glow
    WA.SAO:SetGlowEnabled(false)
    ASSERT_T(WildAurasSAODB.glow.enabled == false and core.applied.glow > beforeGlow, "glowing buttons toggle updates the engine")
    WA.SAO:SetGlowEnabled(true)
    ASSERT_T(WildAurasSAODB.glow.enabled == true, "glowing buttons toggle back on")
    local beforeSound = core.applied.sound
    WA.SAO:SetSoundEnabled(false)
    ASSERT_T(WildAurasSAODB.alert.sound == 0 and core.applied.sound > beforeSound, "spell alert sound toggle updates the engine")
    WA.SAO:SetSoundEnabled(true)
    ASSERT_T(WildAurasSAODB.alert.sound == 1, "spell alert sound toggle back on")
    -- edit mode previews the overlay widget; leaving edit mode stops it
    local beforeAct = core.applied.activated
    WA:SetEditMode(true)
    ASSERT_T(WA:IsEditMode() == true and core.applied.activated == beforeAct + 3, "edit mode previews the overlay widget")
    ASSERT_T(saoGrp.edit:IsShown() == true, "overlay edit anchor shows in edit mode")
    local beforeDeact = core.applied.deactivated
    WA:SetEditMode(false)
    ASSERT_T(WA:IsEditMode() == false and core.applied.deactivated == beforeDeact + 3, "edit mode preview stops when edit mode closes")
    -- test mode preview ends by itself
    WA:SetTest(true, true)
    ASSERT_T(WA.profile.hud.test == true and core.applied.lastEndTime ~= nil, "test mode previews the overlay with an end time")
    WA:SetTest(false, true)
    ASSERT_T(WA.profile.hud.test == false and core.applied.deactivated > beforeDeact + 3, "test mode preview stops with test mode")
    -- no previews when spell alerts are off
    WA.SAO:SetAlertEnabled(false)
    local actBefore = core.applied.activated
    WA:SetTest(true, true)
    ASSERT_T(core.applied.activated == actBefore, "no overlay preview while spell alert icons are off")
    WA:SetTest(false, true)
    WA.SAO:SetAlertEnabled(true)
    -- detailed options open the bundled engine panel
    WA.SAO:OpenOptions()
    ASSERT_T(_G.MOCK_SETTINGS_OPENED == "WildAurasSAO", "detailed overlay options open the bundled panel")
    -- Class HUD page lists the overlay controls and search finds them
    WA.Options:Open("class-overview")
    WA.Options:RefreshPage()
    local hits = WA.Options:RunSearch("glowing buttons")
    local found = false
    for _, h in ipairs(hits or {}) do if h.key == "class-overview" then found = true end end
    ASSERT_T(found, "settings search finds the Spell Activation Overlay controls")
    WA.Options:Close()
end)()

-- Click on, check buttons armed
WA:SetClickEnabled(true)
Pump(0.1, 2)
local armed = 0
for _, entry in ipairs(WA.Click.entries) do
    if entry.button and entry.button._vis == "show" and entry.slot.shown then armed = armed + 1 end
end
print("armed click buttons:", armed)
ASSERT_T(armed > 0, "click buttons armed when enabled")
WA:SetClickEnabled(false)
Pump(0.1, 2)
local stillShown = 0
for _, entry in ipairs(WA.Click.entries) do
    if entry.button and entry.button._shown and entry.button._vis ~= "hide" then stillShown = stillShown + 1 end
end
ASSERT_T(stillShown == 0, "click buttons parked when off, got " .. stillShown)

-- Test mode
WA:SetTest(true, true)
Pump(0.1, 3)
WA:SetTest(false, true)

-- Edit mode
WA:SetEditMode(true)
Pump(0.1, 1)
ASSERT_T(WA:IsEditMode(), "edit mode on")
WA:SetEditMode(false)
Pump(0.1, 1)

-- Cast event updates lastUsed for Aimed Shot/Multi-Shot slot
FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", 2643, "Multi-Shot")
Pump(0.1, 2)
local aimedSlot
for _, slot in ipairs(mod.mainNormal) do
    if slot.name == "Aimed Shot / Multi-Shot" then aimedSlot = slot end
end
ASSERT_T(aimedSlot and aimedSlot.clickSpell == 2643, "last used Multi-Shot selected, got " .. tostring(aimedSlot and aimedSlot.clickSpell))

-- Slash commands
SlashCmdList["WILDAURAS"]("")
SlashCmdList["WILDAURAS"]("edit")
SlashCmdList["WILDAURAS"]("edit")
SlashCmdList["WILDAURAS"]("click on")
ASSERT_T(WA:ClickEnabled() == true, "slash click on")
SlashCmdList["WILDAURAS"]("click off")
SlashCmdList["WILDAURAS"]("test")
SlashCmdList["WILDAURAS"]("test")


-- Extra scenarios -----------------------------------------------------------
-- Combat guard: edit mode and click master cannot change in combat.
COMBAT = true
WA:SetClickEnabled(true)
ASSERT_T(WA:ClickEnabled() == false, "click change blocked in combat")
WA:SetEditMode(true)
ASSERT_T(WA:IsEditMode() == false, "edit mode blocked in combat")
COMBAT = false
FireEvent("PLAYER_REGEN_ENABLED")

-- Survival spec uses the Survival bar.
SPEC = 3
FireEvent("PLAYER_SPEC_CHANGED")
Pump(0.1, 3)
local svVisibleCount, normalVisibleCount = 0, 0
for _, slot in ipairs(mod.mainSurvival) do if slot.shown then svVisibleCount = svVisibleCount + 1 end end
for _, slot in ipairs(mod.mainNormal) do if slot.shown then normalVisibleCount = normalVisibleCount + 1 end end
print("SV visible:", svVisibleCount, "normal visible:", normalVisibleCount, "spec:", mod.specName)
ASSERT_T(svVisibleCount == 7, "SV bar shows 7 known slots, got " .. svVisibleCount)
ASSERT_T(normalVisibleCount == 0, "normal bar hidden for SV")
SPEC = 2
FireEvent("PLAYER_SPEC_CHANGED")
Pump(0.1, 2)

-- Disable and re-enable a group.
mod:SetGroupEnabled("buffs", false)
Pump(0.1, 3)
local shownBuffs = 0
for _, s in ipairs(mod.buffSlots) do if s.shown then shownBuffs = shownBuffs + 1 end end
ASSERT_T(shownBuffs == 0, "buffs hidden when group disabled")
mod:SetGroupEnabled("buffs", true)
Pump(0.1, 3)
local shownBuffs2 = 0
for _, s in ipairs(mod.buffSlots) do if s.shown then shownBuffs2 = shownBuffs2 + 1 end end
ASSERT_T(shownBuffs2 >= 2, "buffs return when group enabled")

-- Click enabled in combat is refused, outside combat works.
WA:SetClickEnabled(true)
Pump(0.1, 2)
ASSERT_T(WA:ClickEnabled(), "click on outside combat")
WA:SetClickEnabled(false)
Pump(0.1, 2)



-- Options window: scale-based resize, off-screen dragging, reset.
WA.Options:Open("overview")
local wf = WA.Options.frame
WA.Options:SetWindowScale(0.8)
ASSERT_T(math.abs(wf:GetScale() - 0.8) < 0.001, "window scale set to 0.8")
WA.Options:SetWindowScale(5)
ASSERT_T(math.abs(wf:GetScale() - 1.15) < 0.001, "window scale clamped to max")
WA.Options:SetWindowScale(0.1)
ASSERT_T(math.abs(wf:GetScale() - 0.58) < 0.001, "window scale clamped to min")
WA.db.global.windowPos = { point = "TOPLEFT", x = -500, y = 200 }
WA.Options:ResetWindow()
ASSERT_T(math.abs(wf:GetScale() - 1) < 0.001, "reset window scale to 100%")
ASSERT_T(WA.db.global.windowPos == nil, "reset window position")
WA.Options:Close()


-- Spell texture numbers (fileID) and spellbook rank fallback.
local origTex = _G.C_Spell.GetSpellTexture
_G.C_Spell.GetSpellTexture = function() return 134400 end
ASSERT_T(WA.Util.SpellTexture(14287) == 134400, "numeric spell texture fileID accepted")
_G.C_Spell.GetSpellTexture = origTex

local origName = _G.C_Spell.GetSpellName
local origInfo = _G.C_SpellBook.GetSpellBookItemInfo
local origKnown = _G.C_SpellBook.IsSpellKnown
local origPlayer = _G.IsPlayerSpell
_G.C_Spell.GetSpellName = function(id)
    if id == 999999 or id == 777 then return "Raptor Strike" end
    return origName(id)
end
_G.C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 1 } end
_G.C_SpellBook.GetSpellBookItemInfo = function(slot, bank) return { spellID = 777, isPassive = false } end
_G.C_SpellBook.IsSpellKnown = function() return false end
_G.IsPlayerSpell = function() return false end
WA.Util.InvalidateSpellBook()
local resolved = WA.Util.FindKnownSpell(999999)
ASSERT_T(resolved == 777, "unknown rank resolves to known spell with same name, got " .. tostring(resolved))
_G.C_Spell.GetSpellName = origName
_G.C_SpellBook.GetSpellBookItemInfo = origInfo
_G.C_SpellBook.IsSpellKnown = origKnown
_G.IsPlayerSpell = origPlayer
WA.Util.InvalidateSpellBook()

-- /wa debug runs without error.
WA.Options:Close()


-- Bar editing: add, remove, restore, delete, reset.
local beforeAspects = #mod.aspectSlots
local okAdd, msgAdd = mod:AddSpell("aspects", "Aspect of the Cheetah")
ASSERT_T(not okAdd, "duplicate default spell is rejected")
local okAdd2 = mod:AddSpell("aspects", "NotARealSpellNameXYZ")
ASSERT_T(okAdd2 == true or okAdd2 == false, "add call returns a status")
local okAdd3 = mod:AddSpell("aspects", "13165")
ASSERT_T(not okAdd3, "default spell can be added once")
mod:RemoveSlot("aspects", "Aspect of the Hawk")
ASSERT_T(#mod.aspectSlots == beforeAspects - 1, "removed default slot disappears, got " .. #mod.aspectSlots)
mod:RestoreSlot("aspects", "Aspect of the Hawk")
ASSERT_T(#mod.aspectSlots == beforeAspects, "restored default slot returns")
mod:AddSpell("aspects", "Aspect of the Cheetah")
mod:ResetBar("aspects")
ASSERT_T(#mod.aspectSlots == beforeAspects, "reset bar restores default slots")
ASSERT_T(type(mod.DebugInfo) == "function", "module debug available")


-- Separate health/power parts, group hide, spellbook drop, reorder.
mod:SetResourcePart("health", false)
mod:UpdateResource()
ASSERT_T(mod.resource.hpBar:IsShown() == false, "health bar hides when health part is off")
ASSERT_T(mod.resource.resBar:IsShown() == true, "power bar stays when health part is off")
mod:SetResourcePart("health", true)
mod:SetGroupEnabled("resource", false)
ASSERT_T(mod.groups.resource:IsShown() == false, "resource group frame hides when group is off")
mod:SetGroupEnabled("resource", true)
ASSERT_T(mod.groups.resource:IsShown() == true, "resource group frame shows again")
local okDrop = mod:AddSpellByID("aspects", 1978)
ASSERT_T(okDrop == true, "AddSpellByID adds a known spell ID")
local okDropDup = mod:AddSpellByID("aspects", 1978)
ASSERT_T(okDropDup == false, "AddSpellByID rejects a duplicate")
local firstAspect = mod.aspectSlots[1] and mod.aspectSlots[1].name
if #mod.aspectSlots >= 2 and firstAspect then
    local secondAspect = mod.aspectSlots[2].name
    mod:MoveSlot("aspects", secondAspect, firstAspect)
    ASSERT_T(mod.aspectSlots[1].name == secondAspect, "MoveSlot reorders rows")
end
mod:ResetBar("aspects")
-- Swing timer: PLAYER_SWING event starts a ranged and a melee timer.
ASSERT_T(mod.swing and mod.swing.ranged and mod.swing.main, "swing bars built")
local R = WA.Runtime
for _, fn in ipairs(R.handlers) do fn("PLAYER_SWING", 2.4, 2) end
for _, fn in ipairs(R.handlers) do fn("PLAYER_SWING", 0.6, 0) end
ASSERT_T(mod.swing.timers[2] ~= nil and mod.swing.timers[0] ~= nil, "PLAYER_SWING starts ranged and melee timers")
mod:SetSwingStyle("move")
mod:UpdateSwingBars()
ASSERT_T(mod:GetSwingStyle() == "move", "swing style saves")
-- Main-bar Serpent Sting shows the target debuff timer.
mod:UpdateResource()
ASSERT_T(type(mod.TargetDebuff) == "function", "target debuff helper exists")
mod:SetSwingStyle("basic")


-- All class pack defaults: every class has main, cooldown and buffs.
local classTokens = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }
for _, tok in ipairs(classTokens) do
    local cd = WA.ClassData and WA.ClassData[tok]
    ASSERT_T(cd and type(cd.main) == "table" and #cd.main.bm > 0, tok .. " has main bar slots")
    ASSERT_T(cd and #cd.cooldown > 0, tok .. " has cooldown slots")
    ASSERT_T(cd and #cd.buffs > 0, tok .. " has buff categories")
    local okMain, okCd, okBuff = true, true, true
    for _, sl in ipairs(cd.main.bm) do
        if type(sl.name) ~= "string" or sl.name == "" or type(sl.spells) ~= "table" or type(sl.spells[1]) ~= "number" then okMain = false end
    end
    for _, sl in ipairs(cd.cooldown) do
        if type(sl.name) ~= "string" or sl.name == "" or type(sl.spells) ~= "table" or type(sl.spells[1]) ~= "number" then okCd = false end
    end
    if tok == "HUNTER" then
        ASSERT_T(#cd.main.survival > 0, "HUNTER has survival main slots")
    end
    for _, cat in ipairs(cd.buffs) do
        if type(cat.key) ~= "string" or #(cat.ids or {}) == 0 then okBuff = false end
    end
    ASSERT_T(okMain and okCd, tok .. " main and cooldown slots are valid")
    ASSERT_T(okBuff, tok .. " buff list has spell IDs")
end

-- Resource single-bar sizing: frame is one bar high when only one part is on.
mod:SetResourcePart("power", false)
mod:UpdateAll()
ASSERT_T(mod.resource.hpBar:IsShown() == true and mod.resource.resBar:IsShown() == false, "only health bar is shown")
ASSERT_T(mod.groups.resource:GetHeight() == 18, "resource frame is 18 high for health only, got " .. tostring(mod.groups.resource:GetHeight()))
mod:SetResourcePart("power", true)
mod:SetResourcePart("health", false)
mod:UpdateAll()
ASSERT_T(mod.resource.resBar:IsShown() == true and mod.resource.hpBar:IsShown() == false, "only mana bar is shown")
ASSERT_T(mod.groups.resource:GetHeight() == 18, "resource frame is 18 high for mana only, got " .. tostring(mod.groups.resource:GetHeight()))
mod:SetResourcePart("health", true)
mod:UpdateAll()
ASSERT_T(mod.groups.resource:GetHeight() == 34, "resource frame is 34 high with both bars")

-- Switch knob must sit inside the track in both states.
local swtest = WA.Widgets.Toggle(UIParent, { on = false, width = 62, height = 30 })
local sscale = math.min(62 / 84, 30 / 40)
ASSERT_T(math.abs(swtest.knobX - 4 * sscale) < 0.01, "toggle knob off position inside track, got " .. tostring(swtest.knobX))
swtest:SetOn(true, true, true)
ASSERT_T(math.abs(swtest.knobX - (84 * sscale - 4 * sscale - 32 * sscale)) < 0.01, "toggle knob on position inside track, got " .. tostring(swtest.knobX))

-- Edit mode: grid shows and snaps to 32 px.
WA:SetEditMode(true)
ASSERT_T(WA:IsEditMode(), "edit mode opens outside combat")
ASSERT_T(WA.Anchors.grid and WA.Anchors.grid:IsShown(), "edit grid shown in edit mode")
ASSERT_T(WA.Anchors:Snap(47) == 32 and WA.Anchors:Snap(49) == 64 and WA.Anchors:Snap(-18) == -32, "grid snapping to 32 px")
ASSERT_T(WA.Anchors.grid.hLines[1] and math.abs((WA.Anchors.grid.hLines[1]:GetHeight() or 0) - 1) < 0.01, "grid lines created")
WA:SetEditMode(false)
ASSERT_T(not WA.Anchors.grid:IsShown(), "edit grid hidden after edit mode")

-- Minimap: the .toc metadata adds the compartment entry (as WildSpark and WildFPS do).
;(function()
local comp = _G.AddonCompartmentFrame
ASSERT_T(type(_G.WildAuras_OnAddonCompartmentClick) == "function" and type(_G.WildAuras_OnAddonCompartmentEnter) == "function" and type(_G.WildAuras_OnAddonCompartmentLeave) == "function", "compartment callback functions exist")
do
    local f = io.open("WildAuras/WildAuras.toc", "r")
    local toc = f and f:read("*a") or ""
    if f then f:close() end
    ASSERT_T(toc:find("## AddonCompartmentFunc: WildAuras_OnAddonCompartmentClick", 1, true) ~= nil, "toc has AddonCompartmentFunc")
    ASSERT_T(toc:find("## AddonCompartmentFuncOnEnter: WildAuras_OnAddonCompartmentEnter", 1, true) ~= nil, "toc has AddonCompartmentFuncOnEnter")
    ASSERT_T(toc:find("## AddonCompartmentFuncOnLeave: WildAuras_OnAddonCompartmentLeave", 1, true) ~= nil, "toc has AddonCompartmentFuncOnLeave")
    ASSERT_T(toc:find("## IconTexture: Interface\\AddOns\\WildAuras\\Media\\textures\\minimap.tga", 1, true) ~= nil, "toc has compartment IconTexture")
end
ASSERT_T(comp and #comp.registeredAddons == 1, "compartment list has the toc entry only")
local tocEntry = comp.registeredAddons[1]
ASSERT_T(tocEntry.text == "WildAuras" and tocEntry.icon == WA.Media.minimap, "toc entry label and icon")
ASSERT_T(WA.Minimap:InCompartmentList() == true, "compartment list contains WildAuras")
local mb = WA.Minimap.classicBtn
ASSERT_T(mb ~= nil and mb:IsShown() == true, "minimap button exists on the Minimap and is shown")
ASSERT_T(mb:GetParent() == Minimap and mb._name == "WildAurasMinimapButton", "minimap button is a named child of Minimap (gathered by the minimap buttons group)")
mb._scripts.OnClick(mb, "LeftButton")
ASSERT_T(WA.Options:IsOpen(), "minimap button left click opens options")
WA.Options:Close()
mb._scripts.OnClick(mb, "RightButton")
ASSERT_T(WA:ClickEnabled(), "minimap button right click toggles click-to-cast")
mb._scripts.OnClick(mb, "RightButton")
ASSERT_T(not WA:ClickEnabled(), "minimap button right click toggles click-to-cast off")
mb._scripts.OnEnter(mb)
mb._scripts.OnLeave(mb)
WA.Minimap:SetHidden(true)
ASSERT_T(mb:IsShown() == false, "minimap button hides with the setting")
WA.Minimap:SetHidden(false)
ASSERT_T(mb:IsShown() == true, "minimap button shows again")
tocEntry.func(_, { buttonName = "LeftButton" })
ASSERT_T(WA.Options:IsOpen(), "toc compartment left click opens options")
WA.Options:Close()
tocEntry.func(_, { buttonName = "RightButton" })
ASSERT_T(WA:ClickEnabled(), "toc compartment right click toggles click-to-cast")
_G.WildAuras_OnAddonCompartmentClick("WildAuras", "RightButton")
ASSERT_T(not WA:ClickEnabled(), "compartment right click toggles click-to-cast off")
_G.WildAuras_OnAddonCompartmentClick("WildAuras", "LeftButton")
ASSERT_T(WA.Options:IsOpen(), "compartment callback left click opens options")
WA.Options:Close()
_G.WildAuras_OnAddonCompartmentEnter("WildAuras", UIParent)
_G.WildAuras_OnAddonCompartmentLeave()
-- If the compartment list is rebuilt without the toc entry, register by hand.
comp.registeredAddons = {}
WA.Minimap:OnEnteringWorld()
RunTimers()
ASSERT_T(#comp.registeredAddons == 1 and WA.Minimap:InCompartmentList() == true, "compartment button re-registers when the toc entry is missing")
local manual = comp.registeredAddons[1]
ASSERT_T(manual.text == "WildAuras" and manual.icon == WA.Media.minimap, "manual compartment entry name and icon")
manual.func(manual, { buttonName = "LeftButton" })
ASSERT_T(WA.Options:IsOpen(), "manual compartment left click opens options")
WA.Options:Close()
manual.funcOnEnter(manual, UIParent)
manual.funcOnLeave(manual)
-- The minimap button stays when the compartment is missing or the list is empty.
_G.AddonCompartmentFrame = nil
WA.Minimap:OnEnteringWorld()
RunTimers()
ASSERT_T(WA.Minimap.classicBtn ~= nil and WA.Minimap.classicBtn:IsShown() == true, "minimap button stays without a compartment")
_G.AddonCompartmentFrame = comp
comp.registeredAddons = {}
WA.Minimap:EnsureVisible(true)
ASSERT_T(WA.Minimap.classicBtn ~= nil, "minimap button stays when the compartment list lacks us")
ASSERT_T(#comp.registeredAddons == 1, "manual compartment entry is added when the list lacks us")
comp.registeredAddons = { tocEntry }
end)()

-- Cast bar: polling catches tradeskill casts (Skinning) and the bar shows.
local origCasting = _G.UnitCastingInfo
_G.UnitCastingInfo = function() return "Skinning", nil, nil, 999000, 1001000, nil, nil, nil, nil, 8613 end
mod:PollCast()
ASSERT_T(mod.cast.active == true, "poll starts a Skinning cast")
ASSERT_T(mod.cast.box:IsShown() == true, "cast bar box shows while casting")
ASSERT_T(mod.cast.nameText:GetText() == "Skinning", "cast bar shows the cast name, got " .. tostring(mod.cast.nameText:GetText()))
mod:StopCast()
ASSERT_T(mod.cast.box:IsShown() == false, "cast bar hides after stop")
_G.UnitCastingInfo = origCasting

-- Bar text show/color settings apply to cast, resource and swing text.
mod:SetBarTextShow("cast", false)
ASSERT_T(mod.cast.nameText:IsShown() == false and mod.cast.time:IsShown() == false, "cast bar text hides")
mod:SetBarTextShow("cast", true)
ASSERT_T(mod.cast.nameText:IsShown() == true, "cast bar text shows again")
mod:SetBarTextColor("cast", { 1, 0, 0 })
local castCol = mod.cast.nameText._color
ASSERT_T(castCol and castCol[1] == 1 and castCol[2] == 0 and castCol[3] == 0, "cast bar text color applies")
mod:SetBarTextColor("cast", { 1, 1, 1 })
mod:SetBarTextShow("resource", false)
ASSERT_T(mod.resource.hpText:IsShown() == false and mod.resource.resText:IsShown() == false, "resource bar text hides")
mod:SetBarTextShow("resource", true)
mod:SetBarTextShow("swing", false)
ASSERT_T(mod.swing.ranged.time:IsShown() == false and mod.swing.main.time:IsShown() == false, "swing bar text hides")
mod:SetBarTextShow("swing", true)

-- Default player cast bar is hidden while the cast group is on, restored when off.
local blizzCast = _G.CreateFrame("Frame", "CastingBarFrame", _G.UIParent)
_G.CastingBarFrame = blizzCast
mod:UpdateAll()
ASSERT_T(blizzCast:GetAlpha() == 0, "default cast bar hidden when cast group is on")
mod:SetGroupEnabled("cast", false)
mod:UpdateAll()
ASSERT_T(blizzCast:GetAlpha() == 1, "default cast bar restored when cast group is off")
mod:SetGroupEnabled("cast", true)
mod:UpdateAll()
ASSERT_T(blizzCast:GetAlpha() == 0, "default cast bar hidden again when cast group is back on")

-- Rank resolution with Forever spellbook APIs: max-rank preset ID resolves to the known rank.
local origSpellNameR = _G.C_Spell.GetSpellName
local origItemNameR = _G.C_SpellBook.GetSpellBookItemName
local origItemInfoR = _G.C_SpellBook.GetSpellBookItemInfo
local origItemTypeR = _G.C_SpellBook.GetSpellBookItemType
local origLineR = _G.C_SpellBook.GetSpellBookSkillLineInfo
local origKnownR = _G.C_SpellBook.IsSpellKnown
local origPlayerR = _G.IsPlayerSpell
_G.C_Spell.GetSpellName = function(id)
    if id == 19441 or id == 19438 or id == 19435 then return "Sacrifice" end
    return origSpellNameR(id)
end
_G.C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 2 } end
_G.C_SpellBook.GetSpellBookItemInfo = function() return nil end
_G.C_SpellBook.GetSpellBookItemName = function(slot, bank)
    if slot == 1 then return "Sacrifice", "Rank 1" end
    if slot == 2 then return "Sacrifice", "Rank 3" end
    return nil
end
_G.C_SpellBook.GetSpellBookItemType = function(slot, bank)
    if slot == 1 then return "SPELL", 19435 end
    if slot == 2 then return "SPELL", 19438 end
    return nil, nil
end
_G.C_SpellBook.IsSpellKnown = function() return false end
_G.IsPlayerSpell = function() return false end
WA.Util.InvalidateSpellBook()
ASSERT_T(WA.Util.FindKnownSpell(19441) == 19438, "max rank ID resolves to highest known rank by name, got " .. tostring(WA.Util.FindKnownSpell(19441)))
ASSERT_T(WA.Util.MatchTrackedId(19438, { 19441 }) == 19441, "lower rank cast matches tracked max-rank ID by name")
local expandedRanks = WA.Util.ExpandSpellIds({ 19441 })
local hasKnownRank = false
for _, rid in ipairs(expandedRanks) do if rid == 19438 or rid == 19435 then hasKnownRank = true end end
ASSERT_T(hasKnownRank, "aura ID expansion includes known ranks of the same spell name")
_G.C_Spell.GetSpellName = origSpellNameR
_G.C_SpellBook.GetSpellBookItemName = origItemNameR
_G.C_SpellBook.GetSpellBookItemInfo = origItemInfoR
_G.C_SpellBook.GetSpellBookItemType = origItemTypeR
_G.C_SpellBook.GetSpellBookSkillLineInfo = origLineR
_G.C_SpellBook.IsSpellKnown = origKnownR
_G.IsPlayerSpell = origPlayerR
WA.Util.InvalidateSpellBook()

-- Warlock pack defaults: armor and procs categories exist, and stance bar is class-specific.
local wlData = WA.ClassData and WA.ClassData.WARLOCK
local wlClassIds, wlProcs = nil, nil
if wlData then
    for _, cat in ipairs(wlData.buffs) do
        if cat.key == "class" then wlClassIds = cat.ids end
        if cat.key == "procs" then wlProcs = cat.ids end
    end
end
local hasArmor = false
for _, id in ipairs(wlClassIds or {}) do if id == 696 or id == 11735 or id == 25228 then hasArmor = true end end
ASSERT_T(hasArmor, "Warlock class buffs include Demon Armor/Demon Skin/Soul Link")
ASSERT_T(wlProcs ~= nil and #wlProcs > 0, "Warlock procs category exists")
local prevToken = mod.classToken
mod.classToken = "WARLOCK"
local wlStances = mod:BaseDefs("aspects")
local hasDemonArmor = false
for _, def in ipairs(wlStances) do if def.name == "Demon Armor" then hasDemonArmor = true end end
ASSERT_T(hasDemonArmor, "Warlock stance bar uses Demon Armor, not Hunter aspects")
ASSERT_T(mod:GroupLabel("aspects") == "Armor Bar", "Warlock stance bar label is Armor Bar")
mod.classToken = "PALADIN"
local palStances = mod:BaseDefs("aspects")
local hasRF = false
for _, def in ipairs(palStances) do if def.name == "Righteous Fury" then hasRF = true end end
ASSERT_T(hasRF, "Paladin stance bar includes Righteous Fury")
mod.classToken = prevToken

;(function()-- All 9 classes have full packs; Rogue/Druid show combo points and Warlock shows shards.
for _, tok in ipairs({ "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }) do
    local cd = WA.ClassData[tok]
    ASSERT_T(cd ~= nil and #((cd.main and cd.main.bm) or {}) > 0 and #(cd.cooldown or {}) > 0 and #(cd.buffs or {}) > 0 and #(cd.debuffs or {}) > 0, tok .. " class pack has main, cooldown, buffs and debuffs")
end
local origCombo = _G.GetComboPoints
_G.GetComboPoints = function() return 3 end
mod.classToken = "ROGUE"
mod:UpdateResource()
ASSERT_T(tostring(mod.resource.resText:GetText()):find("3 CP", 1, true) ~= nil, "Rogue resource bar shows combo points, got " .. tostring(mod.resource.resText:GetText()))
_G.GetComboPoints = origCombo
mod.classToken = prevToken

end)()-- Level 60 preview shows unlearned slots for layout and turns off again.
mod:SetMaxPreview(true)
Pump(0.1, 2)
local previewMain, previewCd = 0, 0
for _, slot in ipairs(mod.mainNormal) do if slot.shown then previewMain = previewMain + 1 end end
for _, slot in ipairs(mod.cooldownSlots) do if slot.shown then previewCd = previewCd + 1 end end
ASSERT_T(previewMain == 10, "preview max level shows all main slots, got " .. previewMain)
ASSERT_T(previewCd == 14, "preview max level shows all cooldown slots, got " .. previewCd)
ASSERT_T(mod:MaxPreview() == true, "max preview flag set")
local armedPreview = 0
for _, entry in ipairs(WA.Click.entries) do
    if entry.button and entry.button._vis == "show" and entry.slot.shown then armedPreview = armedPreview + 1 end
end
ASSERT_T(armedPreview == 0, "click buttons stay hidden in max level preview, got " .. armedPreview)
mod:SetMaxPreview(false)
Pump(0.1, 2)
local afterPreviewMain = 0
for _, slot in ipairs(mod.mainNormal) do if slot.shown then afterPreviewMain = afterPreviewMain + 1 end end
ASSERT_T(afterPreviewMain == 7, "preview off returns to known slots, got " .. afterPreviewMain)
ASSERT_T(mod:MaxPreview() == false, "max preview flag cleared")
SlashCmdList["WILDAURAS"]("maxlevel on")
ASSERT_T(mod:MaxPreview() == true, "slash maxlevel on works")
SlashCmdList["WILDAURAS"]("maxlevel off")
ASSERT_T(mod:MaxPreview() == false, "slash maxlevel off works")

-- Vertical/horizontal bar direction, per bar.
mod:SetBarVertical("main", true)
Pump(0.1, 2)
ASSERT_T(mod:BarVertical("main") == true, "vertical main flag set")
ASSERT_T(mod:BarVertical("cooldown") == false, "cooldown stays horizontal")
ASSERT_T(WA.Anchors.groups.main.w < WA.Anchors.groups.main.h, "vertical main bar is taller than wide, got " .. tostring(WA.Anchors.groups.main.w) .. "x" .. tostring(WA.Anchors.groups.main.h))
mod:SetBarVertical("buffs", true)
Pump(0.1, 2)
ASSERT_T(WA.Anchors.groups.buffs.h > WA.Anchors.groups.buffs.w, "vertical buff row is taller than wide, got " .. tostring(WA.Anchors.groups.buffs.w) .. "x" .. tostring(WA.Anchors.groups.buffs.h))
ASSERT_T(WA.Anchors.groups.main.w < WA.Anchors.groups.main.h, "main bar stays vertical when buffs change")
mod:SetBarVertical("main", false)
mod:SetBarVertical("buffs", false)
Pump(0.1, 2)
ASSERT_T(mod:BarVertical("main") == false, "vertical main flag cleared")
ASSERT_T(WA.Anchors.groups.main.w > WA.Anchors.groups.main.h, "horizontal main bar is wider than tall, got " .. tostring(WA.Anchors.groups.main.w) .. "x" .. tostring(WA.Anchors.groups.main.h))
SlashCmdList["WILDAURAS"]("vertical main on")
ASSERT_T(mod:BarVertical("main") == true and mod:BarVertical("cooldown") == false, "slash vertical main on works for one bar")
SlashCmdList["WILDAURAS"]("vertical main off")
ASSERT_T(mod:BarVertical("main") == false, "slash vertical main off works")
SlashCmdList["WILDAURAS"]("vertical on")
ASSERT_T(mod:BarVertical("main") == true and mod:BarVertical("buffs") == true, "slash vertical on sets all bars")
SlashCmdList["WILDAURAS"]("vertical off")
ASSERT_T(mod:BarVertical("main") == false and mod:BarVertical("buffs") == false, "slash vertical off clears all bars")

-- Duplicate buffs: one aura must show once, even with several known ranks or categories.
local origUnitAurasD = _G.C_UnitAuras.GetUnitAuras
local origSpellNameD = _G.C_Spell.GetSpellName
local origItemNameD = _G.C_SpellBook.GetSpellBookItemName
local origItemTypeD = _G.C_SpellBook.GetSpellBookItemType
local origLineD = _G.C_SpellBook.GetSpellBookSkillLineInfo
local origBuffListD = WA.HunterData.buffs
local origHiddenD = WA.profile.buffs.hidden
_G.C_Spell.GetSpellName = function(id)
    if id == 706 or id == 1086 or id == 11735 then return "Demon Armor" end
    return origSpellNameD(id)
end
_G.C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 3 } end
_G.C_SpellBook.GetSpellBookItemName = function(slot)
    if slot == 1 then return "Demon Armor", "Rank 1" end
    if slot == 2 then return "Demon Armor", "Rank 2" end
    if slot == 3 then return "Demon Armor", "Rank 5" end
    return nil
end
_G.C_SpellBook.GetSpellBookItemType = function(slot)
    if slot == 1 then return "SPELL", 706 end
    if slot == 2 then return "SPELL", 1086 end
    if slot == 3 then return "SPELL", 11735 end
    return nil, nil
end
_G.C_UnitAuras.GetUnitAuras = function(unit, filter)
    if unit == "player" then
        return { { spellId = 11735, name = "Demon Armor", icon = "Interface\\Icons\\DemonArmor", duration = 600, expirationTime = NOW + 600, applications = 1, sourceUnit = "player", isHelpful = true } }
    end
    return {}
end
WA.Util.InvalidateSpellBook()
WA.Util.ResetAuraCache()
WA.profile.buffs.hidden = {}
WA.HunterData.buffs = {
    { key = "testarmor", label = "Test Armor", unit = "player", filter = "HELPFUL", max = 8, width = 29, height = 25, ids = { 706, 1086, 11735 } },
    { key = "testarmor2", label = "Test Armor 2", unit = "player", filter = "HELPFUL", max = 8, width = 29, height = 25, ids = { 11735 } },
}
mod:UpdateBuffs(false)
local armorCopies = 0
local shownBuffCount = 0
for _, s in ipairs(mod.buffSlots) do
    if s.shown then
        shownBuffCount = shownBuffCount + 1
        if s.aura and s.aura.name == "Demon Armor" then armorCopies = armorCopies + 1 end
    end
end
ASSERT_T(armorCopies == 1, "duplicate Demon Armor buff collapses to one icon, got " .. armorCopies)
ASSERT_T(shownBuffCount == 1, "duplicate buff row shows exactly one icon, got " .. shownBuffCount)
WA.HunterData.buffs = origBuffListD
WA.profile.buffs.hidden = origHiddenD or {}
_G.C_UnitAuras.GetUnitAuras = origUnitAurasD
_G.C_Spell.GetSpellName = origSpellNameD
_G.C_SpellBook.GetSpellBookItemName = origItemNameD
_G.C_SpellBook.GetSpellBookItemType = origItemTypeD
_G.C_SpellBook.GetSpellBookSkillLineInfo = origLineD
WA.Util.InvalidateSpellBook()
WA.Util.ResetAuraCache()
mod:UpdateAll()

-- Items & Consumables bar: ammo and potions show counts; empty items hide.
ASSERT_T(WA.GROUP_LABELS.consumables == "Items & Consumables", "consumables group label")
ASSERT_T(WA.profile.groups.consumables ~= false, "consumables group on by default")
local hunterItemDefs = mod:ItemDefs()
ASSERT_T(#hunterItemDefs == 3 and hunterItemDefs[1].ammo == true, "Hunter items bar has ammo and potions")
_G.MOCK_AMMO_ID = 2512
_G.MOCK_AMMO_COUNT = 250
_G.MOCK_ITEM_COUNTS[13444] = 2
mod._itemCacheDirty = true
Pump(0.1, 2)
local shownItems = {}
for _, s in ipairs(mod.itemSlots) do if s.shown then shownItems[#shownItems + 1] = s end end
ASSERT_T(#shownItems == 2, "items bar shows ammo and mana potion, got " .. #shownItems)
ASSERT_T(shownItems[1] and shownItems[1].stack:GetText() == "250", "ammo count shows 250, got " .. tostring(shownItems[1] and shownItems[1].stack:GetText()))
ASSERT_T(shownItems[2] and shownItems[2].stack:GetText() == "2", "potion count shows 2, got " .. tostring(shownItems[2] and shownItems[2].stack:GetText()))
_G.MOCK_ITEM_COUNTS[13444] = 0
mod._itemCacheDirty = true
Pump(0.1, 2)
local shownItems2 = 0
for _, s in ipairs(mod.itemSlots) do if s.shown then shownItems2 = shownItems2 + 1 end end
ASSERT_T(shownItems2 == 1, "empty potion hides from items bar, got " .. shownItems2)
mod.classToken = "WARLOCK"
local wlItemDefs = mod:ItemDefs()
local hasShard, hasStone, hasHealthstone, hasSoulstone = false, false, false, false
for _, d in ipairs(wlItemDefs) do
    if d.key == "shards" and d.keep and d.ids[1] == 6265 then hasShard = true end
    if d.key == "soulstone" then hasSoulstone = true end
    if d.key == "healthstone" then hasHealthstone = true end
    if d.key == "mana_pot" then hasStone = true end
end
ASSERT_T(hasShard and hasSoulstone and hasHealthstone and hasStone, "Warlock items bar has Soul Shard, Soulstone, Healthstone, Mana Potion")
mod.classToken = "MAGE"
local mageItemDefs = mod:ItemDefs()
local hasGem, hasWater, hasFood = false, false, false
for _, d in ipairs(mageItemDefs) do
    if d.key == "mana_gem" then hasGem = true end
    if d.key == "conjured_water" then hasWater = true end
    if d.key == "conjured_food" then hasFood = true end
end
ASSERT_T(hasGem and hasWater and hasFood, "Mage items bar has Mana Gem, Conjured Water, Conjured Food")
mod.classToken = "HUNTER"
mod:SetGroupEnabled("consumables", false)
Pump(0.1, 2)
local hiddenItems = 0
for _, s in ipairs(mod.itemSlots) do if s.shown then hiddenItems = hiddenItems + 1 end end
ASSERT_T(hiddenItems == 0, "items bar hides when group is off, got " .. hiddenItems)
mod:SetGroupEnabled("consumables", true)
Pump(0.1, 2)

-- Reordering with Up/Down and drag keeps all slots visible and anchored.
mod:ResetBar("main")
Pump(0.1, 2)
local orderNames = {}
for _, slot in ipairs(mod.mainNormal) do if slot.shown then orderNames[#orderNames + 1] = slot.name end end
local visibleCountBefore = #orderNames
ASSERT_T(visibleCountBefore == 7, "main bar has 7 known slots before reorder, got " .. visibleCountBefore)
local movedDown = mod:MoveSlotStep("main", orderNames[1], 1)
Pump(0.1, 2)
local orderAfter = {}
local positioned = true
for _, slot in ipairs(mod.mainNormal) do
    if slot.shown then
        orderAfter[#orderAfter + 1] = slot.name
        if not slot.frame._points or #slot.frame._points == 0 then positioned = false end
    end
end
ASSERT_T(movedDown == true, "move down reports success")
ASSERT_T(#orderAfter == visibleCountBefore, "main bar still shows all slots after reorder, got " .. #orderAfter .. " vs " .. visibleCountBefore)
ASSERT_T(positioned, "reordered slots have anchor points after rebuild")
ASSERT_T(orderAfter[1] == orderNames[2] and orderAfter[2] == orderNames[1], "move down swaps the first two visible slots")
local movedUp = mod:MoveSlotStep("main", orderAfter[2], -1)
Pump(0.1, 2)
local orderUp = {}
for _, slot in ipairs(mod.mainNormal) do if slot.shown then orderUp[#orderUp + 1] = slot.name end end
ASSERT_T(movedUp == true and orderUp[1] == orderNames[1] and orderUp[2] == orderNames[2], "move up restores the original order")
mod:ResetBar("main")
Pump(0.1, 2)
local orderBase = {}
for _, slot in ipairs(mod.mainNormal) do if slot.shown then orderBase[#orderBase + 1] = slot.name end end
mod:MoveSlot("main", orderBase[1], orderBase[3])
Pump(0.1, 2)
local orderDrag = {}
for _, slot in ipairs(mod.mainNormal) do if slot.shown then orderDrag[#orderDrag + 1] = slot.name end end
ASSERT_T(orderDrag[1] == orderBase[2] and orderDrag[3] == orderBase[1], "drag down inserts after target and keeps bar visible")
ASSERT_T(#orderDrag == visibleCountBefore, "drag reorder keeps slot count")
mod:ResetBar("main")
Pump(0.1, 2)

-- Stance/aspect bar stays lit in combat when aura data is hidden, and never greys out.
local origAurasA = _G.C_UnitAuras.GetUnitAuras
local origCombatA = COMBAT
local function findHawk()
    for _, slot in ipairs(mod.aspectSlots) do
        if slot.name == "Aspect of the Hawk" then return slot end
    end
    return nil
end
local hawkSlot = findHawk()
ASSERT_T(hawkSlot ~= nil, "Aspect of the Hawk slot exists")
_G.C_UnitAuras.GetUnitAuras = function(unit, filter)
    if unit == "player" then
        return { { spellId = 13165, name = "Aspect of the Hawk", icon = "Interface\\Icons\\Hawk", duration = 0, expirationTime = 0, applications = 1, sourceUnit = "player", isHelpful = true } }
    end
    return {}
end
WA.Util.ResetAuraCache()
COMBAT = false
mod:UpdateAll()
Pump(0.1, 2)
ASSERT_T(hawkSlot.shown and hawkSlot._active == true, "aspect active out of combat")
ASSERT_T(mod.lastActiveAspect == "Aspect of the Hawk", "last active aspect remembered")
_G.C_UnitAuras.GetUnitAuras = function() return {} end
WA.Util.ResetAuraCache()
COMBAT = true
Pump(0.1, 2)
hawkSlot = findHawk()
ASSERT_T(hawkSlot and hawkSlot._active == true, "aspect stays lit in combat when aura data is hidden")
ASSERT_T(hawkSlot and hawkSlot._desat == false, "aspect is not greyed in combat")
local aspectTint = hawkSlot and hawkSlot.icon._vcolor
ASSERT_T(aspectTint and aspectTint[1] == 1 and aspectTint[2] == 1 and aspectTint[3] == 1, "aspect is not tinted in combat")
COMBAT = false
WA.Util.ResetAuraCache()
Pump(0.1, 2)
hawkSlot = findHawk()
ASSERT_T(hawkSlot and hawkSlot._active == false, "aspect clears when aura is gone out of combat")
_G.C_UnitAuras.GetUnitAuras = origAurasA
COMBAT = origCombatA
WA.Util.ResetAuraCache()
mod:UpdateAll()
Pump(0.1, 2)

-- Duplicate audit across all class packs and level 60 preview.
for tok, cd in pairs(WA.ClassData) do
    local function checkList(label, list)
        local names, ids, looks = {}, {}, {}
        for _, sl in ipairs(list or {}) do
            ASSERT_T(not names[sl.name], tok .. " " .. label .. " duplicate name " .. tostring(sl.name))
            names[sl.name] = true
            for _, id in ipairs(sl.spells or {}) do
                ASSERT_T(not ids[id], tok .. " " .. label .. " duplicate spell ID " .. tostring(id))
                ids[id] = true
            end
            for _, ln in ipairs(sl.lookup or {}) do
                local low = tostring(ln):lower()
                ASSERT_T(not looks[low], tok .. " " .. label .. " duplicate lookup " .. tostring(ln))
                looks[low] = true
            end
        end
    end
    checkList("main.bm", cd.main and cd.main.bm)
    checkList("main.survival", cd.main and cd.main.survival)
    checkList("cooldown", cd.cooldown)
end
mod:SetMaxPreview(true)
Pump(0.1, 2)
local previewNames, previewIds = {}, {}
for _, slot in ipairs(mod.mainNormal) do
    if slot.shown then
        ASSERT_T(not previewNames[slot.name], "preview has no duplicate name " .. tostring(slot.name))
        previewNames[slot.name] = true
        for _, id in ipairs(slot.spells or {}) do
            ASSERT_T(not previewIds[id], "preview has no duplicate spell ID " .. tostring(id))
            previewIds[id] = true
        end
    end
end
mod:SetMaxPreview(false)
Pump(0.1, 2)

-- Swing timer options, dual wield off-hand bar, wand style, queue and class helpers.
local R2 = WA.Runtime
local function fireSwing(dur, st)
    for _, fn in ipairs(R2.handlers) do fn("PLAYER_SWING", dur, st) end
end
local function clearSwing()
    for k in pairs(mod.swing.timers) do mod.swing.timers[k] = nil end
    mod.swing.queued = nil
    mod.swing.range = {}
end
clearSwing()
ASSERT_T(mod.swing.main.label == "MAIN" and mod.swing.off.label == "OFF" and mod.swing.ranged.label == "SHOT", "swing bar labels set")
local origMeleeGroup = WA.profile.groups.melee
mod:SetGroupEnabled("melee", false)
ASSERT_T(WA.profile.groups.melee == false, "melee group toggle off")
mod:SetGroupEnabled("melee", true)
ASSERT_T(WA.profile.groups.melee == true, "melee group toggle on")
ASSERT_T(mod.swing.off.frame:IsShown() == false, "off-hand bar hidden before dual wield swing")
fireSwing(1.8, 1)
mod:UpdateSwingBars()
Pump(0.1, 2)
ASSERT_T(mod.swing.off.frame:IsShown() == true, "off-hand bar shows on off-hand swing (dual wield)")
ASSERT_T(WA.Anchors.groups.melee.h == 34, "melee bounds grow for main and off-hand bars, got " .. tostring(WA.Anchors.groups.melee.h))
mod:SetSwingOpt("off", false)
Pump(0.1, 2)
ASSERT_T(mod.swing.off.frame:IsShown() == false, "off-hand bar option hides the off-hand bar")
mod:SetSwingOpt("off", true)
Pump(0.1, 2)
ASSERT_T(mod.swing.off.frame:IsShown() == true, "off-hand bar option shows it again")

-- Wand classes use the same ranged style hints.
local prevClassS = mod.classToken
mod.classToken = "MAGE"
mod:SetSwingStyle("move")
clearSwing()
local nowS = GetTime()
mod.swing.timers[2] = { start = nowS, dur = 3.0, ends = nowS + 2.5 }
mod:UpdateSwingBars()
ASSERT_T(mod.swing.ranged.tag._text == "MOVE", "wand ranged style shows MOVE, got " .. tostring(mod.swing.ranged.tag._text))
mod.swing.timers[2] = { start = nowS, dur = 3.0, ends = nowS + 0.3 }
mod:UpdateSwingBars()
ASSERT_T(mod.swing.ranged.tag._text == "STOP", "wand ranged style shows STOP in last 0.5 s, got " .. tostring(mod.swing.ranged.tag._text))
mod.classToken = prevClassS
mod:SetSwingStyle("basic")

-- Warrior Slam window and queued Heroic Strike color.
local prevTokenS = mod.classToken
mod.classToken = "WARRIOR"
clearSwing()
mod.swing.timers[0] = { start = nowS, dur = 2.4, ends = nowS + 0.05 }
mod:UpdateSwingBars()
ASSERT_T(mod.swing.main.zone:IsShown() == true, "Warrior Slam window zone shows")
ASSERT_T(mod.swing.main.tag._text == "SLAM", "Warrior Slam tag shows, got " .. tostring(mod.swing.main.tag._text))
mod.swing.timers[0] = { start = nowS, dur = 2.4, ends = nowS + 1.5 }
for _, fn in ipairs(R2.handlers) do fn("UNIT_SPELLCAST_SENT", "player", "target", "guid", 78) end
ASSERT_T(mod.swing.queued == "heroic", "Heroic Strike queue detected, got " .. tostring(mod.swing.queued))
mod:UpdateSwingBars()
ASSERT_T(mod.swing.main.tag._text == "HS", "queued Heroic Strike tag shows, got " .. tostring(mod.swing.main.tag._text))
for _, fn in ipairs(R2.handlers) do fn("UNIT_SPELLCAST_SUCCEEDED", "player", "target", 78) end
ASSERT_T(mod.swing.queued == nil, "queue clears when the queued cast succeeds")

-- Warrior Shield Block helper bar.
local origAurasS = _G.C_UnitAuras.GetUnitAuras
_G.C_UnitAuras.GetUnitAuras = function(unit, filter)
    if unit == "player" then
        return { { spellId = 2565, name = "Shield Block", icon = "Interface\\Icons\\ShieldBlock", duration = 10, expirationTime = nowS + 6, applications = 1, sourceUnit = "player", isHelpful = true } }
    end
    return {}
end
WA.Util.ResetAuraCache()
mod:UpdateSwingBars()
ASSERT_T(mod.swing.helper.bar:IsShown() == true, "Shield Block helper bar shows for Warrior")
ASSERT_T(mod.swing.helper.kind == "shield", "helper kind is shield")

-- Paladin: the old seal twist marker is gone from the swing timer.
mod.classToken = "PALADIN"
clearSwing()
mod.swing.timers[0] = { start = nowS, dur = 2.4, ends = nowS + 0.3 }
mod:UpdateSwingBars()
ASSERT_T(mod.swing.main.mark == nil, "paladin swing bar has no yellow twist marker texture")
ASSERT_T(mod.swing.main.tag._text == "MAIN" and mod.swing.main.tag._text ~= "TWIST", "paladin swing bar does not show a TWIST tag, got " .. tostring(mod.swing.main.tag._text))

-- Rogue Slice & Dice helper bar.
mod.classToken = "ROGUE"
_G.C_UnitAuras.GetUnitAuras = function(unit, filter)
    if unit == "player" then
        return { { spellId = 6774, name = "Slice and Dice", icon = "Interface\\Icons\\SliceDice", duration = 10, expirationTime = nowS + 5, applications = 1, sourceUnit = "player", isHelpful = true } }
    end
    return {}
end
WA.Util.ResetAuraCache()
mod:UpdateSwingBars()
ASSERT_T(mod.swing.helper.bar:IsShown() == true, "Slice and Dice helper bar shows for Rogue")
ASSERT_T(mod.swing.helper.kind == "slice", "helper kind is slice")
_G.C_UnitAuras.GetUnitAuras = origAurasS
WA.Util.ResetAuraCache()

-- Options scroll position stays put after a setting refresh.
WA.Options:Open("class-bars")
WA.Options.scroll:SetVerticalScroll(300)
WA.Options:RefreshPage()
ASSERT_T(WA.Options.scroll:GetVerticalScroll() == 300, "scroll stays at 300 after refresh, got " .. tostring(WA.Options.scroll:GetVerticalScroll()))
mod:SetSwingOpt("queue", mod:SwingOpt("queue"))
ASSERT_T(WA.Options.scroll:GetVerticalScroll() == 300, "scroll stays at 300 after changing a setting, got " .. tostring(WA.Options.scroll:GetVerticalScroll()))
WA.Options:ShowPage("overview")
ASSERT_T(WA.Options.scroll:GetVerticalScroll() == 0, "new page still starts at the top")
WA.Options:Close()

-- Druid forms: spec key stays bm, main bar filters by form live, including in combat.
local origUnitClassS = _G.UnitClass
local origSpecS = SPEC
local prevDataS = mod.data
_G.UnitClass = function() return "Druid", "DRUID" end
mod:TryEnable()
mod:SetMaxPreview(false)
mod:RebuildSpellBars()
SPEC = 1
mod:UpdateAll()
ASSERT_T(mod.classToken == "DRUID", "module switched to Druid for form test")
ASSERT_T(mod.specKey == "bm", "Druid never uses Hunter survival spec, got " .. tostring(mod.specKey))
local function findDruidMain(nm)
    for _, slot in ipairs(mod.mainNormal) do if slot.name == nm then return slot end end
end
local function findDruidAspect(nm)
    for _, slot in ipairs(mod.aspectSlots) do if slot.name == nm then return slot end end
end
_G.GetShapeshiftFormID = function() return 0 end
local origGetForm = _G.GetShapeshiftForm
_G.GetShapeshiftForm = function() return 0 end
WA.Util.ResetAuraCache()
mod:UpdateAll()
Pump(0.1, 2)
ASSERT_T(findDruidMain("Wrath") and findDruidMain("Wrath").shown == true, "caster form shows Wrath")
ASSERT_T(findDruidMain("Growl") and findDruidMain("Growl").shown == false, "caster form hides bear Growl")
ASSERT_T(findDruidMain("Shred") and findDruidMain("Shred").shown == false, "caster form hides cat Shred")
COMBAT = true
SPEC = 2
_G.GetShapeshiftFormID = function() return 5 end
FireEvent("UPDATE_SHAPESHIFT_FORM")
Pump(0.1, 3)
ASSERT_T(findDruidMain("Growl") and findDruidMain("Growl").shown == true, "bear form shows Growl in combat")
ASSERT_T(findDruidMain("Wrath") and findDruidMain("Wrath").shown == false, "bear form hides Wrath in combat")
_G.GetShapeshiftFormID = function() return 1 end
FireEvent("UPDATE_SHAPESHIFT_FORM")
Pump(0.1, 3)
ASSERT_T(findDruidMain("Shred") and findDruidMain("Shred").shown == true, "cat form shows Shred in combat")
ASSERT_T(findDruidMain("Growl") and findDruidMain("Growl").shown == false, "cat form hides Growl in combat")
ASSERT_T(findDruidAspect("Cat Form") and findDruidAspect("Cat Form")._active == true, "Cat Form slot glows while in cat form")
ASSERT_T(findDruidAspect("Bear Form") and findDruidAspect("Bear Form")._active == false, "Bear Form slot is off while in cat form")
COMBAT = false
SPEC = 1
_G.GetShapeshiftFormID = function() return 31 end
FireEvent("UPDATE_SHAPESHIFT_FORM")
Pump(0.1, 3)
ASSERT_T(findDruidMain("Wrath") and findDruidMain("Wrath").shown == true, "moonkin form shows caster spells")
ASSERT_T(findDruidAspect("Moonkin Form") and findDruidAspect("Moonkin Form")._active == true, "Moonkin Form slot glows in moonkin form")
_G.GetShapeshiftFormID = function() return 0 end
FireEvent("UPDATE_SHAPESHIFT_FORM")
Pump(0.1, 3)
ASSERT_T(findDruidMain("Shred") and findDruidMain("Shred").shown == false, "caster form hides Shred after shifting out")
_G.GetShapeshiftFormID = nil
_G.GetShapeshiftForm = origGetForm
_G.UnitClass = origUnitClassS
SPEC = origSpecS
mod:TryEnable()
mod:RebuildSpellBars()
Pump(0.1, 3)
ASSERT_T(mod.classToken == "HUNTER", "module restored to Hunter after Druid test")

-- Raid & Dungeon packs: secondary module, Barrow Deeps timers and alerts.
local raid = WA.Raid
ASSERT_T(raid ~= nil and raid.enabled == true, "raid module loaded and enabled")
ASSERT_T(WA.module and WA.module.id == "hunter", "raid module does not take over the class runtime")
ASSERT_T(WA.profile.raid ~= nil and WA.profile.raid.enabled ~= false, "raid profile defaults exist")
ASSERT_T(WA.profile.anchors.raidTimers ~= nil and WA.profile.anchors.raidAlerts ~= nil and WA.profile.anchors.raidPrewarns ~= nil, "raid anchor defaults exist")
ASSERT_T(WA.Anchors.groups.raidTimers ~= nil and WA.Anchors.groups.raidAlerts ~= nil and WA.Anchors.groups.raidPrewarns ~= nil, "raid anchor groups registered")
ASSERT_T(WA.profile.anchors.pullTimer ~= nil and WA.Anchors.groups.pullTimer ~= nil, "pull timer anchor exists")
local packByKey = {}
for _, p in ipairs(WA.RaidData.packs) do packByKey[p.key] = p end
ASSERT_T(#WA.RaidData.packs >= 38, "raid and dungeon packs exist, got " .. tostring(#WA.RaidData.packs))
ASSERT_T(packByKey.onyxia ~= nil and #packByKey.onyxia.encounters == 1, "Onyxia's Lair pack has 1 encounter")
local barrow = packByKey.barrow
ASSERT_T(barrow ~= nil and #barrow.encounters == 9, "Barrow Deeps pack has 9 encounters (8 bosses + optional Umbrinoth), got " .. tostring(barrow and #barrow.encounters))
;(function()local barrowEmpty = 0
for _, enc in ipairs(barrow and barrow.encounters or {}) do if #(enc.timers or {}) == 0 then barrowEmpty = barrowEmpty + 1 end end
ASSERT_T(barrowEmpty == 0, "every Barrow Deeps boss has at least one timer, empty=" .. tostring(barrowEmpty))
end)()
local hyjal = packByKey.hyjal
ASSERT_T(hyjal ~= nil and #hyjal.encounters == 13, "Hyjal Summit pack has 13 encounters, got " .. tostring(hyjal and #hyjal.encounters))
local dungeonPacks = 0
for _, p in ipairs(WA.RaidData.packs) do if p.key ~= "barrow" and p.key ~= "hyjal" and p.key ~= "onyxia" then dungeonPacks = dungeonPacks + 1 end end
ASSERT_T(dungeonPacks >= 35, "dungeon packs exist, got " .. tostring(dungeonPacks))
ASSERT_T(packByKey.hallofthanes ~= nil and #packByKey.hallofthanes.encounters >= 4, "Hall of Thanes dungeon pack exists")
local bossTimers, hyjalTimers, badIDs, scriptCount, prewarnCount = 0, 0, 0, 0, 0
for _, pack in ipairs(WA.RaidData.packs) do
    for _, enc in ipairs(pack.encounters) do
        for _, td in ipairs(enc.timers or {}) do
            if pack.key == "barrow" then bossTimers = bossTimers + 1 else hyjalTimers = hyjalTimers + 1 end
            for _, id in ipairs(td.ids or {}) do if type(id) ~= "number" or id <= 100 then badIDs = badIDs + 1 end end
            if td.script then scriptCount = scriptCount + 1 end
            if td.pw then prewarnCount = prewarnCount + 1 end
        end
    end
end
ASSERT_T(bossTimers >= 25, "Barrow Deeps has at least 25 tracked timers, got " .. tostring(bossTimers))
ASSERT_T(hyjalTimers >= 40, "Hyjal Summit has at least 40 tracked timers, got " .. tostring(hyjalTimers))
ASSERT_T(badIDs == 0, "no timer uses a dummy or zero spell ID, got " .. tostring(badIDs))
ASSERT_T(scriptCount >= 25, "Fojji script timelines were merged, got " .. tostring(scriptCount))
ASSERT_T(prewarnCount >= 20, "Fojji prewarn flags were merged, got " .. tostring(prewarnCount))
local amethraxBreaker = raid:FindEncounterByID(3484, nil).timers[3]
ASSERT_T(amethraxBreaker.key == "breaker" and amethraxBreaker.cd == 9.7 and amethraxBreaker.maxCount == 3, "Amethrax Crystal Breaker has 3 charges at 9.7 s")
ASSERT_T(raid:FindEncounterByID(3491, nil).key == "Chillhowl", "encounter ID lookup works")
local chillNames, chillDup = {}, false
for _, td in ipairs(raid:FindEncounterByID(3491, nil).timers) do
    if chillNames[td.name] or chillNames[td.key] then chillDup = true end
    chillNames[td.name], chillNames[td.key] = true, true
end
ASSERT_T(not chillDup and #(raid:FindEncounterByID(3491, nil).timers) == 8, "Chillhowl has 8 distinct timers and no duplicates")
ASSERT_T(raid:FindEncounterByID(3337, nil).key == "Bandalar", "Hyjal encounter ID lookup works")

-- ENCOUNTER_START starts timers; bars show and sort.
raid:SetTest(false)
for _, fn in ipairs(R2.handlers) do fn("ENCOUNTER_START", 3491, "Chillhowl") end
raid:Update()
ASSERT_T(raid.current and raid.current.key == "Chillhowl", "encounter start selects Chillhowl")
ASSERT_T(#raid.timers == 8, "Chillhowl starts 8 combined timers, got " .. tostring(#raid.timers))
local shownRaidBars = 0
for _, slot in ipairs(raid.timerSlots) do if slot.shown then shownRaidBars = shownRaidBars + 1 end end
ASSERT_T(shownRaidBars == 5, "raid timer bars fill the 5 visible slots, got " .. tostring(shownRaidBars))
ASSERT_T(raid.timerFrame:IsShown() == true, "raid timer frame shows")
ASSERT_T(WA.Anchors.groups.raidTimers.w == 300, "raid timers anchor has bar width, got " .. tostring(WA.Anchors.groups.raidTimers.w))
ASSERT_T(WA.Anchors.groups.raidTimers.frame:GetWidth() == 300 and WA.Anchors.groups.raidTimers.frame:GetHeight() == WA.Anchors.groups.raidTimers.h, "group frame matches anchor bounds so edit boxes stay centered")

-- Fojji icon fallback for timers without a spell ID.
local wildEnc = raid:FindEncounterByID(3349, nil)
local formDef
for _, td in ipairs(wildEnc.timers) do if td.key == "form" then formDef = td end end
ASSERT_T(formDef and #(formDef.ids or {}) == 0, "Wild King Form Change has no dummy spell IDs")
ASSERT_T(type(raid:TimerIcon(formDef)) == "string" and raid:TimerIcon({ ids = { 0, -1 } }) == raid.fallbackIcon, "icon falls back when IDs are missing or too small")

-- Prewarn line fires and shows in the same update.
local nowR = GetTime()
local rime
for _, d in ipairs(raid.timers) do if d.key == "rime" then rime = d end end
rime.phase, rime.nextAt, rime.count, rime.prewarnCount = "cd", nowR + 2.0, 0, nil
raid:Update()
ASSERT_T(raid.prewarnFrame:IsShown() == true and raid.prewarnCurrent ~= nil, "prewarn bar shows in the same update")
ASSERT_T(tostring(raid.prewarnText:GetText()):find("Rime Slam", 1, true) ~= nil and tostring(raid.prewarnTime:GetText()):find("in 2 s", 1, true) ~= nil, "prewarn bar shows ability name and countdown, got " .. tostring(raid.prewarnText:GetText()) .. " / " .. tostring(raid.prewarnTime:GetText()))
ASSERT_T(WA.Anchors.groups.raidPrewarns.w == 300 and WA.Anchors.groups.raidPrewarns.h == 32, "prewarn anchor matches raid timer bar size, got " .. tostring(WA.Anchors.groups.raidPrewarns.w) .. "x" .. tostring(WA.Anchors.groups.raidPrewarns.h))

-- Timer expiry queues an alert and the alert banner shows in the same update.
local squall = raid.timers[1]
for _, d in ipairs(raid.timers) do if d.key == "squall" then squall = d end end
squall.nextAt = nowR - 0.01
raid:Update()
ASSERT_T(raid.alertCurrent ~= nil and raid.alertCurrent.text:find("Frigid Squall", 1, true) ~= nil, "timer expiry shows the alert in the same update")
ASSERT_T(raid.alertFrame:IsShown() == true, "raid alert banner shows")
ASSERT_T(raid.alertText:GetText():find("Frigid Squall", 1, true) ~= nil, "alert text names Frigid Squall, got " .. tostring(raid.alertText:GetText()))
ASSERT_T(WA.Anchors.groups.raidAlerts.w == 440, "raid alerts anchor has banner width")
ASSERT_T(squall.phase == "cast" and squall.castEnds > nowR, "Frigid Squall enters its 10 s cast bar")

-- Timer reset on tracked spell success (Snowlder Toss).
local toss
for _, d in ipairs(raid.timers) do if d.key == "toss" then toss = d end end
toss.nextAt = nowR + 0.5
toss.phase = "cd"
for _, fn in ipairs(R2.handlers) do fn("UNIT_SPELLCAST_SUCCEEDED", "player", nil, 1302770) end
ASSERT_T(toss.nextAt > nowR + 15, "Snowlder Toss timer resets on its cast, got " .. tostring(toss.nextAt - nowR))

-- Boss switch turns that encounter's timers off.
raid:SetBossOn("Chillhowl", false)
ASSERT_T(#raid.timers == 0, "disabled boss starts no timers")
raid:SetBossOn("Chillhowl", true)
ASSERT_T(#raid.timers == 8, "enabled boss starts its timers again")

-- Zone detection, zone-name fallback and target detection start a boss pull without ENCOUNTER_START.
local origInstanceInfo = _G.GetInstanceInfo
local origUnitNameR = _G.UnitName
local origRealZone, origZoneText = _G.GetRealZoneText, _G.GetZoneText
_G.GetInstanceInfo = function() return "The Barrow Deeps", "raid", 14, "Normal", 10, 0, 0, 3052, 0 end
_G.UnitName = function(u) if u == "boss1" then return "Chillhowl" elseif u == "player" then return "Tester" end end
ASSERT_T(raid:CurrentPack() and raid:CurrentPack().key == "barrow", "zone detection finds Barrow Deeps")
raid:StopEncounter()
for _, fn in ipairs(R2.handlers) do fn("PLAYER_REGEN_DISABLED") end
raid:Update()
ASSERT_T(raid.current and raid.current.key == "Chillhowl", "boss unit name detects the encounter on pull")
for _, fn in ipairs(R2.handlers) do fn("PLAYER_REGEN_ENABLED") end
raid:Update()
ASSERT_T(raid.current == nil, "combat end clears the encounter")
-- Zone-name fallback when GetInstanceInfo map ID is missing or wrong.
_G.GetInstanceInfo = function() return "Hyjal Summit", "raid", 14, "Normal", 10, 0, 0, nil, 0 end
_G.GetRealZoneText = function() return "Hyjal Summit" end
_G.GetZoneText = function() return "Hyjal Summit" end
raid:StopEncounter()
ASSERT_T(raid:CurrentPack() and raid:CurrentPack().key == "hyjal", "zone-name fallback finds Hyjal Summit without map ID")
_G.GetInstanceInfo = function() return "Unknown Place", "party", 1, "Normal", 5, 0, 0, 9999, 0 end
_G.GetRealZoneText = function() return "The Barrow Deeps" end
_G.GetZoneText = function() return "The Barrow Deeps" end
ASSERT_T(raid:CurrentPack() and raid:CurrentPack().key == "barrow", "real zone text fallback finds Barrow Deeps with a wrong map ID")
_G.GetInstanceInfo = function() return "The Barrow Deeps", "raid", 14, "Normal", 10, 0, 0, 3052, 0 end
_G.GetRealZoneText = origRealZone
_G.GetZoneText = origZoneText

-- Hyjal Summit pack starts timers and cycles in test mode.
_G.GetInstanceInfo = origInstanceInfo
raid:StopEncounter()
for _, fn in ipairs(R2.handlers) do fn("ENCOUNTER_START", 3337, "Bandalar") end
raid:Update()
ASSERT_T(raid.current and raid.current.key == "Bandalar", "Hyjal encounter start selects Bandalar")
ASSERT_T(#raid.timers == 5, "Bandalar starts 5 combined timers, got " .. tostring(#raid.timers))
local nature
for _, d in ipairs(raid.timers) do if d.key == "nature" then nature = d end end
ASSERT_T(nature and nature.script and nature.script[1] == 20.6 and nature.nextAt > GetTime() + 19, "Fojji Force of Nature timeline starts at 20.6 s, got " .. tostring(nature and nature.nextAt - GetTime()))
raid:StopEncounter()

-- Special encounter mechanics: Amethrax, Sonya, Del'lynar and Khalith.
local function TimerOf(key) for _, d in ipairs(raid.timers) do if d.key == key then return d end end end
raid:StopEncounter(); raid:StartEncounter(raid:FindEncounterByID(3484, nil), 500, false)
ASSERT_T(TimerOf("breaker").phase == "done" and TimerOf("expel").phase == "done", "Amethrax waits for Attunement before Breaker and Expulsion")
raid:StepTimer(TimerOf("attune"), 531.2)
ASSERT_T(TimerOf("breaker").phase == "cd" and math.abs(TimerOf("breaker").nextAt - 540.9) < 0.01, "Attunement schedules Crystal Breaker at +9.7 s")
ASSERT_T(TimerOf("expel").phase == "cd" and math.abs(TimerOf("expel").nextAt - 561.5) < 0.01, "Attunement schedules Expulsion at +30.3 s")
raid:StepTimer(TimerOf("expel"), 561.5)
ASSERT_T(TimerOf("pulse").phase == "cd" and math.abs(TimerOf("pulse").nextAt - 571.2) < 0.01, "Expulsion restarts Geode Pulse at +9.7 s")

raid:StopEncounter(); raid:StartEncounter(raid:FindEncounterByID(3490, nil), 600, false)
local envDef = TimerOf("enveloping")
envDef.phase, envDef.nextAt = "cd", 615.7
raid:StepTimer(envDef, 615.7)
ASSERT_T(TimerOf("kick").phase == "done" and TimerOf("fan").phase == "done", "Enveloping Shadows pauses kick and knives")
ASSERT_T(TimerOf("barrage").phase == "cd" and math.abs(TimerOf("barrage").nextAt - (615.7 + 7.25)) < 0.01, "Enveloping Shadows starts Shadow Barrage at +7.25 s")
ASSERT_T(TimerOf("deepening").phase == "cd" and math.abs(TimerOf("deepening").nextAt - (615.7 + 3.6)) < 0.01, "Deepening Shadows starts at +3.6 s")
raid:OnTickSpecial(656.4)
ASSERT_T(TimerOf("kick").phase == "cd" and math.abs(TimerOf("kick").nextAt - 656.4) < 0.01, "Forceful Kick resumes after the dark phase")
raid:OnTickSpecial(661.8)
ASSERT_T(TimerOf("fan").phase == "cd" and math.abs(TimerOf("fan").nextAt - 661.8) < 0.01, "Fan of Knives resumes after the dark phase")

raid:StopEncounter(); raid:StartEncounter(raid:FindEncounterByID(3487, nil), 700, false)
local orb, cascade = TimerOf("orb"), TimerOf("cascade")
ASSERT_T(TimerOf("advance").phase == "done" and cascade.phase == "done", "Del'lynar waits for the orb pair before Advance and Cascade")
orb.nextAt = 720
raid:StepTimer(orb, 720)
ASSERT_T(orb.count == 1 and TimerOf("tempest").phase == "cd" and TimerOf("tempest").nextAt >= 726 and TimerOf("tempest").nextAt <= 728.5, "First orb schedules Tempest at +6 to +8.5 s")
raid:StepTimer(TimerOf("tempest"), 727)
ASSERT_T(raid.delTempestFlag == true, "Tempest sets the orb pair flag")
local orb2At = orb.nextAt or 741
raid:StepTimer(orb, orb2At)
local adv = TimerOf("advance")
ASSERT_T(orb.count == 2 and adv.phase == "cd" and math.abs(adv.nextAt - (orb2At + 12.2)) < 0.01, "Second orb follows a Tempest with Advance at +12.2 s")
local advAt = adv.nextAt
raid:StepTimer(adv, advAt)
ASSERT_T(orb.phase == "cd" and orb.nextAt >= advAt + 31.3 and orb.nextAt <= advAt + 33.9, "Advance schedules the next orb at +31.3 to +33.9 s")
ASSERT_T(cascade.phase == "cd" and math.abs(cascade.nextAt - (advAt + 17.9)) < 0.01, "Advance schedules Arcane Cascade at +17.9 s")
ASSERT_T(math.abs(TimerOf("advance").nextAt - (advAt + 52)) < 0.01, "Advance repeats after 52 s")

raid:StopEncounter(); raid:StartEncounter(raid:FindEncounterByID(3489, nil), 800, false)
ASSERT_T(TimerOf("gallows").phase == "done", "Khalith waits for Fixate before Coiled Gallows")
TimerOf("fixate").nextAt = 821
raid:StepTimer(TimerOf("fixate"), 821)
ASSERT_T(TimerOf("gallows").phase == "cd" and math.abs(TimerOf("gallows").nextAt - 841) < 0.01, "Fixate schedules Coiled Gallows 20 s later")
raid:StepTimer(TimerOf("gallows"), 841)
ASSERT_T(TimerOf("gallows").phase == "cast", "Coiled Gallows starts its cast")
for _, fn in ipairs(R2.handlers) do fn("UNIT_SPELLCAST_SUCCEEDED", "boss1", nil, 1308194) end
ASSERT_T(TimerOf("gallows").phase == "done", "Coiled Gallows clears on its spell success")
raid:StopEncounter()

-- triggerOn spell events fire a timer and alert in the same update.
raid:StartEncounter(raid:FindEncounterByID(3339, nil), GetTime(), false)
local boulder = TimerOf("boulder")
ASSERT_T(boulder.phase == "done", "Boulder Toss waits for its trigger spell")
for _, fn in ipairs(R2.handlers) do fn("UNIT_SPELLCAST_START", "boss1", "cast", 1291080) end
raid:Update()
ASSERT_T(raid.alertCurrent ~= nil and raid.alertCurrent.text:find("Boulder Toss", 1, true) ~= nil, "triggerOn spell fires its alert in the same update")
ASSERT_T(boulder.phase == "done", "one-shot triggerOn timer finishes after firing")
raid:StopEncounter()
_G.GetInstanceInfo = origInstanceInfo
_G.UnitName = origUnitNameR

-- Test mode works anywhere and cycles the selected pack.
_G.GetInstanceInfo = function() return "Stormwind City", "none", 0, nil, 0, 0, 0, 1519, 0 end
raid:SetTest(true, "barrow")
raid:Update()
ASSERT_T(raid:IsTest() == true and raid.testing == true and raid.current ~= nil, "raid test mode starts a sample encounter")
local testShown = 0
for _, slot in ipairs(raid.timerSlots) do if slot.shown then testShown = testShown + 1 end end
ASSERT_T(testShown >= 3, "test mode shows timer bars, got " .. tostring(testShown))
raid:SetTest(true, "hyjal")
raid:Update()
local hyjalCurrent = false
for _, enc in ipairs(hyjal.encounters) do if raid.current == enc then hyjalCurrent = true end end
ASSERT_T(hyjalCurrent and raid.testing == true, "per-pack test starts a Hyjal encounter")
raid:SetTimersOn(false)
raid:Update()
local hiddenTest = 0
for _, slot in ipairs(raid.timerSlots) do if slot.shown then hiddenTest = hiddenTest + 1 end end
ASSERT_T(hiddenTest == 0, "turning timers off hides raid timer bars")
raid:SetTimersOn(true)
raid:SetAlertsOn(false)
ASSERT_T(Prof ~= nil or WA.profile.raid.alerts == false, "alerts switch saves")
raid:SetAlertsOn(true)
raid:SetPrewarnsOn(false)
ASSERT_T(WA.profile.raid.prewarns == false, "prewarns switch saves")
raid:SetPrewarnsOn(true)
raid:SetTest(false)
raid:Update()
ASSERT_T(raid:IsTest() == false and raid.current == nil, "raid test mode stops")
raid.testKey, raid.testIndex = nil, 0
_G.GetInstanceInfo = origInstanceInfo
_G.UnitName = origUnitNameR

-- Audio assets and sound toggles.
local function HasSound(fragment)
    for _, s in ipairs(_G.MOCK_SOUNDS) do if tostring(s.path):find(fragment, 1, true) then return true end end
    return false
end
for setN = 1, 3 do
    for _, sndName in ipairs({ "Alert.ogg", "Warn.ogg", "Info.ogg", "Prewarn.ogg", "Berserk.ogg", "BerserkSoon.ogg", "PullStart.ogg" }) do
        ASSERT_T(assetExists("Interface\\AddOns\\WildAuras\\Sounds\\Set" .. setN .. "\\" .. sndName), "sound asset exists: set " .. setN .. " " .. sndName)
    end
    for n = 1, 5 do
        ASSERT_T(assetExists("Interface\\AddOns\\WildAuras\\Sounds\\Set" .. setN .. "\\Countdown\\" .. n .. ".ogg"), "countdown voice exists: set " .. setN .. " " .. n)
    end
end
ASSERT_T(raid:AudioSet() == 1, "audio set defaults to 1")
ASSERT_T(raid:SoundFilePath("Alert.ogg") == "Interface\\AddOns\\WildAuras\\Sounds\\Set1\\Alert.ogg", "audio set 1 path is used by default")
raid:SetAudioSet(2)
ASSERT_T(raid:AudioSet() == 2 and raid:SoundFilePath("Countdown\\3.ogg"):find("Set2\\Countdown\\3.ogg", 1, true), "audio set 2 selects its countdown voice")
_G.MOCK_SOUNDS = {}
raid:PlayRaidSound("danger")
ASSERT_T(HasSound("Set2\\Alert.ogg"), "audio set 2 plays its alert sound")
raid:SetAudioSet(3)
ASSERT_T(raid:AudioSet() == 3 and raid:SoundFilePath("Warn.ogg"):find("Set3\\Warn.ogg", 1, true), "audio set 3 selects its warning sound")
_G.MOCK_SOUNDS = {}
raid:PlayRaidSound("danger")
ASSERT_T(HasSound("Set3\\Alert.ogg"), "audio set 3 plays its alert sound")
raid:SetAudioSet(1)
_G.MOCK_SOUNDS = {}
raid:PlayRaidSound("danger")
ASSERT_T(HasSound("Set1\\Alert.ogg"), "audio set 1 plays its alert sound")
raid:SetSoundsOn(true)
_G.MOCK_SOUNDS = {}
raid:PlayRaidSound("danger")
ASSERT_T(HasSound("Alert.ogg"), "danger alert plays the alert sound")
raid:SetSoundsOn(false)
_G.MOCK_SOUNDS = {}
raid:PlayRaidSound("danger")
ASSERT_T(#_G.MOCK_SOUNDS == 0, "audio toggle off silences raid sounds")
raid:SetSoundsOn(true)
_G.MOCK_SOUNDS = {}
raid:StopEncounter(); raid:StartEncounter(raid:FindEncounterByID(3491, nil), GetTime(), false)
local rimeSnd
for _, d in ipairs(raid.timers) do if d.key == "rime" then rimeSnd = d end end
rimeSnd.phase, rimeSnd.nextAt, rimeSnd.count, rimeSnd.prewarnCount = "cd", GetTime() + 2.0, 0, nil
raid:Update()
ASSERT_T(HasSound("Prewarn.ogg"), "prewarn line plays the prewarn sound")
raid:StopEncounter(); raid:Update()

-- Onyxia's Lair pack, zone detection and start.
local onyxiaEnc = raid:FindEncounterByID(1084, nil)
ASSERT_T(onyxiaEnc ~= nil and onyxiaEnc.key == "Onyxia" and #onyxiaEnc.timers == 13, "Onyxia has 13 combined timers")
_G.GetInstanceInfo = function() return "Onyxia's Lair", "raid", 14, "Normal", 40, 0, 0, 249, 0 end
_G.GetRealZoneText = function() return "Onyxia's Lair" end
_G.GetZoneText = function() return "Onyxia's Lair" end
raid:StopEncounter()
ASSERT_T(raid:CurrentPack() and raid:CurrentPack().key == "onyxia", "zone detection finds Onyxia's Lair")
for _, fn in ipairs(R2.handlers) do fn("ENCOUNTER_START", 1084, "Onyxia") end
raid:Update()
ASSERT_T(raid.current and raid.current.key == "Onyxia", "encounter start selects Onyxia")
local onyxiaBars = 0
for _, slot in ipairs(raid.timerSlots) do if slot.shown then onyxiaBars = onyxiaBars + 1 end end
ASSERT_T(onyxiaBars == 4, "Onyxia shows Flame Breath, Wing Buffet and the new timed ability bars, got " .. tostring(onyxiaBars))
ASSERT_T(raid.alertCurrent == nil and WA.BossInfo.tipActive == true and WA.BossInfo.tipEnc == raid.current, "boss pull shows the tip in the boss tip panel, not a Tip alert")
WA.BossInfo:Update(GetTime())
ASSERT_T(WA.BossInfo.tipFrame:IsShown() == true and WA.BossInfo.tipFrame.text:GetText():find("tail", 1, true) ~= nil, "boss tip panel shows the Onyxia tip")
raid:StopEncounter(); raid:Update()

-- Dungeon packs: zone detection, pull tip, cast alerts and dynamic spell names.
local hall = packByKey.hallofthanes
local faldrim = raid:FindEncounterByID(nil, "Faldrim Anvilmar")
ASSERT_T(faldrim ~= nil and #faldrim.timers == 2, "Faldrim Anvilmar has 2 journal cast alerts")
_G.GetInstanceInfo = function() return "Hall of Thanes", "party", 1, "Normal", 5, 0, 0, 3065, 0 end
_G.GetRealZoneText = function() return "Hall of Thanes" end
_G.GetZoneText = function() return "Hall of Thanes" end
raid:StopEncounter()
ASSERT_T(raid:CurrentPack() and raid:CurrentPack().key == "hallofthanes", "zone detection finds Hall of Thanes")
raid:StartEncounter(faldrim, GetTime(), false)
raid:Update()
ASSERT_T(raid.alertCurrent == nil and WA.BossInfo.tipActive == true and WA.BossInfo.tipEnc == faldrim, "dungeon pull uses the boss tip panel instead of a Tip alert")
WA.BossInfo:Update(GetTime())
ASSERT_T(WA.BossInfo.tipFrame:IsShown() == true and WA.BossInfo.tipFrame.text:GetText():find("Clear a gap", 1, true) ~= nil, "boss tip panel shows the dungeon pull tip")
WA.BossInfo:HideTipPanel()
raid.alertQueue = {}
for _, fn in ipairs(R2.handlers) do fn("UNIT_SPELLCAST_START", "boss1", "cast", 26048) end
raid:Update()
ASSERT_T(raid.alertCurrent ~= nil and tostring(raid.alertCurrent.text):find("Spell 26048", 1, true) ~= nil, "dungeon cast alert uses the spell name, got " .. tostring(raid.alertCurrent and raid.alertCurrent.text))
local castSlot
for _, slot in ipairs(raid.timerSlots) do if slot.shown and slot.name:GetText() == "Spell 26048" then castSlot = slot end end
ASSERT_T(castSlot ~= nil and castSlot.bar ~= nil and castSlot.accent ~= nil, "dungeon cast bar shows the spell name and polished parts")
raid:StopEncounter(); raid:Update()
raid:SetTest(true, "hallofthanes")
raid:Update()
local hallBars = 0
for _, slot in ipairs(raid.timerSlots) do if slot.shown then hallBars = hallBars + 1 end end
ASSERT_T(hallBars >= 2, "dungeon test mode previews trigger-on timers, got " .. tostring(hallBars))
raid:SetTest(false)
raid.testKey, raid.testIndex = nil, 0
raid:Update()
;(function()-- Dungeon packs and wings: every boss has abilities and wings load by boss name.
local dunBad = 0
for _, p in ipairs(WA.RaidData.packs) do
    if p.map and p.zone then
        if #(p.encounters or {}) == 0 then dunBad = dunBad + 1 end
        for _, enc in ipairs(p.encounters or {}) do
            if enc.name == nil or #(enc.timers or {}) == 0 then dunBad = dunBad + 1 end
        end
    end
end
ASSERT_T(dunBad == 0, "every dungeon pack has a zone, map and bosses with abilities, bad=" .. tostring(dunBad))
local totalDungeonTimers, dupBoss, sneed = 0, 0, nil
for _, p in ipairs(WA.RaidData.packs) do
    if p.map and p.zone and p.key ~= "barrow" and p.key ~= "hyjal" and p.key ~= "onyxia" then
        for _, enc in ipairs(p.encounters or {}) do
            local seen = {}
            for _, td in ipairs(enc.timers or {}) do
                totalDungeonTimers = totalDungeonTimers + 1
                for _, id in ipairs(td.ids or {}) do
                    if seen[id] then dupBoss = dupBoss + 1 end
                    seen[id] = true
                end
            end
            if enc.name == "Sneed's Shredder" then sneed = enc end
        end
    end
end
ASSERT_T(totalDungeonTimers >= 900, "dungeon bosses have extra reference abilities, timers=" .. tostring(totalDungeonTimers))
ASSERT_T(dupBoss == 0, "no dungeon boss repeats a spell ID, dup=" .. tostring(dupBoss))
ASSERT_T(sneed ~= nil and #sneed.timers == 3, "Sneed's Shredder has the extra reference abilities")
local origMockNames = _G.MOCK_UNIT_NAMES
local function setWing(instName, mapID, bossName)
    _G.GetInstanceInfo = function() return instName, "party", 1, "Normal", 5, 0, 0, mapID, 0 end
    _G.GetRealZoneText = function() return instName end
    _G.GetZoneText = function() return instName end
    _G.MOCK_UNIT_NAMES = { boss1 = bossName }
    raid:StopEncounter()
end
local wings = {
    { "Scarlet Monastery", 189, "Interrogator Vishas", "sm_graveyard" },
    { "Scarlet Monastery", 189, "Houndmaster Loksey", "sm_library" },
    { "Scarlet Monastery", 189, "Herod", "sm_armory" },
    { "Scarlet Monastery", 189, "High Inquisitor Whitemane", "sm_cathedral" },
    { "Dire Maul", 429, "Lethtendris", "dm_east" },
    { "Dire Maul", 429, "Guard Mol'dar", "dm_north" },
    { "Dire Maul", 429, "Tendris Warpwood", "dm_west" },
    { "Stratholme", 329, "Hearthsinger Forresten", "strat_live" },
    { "Stratholme", 329, "Baron Rivendare", "strat_undead" },
    { "Blackrock Spire", 229, "Highlord Omokk", "lbrs" },
    { "Blackrock Spire", 229, "Pyroguard Emberseer", "ubrs" },
}
for _, w in ipairs(wings) do
    setWing(w[1], w[2], w[3])
    local enc, pack = raid:DetectEncounter()
    ASSERT_T(pack and pack.key == w[4], "wing " .. w[4] .. " detected by boss " .. w[3] .. ", got " .. tostring(pack and pack.key))
    local cur = raid:CurrentPack()
    ASSERT_T(cur and cur.key == w[4], "CurrentPack selects wing " .. w[4] .. ", got " .. tostring(cur and cur.key))
end
setWing("Scarlet Monastery", 189, nil)
ASSERT_T(raid:CurrentPack() == nil, "shared-map wing stays unselected until a boss is visible")
_G.GetInstanceInfo = function() return "Tirisfal Glades", "none", 0, nil, 0, 0, 0, 0, 0 end
_G.GetRealZoneText = function() return "Tirisfal Glades" end
_G.GetZoneText = function() return "Tirisfal Glades" end
_G.MOCK_UNIT_NAMES = nil
ASSERT_T(raid:CurrentPack() == nil, "open world does not load a dungeon pack")
-- World boss hook: an entry in RaidData.worldBosses loads outside an instance.
_G.GetInstanceInfo = function() return "Azshara", "none", 0, nil, 0, 0, 0, 0, 0 end
_G.GetRealZoneText = function() return "Azshara" end
_G.GetZoneText = function() return "Azshara" end
local fakeWorld = { world = true, key = "azuregos", name = "Azuregos", zone = 16, map = 16, aliases = { "Azuregos" },
    encounters = { { key = "Azuregos", name = "Azuregos", npc = 6109, aliases = { "Azuregos" }, timers = { { key = "frost", name = "Frost Breath", ids = { 21099 }, noAuto = true, kind = "warn" } } } } }
table.insert(WA.RaidData.worldBosses, fakeWorld)
_G.MOCK_UNIT_NAMES = { target = "Azuregos" }
local wenc, wpack = raid:DetectEncounter()
ASSERT_T(wenc ~= nil and wpack ~= nil and wpack.key == "azuregos", "world boss hook detects a world boss outside an instance")
ASSERT_T(raid:CurrentPack() and raid:CurrentPack().key == "azuregos", "world boss hook selects the world boss pack")
table.remove(WA.RaidData.worldBosses)
_G.MOCK_UNIT_NAMES = origMockNames
_G.GetInstanceInfo = origInstanceInfo
_G.GetRealZoneText = origRealZone
_G.GetZoneText = origZoneText

end)()-- Pull timer: shared game countdown, incoming events, cancel and sounds.
local pull = WA.PullTimer
ASSERT_T(pull ~= nil and pull.enabled == true, "pull timer module enabled")
_G.MOCK_COUNTDOWN = nil
_G.MOCK_SOUNDS = {}
SlashCmdList["WILDAURAS"]("pull 10")
pull:Update(GetTime())
ASSERT_T(_G.MOCK_COUNTDOWN == 10, "pull command sends the game countdown, got " .. tostring(_G.MOCK_COUNTDOWN))
ASSERT_T(pull.active == true and pull.frame:IsShown() == true, "pull timer frame shows")
ASSERT_T(pull.time:GetText() == "10", "pull timer shows 10 seconds, got " .. tostring(pull.time:GetText()))
ASSERT_T(HasSound("PullStart.ogg"), "pull timer plays its start sound")
ASSERT_T(WA.Anchors.groups.pullTimer.w == 300, "pull timer anchor has its width")
pull:Cancel()
_G.MOCK_SOUNDS = {}
pull:Request(5)
ASSERT_T(HasSound("Countdown\\5.ogg"), "5 second pull speaks the number 5")
pull:Update(GetTime() + 1.05)
ASSERT_T(HasSound("Countdown\\4.ogg"), "pull timer speaks the number 4 after one second")
pull:Update(GetTime() + 2.05)
ASSERT_T(HasSound("Countdown\\3.ogg"), "pull timer speaks the number 3 after two seconds")
pull:Cancel()
pull.endsAt = GetTime() + 0.5
_G.MOCK_SOUNDS = {}
pull:Update(GetTime() + 0.6)
ASSERT_T(pull.active == false and pull.frame:IsShown() == false, "pull timer hides at zero")
ASSERT_T(not HasSound("PullEnd.ogg"), "pull timer plays no loud end alarm")
for _, fn in ipairs(R2.handlers) do fn("START_PLAYER_COUNTDOWN", "guid-1", 7) end
pull:Update(GetTime())
ASSERT_T(pull.active == true and pull.time:GetText() == "7", "incoming game countdown starts the pull timer")
for _, fn in ipairs(R2.handlers) do fn("CANCEL_PLAYER_COUNTDOWN", "guid-1") end
ASSERT_T(pull.active == false and pull.frame:IsShown() == false, "incoming countdown cancel stops the pull timer")
_G.MOCK_COUNTDOWN = nil
SlashCmdList["WILDAURASPULL"]("25")
ASSERT_T(_G.MOCK_COUNTDOWN == 25 and pull.active == true, "/pull 25 sends the game countdown")
pull:Cancel()
_G.MOCK_COUNTDOWN = nil
SlashCmdList["WILDAURASRPULL"]()
ASSERT_T(_G.MOCK_COUNTDOWN == 30 and pull.active == true, "/rpull sends a 30 second countdown")
pull:Cancel()
pull:Update(GetTime())
ASSERT_T(pull.active == false, "pull timer cancel clears state")

-- Raid Tools: toolbar, markers, ready check, break timer, notes, assignments,
-- invites, consumables and the pack extras.
local rt = WA.RaidTools
ASSERT_T(rt ~= nil and rt.enabled == true, "Raid Tools module enabled")
ASSERT_T(rt.bar ~= nil and _G.MOCK_PREFIX == "WildAuras", "Raid Tools bar built and addon prefix registered")
ASSERT_T(WA.Anchors.groups.raidTools ~= nil and WA.Anchors.groups.raidTools.w == 56, "Raid Tools button anchor registered")
ASSERT_T(rt.logoBtn ~= nil and rt.markerTab ~= nil, "raid tool button and marker tab built")
rt:ToggleMenu()
ASSERT_T(rt:IsMenuOpen() == true and rt.menu:IsShown() == true, "raid tool button opens its menu")
rt:RefreshMenu()
ASSERT_T(rt.menuRows[1] and rt.menuRows[1].label:GetText() == "Ready check", "menu starts with Ready check")
rt.menuPage = "pull"
rt:RefreshMenu()
ASSERT_T(rt.menuRows[1].label:GetText() == "Pull timer" and rt.menuRows[2].label:GetText() == "5 seconds" and rt.menuRows[4].label:GetText() == "10 seconds", "pull submenu lists pull choices")
rt.menuPage = "break"
rt:RefreshMenu()
ASSERT_T(rt.menuRows[1].label:GetText() == "Break timer" and rt.menuRows[2].label:GetText() == "3 minutes", "break submenu lists break choices")
rt.menuPage = nil
rt:CloseMenu()
ASSERT_T(rt:IsMenuOpen() == false, "menu closes")
_G.IsRaidMarkerActive = function(world) return world == 5 end
_G.GetRaidTargetIndex = function() return 1 end
rt:ToggleMarkers()
ASSERT_T(rt.markPanel ~= nil and rt.markersOpen == true and rt.markPanel:IsShown() == true, "marker tab opens the marker panel")
local wm1, tm1 = rt.worldMarks and rt.worldMarks[1], rt.targetMarks and rt.targetMarks[1]
ASSERT_T(wm1 and wm1:GetAttribute("type") == "worldmarker" and wm1:GetAttribute("marker") == 5 and wm1:GetAttribute("*action1") == "set", "world marker cell 1 places world marker 5")
ASSERT_T(wm1 and wm1:GetAttribute("*action2") == "clear", "world marker cell right-click clears the marker")
ASSERT_T(tm1 and tm1:GetAttribute("*type1") == "macro" and tm1:GetAttribute("*macrotext1") == "/targetmarker 1", "target marker cell 1 runs the target marker command")
ASSERT_T(rt.worldClear:GetAttribute("*macrotext1") == "/clearworldmarker 0" and rt.targetClear:GetAttribute("*macrotext1") == "/targetmarker 0", "marker panel clear buttons clear world and target markers")
rt:RefreshMarkers()
ASSERT_T(wm1.active:GetAlpha() == 1 and tm1.active:GetAlpha() == 1, "active world and target markers light up in the panel")
rt:ToggleMarkers()
ASSERT_T(rt.markersOpen == false and rt.markPanel:IsShown() == false, "marker tab closes the marker panel")

-- Ready check flow.
_G.MOCK_IN_GROUP = true
_G.MOCK_IN_RAID = false
_G.MOCK_IS_LEADER = true
_G.MOCK_GROUP_SIZE = 2
_G.MOCK_UNIT_NAMES = { player = "Tester", party1 = "Bob" }
_G.MOCK_RC_STATUS = nil
_G.MOCK_READYCHECK = 0
_G.MOCK_CONFIRMED = nil
rt:StartReadyCheck()
ASSERT_T(_G.MOCK_READYCHECK == 1, "ready check button asks the game to start a ready check")
for _, fn in ipairs(R2.handlers) do fn("READY_CHECK") end
rt:Update(GetTime())
ASSERT_T(rt.rcActive == true and rt.readyFrame:IsShown() == true, "incoming ready check shows the ready panel")
rt:ConfirmReady(true)
ASSERT_T(_G.MOCK_CONFIRMED == true and rt.readyYes:IsShown() == false, "ready answer calls the game and hides the buttons")
_G.MOCK_RC_STATUS = { player = "ready", party1 = "notready" }
for _, fn in ipairs(R2.handlers) do fn("READY_CHECK_FINISHED") end
ASSERT_T(rt.rcSummary and rt.rcSummary.ready == 1 and rt.rcSummary.notReady == 1 and rt.rcSummary.notNames[1] == "Bob", "ready check summary lists ready and not-ready players")
ASSERT_T(rt.readyStatus:GetText() == "1 of 2 ready", "ready panel shows the ready count")
rt:Update(GetTime() + 10)
ASSERT_T(rt.readyFrame:IsShown() == false, "ready check panel hides after its result timer")

-- Break timer and sync.
rt:StartBreak(300)
rt:Update(GetTime() + 1)
ASSERT_T(rt.breakEnds ~= nil and rt.breakFrame:IsShown() == true and rt.breakTime:GetText() == "4:59", "break timer shows a 5 minute countdown")
local brkSent = false
for _, m in ipairs(_G.MOCK_ADDON_MSGS or {}) do if m.text:find("RT|BRK|", 1, true) then brkSent = true end end
ASSERT_T(brkSent, "break timer broadcasts to the group")
rt:Update(GetTime() + 303)
ASSERT_T(rt.breakEnds == nil and rt.breakFrame:IsShown() == false, "break timer ends and hides")
_G.MOCK_ADDON_MSGS = {}
SlashCmdList["WILDAURASBREAK"]("5")
rt:Update(GetTime() + 1)
ASSERT_T(rt.breakEnds ~= nil and rt.breakTime:GetText() == "4:59", "/wbreak 5 starts a 5 minute break")
rt:CancelBreak(false)
ASSERT_T(rt.breakEnds == nil, "cancelling the break clears it")
for _, fn in ipairs(R2.handlers) do fn("CHAT_MSG_ADDON", "WildAuras", "RT|BRK|1|1|120", "PARTY", "Bob") end
rt:Update(GetTime() + 1)
ASSERT_T(rt.breakEnds ~= nil and rt.breakTime:GetText() == "1:59", "incoming break message starts the break timer")
for _, fn in ipairs(R2.handlers) do fn("CHAT_MSG_ADDON", "WildAuras", "RT|BRKC|1|1|1", "PARTY", "Bob") end
ASSERT_T(rt.breakEnds == nil, "incoming break cancel stops the break timer")

-- Shared note and assignments.
WA.profile.raidTools.note = "Heroism on pull. Stack left."
rt:BroadcastNote()
ASSERT_T(rt.noteFrame:IsShown() == true and rt.noteLabel:GetText():find("Heroism", 1, true) ~= nil, "note panel shows the saved note")
local noteSent = false
for _, m in ipairs(_G.MOCK_ADDON_MSGS or {}) do if m.text:find("RT|NOTE|", 1, true) then noteSent = true end end
ASSERT_T(noteSent, "note broadcast sends an addon message")
rt.noteText = ""
rt:RefreshAssign(); rt:ShowNote()
for _, fn in ipairs(R2.handlers) do fn("CHAT_MSG_ADDON", "WildAuras", "RT|NOTE|1|1|Stack right for orb.", "RAID", "Bob") end
ASSERT_T(rt.noteText == "Stack right for orb." and rt.noteLabel:GetText() == "Stack right for orb." and rt.noteFrame:IsShown() == true, "incoming note updates the note panel")
for _, fn in ipairs(R2.handlers) do fn("CHAT_MSG_ADDON", "WildAuras", "RT|ASG|1|1|Tester\tKick adds\t1\nBob\tSoak orb\t2", "RAID", "Bob") end
ASSERT_T(rt.assignFrame:IsShown() == true and rt.assignText:GetText():find("Kick adds", 1, true) ~= nil and not rt.assignText:GetText():find("Soak orb", 1, true), "incoming assignment shows only the player's own task")
WA.profile.raidTools.assigns = { { name = "Tester", text = "Kick adds", kind = 1 }, { name = "Bob", text = "Soak orb", kind = 2 } }
rt.remoteAssigns = nil
_G.MOCK_ADDON_MSGS = {}
rt:BroadcastAssigns()
ASSERT_T(rt.assignText:GetText():find("Soak orb", 1, true) ~= nil, "leader sees all assignments")
local asgSent = false
for _, m in ipairs(_G.MOCK_ADDON_MSGS or {}) do if m.text:find("RT|ASG|", 1, true) then asgSent = true end end
ASSERT_T(asgSent, "assignment broadcast sends an addon message")

-- Invites and consumables.
WA.profile.raidTools.invites = { "Alice", "Bob" }
_G.MOCK_INVITES = {}
rt:InviteAll()
ASSERT_T(#(_G.MOCK_INVITES or {}) == 2, "invite all invites every saved name")
WA.profile.raidTools.consumables = { { id = 13512, need = 2 }, { id = 20001, need = 1 } }
_G.MOCK_ITEM_COUNTS[13512] = 2
_G.MOCK_ITEM_COUNTS[20001] = 0
ASSERT_T(rt:ItemCount(13512) == 2 and rt:ItemCount(20001) == 0, "consumable counts read the bag counts")
ASSERT_T(rt:ItemName(13512) == "Item 13512", "consumable list shows item names")
rt:PrintConsumables()

-- Slash commands.
_G.MOCK_ADDON_MSGS = {}
SlashCmdList["WILDAURAS"]("rt status")
SlashCmdList["WILDAURAS"]("rt note Stack left on pull.")
ASSERT_T(WA.profile.raidTools.note == "Stack left on pull.", "/wa rt note sets the raid note")
SlashCmdList["WILDAURAS"]("rt off")
ASSERT_T(WA.profile.raidTools.enabled == false, "/wa rt off turns Raid Tools off")
SlashCmdList["WILDAURAS"]("rt on")
ASSERT_T(WA.profile.raidTools.enabled == true, "/wa rt on turns Raid Tools on")

;(function()-- Raid Tools extras: cooldown tracker, kick rotation, requests and taunt alerts.
_G.MOCK_ADDON_MSGS = {}
SlashCmdList["WILDAURAS"]("rt cd 29166")
ASSERT_T(rt.cooldowns and rt.cooldowns["29166"] ~= nil, "/wa rt cd announces Innervate and tracks it")
local cdMsg
for _, m in ipairs(_G.MOCK_ADDON_MSGS) do if m.text:find("|CD|", 1, true) and m.text:find("29166", 1, true) then cdMsg = m end end
ASSERT_T(cdMsg ~= nil, "cooldown announcement is sent to the group")
rt:UpdateCooldowns(GetTime())
ASSERT_T(rt.cdFrame:IsShown() and rt.cooldowns["29166"].endsAt > GetTime() + 300, "cooldown tracker shows the announced cooldown")
rt:OnAddonMessage("WildAuras", "RT|CD|1|1|10060|180|Power Infusion", "RAID", "Healer")
ASSERT_T(rt.cooldowns["10060"] ~= nil, "cooldown tracker receives a group cooldown")
rt:UpdateCooldowns(GetTime())
ASSERT_T(tostring(rt.cdRows[1]:GetText()):find("Power Infusion", 1, true) ~= nil, "cooldown tracker lists received cooldowns, got " .. tostring(rt.cdRows[1]:GetText()))
SlashCmdList["WILDAURAS"]("rt kick Alice Bob")
ASSERT_T(rt:KickState() == "Alice" and WA.profile.raidTools.kickIndex == 1, "/wa rt kick sets the kick rotation")
rt:UpdateKick()
ASSERT_T(rt.kickFrame:IsShown() and tostring(rt.kickText:GetText()):find("Alice", 1, true) ~= nil, "kick rotation frame shows the first kicker")
SlashCmdList["WILDAURAS"]("rt kicknext")
ASSERT_T(rt:KickState() == "Bob" and tostring(rt.kickText:GetText()):find("2/2", 1, true) ~= nil, "kick rotation advances to the next player")
_G.MOCK_ADDON_MSGS = {}
SlashCmdList["WILDAURAS"]("rt req innervate")
ASSERT_T(rt.reqFrame:IsShown() and tostring(rt.reqText:GetText()):find("Innervate", 1, true) ~= nil, "request shows in the banner")
local reqMsg
for _, m in ipairs(_G.MOCK_ADDON_MSGS) do if m.text:find("|REQ|", 1, true) and m.text:find("innervate", 1, true) then reqMsg = m end end
ASSERT_T(reqMsg ~= nil, "request is sent to the group")
rt:OnAddonMessage("WildAuras", "RT|REQ|1|1|pi", "RAID", "Healer")
ASSERT_T(tostring(rt.reqText:GetText()):find("Power Infusion", 1, true) ~= nil, "Power Infusion request appears in the banner, got " .. tostring(rt.reqText:GetText()))
local origMockNamesT = _G.MOCK_UNIT_NAMES
_G.MOCK_UNIT_NAMES = { party1 = "Healer", party1target = "Boss" }
rt:OnEvent("UNIT_SPELLCAST_SUCCEEDED", "party1", nil, 355)
ASSERT_T(tostring(rt.reqText:GetText()):find("used Taunt on Boss", 1, true) ~= nil, "taunt alert names the taunter and target, got " .. tostring(rt.reqText:GetText()))
_G.MOCK_UNIT_NAMES = origMockNamesT
-- Raid Tools menu buttons for cooldowns, kick rotation, requests and taunt test.
rt:SetKickRotation("Alice Bob")
rt:OpenMenu(); rt:RefreshMenu()
local function findMenuRow(label)
    for i, row in ipairs(rt.menuRows) do
        if row:IsShown() and row.label:GetText() == label then return row, i end
    end
end
ASSERT_T(findMenuRow("Announce cooldown") ~= nil, "menu has an Announce cooldown button")
ASSERT_T(findMenuRow("Kick rotation") ~= nil, "menu has a Kick rotation button")
ASSERT_T(findMenuRow("Ask for Innervate") ~= nil and findMenuRow("Ask for Power Infusion") ~= nil, "menu has Innervate and Power Infusion request buttons")
local tauntRow = findMenuRow("Test taunt alert")
ASSERT_T(tauntRow ~= nil, "menu has a Test taunt alert button")
tauntRow._onClick()
ASSERT_T(tostring(rt.reqText:GetText()):find("Test used Taunt on Dummy", 1, true) ~= nil, "Test taunt alert shows the sample banner")
rt.menuPage = "cooldown"; rt:RefreshMenu()
ASSERT_T(rt.menuRows[1].label:GetText() == "Announce cooldown", "cooldown submenu has a back row")
local cdRow = findMenuRow("Bestial Wrath")
ASSERT_T(cdRow ~= nil and findMenuRow("Rapid Fire") ~= nil, "cooldown submenu lists Hunter cooldown buttons")
ASSERT_T(findMenuRow("Innervate") == nil, "cooldown submenu hides other class cooldowns")
rt.cooldowns = {}
cdRow._onClick()
ASSERT_T(rt.cooldowns["19574"] ~= nil, "cooldown menu button announces the spell")
rt.menuPage = "kick"; rt:RefreshMenu()
ASSERT_T(rt.menuRows[1].label:GetText() == "Kick rotation" and findMenuRow("Next kicker") ~= nil, "kick submenu lists rotation buttons")
findMenuRow("Next kicker")._onClick()
ASSERT_T(rt:KickState() == "Bob", "Next kicker button advances the rotation")
rt.menuPage = "kick"; rt:RefreshMenu()
findMenuRow("Reset to first")._onClick()
ASSERT_T(rt:KickState() == "Alice", "Reset to first button resets the rotation")
rt.menuPage = "kick"; rt:RefreshMenu()
findMenuRow("Clear rotation")._onClick()
ASSERT_T(#(WA.profile.raidTools.kickOrder or {}) == 0, "Clear rotation button clears the rotation")
SlashCmdList["WILDAURAS"]("rt taunttest")
ASSERT_T(tostring(rt.reqText:GetText()):find("Test used Taunt on Dummy", 1, true) ~= nil, "/wa rt taunttest shows the sample taunt alert")
end)()

;(function()-- Class extras: seals, imbues, poisons, totem buffs and spec-aware stance slots.
_G.MOCK_UNIT_NAMES = { player = "Tester" }
_G.UnitClass = function() return "Hunter", "HUNTER" end
mod:SetMaxPreview(false)
mod.classToken = "PALADIN"
local defs = mod:BaseDefs("aspects")
local names = {}
for _, d in ipairs(defs) do names[d.name] = d end
ASSERT_T(names["Seal of Righteousness"] ~= nil and names["Seal of Wisdom"] ~= nil and names["Seal of Command"] ~= nil, "Paladin stance bar includes seals")
ASSERT_T(mod:GroupLabel("aspects") == "Auras, Seals & Blessings Bar", "Paladin stance bar label mentions seals and blessings")
mod.classToken = "SHAMAN"
defs = mod:BaseDefs("aspects"); names = {}
for _, d in ipairs(defs) do names[d.name] = d end
ASSERT_T(names["Windfury Weapon"] ~= nil and names["Flametongue Weapon"] ~= nil and names["Rockbiter Weapon"] ~= nil and names["Frostbrand Weapon"] ~= nil, "Shaman stance bar includes weapon imbues")
local shamTotem = false
for _, cat in ipairs((WA.ClassData.SHAMAN or {}).buffs or {}) do
    if cat.key == "class" then
        for _, id in ipairs(cat.ids or {}) do if id == 5672 or id == 5677 or id == 8836 or id == 8076 then shamTotem = true end end
    end
end
ASSERT_T(shamTotem, "Shaman class buffs include active totem effects")
mod.classToken = "ROGUE"
defs = mod:BaseDefs("aspects"); names = {}
for _, d in ipairs(defs) do names[d.name] = d end
ASSERT_T(names["Deadly Poison"] ~= nil and names["Wound Poison"] ~= nil and names["Crippling Poison"] ~= nil and names["Instant Poison"] ~= nil, "Rogue stance bar includes poisons")
mod.classToken = "PRIEST"
local savedSpec = SPEC
SPEC = 3
mod:RebuildSpellBars()
mod:UpdateAll()
local function priestSlot(nm)
    for _, s in ipairs(mod.aspectSlots) do if s.name == nm then return s end end
end
ASSERT_T(priestSlot("Shadowform") ~= nil and priestSlot("Shadowform").shown == true, "Shadowform shows in Shadow spec")
SPEC = 2
mod:UpdateAll()
ASSERT_T(priestSlot("Shadowform") ~= nil and priestSlot("Shadowform").shown == false, "Shadowform hides in Holy spec")
mod.classToken = "WARRIOR"
local origGetSpec, origGetSpecInfo = _G.GetSpecialization, _G.GetSpecializationInfo
local origIsKnown, origIsPlayer = _G.C_SpellBook.IsSpellKnown, _G.IsPlayerSpell
_G.GetSpecialization, _G.GetSpecializationInfo = nil, nil
_G.C_SpellBook.IsSpellKnown = function(id) return id == 23922 end
_G.IsPlayerSpell = function(id) return id == 23922 end
mod:UpdateAll()
ASSERT_T(mod.specIndex == 3 and mod.specName == "Protection", "spec fallback detects Protection by Shield Slam, got " .. tostring(mod.specIndex) .. " " .. tostring(mod.specName))
_G.GetSpecialization, _G.GetSpecializationInfo = origGetSpec, origGetSpecInfo
_G.C_SpellBook.IsSpellKnown, _G.IsPlayerSpell = origIsKnown, origIsPlayer
SPEC = savedSpec
mod.classToken = "HUNTER"
mod:RebuildSpellBars()
mod:UpdateAll()
ASSERT_T(mod.classToken == "HUNTER", "class module restored after class extras test")
end)()WA.Options:Open("raid-tools")
WA.Options:RefreshPage()
WA.Options:ShowPage("raid-extras")
WA.Options:RefreshPage()
WA.Options:Close()

-- Pack extras: boss cast bar, encounter power, boss shield, berserk warnings.
local origCastInfo = _G.UnitCastingInfo
raid:StopEncounter()
raid:StartEncounter(raid:FindEncounterByID(1084, nil), GetTime(), false)
_G.UnitCastingInfo = function(unit)
    if unit == "target" or unit == "boss1" then return "Flame Breath", nil, "Interface\\Icons\\Spell_Fire", (GetTime() - 1) * 1000, (GetTime() + 2) * 1000, false, nil, false, 12345 end
    return nil
end
_G.GetUnitPowerBarInfo = function(unit) return { minPower = 0, maxPower = 100 } end
_G.GetUnitPowerBarStrings = function(unit) return "Onyxia Power", 0 end
_G.UnitGetTotalAbsorbs = function(unit) if unit == "target" then return 500 end return 0 end
rt:Update(GetTime())
ASSERT_T(rt.castFrame:IsShown() == true and rt.castName:GetText() == "Flame Breath", "boss cast bar shows the boss cast")
ASSERT_T(rt.powerFrame:IsShown() == true and rt.powerValue:GetText() == "80 / 100", "encounter power bar shows alternate power")
ASSERT_T(rt.shieldFrame:IsShown() == true and rt.shieldValue:GetText():find("500", 1, true) ~= nil, "boss shield bar shows the absorb amount")
_G.UnitCastingInfo = function() return nil end
rt:Update(GetTime())
ASSERT_T(rt.castFrame:IsShown() == false, "boss cast bar hides when no boss is casting")
raid:StopEncounter()
rt:Update(GetTime())
ASSERT_T(rt.powerFrame:IsShown() == false and rt.shieldFrame:IsShown() == false, "power and shield bars hide outside encounters")
-- Berserk warnings on a boss with a Berserk timer (Well of Sorrow, 3483).
raid:StartEncounter(raid:FindEncounterByID(3483, nil), GetTime(), false)
local zerk
for _, d in ipairs(raid.timers) do if d.key == "berserk" then zerk = d end end
ASSERT_T(zerk ~= nil, "Well of Sorrow has a Berserk timer")
zerk.phase, zerk.nextAt = "cd", GetTime() + 20
raid.alertQueue = {}
rt:UpdateBerserk(GetTime())
ASSERT_T(#raid.alertQueue == 1 and raid.alertQueue[1].text == "Berserk in 30 s", "berserk warning fires once at 30 seconds")
rt:UpdateBerserk(GetTime() + 1)
ASSERT_T(#raid.alertQueue == 1, "berserk 30 warning does not repeat")
zerk.nextAt = GetTime() + 8
raid.alertQueue = {}
rt:UpdateBerserk(GetTime())
ASSERT_T(#raid.alertQueue == 1 and raid.alertQueue[1].text == "Berserk in 10 s", "berserk warning fires at 10 seconds")
-- Dedicated berserk bar; Upcoming List and Boss Emphasize are removed.
ASSERT_T(rt.listFrame == nil and rt.emphFrame == nil and WA.Anchors.groups.raidList == nil and WA.Anchors.groups.raidEmph == nil and WA.GROUP_LABELS.raidList == nil, "Upcoming List and Boss Emphasize modules are removed")
zerk.phase, zerk.nextAt = "cd", GetTime() + 120
rt:UpdateBerserkBar(GetTime())
ASSERT_T(rt.berserkFrame:IsShown() == true and rt.berserkTime:GetText() == "2:00", "berserk bar shows the enrage countdown")
raid:StopEncounter()
rt:UpdateBerserkBar(GetTime())
ASSERT_T(rt.berserkFrame:IsShown() == false, "berserk bar hides outside encounters")
-- Raid reminder, special warning, circle and debuff icons (test mode samples).
raid:StartEncounter(raid:FindEncounterByID(3483, nil), GetTime(), true)
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == true, "raid reminder shows a missing class buff icon")
ASSERT_T(rt.reminderSlots and rt.reminderSlots[1].shown == true and rt.reminderSlots[2].shown == true, "raid reminder shows both the missing stance and Hunter's Mark icons")
rt:UpdateRaidWarn(GetTime())
ASSERT_T(rt.warnFrame:IsShown() == true and rt.warnText:GetText():find("!", 1, true) ~= nil, "special warning shows big danger text")
rt:UpdateRaidCircle(GetTime())
ASSERT_T(rt.circleFrame:IsShown() == true, "circle warning shows on the player")
rt._debuffAcc = 1
rt:UpdateRaidDebuffs(GetTime())
ASSERT_T(rt.debuffIconsFrame:IsShown() == true and rt.debuffIconSlots[1].shown == true, "debuff icons show in test mode")
ASSERT_T(rt.debuffLargeFrame:IsShown() == true and rt.debuffCoTankFrame:IsShown() == true, "large and co-tank icons show in test mode")
raid.testing = false
raid:StopEncounter()
rt:UpdateRaidReminder(GetTime())
rt:UpdateRaidWarn(GetTime())
rt:UpdateRaidCircle(GetTime())
rt._debuffAcc = 1
rt:UpdateRaidDebuffs(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false and rt.warnFrame:IsShown() == false and rt.circleFrame:IsShown() == false, "raid reminder, warning and circle hide outside encounters")
ASSERT_T(rt.debuffIconsFrame:IsShown() == false and rt.debuffLargeFrame:IsShown() == false and rt.debuffCoTankFrame:IsShown() == false, "raid debuff icons hide outside encounters")
;(function()
    _G.UnitAffectingCombat = function() return true end
    rt:UpdateRaidReminder(GetTime())
    ASSERT_T(rt.reminderFrame:IsShown() == true and rt.reminderSlots[1].shown == true and rt.reminderSlots[2].shown == true, "raid reminder shows in combat outside encounters")
    local savedName = targetAuras[1].name
    targetAuras[1].name = "Hunter's Mark"
    WA.Util.ResetAuraCache()
    rt:UpdateRaidReminder(GetTime())
    ASSERT_T(rt.reminderSlots[2].shown == false and rt.reminderSlots[1].shown == true, "raid reminder drops the Hunter's Mark icon when the target is marked")
    targetAuras[1].name = savedName
    WA.Util.ResetAuraCache()
    _G.UnitAffectingCombat = nil
    rt:UpdateRaidReminder(GetTime())
    ASSERT_T(rt.reminderFrame:IsShown() == false, "raid reminder hides with no combat and no encounter")
end)()
_G.GetUnitPowerBarInfo = function() return nil end
_G.UnitGetTotalAbsorbs = function() return 0 end
_G.UnitCastingInfo = origCastInfo
_G.MOCK_IN_GROUP = false
_G.MOCK_GROUP_SIZE = 1
_G.MOCK_UNIT_NAMES = nil
_G.MOCK_RC_STATUS = nil
rt:RefreshBar()

-- Slash command and pages still work with the raid module registered.
SlashCmdList["WILDAURAS"]("raid")
SlashCmdList["WILDAURAS"]("raid timers on")
SlashCmdList["WILDAURAS"]("raid alerts on")
SlashCmdList["WILDAURAS"]("raid prewarns on")
SlashCmdList["WILDAURAS"]("raid sounds on")
SlashCmdList["WILDAURAS"]("raid set 2")
ASSERT_T(raid:AudioSet() == 2, "/wa raid set 2 picks audio set 2")
SlashCmdList["WILDAURAS"]("raid set 1")
ASSERT_T(raid:AudioSet() == 1, "/wa raid set 1 picks audio set 1")
WA.Options:Open("raid-packs")
WA.Options:RefreshPage()
WA.Options:ShowPage("raid-timers")
WA.Options:RefreshPage()
WA.Options:ShowPage("class-overview")
ASSERT_T(WA.Options.scroll:GetVerticalScroll() == 0, "class page still opens after raid pages")
WA.Options:Close()

-- Class pack additions: target cast bar, pet info and Hunter cooldowns.
local hunterMod = WA.Hunter
ASSERT_T(hunterMod and hunterMod.targetCast and hunterMod.petInfo, "class module builds target cast and pet info frames")
WA.profile.groups.targetcast = true
_G.UnitCastingInfo = function(unit)
    if unit == "target" then return "Fireball", nil, "Interface\\Icons\\Spell_Fire", (GetTime() - 0.5) * 1000, (GetTime() + 2) * 1000, false, nil, false, 133 end
    return nil
end
hunterMod:PollTargetCast()
ASSERT_T(hunterMod.targetCast.box:IsShown() == true and hunterMod.targetCast.nameText:GetText() == "Fireball", "target cast bar shows the enemy cast")
_G.UnitCastingInfo = function() return nil end
hunterMod:PollTargetCast()
ASSERT_T(hunterMod.targetCast.box:IsShown() == false, "target cast bar hides when the target stops casting")
WA.profile.groups.pet = true
hunterMod:UpdatePet()
ASSERT_T(hunterMod.petInfo.box:IsShown() == true and hunterMod.petInfo.text:GetText():find("Pet", 1, true) ~= nil, "pet info shows the pet health and resource")
WA.profile.groups.pet = false
hunterMod:UpdatePet()
ASSERT_T(hunterMod.petInfo.box:IsShown() == false, "pet info hides when its group is off")
WA.profile.groups.pet = true
ASSERT_T(hunterMod.reminderSlots == nil and hunterMod.UpdateReminders == nil and hunterMod.BuildReminders == nil and hunterMod.groups.reminders == nil and WA.GROUP_LABELS.reminders == nil and WA.Anchors.groups.reminders == nil and string.find("," .. table.concat(WA.GROUPS, ",") .. ",", ",reminders,") == nil, "class Reminders group is removed; Raid Reminder replaces it")
ASSERT_T(hunterMod.AllTargetDebuffs == nil and hunterMod.UpdateDebuffs == nil and hunterMod.SetAllTargetDebuffs == nil, "Target Debuffs module and its options are removed")
local cdDefs = hunterMod:BaseDefs("cooldown")
local hasDeterrence, hasBcd = false, false
for _, d in ipairs(cdDefs or {}) do
    if d.name == "Deterrence" then hasDeterrence = true end
    if d.name == "Disengage" then hasBcd = true end
end
ASSERT_T(hasDeterrence and hasBcd and #cdDefs >= 14, "Hunter cooldown bar includes defensive and base cooldown spells")
ASSERT_T(#(hunterMod.cooldownSlots or {}) == 14, "Hunter has one merged cooldown bar with its 14 spells, got " .. tostring(#(hunterMod.cooldownSlots or {})))
ASSERT_T(WA.GROUP_LABELS.basecooldown == nil and WA.GROUP_LABELS.defensivecd == nil and WA.GROUP_LABELS.defensive == nil and WA.GROUP_LABELS.healer == nil, "old separate cooldown groups are removed")
ASSERT_T(WA.ClassExtra and WA.ClassExtra.PRIEST and #WA.ClassExtra.PRIEST.healer > 0 and WA.ClassExtra.WARRIOR and #WA.ClassExtra.WARRIOR.baseCooldown > 0 and WA.ClassExtra.MAGE and #WA.ClassExtra.MAGE.defensiveCd > 0, "all classes have base, defensive and healer cooldown data")
;(function()
    local okAll, summary = true, {}
    local origToken, origData, origGeneric = hunterMod.classToken, hunterMod.data, hunterMod.generic
    for token in pairs(WA.ClassData) do
        hunterMod.classToken = token
        hunterMod.data = WA.ClassData[token]
        hunterMod.generic = false
        local defs = hunterMod:MergedCooldownDefs()
        local seen, dup = {}, false
        for _, d in ipairs(defs) do
            local k = tostring(d.name):lower()
            if seen[k] then dup = true end
            seen[k] = true
        end
        if dup or #defs < 8 then okAll = false end
        summary[#summary + 1] = token .. "=" .. #defs
    end
    hunterMod.classToken, hunterMod.data, hunterMod.generic = origToken, origData, origGeneric
    hunterMod:RebuildSpellBars()
    ASSERT_T(okAll, "merged cooldown bar has unique spells and 8 or more slots for every class: " .. table.concat(summary, " "))
end)()
WA.profile.hud.test = true
hunterMod:UpdateAll()
ASSERT_T(hunterMod.texts == nil and hunterMod.extraIcon == nil and WA.GROUP_LABELS.texts == nil and WA.GROUP_LABELS.extraicons == nil and hunterMod.groups.texts == nil and hunterMod.groups.extraicons == nil, "Class Texts and Extra Icons modules are removed")
ASSERT_T(hunterMod.popupBar == nil and hunterMod.popupIconSlots == nil and WA.GROUP_LABELS.popupbars == nil and WA.GROUP_LABELS.popupicons == nil and hunterMod.groups.popupbars == nil and hunterMod.groups.popupicons == nil and string.find("," .. table.concat(WA.GROUPS, ",") .. ",", ",popupbars,") == nil and string.find("," .. table.concat(WA.GROUPS, ",") .. ",", ",popupicons,") == nil, "Popup Bars and Popup Icons modules are removed")
; (function()
    WA.profile.hud.test = true
    hunterMod:UpdateAll()
    local rapid, shot, deter
    for _, s in ipairs(hunterMod.mainNormal or {}) do
        if s.name == "Rapid Fire" then rapid = s end
        if s.name == "Serpent Sting" then shot = s end
    end
    for _, s in ipairs(hunterMod.cooldownSlots or {}) do if s.name == "Deterrence" then deter = s end end
    ASSERT_T(hunterMod.procTex == nil and hunterMod.BuildProcTextures == nil and hunterMod.UpdateProcTextures == nil and hunterMod.groups.proctextures == nil and WA.GROUP_LABELS.proctextures == nil and WA.Anchors.groups.proctextures == nil and string.find("," .. table.concat(WA.GROUPS, ",") .. ",", ",proctextures,") == nil, "Proc Textures module is removed")
    ASSERT_T(WA.GROUP_LABELS.procglow == "Spell Activation Overlay" and type(hunterMod.UpdateProcGlow) == "function", "Spell Activation Overlay replaces Proc Textures")
    ASSERT_T(rapid ~= nil and shot ~= nil and deter ~= nil, "test slots exist for the proc glow check")
    Pump(0.1, 6)
    ASSERT_T(rapid.procGlow ~= nil and rapid.procGlow:IsShown() == true and rapid.procGlow.ants:GetAlpha() == 1, "spell activation overlay glows on the matching HUD button in test mode")
    local glowAnts = rapid.procGlow and rapid.procGlow.ants
    local glowFrameW, glowFrameH = 0, 0
    if rapid.procGlow then glowFrameW, glowFrameH = rapid.procGlow:GetSize() end
    ASSERT_T(glowAnts ~= nil and glowAnts:GetWidth() > 0 and glowAnts:GetHeight() > 0 and glowAnts:GetWidth() < glowFrameW and glowAnts:GetHeight() < glowFrameH, "spell activation overlay ants fit inside the glow frame")
    local ac = glowAnts and glowAnts._coords
    ASSERT_T(ac ~= nil and (ac[2] - ac[1]) <= 48 / 256 + 0.001 and (ac[4] - ac[3]) <= 48 / 256 + 0.001, "spell activation overlay ants show one atlas frame, not the full sheet")
    local firstAntFrame = ac and (ac[1] + ac[3])
    Pump(0.5, 1)
    ac = glowAnts and glowAnts._coords
    ASSERT_T(ac ~= nil and (ac[1] + ac[3]) ~= firstAntFrame, "spell activation overlay ants animate across atlas frames")
    ASSERT_T(shot.procGlow == nil and (deter.procGlow == nil or deter.procGlow:IsShown() == false), "spell activation overlay does not glow on other buttons")
    WA.profile.groups.procglow = false
    hunterMod:UpdateAll()
    ASSERT_T(rapid.procGlow:IsShown() == false, "spell activation overlay hides when its group is off")
    WA.profile.groups.procglow = true
    hunterMod:UpdateAll()
    ASSERT_T(rapid.procGlow:IsShown() == true, "spell activation overlay shows again when its group is on")
    for _, fn in ipairs(WA.Runtime.handlers) do fn("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 19263) end
    hunterMod:UpdateAll()
    ASSERT_T(deter.procGlow ~= nil and deter.procGlow:IsShown() == true, "spell activation overlay glow event lights the matching button")
    for _, fn in ipairs(WA.Runtime.handlers) do fn("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 19263) end
    hunterMod:UpdateAll()
    ASSERT_T(deter.procGlow:IsShown() == false, "spell activation overlay glow event hide turns the glow off")
    WA.profile.hud.test = false
    WA.Util.ResetAuraCache()
    hunterMod:UpdateAll()
    ASSERT_T(rapid.procGlow:IsShown() == true, "spell activation overlay glows from a live player proc aura")
    local saved = {}
    for i = #playerAuras, 1, -1 do saved[i] = table.remove(playerAuras) end
    WA.Util.ResetAuraCache()
    hunterMod:UpdateAll()
    ASSERT_T(rapid.procGlow:IsShown() == false, "spell activation overlay hides with no active proc")
    for i = 1, #saved do playerAuras[i] = saved[i] end
    WA.Util.ResetAuraCache()
    hunterMod:UpdateAll()
    ASSERT_T(rapid.procGlow:IsShown() == true, "spell activation overlay returns when the proc aura is back")
end)()

-- Edit mode shows real preview content and the new outline anchors.
;(function()
WA:SetEditMode(true)
ASSERT_T(hunterMod.groups.main:IsShown() == true and hunterMod.groups.cooldown:IsShown() == true, "edit mode shows real class widgets as a preview")
local mainEdit = WA.Anchors.groups.main.edit
ASSERT_T(mainEdit:IsShown() == true and mainEdit.bg ~= nil and mainEdit.border ~= nil and mainEdit.bar ~= nil, "edit anchor shows an outline box and name chip")
ASSERT_T(WA.Anchors.groups.main.w >= 100 and mainEdit:GetWidth() >= WA.Anchors.groups.main.w, "edit outline wraps the real group size, got " .. tostring(mainEdit:GetWidth()) .. " for " .. tostring(WA.Anchors.groups.main.w))
local rapidEdit
for _, s in ipairs(hunterMod.mainNormal or {}) do if s.name == "Rapid Fire" then rapidEdit = s end end
ASSERT_T(rapidEdit ~= nil and rapidEdit.procGlow ~= nil and rapidEdit.procGlow:IsShown() == true, "edit mode previews the spell activation overlay glow")
raid:Update()
ASSERT_T(raid.testing == true and raid.timerFrame:IsShown() == true and raid.timerSlots[1].shown == true, "edit mode previews the raid timer bars with a test encounter")
rt:UpdateRaidReminder(GetTime()); rt:UpdateRaidWarn(GetTime()); rt:UpdateRaidCircle(GetTime())
rt._debuffAcc = 1; rt:UpdateRaidDebuffs(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.warnFrame:IsShown() and rt.circleFrame:IsShown() and rt.debuffIconsFrame:IsShown(), "edit mode previews the raid extras")
local soundsBefore = #_G.MOCK_SOUNDS
raid:PushAlert("Edit sound check", "danger", 19263, "danger")
raid:PushPrewarn({ name = "Edit sound check", pw = 3, kind = "danger", ids = { 19263 } }, 2)
for i = 1, 8 do raid:Update() end
ASSERT_T(#_G.MOCK_SOUNDS == soundsBefore, "edit mode preview plays no raid alert or prewarn sounds")
WA:SetEditMode(false)
raid:Update()
ASSERT_T(raid.testing == false and raid.timerFrame:IsShown() == false, "leaving edit mode stops the raid preview")
rt:UpdateRaidReminder(GetTime()); rt:UpdateRaidWarn(GetTime()); rt:UpdateRaidCircle(GetTime())
rt._debuffAcc = 1; rt:UpdateRaidDebuffs(GetTime())
local soundsOff = #_G.MOCK_SOUNDS
raid:StartEncounter(raid:FindEncounterByID(3483, nil), GetTime(), true)
raid:PushAlert("Sound check", "danger", 19263, "danger")
raid:Update()
ASSERT_T(#_G.MOCK_SOUNDS > soundsOff, "raid alert sound plays when edit mode is off")
raid:StopEncounter()
end)()

-- Settings search: index, results and jump to page.
;(function()
WA.Options:Open("class-layout")
local hitsCircle = WA.Options:RunSearch("circle")
local hasCircle = false
for _, h in ipairs(hitsCircle or {}) do if h.key == "raid-extras" then hasCircle = true end end
ASSERT_T(hasCircle, "search finds the circle warning setting on the Raid Extras page")
local hitsBerserk = WA.Options:RunSearch("berserk")
ASSERT_T(#hitsBerserk > 0, "search finds berserk settings")
ASSERT_T(#WA.Options:RunSearch("zzzznotfound") == 0, "search returns nothing for unknown words")
ASSERT_T(#(WA.Options.searchScanErrors or {}) == 0, "search scan rendered every page without errors: " .. tostring((WA.Options.searchScanErrors or {})[1]))
WA.Options:OnSearchText("circle")
ASSERT_T(WA.Options.searchPanel and WA.Options.searchPanel:IsShown() == true and WA.Options.searchPanel.rows[1] and WA.Options.searchPanel.rows[1]:IsShown(), "search shows a result panel and rows")
ASSERT_T(WA.Options:OpenSearchResult(1) == true and WA.Options.currentPage == "raid-extras", "clicking a search result opens its page")
WA.Options:OnSearchText("zzzznotfound")
ASSERT_T(WA.Options.searchPanel:IsShown() == true and WA.Options.searchPanel.rows[1].title:GetText() == "No matches", "search shows a no matches row")
WA.Options:ClearSearch()
ASSERT_T(WA.Options.searchPanel:IsShown() == false, "clearing the search hides the result panel")
WA.Options:RefreshPage()
end)()
WA.Options:Open("class-bars")
WA.Options:RefreshPage()
WA.Options:Open("class-overview")
WA.Options:RefreshPage()
WA.Options:Close()

-- New in 0.2.0: spec main bars, Shaman totem bar, watched/hidden auras.
;(function()
local origClass = _G.UnitClass
local origSpec = SPEC
local prevMax = mod:MaxPreview()
mod:SetMaxPreview(false)
local function useClass(tok)
    _G.UnitClass = function() return tok, tok end
    mod:TryEnable()
    mod:RebuildSpellBars()
    mod:UpdateAll()
end
local function mainSlot(nm)
    for _, s in ipairs(mod.mainNormal) do if s.name == nm then return s end end
end
-- Warrior: three specs filter the main bar.
SPEC = 1; useClass("WARRIOR")
ASSERT_T(mainSlot("Mortal Strike") and mainSlot("Mortal Strike").shown == true, "Arms spec shows Mortal Strike")
ASSERT_T(mainSlot("Shield Slam") and mainSlot("Shield Slam").shown == false, "Arms spec hides Shield Slam")
ASSERT_T(mainSlot("Bloodthirst") and mainSlot("Bloodthirst").shown == false, "Arms spec hides Bloodthirst")
SPEC = 2; mod:UpdateAll()
ASSERT_T(mainSlot("Bloodthirst") and mainSlot("Bloodthirst").shown == true, "Fury spec shows Bloodthirst")
ASSERT_T(mainSlot("Mortal Strike") and mainSlot("Mortal Strike").shown == false, "Fury spec hides Mortal Strike")
SPEC = 3; mod:UpdateAll()
ASSERT_T(mainSlot("Shield Slam") and mainSlot("Shield Slam").shown == true, "Protection spec shows Shield Slam")
ASSERT_T(mainSlot("Bloodthirst") and mainSlot("Bloodthirst").shown == false, "Protection spec hides Bloodthirst")
-- Every class has at least one spec-gated main slot.
for _, tok in ipairs({ "HUNTER", "PALADIN", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
    SPEC = 1; useClass(tok)
    local gated = 0
    for _, s in ipairs(mod.mainNormal) do if s.specs then gated = gated + 1 end end
    ASSERT_T(gated > 0, tok .. " main bar has spec-gated slots")
end
-- Shaman totem bar.
SPEC = 3; useClass("SHAMAN")
ASSERT_T(#(mod.totemSlots or {}) >= 10, "Shaman has a totem bar with totem slots")
local function totemSlot(nm)
    for _, s in ipairs(mod.totemSlots or {}) do if s.name == nm then return s end end
end
ASSERT_T(totemSlot("Windfury Totem") and totemSlot("Windfury Totem").shown == true, "Shaman totem bar shows Windfury Totem")
ASSERT_T(totemSlot("Mana Tide Totem") and totemSlot("Mana Tide Totem").shown == true, "Restoration shows Mana Tide Totem on the totem bar")
ASSERT_T(WA.Anchors.groups.totems ~= nil, "totem bar has an anchor group")
SPEC = 1; mod:UpdateAll()
ASSERT_T(totemSlot("Mana Tide Totem") and totemSlot("Mana Tide Totem").shown == false, "Elemental hides Mana Tide Totem")
SPEC = 2; useClass("WARRIOR")
ASSERT_T(#(mod.totemSlots or {}) == 0, "non-Shaman has no totem slots")
-- Paladin blessings, hands and extra spec-gated stances.
SPEC = 1; useClass("PALADIN")
local aspNames, aspDefs = {}, mod:BaseDefs("aspects")
for _, d in ipairs(aspDefs) do aspNames[d.name] = d end
ASSERT_T(aspNames["Blessing of Might"] and aspNames["Blessing of Wisdom"] and aspNames["Blessing of Kings"] and aspNames["Blessing of Sacrifice"], "Paladin bar has self blessings")
local cdNames = {}
for _, d in ipairs(mod:BaseDefs("cooldown")) do cdNames[d.name] = true end
ASSERT_T(cdNames["Hand of Sacrifice"] == true and cdNames["Blessing of Sacrifice"] == true, "Paladin cooldown bar has hand and blessing abilities")
local function aspectSlot(nm)
    for _, s in ipairs(mod.aspectSlots) do if s.name == nm then return s end end
end
ASSERT_T(aspectSlot("Blessing of Light") and aspectSlot("Blessing of Light").shown == true, "Holy Paladin shows Blessing of Light")
SPEC = 3; mod:UpdateAll()
ASSERT_T(aspectSlot("Blessing of Light") and aspectSlot("Blessing of Light").shown == false, "Retribution hides Blessing of Light")
SPEC = 1; useClass("WARLOCK")
ASSERT_T(aspectSlot("Soul Link") and aspectSlot("Soul Link").shown == false, "Affliction hides Soul Link")
SPEC = 2; mod:UpdateAll()
ASSERT_T(aspectSlot("Soul Link") and aspectSlot("Soul Link").shown == true, "Demonology shows Soul Link")
-- Restore Hunter.
_G.UnitClass = origClass
SPEC = origSpec
mod:TryEnable()
mod:SetMaxPreview(prevMax)
mod:RebuildSpellBars()
mod:UpdateAll()
ASSERT_T(mod.classToken == "HUNTER", "module restored to Hunter after 0.2.0 spec tests")
end)()

;(function()
-- Watched buffs/debuffs and hiding single auras.
local origAuras = _G.C_UnitAuras.GetUnitAuras
local origBuffs = WA.HunterData.buffs
local origB = { hidden = WA.profile.buffs.hidden, hiddenAuras = WA.profile.buffs.hiddenAuras, watched = WA.profile.buffs.watched }
local function findAuraSlot(id)
    for _, s in ipairs(mod.buffSlots) do
        if s.shown and s.aura and s.aura.spellId == id then return s end
    end
end
WA.profile.buffs.hidden = {}
WA.profile.buffs.hiddenAuras = {}
WA.profile.buffs.watched = {}
WA.HunterData.buffs = {}
_G.C_UnitAuras.GetUnitAuras = function(unit, filter)
    if unit == "player" then
        return { { spellId = 706, name = "Demon Armor", icon = "Interface\\Icons\\DemonArmor", duration = 600, expirationTime = NOW + 600, applications = 1, sourceUnit = "player", isHelpful = true } }
    elseif unit == "target" then
        return { { spellId = 706, name = "Demon Armor", icon = "Interface\\Icons\\DemonArmor", duration = 30, expirationTime = NOW + 30, applications = 1, sourceUnit = "player", isHelpful = false } }
    end
    return {}
end
WA.Util.ResetAuraCache()
local okW, msgW = mod:AddWatchedAura("706", "buff")
ASSERT_T(okW == true, "watched buff can be added by spell ID: " .. tostring(msgW))
ASSERT_T(mod:AddWatchedAura("706", "buff") == false, "duplicate watched buff is rejected")
WA.Util.ResetAuraCache()
mod:UpdateBuffs(false)
ASSERT_T(findAuraSlot(706) ~= nil, "watched buff shows on the buffs bar")
local okD = mod:AddWatchedAura("706", "debuff")
ASSERT_T(okD == true, "watched debuff can be added")
WA.Util.ResetAuraCache()
mod:UpdateBuffs(false)
local debuffCount = 0
for _, s in ipairs(mod.buffSlots) do if s.shown and s.aura and s.aura.spellId == 706 then debuffCount = debuffCount + 1 end end
ASSERT_T(debuffCount == 1, "watched buff and debuff collapse to one icon, got " .. debuffCount)
local okH = mod:AddHiddenAura("706")
ASSERT_T(okH == true, "single aura can be hidden by spell ID")
WA.Util.ResetAuraCache()
mod:UpdateBuffs(false)
ASSERT_T(findAuraSlot(706) == nil, "hidden single aura is removed from the buffs bar")
ASSERT_T(mod:RemoveHiddenAura(1) == true, "hidden aura can be shown again")
WA.Util.ResetAuraCache()
mod:UpdateBuffs(false)
ASSERT_T(findAuraSlot(706) ~= nil, "aura shows again after removing the hide entry")
ASSERT_T(mod:RemoveWatchedAura(1) == true and mod:RemoveWatchedAura(1) == true, "watched entries can be removed")
WA.Util.ResetAuraCache()
mod:UpdateBuffs(false)
ASSERT_T(findAuraSlot(706) == nil, "watched aura hides after removal")
-- Name watch works for spells that are not in your own spellbook.
_G.C_UnitAuras.GetUnitAuras = function(unit)
    if unit == "player" then
        return { { spellId = 999555, name = "Arcane Intellect", icon = "Interface\\Icons\\ArcaneIntellect", duration = 600, expirationTime = NOW + 600, applications = 1, sourceUnit = "player", isHelpful = true } }
    end
    return {}
end
WA.Util.ResetAuraCache()
local okN, msgN = mod:AddWatchedAura("Arcane Intellect", "buff")
ASSERT_T(okN == true, "watched buff can be added by name for a spell outside your spellbook: " .. tostring(msgN))
WA.Util.ResetAuraCache()
mod:UpdateBuffs(false)
ASSERT_T(findAuraSlot(999555) ~= nil, "watched buff added by name shows on the buffs bar")
ASSERT_T(mod:RemoveWatchedAura(1) == true, "watched-by-name entry can be removed")
_G.C_UnitAuras.GetUnitAuras = origAuras
WA.HunterData.buffs = origBuffs
WA.profile.buffs.hidden = origB.hidden
WA.profile.buffs.hiddenAuras = origB.hiddenAuras
WA.profile.buffs.watched = origB.watched
WA.Util.ResetAuraCache()
mod:UpdateBuffs(false)
end)()

;(function()
-- Dungeon timers: timed bars, prewarns and repeat times from reference modules.
local raid = WA.Raid
local enc = raid:FindEncounterByID(nil, "Zevrim Thornhoof")
ASSERT_T(enc ~= nil, "Zevrim Thornhoof encounter exists")
raid:StartEncounter(enc, GetTime(), false)
local timed, timed2
for _, d in ipairs(raid.timers) do
    if d.key == "spell_17228" then timed = d end
    if d.key == "spell_22651" then timed2 = d end
end
ASSERT_T(timed ~= nil and timed.first == 8.3 and timed.cd == 17 and timed.pw == 2, "Zevrim Shadow Bolt Volley has first, cd and prewarn")
ASSERT_T(timed and timed.phase == "cd" and timed.nextAt and timed.nextAt > GetTime() + 7, "timed dungeon bar starts its countdown at pull")
ASSERT_T(timed2 ~= nil and timed2.first == 7.1 and timed2.cd == 17 and timed2.pw == 2, "Zevrim Sacrifice has first, cd and prewarn")
raid:StopEncounter()
local timedCount = 0
for _, pack in ipairs(WA.RaidData.packs or {}) do
    for _, e in ipairs(pack.encounters or {}) do
        for _, t in ipairs(e.timers or {}) do if t.first or t.cd then timedCount = timedCount + 1 end end
    end
end
ASSERT_T(timedCount >= 50, "at least 50 dungeon timers now have timings, got " .. timedCount)
-- Timed bar prewarn, expiry, cast and repeat loop.
raid:StartEncounter(enc, GetTime(), false)
local loopDef
for _, d in ipairs(raid.timers) do if d.key == "spell_17228" then loopDef = d end end
loopDef.phase, loopDef.nextAt, loopDef.count, loopDef.prewarnCount = "cd", GetTime() + 1.8, 0, nil
raid.prewarnQueue = {}
raid.prewarnCurrent = nil
raid:Update()
ASSERT_T(raid.prewarnFrame:IsShown() == true and raid.prewarnCurrent ~= nil, "timed dungeon bar fires its prewarn")
loopDef.nextAt = GetTime() - 0.05
raid.alertQueue = {}
raid.alertCurrent = nil
raid:Update()
ASSERT_T(loopDef.count == 1 and loopDef.phase == "cast" and loopDef.nextAt and loopDef.nextAt > GetTime() + 5, "timed dungeon bar expires once and sets its next repeat")
loopDef.castEnds = GetTime() - 0.05
raid:Update()
ASSERT_T(loopDef.phase == "cd" and loopDef.nextAt and loopDef.nextAt > GetTime(), "timed dungeon bar returns to cooldown after its cast")
raid:StopEncounter()
end)()

;(function()
-- Click-to-cast: items and pet actions.
local itemEntry, petEntry
for _, e in ipairs(WA.Click.entries) do
    if e.group == "consumables" and e.slot.isItem and not itemEntry then itemEntry = e end
    if e.group == "pet" and e.slot.clickMacro == "/petattack" then petEntry = e end
end
ASSERT_T(itemEntry ~= nil, "item slots register a click entry")
ASSERT_T(petEntry ~= nil, "pet actions register a click entry")
local oldItemShown, oldItemClick = itemEntry.slot.shown, itemEntry.slot.clickItem
local oldPetShown = petEntry.slot.shown
local oldCons, oldPet = WA.profile.click.consumables, WA.profile.click.pet
WA:SetClickEnabled(true)
WA.profile.click.consumables = true
itemEntry.slot.shown = true
itemEntry.slot.clickItem = 13446
itemEntry.slotVisible = true
local k, v = WA.Click:GetDesired(itemEntry)
ASSERT_T(k == "item" and v == "item:13446", "item click returns an item action")
WA.Click:Refresh()
ASSERT_T(itemEntry.button and itemEntry.button._attributes.type1 == "item" and itemEntry.button._attributes.item == "item:13446", "item click button uses the item attribute")
WA.profile.click.pet = true
petEntry.slot.shown = true
petEntry.slotVisible = true
k, v = WA.Click:GetDesired(petEntry)
ASSERT_T(k == "macro" and v == "/petattack", "pet action click returns a macro action")
WA.Click:Refresh()
ASSERT_T(petEntry.button and petEntry.button._attributes.type1 == "macro" and petEntry.button._attributes.macrotext == "/petattack", "pet action button uses the macro attribute")
WA.profile.click.consumables = oldCons
WA.profile.click.pet = oldPet
WA:SetClickEnabled(false)
itemEntry.slot.shown = oldItemShown
itemEntry.slot.clickItem = oldItemClick
petEntry.slot.shown = oldPetShown
WA.Click:Refresh()
end)()

;(function()
-- Raid Tools extras: auto cooldown, auto kick, replies, target swap, new menu rows.
local rt = WA.RaidTools
local origNames = _G.MOCK_UNIT_NAMES
local origGroup = _G.MOCK_IN_GROUP
local origCD = _G.C_Spell.GetSpellCooldown
_G.MOCK_IN_GROUP = true
rt.cooldowns = {}
_G.MOCK_ADDON_MSGS = {}
rt:OnUnitCast("player", 19574)
ASSERT_T(rt.cooldowns["19574"] ~= nil, "player cooldown cast is announced automatically")
local cdMsgs = 0
for _, m in ipairs(_G.MOCK_ADDON_MSGS) do if tostring(m.text):find("|CD|", 1, true) then cdMsgs = cdMsgs + 1 end end
ASSERT_T(cdMsgs == 1, "auto cooldown sends one CD message, got " .. cdMsgs)
rt:OnUnitCast("player", 19574)
cdMsgs = 0
for _, m in ipairs(_G.MOCK_ADDON_MSGS) do if tostring(m.text):find("|CD|", 1, true) then cdMsgs = cdMsgs + 1 end end
ASSERT_T(cdMsgs == 1, "auto cooldown does not spam the same spell")
_G.C_Spell.GetSpellCooldown = function(id)
    if id == 999123 or id == "Spell 999123" then return { startTime = NOW, duration = 180, isEnabled = true, modRate = 1 } end
    return origCD(id)
end
rt:OnUnitCast("player", 999123)
ASSERT_T(rt.cooldowns["999123"] ~= nil, "unknown long cooldown spell is auto-detected")
_G.C_Spell.GetSpellCooldown = origCD
rt:SetKickRotation("Alice Bob")
rt:ResetKickRotation()
rt._lastAutoKick = nil
rt:OnEvent("UNIT_SPELLCAST_INTERRUPTED", "target")
local who = rt:KickState()
ASSERT_T(who == "Bob", "interrupt auto-advances the kick rotation, got " .. tostring(who))
rt:OnAddonMessage("WildAuras", "RT|REQ|1|1|soulstone", "RAID", "Warlock")
ASSERT_T(tostring(rt.reqText:GetText()):find("Soulstone", 1, true) ~= nil, "soulstone request shows in the banner")
_G.MOCK_ADDON_MSGS = {}
local okR = rt:ReplyRequest("soulstone")
ASSERT_T(okR == true, "reply request sends")
local repMsg
for _, m in ipairs(_G.MOCK_ADDON_MSGS) do if tostring(m.text):find("|REP|", 1, true) then repMsg = m end end
ASSERT_T(repMsg ~= nil, "reply is sent to the group")
rt:OnAddonMessage("WildAuras", "RT|REP|1|1|soulstone", "RAID", "Warlock")
ASSERT_T(tostring(rt.reqText:GetText()):find("can give: Soulstone", 1, true) ~= nil, "reply appears in the banner, got " .. tostring(rt.reqText:GetText()))
rt:OpenMenu(); rt:RefreshMenu()
local function menuHas(label)
    for _, row in ipairs(rt.menuRows) do if row:IsShown() and row.label:GetText() == label then return true end end
    return false
end
ASSERT_T(menuHas("Ask for Mana Tide") and menuHas("Ask for Soulstone") and menuHas("Ask for Rebirth"), "menu has the new request buttons")
ASSERT_T(menuHas("Reply: I can give Soulstone"), "menu shows a reply row for the last request")
rt:CloseMenu()
_G.MOCK_UNIT_NAMES = { target = "Boss", targettarget = "Tank" }
rt._swapSrc, rt._swapDst, rt._lastSwapAt = nil, nil, nil
rt:CheckTargetSwap()
_G.MOCK_UNIT_NAMES = { target = "Boss", targettarget = "Healer" }
rt:CheckTargetSwap()
ASSERT_T(tostring(rt.reqText:GetText()):find("Target swap: Boss > Healer", 1, true) ~= nil, "target swap warning shows, got " .. tostring(rt.reqText:GetText()))
WA.Options:Open("raid-extras")
WA.Options:RefreshPage()
WA.Options:Close()
ASSERT_T(#(WA.Options.searchScanErrors or {}) == 0, "raid extras page renders with the new toggles")
_G.MOCK_UNIT_NAMES = origNames
_G.MOCK_IN_GROUP = origGroup
rt._lastAutoKick = nil
rt._swapSrc, rt._swapDst = nil, nil
end)()

-- Shaman options pages render with the totem bar rows.
;(function()
local origClass = _G.UnitClass
local origSpec = SPEC
_G.UnitClass = function() return "Shaman", "SHAMAN" end
SPEC = 3
mod:TryEnable()
mod:RebuildSpellBars()
mod:UpdateAll()
for _, pg in ipairs({ "class-overview", "class-layout", "class-bars", "class-click" }) do
    WA.Options:Open(pg)
    WA.Options:RefreshPage()
end
WA.Options:Close()
_G.UnitClass = origClass
SPEC = origSpec
mod:TryEnable()
mod:RebuildSpellBars()
mod:UpdateAll()
ASSERT_T(mod.classToken == "HUNTER", "module restored to Hunter after Shaman options test")
end)()

-- Boss & Dungeon Info: journal tips, spell tooltips, boss frames and boss tip panel.
;(function()
local info = WA.BossInfo
local tipText = function() return table.concat(_G.GameTooltip.lines, "\n") end
ASSERT_T(info ~= nil and info.enabled == true and info.frames == true, "boss info module is enabled with frames")
ASSERT_T(WA.Anchors.groups.bossFrames ~= nil and WA.Anchors.groups.bossTip ~= nil, "boss info anchor groups are registered")
ASSERT_T(WA.Host:FindPage("boss-info") ~= nil and WA.Host:FindPage("boss-journal") ~= nil, "boss info pages are registered")
local total, tips, timed = info:Counts()
ASSERT_T(total == 317 and tips >= 265 and tips < total and timed >= 40, "journal tip coverage counts: " .. tostring(tips) .. "/" .. tostring(total) .. ", timed " .. tostring(timed))
local onyxia = raid:FindEncounterByID(1084, nil)
ASSERT_T(onyxia ~= nil and info:TipFor(onyxia):find("tail", 1, true) ~= nil, "own encounter tip is returned")
ASSERT_T(info:TipFor({ key = "Chillhowl" }):find("Frigid Squall", 1, true) ~= nil, "extra raid tip is found by encounter key")
ASSERT_T(info:TipForNPC(10184) ~= nil and info:TipForName("Chillhowl") ~= nil, "tips are found by NPC ID and by boss name")

raid:StopEncounter()
raid.alertQueue = {}
raid:StartEncounter(onyxia, GetTime(), false)
ASSERT_T(info.tipActive == true and info.tipEnc == onyxia, "boss tip turns active on encounter start")
ASSERT_T(#raid.alertQueue == 0, "Tip alert is suppressed when the boss tip panel will show")
info:Update(GetTime())
ASSERT_T(info.tipFrame:IsShown() == true and info.tipFrame.name:GetText() == "Onyxia" and info.tipFrame.text:GetText():find("tail", 1, true) ~= nil, "boss tip panel shows name and tip")
local tipHeight = info.tipFrame:GetHeight()
ASSERT_T(tipHeight > 64 and info.tipFrame._height == tipHeight, "boss tip panel has a fitted height")
info:Update(GetTime() + 11)
ASSERT_T(info.tipFrame:IsShown() == false and info.tipFrame._height == nil, "boss tip panel hides after 10 seconds")
raid:StartEncounter(onyxia, GetTime(), false)
info:Update(GetTime())
ASSERT_T(info.tipFrame:IsShown() == true and info.tipFrame:GetHeight() == tipHeight, "boss tip panel restores its height on a repeat pull")

local origNamesB = _G.MOCK_UNIT_NAMES
local origGUIDB = _G.UnitGUID
local origHealthB, origMaxB = _G.UnitHealth, _G.UnitHealthMax
local origCastB = _G.UnitCastingInfo
local frame = info.slots[1].frame
_G.MOCK_UNIT_NAMES = { target = "Onyxia" }
_G.UnitGUID = function(u) if u == "target" then return "Creature-0-1-0-0-10184-00001234" end return nil end
_G.UnitHealth = function() return 720 end
_G.UnitHealthMax = function() return 1000 end
_G.UnitCastingInfo = function(u) if u == "target" then return "Flame Breath", nil, nil, (GetTime() - 1) * 1000, (GetTime() + 2) * 1000, false, nil, false, 12345 end return nil end
info:Update(GetTime())
ASSERT_T(info.bossFrame:IsShown() == true and frame:IsShown() == true, "boss frame shows for the boss on target")
ASSERT_T(info.slots[1].name:GetText() == "Onyxia" and info.slots[1].pct:GetText() == "72%", "boss frame shows name and health percent")
ASSERT_T(info.slots[1].castName:GetText() == "Flame Breath" and info.slots[1].castTime:GetText() == "2.0", "boss frame shows the boss cast and time left")
local bsRead = info.slots[1]
ASSERT_T(bsRead.frame:GetHeight() == 56 and bsRead.hpBar:GetHeight() == 7 and bsRead.castBar:GetHeight() == 6, "boss frame fill bars are thin strips below the text")
ASSERT_T(bsRead.name._flags == "OUTLINE" and bsRead.pct._flags == "OUTLINE" and bsRead.castName._flags == "OUTLINE" and bsRead.castTime._flags == "OUTLINE", "boss frame text has the outline flag")
ASSERT_T(bsRead.name._color[1] == 1 and bsRead.name._color[2] == 1 and bsRead.name._color[3] == 1 and bsRead.castName._color[1] == 1, "boss frame name and cast text are white")
local origTargetUnit = _G.TargetUnit
local clickedUnit
_G.TargetUnit = function(u) clickedUnit = u end
frame:GetScript("OnClick")(frame)
ASSERT_T(clickedUnit == "target", "left-click on a boss frame targets the boss unit")
_G.TargetUnit = origTargetUnit
_G.GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
info:ShowBossTooltip(frame, frame.bossData)
ASSERT_T(tipText():find("Onyxia", 1, true) and tipText():find("BOSS TIP", 1, true) and tipText():find("Click to target", 1, true), "boss frame tooltip shows boss name, tip and click hint")
raid:Update()
local liveSlot
for _, slot in ipairs(raid.timerSlots) do if slot.shown and slot.frame.bossDef then liveSlot = slot; break end end
ASSERT_T(liveSlot ~= nil, "raid timer bars get boss ability data for tooltips")
_G.GameTooltip:SetOwner(liveSlot.frame, "ANCHOR_RIGHT")
liveSlot.frame:GetScript("OnEnter")(liveSlot.frame)
ASSERT_T(tipText():find("BOSS TIP", 1, true) ~= nil and tipText():find("Spell ID:", 1, true) ~= nil, "timer bar OnEnter shows the spell tooltip")
liveSlot.frame:GetScript("OnLeave")(liveSlot.frame)
ASSERT_T(_G.GameTooltip.shown == false, "timer bar OnLeave hides the tooltip")

local def = onyxia.timers[1]
info:ShowTimerTooltip(frame, def, onyxia, raid.currentPack)
local tt = tipText()
ASSERT_T(tt:find("Flame Breath", 1, true) and tt:find("Boss: Onyxia - Onyxia's Lair", 1, true), "timer tooltip shows ability and boss pack")
ASSERT_T(tt:find("Spell ID: 18435", 1, true) and tt:find("First: 10.5 s", 1, true) and tt:find("Repeats every: 12.1 s", 1, true), "timer tooltip shows spell ID and timings")
ASSERT_T(tt:find("Callout: Flame Breath - move out of the frontal cone", 1, true) and tt:find("BOSS TIP", 1, true), "timer tooltip shows callout and boss tip")

rt:Update(GetTime())
ASSERT_T(rt.lastCastName == "Flame Breath" and rt.lastCastSpellID == 12345, "boss cast bar records cast name and spell ID")
info:ShowCastTooltip(rt.castFrame)
local ct = tipText()
ASSERT_T(ct:find("Casting now:", 1, true) and ct:find("Boss: Onyxia - Onyxia's Lair", 1, true) and ct:find("BOSS TIP", 1, true), "boss cast tooltip shows casting line, boss and tip")
_G.GameTooltip:SetOwner(rt.castFrame, "ANCHOR_RIGHT")
rt.castFrame:GetScript("OnEnter")(rt.castFrame)
ASSERT_T(tipText():find("Casting now:", 1, true) and tipText():find("BOSS TIP", 1, true), "boss cast bar OnEnter shows the cast tooltip")
rt.castFrame:GetScript("OnLeave")(rt.castFrame)
rt.lastCastName, rt.lastCastSpellID = "Other cast", 17086
info:ShowCastTooltip(rt.castFrame)
ASSERT_T(tipText():find("Deep Breath", 1, true) and tipText():find("Cast time: 5 s", 1, true), "cast tooltip matches abilities by any trigger spell ID")
rt.lastCastName, rt.lastCastSpellID = "Flame Breath", 12345

-- Journal tips in unit tooltips, by NPC GUID and by boss name.
_G.GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
local added = info:OnUnitTooltip(_G.GameTooltip, { unit = "target" })
ASSERT_T(added == true and tipText():find("BOSS TIP", 1, true) and tipText():find("tail", 1, true), "unit tooltip gets the boss tip by NPC ID")
_G.GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
_G.GameTooltip.unitName, _G.GameTooltip.unitToken = "Onyxia", "target"
added = info:OnUnitTooltip(_G.GameTooltip, nil)
ASSERT_T(added == true and tipText():find("tail", 1, true), "unit tooltip works from GameTooltip:GetUnit name, unit returns")
local origTDP, origEnum = _G.TooltipDataProcessor, _G.Enum
local capturedKind, capturedFn
_G.Enum = { TooltipDataType = { Unit = 77 } }
_G.TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) capturedKind, capturedFn = kind, fn end }
local wasInstalled = info.tooltipsInstalled
info.tooltipsInstalled = false
info:InstallUnitTooltips()
ASSERT_T(capturedKind == 77 and type(capturedFn) == "function" and info.tooltipsInstalled == true, "unit tooltip callback registers with TooltipDataProcessor")
_G.GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
capturedFn(_G.GameTooltip, { unit = "target", name = "Onyxia" })
ASSERT_T(tipText():find("BOSS TIP", 1, true) and tipText():find("tail", 1, true), "TooltipDataProcessor callback adds the boss tip")
info.tooltipsInstalled = wasInstalled
_G.TooltipDataProcessor, _G.Enum = origTDP, origEnum
_G.UnitGUID = function() return "Player-1" end
_G.MOCK_UNIT_NAMES = { target = "Chillhowl" }
_G.GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
_G.GameTooltip.unitName, _G.GameTooltip.unitToken = "Chillhowl", "target"
added = info:OnUnitTooltip(_G.GameTooltip, { unit = "target" })
ASSERT_T(added == true and tipText():find("Frigid Squall", 1, true), "unit tooltip gets the boss tip by boss name")
info:SetOption("unitTips", false)
_G.GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
ASSERT_T(info:OnUnitTooltip(_G.GameTooltip, { unit = "target" }) == false, "unit tooltip tips respect the toggle")
info:SetOption("unitTips", true)

-- Toggles hide frames, panel and tooltips; tip alert returns when the panel is off.
info:SetOption("frames", false)
info:Update(GetTime())
ASSERT_T(info.bossFrame:IsShown() == false, "boss frames hide when the frames toggle is off")
info:SetOption("frames", true)
info:Update(GetTime())
ASSERT_T(info.slots[1].frame:IsShown() == true, "boss frames show again when the frames toggle is on")
info:ShowTimerTooltip(frame, def, onyxia, raid.currentPack)
info:SetOption("spellTooltips", false)
_G.GameTooltip.lines = {}
info:ShowTimerTooltip(frame, def, onyxia, raid.currentPack)
ASSERT_T(#_G.GameTooltip.lines == 0, "spell tooltips respect the toggle")
info:SetOption("spellTooltips", true)
info:SetOption("tip", false)
raid:StopEncounter()
raid.alertQueue = {}
info:Update(GetTime())
ASSERT_T(info.tipFrame:IsShown() == false, "boss tip panel hides when the tip toggle is off")
raid:StartEncounter(onyxia, GetTime(), false)
ASSERT_T(#raid.alertQueue >= 1 and tostring(raid.alertQueue[1].text):find("^Tip: ", 1) ~= nil, "Tip alert comes back when the boss tip panel is off")
info:SetOption("tip", true)
raid:StopEncounter()

-- Test mode samples and edit mode samples.
raid:SetTest(true, "raid_barrow")
info:Update(GetTime())
ASSERT_T(info.bossFrame:IsShown() == true and info.slots[1].frame:IsShown() == true and info.slots[2].frame:IsShown() == true, "test mode shows sample boss frames")
ASSERT_T(info.slots[1].name:GetText() == raid.current.name and info.slots[1].pct:GetText() == "72%" and info.slots[1].castName:GetText() ~= "", "sample boss frames show name, health and cast")
ASSERT_T(info.slots[1].bossIcon._tex ~= nil and info.slots[1].bossIcon._tex ~= WA.Media.white, "sample boss frame shows a boss icon")
ASSERT_T(info.slots[1].castIcon._tex ~= nil and info.slots[1].castIcon._tex ~= WA.Media.white, "sample boss frame shows a cast ability icon")
ASSERT_T(info.tipFrame:IsShown() == true and info.tipFrame.text:GetText() == info:TipFor(raid.current), "test mode shows the boss tip panel for the test encounter")
ASSERT_T(info.tipFrame.icon._tex ~= nil and info.tipFrame.icon._tex ~= WA.Media.white, "boss tip panel shows a boss icon")
raid:SetTest(false)
info:Update(GetTime())
ASSERT_T(info.bossFrame:IsShown() == false and info.slots[1].frame:IsShown() == false and info.tipFrame:IsShown() == false, "boss frames and tip hide when the test stops")
WA:SetEditMode(true)
info:Update(GetTime())
ASSERT_T(info.bossFrame:IsShown() == true and info.slots[1].frame:IsShown() == true and info.tipFrame:IsShown() == true, "edit mode shows sample boss frames and tip")
local editShown = WA.Anchors.groups.bossFrames.edit:IsShown() == true and WA.Anchors.groups.bossTip.edit:IsShown() == true
ASSERT_T(editShown, "edit mode shows the boss info anchor boxes")
WA:SetEditMode(false)
info:Update(GetTime())
ASSERT_T(info.bossFrame:IsShown() == false and info.tipFrame:IsShown() == false, "samples hide after edit mode closes")
_G.MOCK_UNIT_NAMES, _G.UnitGUID = origNamesB, origGUIDB
_G.UnitHealth, _G.UnitHealthMax, _G.UnitCastingInfo = origHealthB, origMaxB, origCastB

-- Pages render, the journal page lists bosses, and the search index includes them.
WA.Options:Open("boss-info")
WA.Options:RefreshPage()
ASSERT_T(WA.Options.navHolder:GetScript("OnMouseWheel") ~= nil, "sidebar nav has a mouse wheel handler")
WA.Options.navHolder:GetScript("OnMouseWheel")(WA.Options.navHolder, -1)
ASSERT_T(WA.Options.navHolder:GetVerticalScroll() > 0, "sidebar mouse wheel scrolls the nav")
WA.Options:ShowPage("boss-info")
WA.Options:ShowPage("boss-journal")
WA.Options:RefreshPage()
ASSERT_T(WA.Options.currentPage == "boss-journal", "boss journal page opens")
WA.Options.searchIndex = nil
WA.Options.searchScanErrors = nil
WA.Options:EnsureSearchIndex()
ASSERT_T(#(WA.Options.searchScanErrors or {}) == 0, "search scan renders boss info pages without errors: " .. tostring((WA.Options.searchScanErrors or {})[1]))
local bossInfoHits, bossJournalHits = 0, 0
for _, p in ipairs(WA.Options.searchIndex or {}) do
    if p.key == "boss-info" then bossInfoHits = #p.lines end
    if p.key == "boss-journal" then bossJournalHits = #p.lines end
end
print("search index lines: boss-info=" .. tostring(bossInfoHits) .. " boss-journal=" .. tostring(bossJournalHits))
ASSERT_T(bossInfoHits > 5 and bossJournalHits > 100, "search index includes both boss info pages")
WA.Options:ShowPage("about")
ASSERT_T(WA.Options.navHolder:GetVerticalScroll() > 0, "sidebar nav scrolls to keep the active page visible")
WA.Options:ShowPage("boss-info")
WA.Options:Close()
end)()

-- Per-character profiles: late key binding, no shared Default profile, migration and isolation.
;(function()
local origUnitNameP = _G.UnitName
local origWildDBP = _G.WildAurasDB
local saveDB, saveProfile = WA.db, WA.profile
local saveKey, saveBound, savePending = WA.charKey, WA.profileBound, WA.pendingProfile
local function SetPlayer(name)
    _G.UnitName = function(u)
        if u == "player" then return name end
        if _G.MOCK_UNIT_NAMES and _G.MOCK_UNIT_NAMES[u] then return _G.MOCK_UNIT_NAMES[u] end
        return nil
    end
end
local function MakeDB() return { global = { minimap = {} }, profiles = {} } end
local db1 = MakeDB()
_G.WildAurasDB = db1
SetPlayer(nil)
WA.profileBound, WA.pendingProfile = nil, nil
WA:LoadDB()
ASSERT_T(WA.charKey == nil and WA.profileBound == false and WA.profile ~= nil, "profile waits for the player name and stays in memory")
ASSERT_T(db1.profiles["Default"] == nil and next(db1.profiles) == nil, "no shared Default profile is saved before the player name is ready")
WA.profile.hud.scale = 1.15
SetPlayer("Tester")
local changedP = WA:RefreshProfileKey()
ASSERT_T(changedP == true and WA.charKey == "Tester - TestRealm" and WA.profileBound == true, "PLAYER_LOGIN binds the profile to the character key")
ASSERT_T(db1.profiles["Tester - TestRealm"] == WA.profile and WA.profile.hud.scale == 1.15 and db1.profiles["Default"] == nil, "pending settings save under the real character key")
SetPlayer("Alt")
WA:LoadDB()
ASSERT_T(WA.charKey == "Alt - TestRealm" and WA.profile ~= db1.profiles["Tester - TestRealm"], "a second character gets its own profile")
ASSERT_T(WA.profile.hud.scale == 1.0 and db1.profiles["Tester - TestRealm"].hud.scale == 1.15, "settings do not transfer between characters")
WA.profile.hud.scale = 0.85
ASSERT_T(db1.profiles["Tester - TestRealm"].hud.scale == 1.15, "a change on the second character leaves the first character alone")
local db2 = MakeDB()
db2.profiles["Default"] = WA.CopyDefaults(WA.DefaultProfile())
db2.profiles["Default"].hud.scale = 1.25
_G.WildAurasDB = db2
SetPlayer("Oldmain")
WA:LoadDB()
ASSERT_T(WA.charKey == "Oldmain - TestRealm" and WA.profile.hud.scale == 1.25, "old shared Default profile moves to the first real character")
ASSERT_T(db2.profiles["Default"] == nil and db2.profiles["Oldmain - TestRealm"] == WA.profile, "shared Default key is removed after migration")
SetPlayer("Fresh")
WA:LoadDB()
ASSERT_T(WA.charKey == "Fresh - TestRealm" and WA.profile.hud.scale == 1.0, "a character after migration starts from defaults")
local db3 = MakeDB()
db3.profiles["Default"] = WA.CopyDefaults(WA.DefaultProfile())
db3.profiles["Default"].hud.scale = 1.35
_G.WildAurasDB = db3
SetPlayer(nil)
WA.profileBound, WA.pendingProfile = nil, nil
WA:LoadDB()
ASSERT_T(WA.profileBound == false and WA.profile ~= db3.profiles["Default"], "profile waits in memory even when an old Default profile exists")
SetPlayer("Latecomer")
WA:RefreshProfileKey()
ASSERT_T(WA.charKey == "Latecomer - TestRealm" and WA.profile.hud.scale == 1.35 and db3.profiles["Default"] == nil, "first login after the update adopts the old Default profile when the name was not ready at load")
_G.UnitName = origUnitNameP
_G.WildAurasDB = origWildDBP
WA.db, WA.profile, WA.charKey, WA.profileBound, WA.pendingProfile = saveDB, saveProfile, saveKey, saveBound, savePending
WA:OnProfileChanged()
ASSERT_T(WA.charKey == "Tester - TestRealm" and WA.profile == saveProfile, "mock profile restored after per-character tests")
end)()

-- Raid test mode is session-only and never resumes from a saved profile flag.
;(function()
local prof = WA.profile.raid
local origHudTest = WA.profile.hud.test
WA.profile.hud.test = false
raid:StopEncounter()
raid.testOn = false
prof.test = nil
raid:SetTest(true, "barrow")
ASSERT_T(raid:IsTest() == true and prof.test == nil, "raid test on works without saving a test flag")
raid:SetTest(false)
ASSERT_T(raid:IsTest() == false and raid.current == nil and prof.test == nil, "raid test off clears the session state")
raid.testOn = false
raid:StopEncounter()
prof.test = true
raid:Update()
ASSERT_T(raid:IsTest() == false and raid.current == nil and raid.testing ~= true, "a saved old raid test flag does not start a test after login")
ASSERT_T(prof.test == nil, "the old saved raid test flag is cleared from the profile")
WA.profile.hud.test = origHudTest
raid:StopEncounter()
end)()

-- Raid Reminder: scope, all-class rules and manual tracked self buffs.
;(function()
local rem = WA.Reminders
local origClass = _G.UnitClass
local origSpec = SPEC
local origCombat = _G.UnitAffectingCombat
local origInstance = _G.GetInstanceInfo
local origHudTest = WA.profile.hud.test
local saveScope = WA.profile.raidTools.reminderScope
local savePackReminder = WA.profile.raidTools.packReminder
local saveTracked = WA.profile.raidTools.trackedBuffs
local savedAuras = {}
for i = 1, #playerAuras do savedAuras[i] = playerAuras[i] end
local function SetAuras(list)
    for i = #playerAuras, 1, -1 do playerAuras[i] = nil end
    for i = 1, #list do playerAuras[i] = list[i] end
    WA.Util.ResetAuraCache()
end
WA.profile.hud.test = false
raid.testOn = false
raid.testing = false
raid:StopEncounter()
WA.profile.raidTools.packReminder = true
WA.profile.raidTools.enabled = true
_G.UnitAffectingCombat = function() return false end
_G.GetInstanceInfo = function() return "Stormwind City", "none", 0, nil, 0, 0, 0, 1519, 0 end
SetAuras(savedAuras)
rem:SetScope("boss")
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "boss scope hides reminders out of combat outside instances")
rem:SetScope("always")
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == true and rt.reminderSlots[1].shown and rt.reminderSlots[2].shown, "anywhere scope shows reminders out of combat")
rem:SetScope("combat")
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "combat scope hides reminders out of combat")
_G.UnitAffectingCombat = function() return true end
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == true and rt.reminderSlots[1].shown, "combat scope shows reminders in combat")
_G.UnitAffectingCombat = function() return false end
rem:SetScope("instance")
_G.GetInstanceInfo = function() return "Hall of Thanes", "party", 1, "Normal", 5, 0, 0, 3065, 0 end
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == true and rt.reminderSlots[1].shown, "dungeon and raid scope shows reminders inside a dungeon")
_G.GetInstanceInfo = function() return "Stormwind City", "none", 0, nil, 0, 0, 0, 1519, 0 end
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "dungeon and raid scope hides reminders outside instances")
rem:SetScope("always")
WA.profile.raidTools.packReminder = false
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "raid reminder master toggle off hides icons in any scope")
WA.profile.raidTools.packReminder = true

-- Paladin: aura group and Righteous Fury for Protection only.
_G.UnitClass = function() return "Paladin", "PALADIN" end
SPEC = 2
mod:TryEnable()
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[2].shown and rt.reminderSlots[3].shown == false, "protection paladin shows aura and Righteous Fury reminders")
ASSERT_T(rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_465" and rt.reminderSlots[2].icon:GetTexture() == "Interface\\Icons\\Spell_25780", "protection paladin suggests Devotion Aura and Righteous Fury")
SetAuras({ makeAura(465, "player", 600, 590, 0), makeAura(25780, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "protection paladin reminders hide when aura and Righteous Fury are active")
SetAuras({ makeAura(7294, "player", 600, 590, 0), makeAura(25780, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "any paladin aura satisfies the aura reminder")
SetAuras({ makeAura(25780, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_465" and rt.reminderSlots[2].shown == false, "Righteous Fury active still reminds for a missing aura")
SetAuras({})
SPEC = 1
mod:TryEnable()
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[2].shown == false, "holy paladin does not get a Righteous Fury reminder")
SPEC = 3
mod:TryEnable()
SetAuras({ makeAura(10298, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "retribution paladin with Retribution Aura gets no missing Devotion reminder")
SetAuras({ makeAura(20218, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "Sanctity Aura also counts as a paladin aura")
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_465" and rt.reminderSlots[2].shown == false, "retribution paladin with no aura sees only the aura reminder")
SPEC = 2
mod:TryEnable()
SetAuras({ makeAura(7294, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_25780" and rt.reminderSlots[2].shown == false, "protection paladin with Retribution Aura still gets only the Righteous Fury reminder")
local origSecretFn = _G.issecretvalue
local origGetAurasR = _G.C_UnitAuras.GetUnitAuras
_G.issecretvalue = function(v) return type(v) == "table" and v._secret == true end
_G.C_UnitAuras.GetUnitAuras = function(unit, filter)
    if unit == "player" then
        return { { spellId = { _secret = true }, name = "Retribution Aura", icon = "Interface\\Icons\\Spell_7294" } }
    end
    return {}
end
WA.Util.ResetAuraCache()
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_25780" and rt.reminderSlots[2].shown == false, "raw aura names still clear the aura reminder when spell IDs are secret in combat")
_G.C_UnitAuras.GetUnitAuras = origGetAurasR
_G.issecretvalue = origSecretFn
WA.Util.ResetAuraCache()
SetAuras({})

-- Warrior: the stance reminder follows the specialization.
_G.UnitClass = function() return "Warrior", "WARRIOR" end
SPEC = 3
mod:TryEnable()
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_71" and rt.reminderSlots[2].shown == false, "protection warrior is reminded for Defensive Stance")
SetAuras({ makeAura(2457, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_71", "protection warrior in Battle Stance still sees the Defensive Stance reminder")
SetAuras({ makeAura(71, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "protection warrior reminder hides in Defensive Stance")
SPEC = 1
mod:TryEnable()
SetAuras({ makeAura(71, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_2457", "Arms warrior is reminded for Battle Stance")

-- Other classes: spec-aware rules, alternatives and known-spell gating.
_G.UnitClass = function() return "Rogue", "ROGUE" end
SPEC = 2
mod:TryEnable()
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_2818" and rt.reminderSlots[2].shown == false, "rogue is reminded for a weapon poison")
SetAuras({ makeAura(13218, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "any rogue poison satisfies the poison reminder")
_G.UnitClass = function() return "Priest", "PRIEST" end
SPEC = 3
mod:TryEnable()
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[2].shown and rt.reminderSlots[3].shown and rt.reminderSlots[4].shown and rt.reminderSlots[5].shown == false, "shadow priest gets Inner Fire, Fortitude, Shadow Protection and Shadowform reminders")
ASSERT_T(rt.reminderSlots[4].icon:GetTexture() == "Interface\\Icons\\Spell_15473", "shadowform reminder is the fourth priest icon")
SetAuras({ makeAura(588, "player", 600, 590, 0), makeAura(21562, "player", 600, 590, 0), makeAura(27683, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_15473" and rt.reminderSlots[2].shown == false, "prayer buffs satisfy priest reminders and Shadowform still shows")
SetAuras({ makeAura(588, "player", 600, 590, 0), makeAura(21562, "player", 600, 590, 0), makeAura(27683, "player", 600, 590, 0), makeAura(15473, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "all shadow priest reminders hide when active")
SPEC = 1
mod:TryEnable()
SetAuras({ makeAura(588, "player", 600, 590, 0), makeAura(21562, "player", 600, 590, 0), makeAura(27683, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "non-shadow priest does not get a Shadowform reminder")
_G.UnitClass = function() return "Shaman", "SHAMAN" end
SPEC = 3
mod:TryEnable()
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[2].shown and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_408510" and rt.reminderSlots[2].icon:GetTexture() == "Interface\\Icons\\Spell_8024", "restoration shaman gets Water Shield and Flametongue reminders")
SetAuras({ makeAura(408510, "player", 600, 590, 0), makeAura(8232, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "Water Shield and any weapon imbue satisfy the shaman reminders")
SPEC = 2
mod:TryEnable()
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[2].shown and rt.reminderSlots[2].icon:GetTexture() == "Interface\\Icons\\Spell_8232", "enhancement shaman is suggested Windfury Weapon")
_G.UnitClass = function() return "Mage", "MAGE" end
SPEC = 3
mod:TryEnable()
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[2].shown and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_7302" and rt.reminderSlots[2].icon:GetTexture() == "Interface\\Icons\\Spell_1459", "frost mage gets Ice Armor and Arcane Intellect reminders")
SetAuras({ makeAura(168, "player", 600, 590, 0), makeAura(23028, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "any mage armor and Arcane Brilliance satisfy the mage reminders")
_G.UnitClass = function() return "Warlock", "WARLOCK" end
SPEC = 2
mod:TryEnable()
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[2].shown and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_706" and rt.reminderSlots[2].icon:GetTexture() == "Interface\\Icons\\Spell_25228", "demonology warlock gets Demon Armor and Soul Link reminders")
SetAuras({ makeAura(706, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_25228" and rt.reminderSlots[2].shown == false, "Demon Armor hides and Soul Link stays for demonology")
SPEC = 1
mod:TryEnable()
SetAuras({ makeAura(706, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "affliction warlock with Demon Armor has no reminder")

-- Druid: Mark of the Wild rule and manual tracked self buffs (Thorns example).
_G.UnitClass = function() return "Druid", "DRUID" end
SPEC = 2
mod:TryEnable()
WA.profile.raidTools.trackedBuffs = {}
SetAuras({})
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_1126" and rt.reminderSlots[2].shown == false, "druid gets a Mark of the Wild reminder and no Thorns reminder by default")
local okT, msgT = rem:AddTracked("467")
ASSERT_T(okT == true and WA.profile.raidTools.trackedBuffs[1] and WA.profile.raidTools.trackedBuffs[1].id == 467, "tracked self buff adds by spell ID: " .. tostring(msgT))
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[2].shown and rt.reminderSlots[2].icon:GetTexture() == "Interface\\Icons\\Spell_467", "tracked Thorns shows an icon next to the Mark of the Wild reminder")
SetAuras({ makeAura(1126, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() and rt.reminderSlots[1].shown and rt.reminderSlots[1].icon:GetTexture() == "Interface\\Icons\\Spell_467" and rt.reminderSlots[2].shown == false, "tracked Thorns shows alone while Mark of the Wild is active")
SetAuras({ makeAura(1126, "player", 600, 590, 0), makeAura(467, "player", 600, 590, 0) })
rt:UpdateRaidReminder(GetTime())
ASSERT_T(rt.reminderFrame:IsShown() == false, "tracked Thorns icon hides while Thorns is active on you")
okT, msgT = rem:AddTracked("467")
ASSERT_T(okT == false and tostring(msgT):find("already tracked", 1, true) ~= nil, "duplicate tracked buff is rejected")
okT, msgT = rem:AddTracked("")
ASSERT_T(okT == false, "empty tracked buff input is rejected")
WA.Options:Open("raid-reminder")
WA.Options:RefreshPage()
ASSERT_T(WA.Options.currentPage == "raid-reminder", "raid reminder options page opens with a tracked buff row")
WA.Options:Close()
okT, msgT = rem:RemoveTracked(1)
ASSERT_T(okT == true and #WA.profile.raidTools.trackedBuffs == 0, "tracked buff removes with RemoveTracked")

-- Restore the mock state for the next tests.
WA.profile.raidTools.trackedBuffs = saveTracked
rem:SetScope(saveScope or "boss")
WA.profile.raidTools.packReminder = savePackReminder
_G.UnitClass = origClass
SPEC = origSpec
mod:TryEnable()
mod:RebuildSpellBars()
mod:UpdateAll()
SetAuras(savedAuras)
_G.UnitAffectingCombat = origCombat
_G.GetInstanceInfo = origInstance
WA.profile.hud.test = origHudTest
raid:StopEncounter()
end)()

-- Settings import/export: codec, scopes, shared starting presets and UI.
;(function()
local PS = WA.ProfileShare
ASSERT_T(PS ~= nil and type(PS.Encode) == "function" and type(PS.Import) == "function", "profile share module is loaded")
local curKey = WA:CurrentProfileKey()
local curMeta = WA.db.chars[curKey]
ASSERT_T(curKey == "Tester - TestRealm" and curMeta and curMeta.class == "HUNTER" and curMeta.spec == 2 and curMeta.specName == "Marksmanship", "current class and spec are recorded for scopes")
local prof = WA.profile
local saveScale, saveNote, saveClick, saveX = prof.hud.scale, prof.raidTools.note, prof.click.enabled, prof.anchors.main.x
local saveSwingStyle, saveResource = prof.swingStyle, WA.CopyDefaults(prof.resource)
prof.swingStyle = "move"
prof.resource = { health = false, power = true }
prof.hud.scale = 1.37
prof.raidTools.note = 'Line1\n"Quote" \\ u\195\188n\195\175code \226\156\147'
prof.click.enabled = true
prof.anchors.main.x = 47
prof.hud.test = true
local code = PS:ExportCurrent()
ASSERT_T(type(code) == "string" and code:find("^WAS1%.") ~= nil, "export returns a WAS1 code")
ASSERT_T(prof.hud.test == true, "export does not change the live profile")
local dec, meta = PS:Decode(code)
ASSERT_T(dec and dec.hud.scale == 1.37 and dec.raidTools.note == prof.raidTools.note and dec.click.enabled == true and dec.anchors.main.x == 47, "export code decodes with the changed settings")
ASSERT_T(dec.swingStyle == "move" and dec.resource and dec.resource.health == false and dec.resource.power == true, "export keeps swing timer style and resource bar parts")
ASSERT_T(dec.hud.test == false, "test mode is not exported")
ASSERT_T(meta and meta.class == "HUNTER" and meta.spec == 2 and meta.specName == "Marksmanship", "export code carries source class and spec")
local spaced = "  " .. code:sub(1, 20) .. "\n" .. code:sub(21, 60) .. "\r\n" .. code:sub(61) .. "  "
local dec2 = PS:Decode(spaced)
ASSERT_T(dec2 and dec2.hud.scale == 1.37, "import accepts line breaks and spaces in the code")
local badCodes = { "", "hello", "WAS1.notbase64.00000000", code:sub(1, #code - 4), code:gsub("%.[0-9a-f]+$", ".00000000"), "WAS2." .. code:sub(6) }
for i, bad in ipairs(badCodes) do
    local p, err = PS:Decode(bad)
    ASSERT_T(p == nil and type(err) == "string" and err ~= "", "invalid settings code " .. i .. " is rejected")
end
local tampered = code:sub(1, 10) .. (code:sub(11, 11) == "A" and "B" or "A") .. code:sub(12)
ASSERT_T(PS:Decode(tampered) == nil, "tampered settings code fails the checksum")
local sane, saneErr = PS:Sanitize({ hud = { scale = 99, test = true, previewMax = "bad" }, groups = { main = false, bogus = true }, unknown = { 1 }, anchors = { main = { x = 5, y = "bad", extra = 3 } }, bars = { main = { removed = { "a", 2 }, added = { [1] = { id = 1 } } } }, buffs = { hidden = { "x" } }, click = { enabled = true } })
ASSERT_T(sane and sane.hud.scale == 3 and sane.hud.test == false and sane.groups.main == false and sane.groups.buffs == true and sane.click.enabled == true, "sanitize clamps scale, clears test mode and keeps valid switches")
ASSERT_T(sane.unknown == nil and sane.groups.bogus == nil and sane.anchors.main.extra == nil and sane.anchors.main.x == 5 and sane.anchors.main.y == 126, "sanitize drops unknown keys and keeps default types")
ASSERT_T(sane.bars.main and sane.bars.main.removed[1] == "a" and sane.bars.main.added[1].id == 1 and sane.buffs.hidden[1] == "x", "sanitize keeps dynamic bar, buff and click data")
local noSettings, noErr = PS:Sanitize({ foo = 1 })
ASSERT_T(noSettings == nil and type(noErr) == "string" and saneErr == nil, "sanitize rejects tables without WildAuras settings")
local sane2 = PS:Sanitize({ swingStyle = 5, resource = { health = "no", power = false }, hud = { scale = 1 } })
ASSERT_T(sane2 and sane2.swingStyle == "basic" and sane2.resource.health == true and sane2.resource.power == false, "sanitize fixes bad swing style and resource values")
local sparseProf = WA.CopyDefaults(WA.DefaultProfile())
sparseProf.buffs.hidden = { [1] = "Thorns", [3] = "Mark of the Wild" }
local sparseCode = PS:Encode(sparseProf, WA:CurrentCharInfo())
local sparseDec = sparseCode and PS:Decode(sparseCode)
ASSERT_T(sparseDec and sparseDec.buffs.hidden[1] == "Thorns" and sparseDec.buffs.hidden[2] == nil and sparseDec.buffs.hidden[3] == "Mark of the Wild", "sparse lists survive export and import")

-- Scope matching: saved characters match by the class and spec recorded at login.
WA.db.profiles["Alt - TestRealm"] = WA.CopyDefaults(WA.DefaultProfile()); WA.db.profiles["Alt - TestRealm"].hud.scale = 1.01
WA.db.chars["Alt - TestRealm"] = { class = "HUNTER", spec = 2, specName = "Marksmanship" }
WA.db.profiles["Surv - TestRealm"] = WA.CopyDefaults(WA.DefaultProfile()); WA.db.profiles["Surv - TestRealm"].hud.scale = 1.02
WA.db.chars["Surv - TestRealm"] = { class = "HUNTER", spec = 3, specName = "Survival" }
WA.db.profiles["Druid - TestRealm"] = WA.CopyDefaults(WA.DefaultProfile()); WA.db.profiles["Druid - TestRealm"].hud.scale = 1.03
WA.db.chars["Druid - TestRealm"] = { class = "DRUID", spec = 1, specName = "Balance" }
WA.db.profiles["NoMeta - TestRealm"] = WA.CopyDefaults(WA.DefaultProfile()); WA.db.profiles["NoMeta - TestRealm"].hud.scale = 1.04
WA.db.shared = { class = {}, spec = {} }

local specInfo = PS:CurrentScopeInfo("spec")
ASSERT_T(specInfo.target == "Marksmanship Hunter" and specInfo.count == 2 and specInfo.desc:find("2", 1, true) ~= nil, "spec scope counts saved characters of the same spec")
local classInfo = PS:CurrentScopeInfo("class")
ASSERT_T(classInfo.target == "Hunter" and classInfo.count == 3, "class scope counts saved characters of the same class")
local accountInfo = PS:CurrentScopeInfo("account")
ASSERT_T(accountInfo.count == 5, "account scope counts every saved profile")
local origSpecShare, origSpecInfoShare = _G.GetSpecialization, _G.GetSpecializationInfo
local origKnownShare, origPlayerShare = _G.C_SpellBook.IsSpellKnown, _G.IsPlayerSpell
local origClassShare = _G.UnitClass
local savedModToken, savedModEnabled, savedModTitle = WA.module.classToken, WA.module.enabled, WA.module.title
_G.GetSpecialization, _G.GetSpecializationInfo = nil, nil
_G.C_SpellBook.IsSpellKnown = function(id) return id == 23922 end
_G.IsPlayerSpell = function(id) return id == 23922 end
_G.UnitClass = function() return "Warrior", "WARRIOR" end
WA.module.classToken, WA.module.enabled, WA.module.title = "WARRIOR", false, "Warrior"
local earlyInfo = WA:CurrentCharInfo()
ASSERT_T(earlyInfo.class == "WARRIOR" and earlyInfo.spec == 3 and earlyInfo.specName == "Protection", "class and spec detection works before the class module enables: " .. tostring(earlyInfo.class) .. " " .. tostring(earlyInfo.spec) .. " " .. tostring(earlyInfo.specName))
WA.db.shared.spec["WARRIOR:3"] = WA.CopyDefaults(WA.DefaultProfile()); WA.db.shared.spec["WARRIOR:3"].hud.scale = 1.23
local earlyStart = WA:SharedStartProfile(earlyInfo)
ASSERT_T(earlyStart and earlyStart.hud.scale == 1.23, "a new warrior starts from the protection preset before world entry")
WA.db.shared.spec["WARRIOR:3"] = nil
_G.GetSpecialization, _G.GetSpecializationInfo = origSpecShare, origSpecInfoShare
_G.C_SpellBook.IsSpellKnown, _G.IsPlayerSpell = origKnownShare, origPlayerShare
_G.UnitClass = origClassShare
WA.module.classToken, WA.module.enabled, WA.module.title = savedModToken, savedModEnabled, savedModTitle
PS.scope = "spec"
local okImp, nImp = PS:Import(code, "spec")
ASSERT_T(okImp == true and nImp == 2, "spec import updates the current character and the other same-spec character, got " .. tostring(nImp))
ASSERT_T(WA.profile.hud.scale == 1.37 and WA.db.profiles["Alt - TestRealm"].hud.scale == 1.37 and WA.db.profiles["Surv - TestRealm"].hud.scale == 1.02, "spec import only changes same-spec profiles")
ASSERT_T(WA.db.profiles["Druid - TestRealm"].hud.scale == 1.03 and WA.db.profiles["NoMeta - TestRealm"].hud.scale == 1.04, "spec import leaves other classes and unknown characters alone")
ASSERT_T(WA.db.shared.spec["HUNTER:2"] and WA.db.shared.spec["HUNTER:2"].hud.scale == 1.37 and PS.status:find("Spec", 1, true) ~= nil, "spec import saves a starting preset and reports the result")
WA.profile.hud.scale = 1.99
ASSERT_T(WA.db.shared.spec["HUNTER:2"].hud.scale == 1.37, "editing a profile after import does not change the saved preset")
ASSERT_T(WA.db.profiles[curKey].hud.scale == 1.99, "the live profile is separate from the shared preset")
local origNameShare = _G.UnitName
_G.UnitName = function(u) if u == "player" then return "Newmm" end return origNameShare(u) end
WA.charKey = nil; WA.profileBound = false; WA.profile = WA.DefaultProfile(); WA.pendingProfile = WA.profile
WA:RefreshProfileKey()
ASSERT_T(WA.charKey == "Newmm - TestRealm" and WA.profile.hud.scale == 1.37, "a new same-spec character starts from the spec preset")
_G.UnitName = origNameShare
WA.charKey = nil; WA.profileBound = false
WA:RefreshProfileKey()
ASSERT_T(WA.charKey == curKey and WA.profile == WA.db.profiles[curKey] and WA.profile.hud.scale == 1.99, "switching back restores the original character profile")
WA.db.profiles["Newmm - TestRealm"] = nil
WA.db.chars["Newmm - TestRealm"] = nil

WA.profile.hud.scale = 1.44
local codeClass = PS:Encode(WA.profile, WA:CurrentCharInfo())
local okClass, nClass = PS:Import(codeClass, "class")
ASSERT_T(okClass == true and nClass == 3, "class import updates all saved characters of the class, got " .. tostring(nClass))
ASSERT_T(WA.profile.hud.scale == 1.44 and WA.db.profiles["Alt - TestRealm"].hud.scale == 1.44 and WA.db.profiles["Surv - TestRealm"].hud.scale == 1.44, "class import covers every spec of the class")
ASSERT_T(WA.db.profiles["Druid - TestRealm"].hud.scale == 1.03 and WA.db.profiles["NoMeta - TestRealm"].hud.scale == 1.04, "class import does not change other classes")
ASSERT_T(WA.db.shared.class.HUNTER and WA.db.shared.class.HUNTER.hud.scale == 1.44 and WA.db.shared.spec["HUNTER:2"] == nil, "class import sets the class preset and clears older spec presets for that class")
WA.db.profiles["Surv - TestRealm"].hud.scale = 1.45
local okBad = PS:Import("WAS1.bad.00000000", "class")
ASSERT_T(okBad == false and PS.statusKind == "error" and PS.status ~= "", "a bad code reports an error and changes nothing")
ASSERT_T(WA.db.profiles["Surv - TestRealm"].hud.scale == 1.45, "a failed import does not change any profile")

WA.profile.hud.scale = 1.55
local codeAccount = PS:Encode(WA.profile, WA:CurrentCharInfo())
local okAcc, nAcc = PS:Import(codeAccount, "account")
ASSERT_T(okAcc == true and nAcc == 5, "account import updates every saved profile, got " .. tostring(nAcc))
local allAcc = true
for _, p in pairs(WA.db.profiles) do if p.hud.scale ~= 1.55 then allAcc = false end end
ASSERT_T(allAcc and WA.db.profiles["Druid - TestRealm"].hud.scale == 1.55 and WA.db.profiles["NoMeta - TestRealm"].hud.scale == 1.55, "account import covers other classes and profiles without class data")
ASSERT_T(WA.db.shared.account and WA.db.shared.account.hud.scale == 1.55 and next(WA.db.shared.class) == nil and next(WA.db.shared.spec) == nil, "account import sets the account preset and clears class and spec presets")
ASSERT_T(WA:SharedStartProfile({ class = "MAGE", spec = 2 }).hud.scale == 1.55, "the account preset is the start for a new character of any class")

WA.profile.hud.scale = 1.66
local codeChar = PS:Encode(WA.profile, WA:CurrentCharInfo())
local okChar, nChar = PS:Import(codeChar, "character")
ASSERT_T(okChar == true and nChar == 1 and WA.profile.hud.scale == 1.66 and WA.db.profiles["Alt - TestRealm"].hud.scale == 1.55, "character import only changes this character")
ASSERT_T(WA.db.shared.account.hud.scale == 1.55, "character import does not change shared presets")
ASSERT_T(WA:UpdateCharMeta(curKey) ~= nil and WA.db.profiles[curKey] ~= nil, "character metadata is kept after imports")

-- Layout-only codes: export layout keys, apply to every class, preserve class settings, start new characters.
WA.profile.anchors.main.x = 111
WA.profile.anchors.main.y = 222
WA.profile.hud.scale = 1.25
WA.profile.groups.cooldown = false
WA.profile.vertical = true
WA.profile.verticalBars.main = true
WA.profile.swingStyle = "slam"
WA.profile.swingOpts.slam = false
WA.profile.barText.cast.show = false
WA.profile.resource.health = false
WA.profile.click.enabled = true
WA.profile.raidTools.note = "KEEP CLASS SETTINGS"
local layoutCode = PS:ExportLayout()
ASSERT_T(type(layoutCode) == "string" and layoutCode:find("^WAL1%.") ~= nil, "export layout returns a WAL1 code")
local layoutDec, layoutMeta = PS:DecodeLayout(layoutCode)
ASSERT_T(layoutDec and layoutDec.anchors.main.x == 111 and layoutDec.anchors.main.y == 222 and layoutDec.hud.scale == 1.25, "layout code carries anchors and scale")
ASSERT_T(layoutDec.vertical == true and layoutDec.verticalBars.main == true and layoutDec.groups.cooldown == false, "layout code carries bar direction, vertical bars and group visibility")
ASSERT_T(layoutDec.swingStyle == "slam" and layoutDec.swingOpts.slam == false and layoutDec.barText.cast.show == false and layoutDec.resource.health == false, "layout code carries swing options, bar text and resource bar parts")
ASSERT_T(layoutDec.click == nil and layoutDec.bars == nil and layoutDec.raidTools == nil and layoutDec.bossInfo == nil and layoutDec.raid == nil, "layout code leaves out class and tool settings")
ASSERT_T(#layoutCode < #codeAccount and layoutCode:find("WAL1.", 1, true) == 1, "layout code is small and uses the WAL1 prefix")
ASSERT_T(PS:Decode(code) ~= nil and PS:Decode(layoutCode) == nil, "settings decode rejects a layout code")
ASSERT_T(PS:DecodeLayout(code) == nil and PS:DecodeLayout(layoutCode:sub(1, #layoutCode - 4)) == nil, "layout decode rejects settings codes and damaged codes")
local druidProfile = WA.db.profiles["Druid - TestRealm"]
druidProfile.anchors.main.x = 999
WA.db.profiles["Druid - TestRealm"].hud.scale = 0.5
WA.db.profiles["Druid - TestRealm"].click.enabled = true
WA.db.profiles["Druid - TestRealm"].raidTools.note = "DRUID CLASS SETTING"
local druidBarsBefore = WA.CopyDefaults(druidProfile.bars)
PS.scope = "spec"
local okLayout, nLayout = PS:Import(layoutCode, "spec")
ASSERT_T(okLayout == true and nLayout == 5 and PS.lastImportScope == "layout", "layout import ignores the spec scope and updates every character, got " .. tostring(nLayout))
local dp = WA.db.profiles["Druid - TestRealm"]
ASSERT_T(dp.anchors.main.x == 111 and dp.hud.scale == 1.25 and dp.groups.cooldown == false and dp.vertical == true and dp.verticalBars.main == true, "layout import applies anchors, scale, groups and bar direction to other classes")
ASSERT_T(dp.swingStyle == "slam" and dp.swingOpts.slam == false and dp.barText.cast.show == false and dp.resource.health == false, "layout import applies swing, bar text and resource settings to other classes")
ASSERT_T(dp.click.enabled == true and dp.raidTools.note == "DRUID CLASS SETTING", "layout import leaves other class settings alone")
ASSERT_T(WA.profile.anchors.main.x == 111 and WA.profile.raidTools.note == "KEEP CLASS SETTINGS" and WA.profile.click.enabled == true, "layout import changes the live character layout and keeps its class settings")
ASSERT_T(WA.db.shared.layout and WA.db.shared.layout.anchors.main.x == 111 and WA.db.shared.layout.hud.scale == 1.25, "layout import saves the layout as the shared starting layout")
ASSERT_T(PS.status:find("layout to all characters", 1, true) ~= nil and PS.status:find("5 characters updated", 1, true) ~= nil and PS.statusKind == "ok", "layout import reports all updated characters")
WA.db.shared.account = WA.DefaultProfile()
WA.db.shared.account.anchors.main.x = 5
WA.db.shared.account.raidTools.note = "ACCOUNT PRESET"
WA.db.shared.account.click.enabled = true
local mageStart = WA:SharedStartProfile({ class = "MAGE", spec = 2 })
ASSERT_T(mageStart and mageStart.anchors.main.x == 111 and mageStart.hud.scale == 1.25 and mageStart.vertical == true and mageStart.groups.cooldown == false, "a new character of another class starts with the shared layout")
ASSERT_T(mageStart.raidTools.note == "ACCOUNT PRESET" and mageStart.click.enabled == true and mageStart.bars ~= nil, "shared layout keeps account preset class settings for new characters")
WA.db.shared.account = nil
WA.db.profiles["Druid - TestRealm"].bars = druidBarsBefore

-- Reset first, then render the profiles page and use the real buttons.
WA:ResetProfile()
ASSERT_T(WA.profile.hud.scale == 1.0 and WA.db.chars[curKey] and WA.db.chars[curKey].spec == 2, "profile reset keeps class and spec metadata")
PS.scope = "spec"; PS.code = ""; PS:SetStatus("", "info")
WA.Options:Open("profiles")
local function FindByText(label, kind)
    local stack = { WA.Options.pageFrame }
    while #stack > 0 do
        local f = table.remove(stack)
        if f ~= WA.Options.pageFrame and f._kind == kind and f.label and f.label:GetText() == label then return f end
        for _, ch in ipairs(f._children or {}) do if ch._children then stack[#stack + 1] = ch end end
    end
    return nil
end
local function FindEditBox()
    local stack = { WA.Options.pageFrame }
    while #stack > 0 do
        local f = table.remove(stack)
        if f._kind == "EditBox" then return f end
        for _, ch in ipairs(f._children or {}) do if ch._children then stack[#stack + 1] = ch end end
    end
    return nil
end
local linesProf = {}
WA.Widgets._capture = linesProf
WA.Options:RefreshPage()
WA.Widgets._capture = nil
local profText = table.concat(linesProf, "\n")
ASSERT_T(profText:find("Import and export", 1, true) and profText:find("IMPORT TO", 1, true) and profText:find("Replaces settings on saved Marksmanship Hunter characters", 1, true), "profiles page shows import/export controls and the selected scope")
local exportBtn = FindByText("Export settings", "Button")
ASSERT_T(exportBtn ~= nil and FindByText("Export layout", "Button") ~= nil and FindByText("Import settings", "Button") ~= nil, "profiles page has export settings, export layout and import buttons")
exportBtn._scripts.OnClick(exportBtn)
ASSERT_T(PS.code:find("^WAS1%.") ~= nil and PS.status:find("Exported", 1, true) ~= nil, "export button fills the code and reports it")
local layoutBtn = FindByText("Export layout", "Button")
layoutBtn._scripts.OnClick(layoutBtn)
ASSERT_T(PS.code:find("^WAL1%.") ~= nil and PS.status:find("layout", 1, true) ~= nil and PS.status:find("all characters", 1, true) ~= nil, "export layout button fills a WAL1 code and explains its scope")
local layoutImportBtn = FindByText("Import settings", "Button")
layoutImportBtn._scripts.OnClick(layoutImportBtn)
ASSERT_T(PS.status:find("apply this layout to all characters", 1, true) ~= nil and PS.status:find("Class settings stay unchanged", 1, true) ~= nil, "layout import asks for confirmation and names its all-character scope")
local confirmLayoutBtn = FindByText("Confirm import", "Button")
ASSERT_T(confirmLayoutBtn ~= nil, "layout import button changes to Confirm import")
confirmLayoutBtn._scripts.OnClick(confirmLayoutBtn)
ASSERT_T(PS.lastImportScope == "layout" and PS.status:find("Imported layout to all characters", 1, true) ~= nil and PS.statusKind == "ok", "confirming a layout import applies it from the profiles page")
local charBtn = FindByText("Character", "Button")
ASSERT_T(charBtn ~= nil and FindByText("Import settings", "Button") ~= nil, "scope buttons are on the profiles page")
charBtn._scripts.OnClick(charBtn)
ASSERT_T(PS.scope == "character", "scope button selects the character scope")
local box = FindEditBox()
ASSERT_T(box ~= nil and box:GetText() == PS.code, "the code box keeps the exported code")
ASSERT_T(box ~= nil and box._multiline == false and box:GetHeight() == 38, "the code box is single line and short so long codes do not cover the buttons")
box:SetText(codeChar)
box._scripts.OnTextChanged(box, true)
ASSERT_T(PS.code == codeChar, "editing the code box updates the pending code")
local importBtn = FindByText("Import settings", "Button")
importBtn._scripts.OnClick(importBtn)
ASSERT_T(PS.status:find("Click Confirm import again", 1, true) ~= nil and WA.profile.hud.scale == 1.0, "first import click asks for confirmation")
local confirmBtn = FindByText("Confirm import", "Button")
ASSERT_T(confirmBtn ~= nil, "import button changes to Confirm import")
confirmBtn._scripts.OnClick(confirmBtn)
ASSERT_T(WA.profile.hud.scale == 1.66 and PS.status:find("Imported settings to Tester - TestRealm", 1, true) ~= nil and PS.statusKind == "ok", "second import click applies the settings")
WA.Options:Close()
WA.db.profiles["Alt - TestRealm"] = nil; WA.db.chars["Alt - TestRealm"] = nil
WA.db.profiles["Surv - TestRealm"] = nil; WA.db.chars["Surv - TestRealm"] = nil
WA.db.profiles["Druid - TestRealm"] = nil; WA.db.chars["Druid - TestRealm"] = nil
WA.db.profiles["NoMeta - TestRealm"] = nil
WA.db.shared = { class = {}, spec = {} }
PS.scope = "spec"; PS.code = ""; PS.confirmScope = nil; PS.confirmCode = nil; PS:SetStatus("", "info")
WA.profile.hud.scale = saveScale
WA.profile.raidTools.note = saveNote
WA.profile.click.enabled = saveClick
WA.profile.anchors.main.x = saveX
WA.profile.swingStyle = saveSwingStyle
WA.profile.resource = saveResource
WA.profile.hud.test = false
end)()

-- Boss Journal data and pages: drops, quests, abilities, tooltips.
;(function()
local info = WA.BossInfo
local J = WA.JournalData
ASSERT_T(J ~= nil and type(J) == "table", "journal data is loaded")
local packs, bosses, loot, quests, descs, entries = info:JournalCounts()
ASSERT_T(packs == 38 and entries == 401 and bosses == 346, "journal counts: " .. tostring(packs) .. " packs, " .. tostring(entries) .. " entries, " .. tostring(bosses) .. " bosses")
ASSERT_T(loot >= 2900 and quests == 547 and descs >= 30, "journal has all drops, quests and instance descriptions: " .. tostring(loot) .. " drops, " .. tostring(quests) .. " quests")
local tierSets = WA.JournalTierSets
ASSERT_T(type(tierSets) == "table" and #tierSets == 18 and #tierSets[1].pieces == 6 and #tierSets[1].crafted == 4, "journal exports 18 raid tier sets with pieces and crafted pieces")
local dm = J.deadmines
ASSERT_T(dm and dm.location == "Moonbrook, Westfall" and dm.level == "17-26" and dm.description:find("Defias", 1, true) ~= nil, "Deadmines overview data exists")
local rhahk = dm.bosses[1]
ASSERT_T(rhahk.name == "Rhahk'Zor" and #rhahk.loot >= 3, "Rhahk'Zor drops exist")
local rock
for _, it in ipairs(rhahk.loot) do if it[1] == 872 and it[2] == "Rockslicer" then rock = it end end
ASSERT_T(rock ~= nil and rock[3] == "Two-Hand, Axe" and rock[4] == 3 and type(rock[6]) == "number" and rock[6] > 0, "Rockslicer drop is listed with its slot, quality and drop chance")
ASSERT_T(math.abs(rock[6] - 32.28) < 0.01 and rock[8] == "wowhead", "Rockslicer uses the updated estimated drop chance")
ASSERT_T(rhahk.level == 19 and rhahk.portrait == 14403 and #rhahk.loot == 4, "Rhahk'Zor has a level, portrait and merged loot list")
ASSERT_T(dm.minLevel == 17 and dm.maxLevel == 26 and dm.map == 36, "Deadmines has level range and map metadata")
local dmTrash, dmShared
for _, b in ipairs(dm.bosses) do
    if b.name == "Trash Drops" then dmTrash = b elseif b.name == "Shared Drops" then dmShared = b end
end
ASSERT_T(dmTrash and #dmTrash.loot > 5 and dmShared and #dmShared.loot > 0, "Deadmines includes trash and shared drop entries")
local hasLibSample = false
for _, pack in pairs(J) do for _, b in ipairs(pack.bosses or {}) do for _, it in ipairs(b.loot or {}) do if it[7] and it[7] > 0 and it[8] == "observed" then hasLibSample = true end end end end
ASSERT_T(hasLibSample, "journal includes observed drop chances with kill samples")
local lbrsNew, ubrsNew = false, false
for _, b in ipairs(J.lbrs.bosses or {}) do if b.name == "Pyroguard Emberseer" or b.name == "Goraluk Anvilcrack" then lbrsNew = true end end
for _, b in ipairs(J.ubrs.bosses or {}) do if b.name == "Mor Grayhoof" then ubrsNew = true end end
ASSERT_T(lbrsNew and ubrsNew, "updated loot adds missing bosses to Blackrock Spire wings")
local dmq
for _, q in ipairs(dm.quests) do if q.name == "Red Silk Bandanas" then dmq = q end end
ASSERT_T(dmq and dmq.objective and dmq.pickup and dmq.turnin and dmq.level == 17, "Deadmines quest has objective, pick-up, turn-in and level")
local barrow = J.barrow
ASSERT_T(barrow and barrow.kind == "raid" and barrow.bosses[1].name == "Chillhowl" and #barrow.bosses[1].loot > 5, "Barrow Deeps raid journal has boss loot")
local hasTrash = false
for _, b in ipairs(barrow.bosses) do if b.trash and b.name == "Trash Drops" and #b.loot > 0 then hasTrash = true end end
ASSERT_T(hasTrash, "raid trash drops are included")
local hyjalQuest
for _, q in ipairs(J.hyjal.quests) do if q.name == "The Wild King Must Die" then hyjalQuest = q end end
ASSERT_T(hyjalQuest ~= nil and hyjalQuest.objective ~= nil, "Hyjal Summit quest is included")
local onyBoss
for _, b in ipairs(J.onyxia.bosses) do if b.name == "Onyxia" then onyBoss = b end end
local onyHead
for _, it in ipairs(onyBoss and onyBoss.loot or {}) do if it[1] == 18423 and it[2] == "Head of Onyxia" then onyHead = it end end
ASSERT_T(onyBoss and #onyBoss.loot >= 40 and onyHead ~= nil and onyHead[5] == "" and type(onyHead[6]) == "number", "Onyxia loot is included with drop chances")
ASSERT_T(onyBoss.level == 60 and onyBoss.portrait == 8570 and J.onyxia.size == 40 and J.onyxia.minLevel == 60 and onyHead[8] == "observed", "Onyxia is a 40-player raid with a portrait, level and observed chances")
local bad
for key, d in pairs(J) do
    if #(d.bosses or {}) == 0 then bad = key .. " has no bosses" end
    for _, b in ipairs(d.bosses or {}) do
        if type(b.name) ~= "string" then bad = key .. " boss name" end
        if b.level ~= nil and type(b.level) ~= "number" then bad = key .. " boss level " .. tostring(b.name) end
        if b.portrait ~= nil and type(b.portrait) ~= "number" then bad = key .. " boss portrait " .. tostring(b.name) end
        for _, it in ipairs(b.loot or {}) do
            if type(it[1]) ~= "number" or type(it[2]) ~= "string" or type(it[4]) ~= "number" then bad = key .. " loot " .. tostring(it[2]) end
            if it[7] ~= nil and type(it[7]) ~= "number" then bad = key .. " loot sample " .. tostring(it[2]) end
            if it[8] ~= nil and type(it[8]) ~= "string" then bad = key .. " loot source " .. tostring(it[2]) end
        end
    end
    for _, q in ipairs(d.quests or {}) do
        if type(q.name) ~= "string" or type(q.id) ~= "number" then bad = key .. " quest" end
    end
end
ASSERT_T(bad == nil, "journal data is complete and well formed: " .. tostring(bad))
local packIconBad, bossIconBad, umbrinoth, trashIcon, questRewardIcon, sharedIcon, unconfirmedIcon = nil, nil, nil, nil, nil, nil, nil
for key, d in pairs(J) do
    if type(d.icon) ~= "string" and type(d.icon) ~= "number" then packIconBad = key end
    for _, b in ipairs(d.bosses or {}) do
        if type(b.icon) ~= "string" and type(b.icon) ~= "number" then bossIconBad = key .. ":" .. tostring(b.name) end
        if b.name == "Umbrinoth" then umbrinoth = b end
        if b.name == "Trash Drops" then trashIcon = b.icon end
        if b.name == "Quest Rewards" then questRewardIcon = b.icon end
        if b.name == "Shared Drops" then sharedIcon = b.icon end
        if b.name == "Unconfirmed Drops" then unconfirmedIcon = b.icon end
    end
end
ASSERT_T(packIconBad == nil and bossIconBad == nil, "every journal pack and boss entry has an icon: " .. tostring(packIconBad) .. " " .. tostring(bossIconBad))
ASSERT_T(umbrinoth and umbrinoth.icon == [[Interface\Icons\Spell_Fire_FelRainOfFire]] and umbrinoth.portrait == nil, "Umbrinoth has a dedicated icon without a portrait")
ASSERT_T(trashIcon == [[Interface\Icons\INV_Misc_Bone_HumanSkull_01]] and sharedIcon == [[Interface\Icons\INV_Misc_Bag_10]] and unconfirmedIcon == [[Interface\Icons\INV_Misc_QuestionMark]] and questRewardIcon == [[Interface\Icons\INV_Misc_Book_09]], "pseudo drop entries have dedicated icons")
local plunder, bonesnout, baron
for _, b in ipairs(J.hallofthanes.bosses or {}) do if b.name == "Plunder" then plunder = b end end
for _, b in ipairs(J.blackmaw.bosses or {}) do if b.name == "Bonesnout the Unbroken" then bonesnout = b end end
for _, b in ipairs(J.lordaeron.bosses or {}) do if b.name == "The Baron" then baron = b end end
ASSERT_T(plunder and plunder.tip:find("Clear a corner", 1, true) and not plunder.tip:find("Tank in", 1, true), "Plunder tip is written for the whole group")
ASSERT_T(bonesnout and bonesnout.tip:find("Stay outside melee range", 1, true) and not bonesnout.tip:find("Healers", 1, true), "Bonesnout tip is written for the whole group")
ASSERT_T(baron and baron.tip:find("Keep the group topped up", 1, true) and not baron.tip:find("Top up the tank", 1, true), "The Baron tip is written for the whole group")
ASSERT_T(info:TipFor({ npc = plunder.npc, name = plunder.name }) == plunder.tip and info:TipForNPC(bonesnout.npc) == bonesnout.tip, "boss tips use the normalized journal tip for panels and tooltips")

local function CaptureJournal(state)
    info.journal = state
    local lines = {}
    WA.Widgets._capture = lines
    local ok, err = xpcall(function() WA.Options:ShowPage("boss-journal") end, debug.traceback)
    WA.Widgets._capture = nil
    if not ok then return nil, err, lines end
    return table.concat(lines, "\n"), nil, lines
end
local function WalkFrames(root, out)
    out = out or {}
    for _, ch in ipairs(root._children or {}) do
        if ch._children then out[#out + 1] = ch; WalkFrames(ch, out) end
    end
    return out
end
local function HasTexture(root, needle)
    local stack = { root }
    while #stack > 0 do
        local f = table.remove(stack)
        if type(needle) == "number" then
            if f._tex == needle then return true end
        elseif type(f._tex) == "string" and f._tex:find(needle, 1, true) then
            return true
        end
        for _, ch in ipairs(f._children or {}) do stack[#stack + 1] = ch end
    end
    return false
end
WA.Options:Open("boss-journal")
local homeText, homeErr, homeLines = CaptureJournal(nil)
ASSERT_T(homeText ~= nil, "journal home renders: " .. tostring(homeErr))
ASSERT_T(homeText:find("Raids", 1, true) and homeText:find("Dungeons", 1, true) and homeText:find("The Barrow Deeps", 1, true) and homeText:find("The Deadmines", 1, true) and homeText:find("DROPS (", 1, true) == nil, "journal home lists raids and dungeons")
ASSERT_T(#homeLines > 100, "journal home has a searchable instance list, lines " .. tostring(#homeLines))
ASSERT_T(homeText:find("Search", 1, true) and homeText:find("Search dungeons, bosses, loot or quests", 1, true) and homeText:find("My level", 1, true) and homeText:find("All levels", 1, true), "journal home has search, level and type controls")
local function SetHome(query, kind, filter)
    info.journalHome = { query = query or "", kind = kind or "all", filter = filter or "all" }
end
SetHome("Rockslicer")
local searchText, searchErr = CaptureJournal(nil)
ASSERT_T(searchText ~= nil and searchText:find("SEARCH RESULTS", 1, true) and searchText:find("Item: Rockslicer", 1, true) and searchText:find("The Deadmines", 1, true), "journal search finds items and their instance: " .. tostring(searchErr))
SetHome("Chillhowl")
local bossSearch, bossSearchErr = CaptureJournal(nil)
ASSERT_T(bossSearch ~= nil and bossSearch:find("Boss: Chillhowl", 1, true) and bossSearch:find("The Barrow Deeps", 1, true), "journal search finds bosses: " .. tostring(bossSearchErr))
SetHome("Red Silk Bandanas")
local questSearch, questSearchErr = CaptureJournal(nil)
ASSERT_T(questSearch ~= nil and questSearch:find("Quest: Red Silk Bandanas", 1, true) and questSearch:find("The Deadmines", 1, true), "journal search finds quests: " .. tostring(questSearchErr))
SetHome("zzzznotfound")
local noneSearch, noneErr = CaptureJournal(nil)
ASSERT_T(noneSearch ~= nil and noneSearch:find("No instances, bosses, items or quests match", 1, true), "journal search reports empty results: " .. tostring(noneErr))
SetHome("", "raid", "all")
local raidHome, raidHomeErr = CaptureJournal(nil)
ASSERT_T(raidHome ~= nil and raidHome:find("The Barrow Deeps", 1, true) and raidHome:find("Onyxia's Lair", 1, true) and not raidHome:find("The Deadmines", 1, true), "raid filter shows only raids: " .. tostring(raidHomeErr))
SetHome("", "dungeon", "all")
local dungHome, dungHomeErr = CaptureJournal(nil)
ASSERT_T(dungHome ~= nil and dungHome:find("The Deadmines", 1, true) and not dungHome:find("The Barrow Deeps", 1, true), "dungeon filter shows only dungeons: " .. tostring(dungHomeErr))
local origUnitLevel = _G.UnitLevel
_G.UnitLevel = function() return 20 end
SetHome("", "all", "level")
local lvlHome, lvlHomeErr = CaptureJournal(nil)
_G.UnitLevel = origUnitLevel
ASSERT_T(lvlHome ~= nil and lvlHome:find("The Deadmines", 1, true) and not lvlHome:find("Onyxia's Lair", 1, true), "My level filter uses the player level: " .. tostring(lvlHomeErr))
SetHome("", "all", "all")
WA.Widgets._capture = {}
WA.Options:ShowPage("boss-journal")
WA.Widgets._capture = nil
local jBox
local jstack = { WA.Options.pageFrame }
while #jstack > 0 do
    local f = table.remove(jstack)
    if f ~= WA.Options.pageFrame and f._kind == "EditBox" then jBox = f end
    for _, ch in ipairs(f._children or {}) do if ch._children then jstack[#jstack + 1] = ch end end
end
ASSERT_T(jBox ~= nil, "journal home has a search box")
if jBox then
    jBox:SetText("Chillhowl")
    jBox._scripts.OnEnterPressed(jBox)
    ASSERT_T(info.journalHome.query == "Chillhowl", "search box Enter runs the journal search")
end
SetHome("Rockslicer")
WA.Widgets._capture = {}
WA.Options:ShowPage("boss-journal")
WA.Widgets._capture = nil
local searchRow
for _, f in ipairs(WalkFrames(WA.Options.pageFrame)) do
    if f._kind == "Button" and f.label and f.label:GetText():find("Item: Rockslicer", 1, true) then searchRow = f end
end
ASSERT_T(searchRow ~= nil, "search result rows are clickable")
if searchRow then searchRow._scripts.OnClick(searchRow) end
ASSERT_T(info.journal and info.journal.pack == "deadmines" and info.journal.tab == "bosses" and info.journal.boss == 1, "search result opens the source boss")
info.journal = nil
info.journalHome = nil
local ovText, ovErr = CaptureJournal({ pack = "deadmines", tab = "overview" })
ASSERT_T(ovText ~= nil, "journal overview renders: " .. tostring(ovErr))
ASSERT_T(ovText:find("Moonbrook, Westfall", 1, true) and ovText:find("BOSSES (9)", 1, true) and ovText:find("(trash)", 1, true) and ovText:find("(shared drops)", 1, true) and ovText:find("QUESTS (12)", 1, true) and ovText:find("Red Silk Bandanas", 1, true), "journal overview shows location, roster, tags and quest names")
local barrowOv, barrowOvErr = CaptureJournal({ pack = "barrow", tab = "overview" })
ASSERT_T(barrowOv ~= nil and barrowOv:find("BOSSES (9)", 1, true) and barrowOv:find("(secret boss)", 1, true) and barrowOv:find("(trash)", 1, true) and barrowOv:find("(unconfirmed drops)", 1, true) and barrowOv:find("(quest rewards)", 1, true), "overview roster shows boss, trash and reward tags: " .. tostring(barrowOvErr))
local onyOvText, onyOvErr = CaptureJournal({ pack = "onyxia", tab = "overview" })
ASSERT_T(onyOvText ~= nil and onyOvText:find("40-player", 1, true) and onyOvText:find("RAID TIER SETS (18)", 1, true) and onyOvText:find("Battlegear of Glory", 1, true), "raid overview shows player size and raid tier sets: " .. tostring(onyOvErr))
local bossText, bossErr = CaptureJournal({ pack = "deadmines", tab = "bosses" })
ASSERT_T(bossText ~= nil, "journal bosses tab renders: " .. tostring(bossErr))
ASSERT_T(bossText:find("Rhahk'Zor", 1, true) and bossText:find("Rockslicer", 1, true) and bossText:find("DROPS (" .. tostring(#rhahk.loot) .. ")", 1, true), "bosses tab shows bosses and their drops")
ASSERT_T(bossText:find("~32.28%", 1, true) and bossText:find("NPC " .. tostring(rhahk.npc), 1, true) and bossText:find("Trash Drops", 1, true) and bossText:find("Shared Drops", 1, true), "bosses tab shows estimated chances, NPC IDs and extra drop sources")
local shredderIdx
for i, b in ipairs(dm.bosses) do if b.name == "Sneed's Shredder" then shredderIdx = i end end
local shredText, shredErr = CaptureJournal({ pack = "deadmines", tab = "bosses", boss = shredderIdx })
ASSERT_T(shredText ~= nil and shredText:find("BOSS TIP", 1, true) and shredText:find("ABILITIES (", 1, true) and shredText:find("ID " .. tostring(dm.bosses[shredderIdx].spells[1]), 1, true), "boss detail shows the boss tip and ability lists with spell IDs: " .. tostring(shredErr))
ASSERT_T(HasTexture(WA.Options.pageFrame, dm.bosses[shredderIdx].icon) and HasTexture(WA.Options.pageFrame, "Spell_" .. tostring(dm.bosses[shredderIdx].spells[1])), "boss detail renders the boss icon and ability icons")
CaptureJournal({ pack = "deadmines", tab = "bosses" })
local trashIdx
for i, b in ipairs(dm.bosses) do if b.name == "Trash Drops" then trashIdx = i end end
local trashTabText, trashTabErr = CaptureJournal({ pack = "deadmines", tab = "bosses", boss = trashIdx })
ASSERT_T(trashTabText ~= nil and trashTabText:find("Trash drops", 1, true) and trashTabText:find("DROPS (" .. tostring(#dmTrash.loot) .. ")", 1, true), "boss selector shows trash and shared drop entries: " .. tostring(trashTabErr))
CaptureJournal({ pack = "deadmines", tab = "bosses", boss = 1 })
ASSERT_T(HasTexture(WA.Options.pageFrame, "Item_872") and HasTexture(WA.Options.pageFrame, rhahk.icon), "boss detail renders item icons and the boss header icon")
local rockRow
for _, f in ipairs(WalkFrames(WA.Options.pageFrame)) do
    if f._kind == "Frame" and f._scripts.OnEnter then
        for _, ch in ipairs(f._children or {}) do
            if ch._kind == "fontstring" and ch:GetText():find("Rockslicer", 1, true) then rockRow = f end
        end
    end
end
ASSERT_T(rockRow ~= nil, "drop rows have a tooltip handler")
if rockRow then
    rockRow._scripts.OnEnter(rockRow)
    local tip = table.concat(_G.GameTooltip.lines, "\n")
    ASSERT_T(_G.GameTooltip.shown == true and tip:find("Rockslicer", 1, true) and tip:find("Item ID: 872", 1, true) and tip:find("Estimated drop chance: ~32.28%", 1, true) and tip:find("Estimated from Wowhead Forever tooltip data.", 1, true) and tip:find("Rhahk'Zor", 1, true), "drop tooltip shows the item name, ID, estimated drop chance and boss")
    local origSetHyperlink = _G.GameTooltip.SetHyperlink
    _G.GameTooltip.SetHyperlink = function(self, link) self.lines[#self.lines + 1] = "HYPERLINK " .. tostring(link) end
    rockRow._scripts.OnEnter(rockRow)
    local htip = table.concat(_G.GameTooltip.lines, "\n")
    ASSERT_T(_G.GameTooltip.shown == true and htip:find("HYPERLINK item:872", 1, true) and htip:find("Item ID: 872", 1, true) and htip:find("Estimated drop chance: ~32.28%", 1, true) and htip:find("Drops from: Rhahk'Zor", 1, true), "drop tooltip adds ID, drop chance and boss after a hyperlink")
    _G.GameTooltip.SetHyperlink = origSetHyperlink
    rockRow._scripts.OnLeave(rockRow)
    ASSERT_T(_G.GameTooltip.shown == false, "drop tooltip hides on leave")
end
local spellRow
for _, f in ipairs(WalkFrames(WA.Options.pageFrame)) do
    if f._kind == "Frame" and f._scripts.OnEnter then
        for _, ch in ipairs(f._children or {}) do
            if ch._kind == "fontstring" and ch:GetText():find("ID 6304", 1, true) then spellRow = f end
        end
    end
end
ASSERT_T(spellRow ~= nil, "ability rows have a tooltip handler")
if spellRow then
    _G.GameTooltip.lines = {}
    spellRow._scripts.OnEnter(spellRow)
    local stip = table.concat(_G.GameTooltip.lines, "\n")
    ASSERT_T(_G.GameTooltip.shown == true and stip:find("Spell ID: 6304", 1, true), "ability tooltip shows the spell ID")
    local origSpellHyperlink = _G.GameTooltip.SetHyperlink
    _G.GameTooltip.SetHyperlink = function(self, link) self.lines[#self.lines + 1] = "HYPERLINK " .. tostring(link) end
    spellRow._scripts.OnEnter(spellRow)
    local hstip = table.concat(_G.GameTooltip.lines, "\n")
    ASSERT_T(_G.GameTooltip.shown == true and hstip:find("HYPERLINK spell:6304", 1, true) and hstip:find("Spell ID: 6304", 1, true), "ability tooltip adds the spell ID after a hyperlink")
    _G.GameTooltip.SetHyperlink = origSpellHyperlink
    spellRow._scripts.OnLeave(spellRow)
end
local qWithReward
for _, q in ipairs(dm.quests) do if q.objective and q.rewardItems and #q.rewardItems > 0 then qWithReward = q break end end
ASSERT_T(qWithReward ~= nil, "Deadmines has a quest with reward items")
local qText, qErr = CaptureJournal({ pack = "deadmines", tab = "quests" })
ASSERT_T(qText ~= nil, "journal quests tab renders: " .. tostring(qErr))
ASSERT_T(qText:find("QUESTS (12)", 1, true) and qText:find("Red Silk Bandanas", 1, true) and qText:find("Pick up", 1, true) and qText:find("Turn in", 1, true) and qText:find("Rewards", 1, true), "quests tab shows the quest list and details")
ASSERT_T(qText:find("Collecting Memories", 1, true) and qText:find("Story chain", 1, true), "quests tab lists all quests and a compact story chain")
local qwText, qwErr = CaptureJournal({ pack = "deadmines", tab = "quests", quest = qWithReward.id })
ASSERT_T(qWithReward and qwText ~= nil and qwText:find(qWithReward.name, 1, true) and qwText:find(qWithReward.rewardItems[1][2], 1, true) and qwText:find(qWithReward.objective:sub(1, 18), 1, true) ~= nil, "quests tab shows objectives and reward items: " .. tostring(qwErr))
ASSERT_T(qwText:find("Experience", 1, true) ~= nil and qwText:find("1250 XP", 1, true) ~= nil, "quests tab shows quest experience")
local origQuestLog = _G.C_QuestLog
_G.C_QuestLog = { IsQuestFlaggedCompleted = function(id) return id == 214 end }
local doneQText, doneQErr = CaptureJournal({ pack = "deadmines", tab = "quests", quest = 214 })
_G.C_QuestLog = origQuestLog
ASSERT_T(doneQText ~= nil and doneQText:find("Status: Completed", 1, true), "quest detail shows completion status when the game API is available: " .. tostring(doneQErr))
local lootText, lootErr = CaptureJournal({ pack = "deadmines", tab = "loot" })
ASSERT_T(lootText ~= nil and lootText:find("LOOT BROWSER", 1, true) and lootText:find("LOOT (", 1, true) and lootText:find("Rockslicer", 1, true) and lootText:find("Rhahk'Zor", 1, true) and lootText:find("Pattern: Murloc Scale Breastplate", 1, true), "loot browser shows all drops, sources and quality: " .. tostring(lootErr))
local rareLootText, rareLootErr = CaptureJournal({ pack = "deadmines", tab = "loot", lootQuality = "rare" })
ASSERT_T(rareLootText ~= nil and rareLootText:find("RARE", 1, true) and rareLootText:find("Rockslicer", 1, true) and not rareLootText:find("Pattern: Murloc Scale Breastplate", 1, true), "loot browser filters by quality: " .. tostring(rareLootErr))
local lootRow
for _, f in ipairs(WalkFrames(WA.Options.pageFrame)) do
    if f._kind == "Button" and f.label and f.label:GetText() == "Rockslicer" then lootRow = f end
end
ASSERT_T(lootRow ~= nil, "loot browser rows are clickable")
if lootRow then lootRow._scripts.OnClick(lootRow) end
ASSERT_T(info.journal and info.journal.tab == "bosses" and info.journal.boss == 1, "loot browser opens the item source boss")
info.journal = nil
local raidText, raidErr = CaptureJournal({ pack = "barrow", tab = "bosses" })
ASSERT_T(raidText ~= nil and raidText:find("Chillhowl", 1, true) and raidText:find("Trash Drops", 1, true) and raidText:find("Unconfirmed Drops", 1, true) and raidText:find("Quest Rewards", 1, true) and raidText:find("DROPS (", 1, true), "raid bosses tab shows bosses, trash drops, unconfirmed drops, quest rewards and loot: " .. tostring(raidErr))
local hqText, hqErr = CaptureJournal({ pack = "hyjal", tab = "quests" })
ASSERT_T(hqText ~= nil and hqText:find("The Wild King Must Die", 1, true), "Hyjal Summit quests tab shows its quest: " .. tostring(hqErr))
local onyText, onyErr = CaptureJournal({ pack = "onyxia", tab = "bosses" })
local onyReward
for _, it in ipairs(onyBoss and onyBoss.loot or {}) do if it[1] == 18406 and it[2] == "Onyxia Blood Talisman" then onyReward = it end end
ASSERT_T(onyReward ~= nil and onyReward[5] == "Quest reward: Head of Onyxia", "Onyxia quest reward items link to their quest")
ASSERT_T(onyText ~= nil and onyText:find("Head of Onyxia", 1, true) and onyText:find("Onyxia", 1, true) and onyText:find("61.1%", 1, true), "Onyxia raid bosses tab shows boss, loot and drop odds: " .. tostring(onyErr))
local brdText, brdErr = CaptureJournal({ pack = "brd", tab = "bosses" })
ASSERT_T(brdText ~= nil and brdText:find("Emperor Dagran Thaurissan", 1, true) and brdText:find("The Seven", 1, true) and brdText:find("BOSS LIST (32)", 1, true), "large dungeon bosses tab renders the full boss list: " .. tostring(brdErr))
info.journal = { pack = "deadmines", tab = "bad-tab" }
local fallbackText, fallbackErr = CaptureJournal({ pack = "deadmines", tab = "bad-tab" })
ASSERT_T(fallbackText ~= nil and fallbackText:find("BOSSES (9)", 1, true), "unknown journal tab falls back to the overview: " .. tostring(fallbackErr))
local infoText, infoErr = CaptureJournal(nil)
info.journal = { pack = "deadmines", tab = "bosses" }
WA.Options.searchIndex = nil
WA.Options:EnsureSearchIndex()
local sawBarrow, sawHome = false, false
for _, p in ipairs(WA.Options.searchIndex or {}) do
    if p.key == "boss-journal" then
        for _, line in ipairs(p.lines or {}) do
            if line:find("The Barrow Deeps", 1, true) then sawBarrow = true end
            if line:find("Rockslicer", 1, true) then sawHome = true end
        end
    end
end
ASSERT_T(info.journal and info.journal.pack == "deadmines" and sawBarrow and not sawHome, "search index builds the journal home even when an instance was open and keeps the journal state")
local journalResult
for _, res in ipairs(WA.Options:RunSearch("Boss Journal") or {}) do if res.key == "boss-journal" then journalResult = res end end
ASSERT_T(journalResult ~= nil and WA.Options:OpenSearchResult(journalResult) == true and info.journal == nil, "opening a journal search result resets the journal to the home list")
info.journal = nil
local function CaptureLoot(state)
    info.lootBrowser = state
    local lines = {}
    WA.Widgets._capture = lines
    local ok, err = xpcall(function() WA.Options:ShowPage("boss-loot") end, debug.traceback)
    WA.Widgets._capture = nil
    if not ok then return nil, err, lines end
    return table.concat(lines, "\n"), nil, lines
end
local homeLootText, homeLootErr = CaptureJournal(nil)
ASSERT_T(homeLootText ~= nil and homeLootText:find("Loot browser", 1, true), "journal home links to the loot browser: " .. tostring(homeLootErr))
local lbText, lbErr = CaptureLoot(nil)
ASSERT_T(lbText ~= nil and lbText:find("LOOT BROWSER", 1, true) and lbText:find("Search items, bosses, instances or item IDs", 1, true) and lbText:find("SOURCES (38)", 1, true) and lbText:find("The Deadmines", 1, true) and lbText:find("The Barrow Deeps", 1, true) and lbText:find("Tier sets", 1, true) and lbText:find("All qualities", 1, true), "loot browser lists every instance source: " .. tostring(lbErr))
local srcRow
for _, f in ipairs(WalkFrames(WA.Options.pageFrame)) do
    if f._kind == "Button" and f.label and f.label:GetText():find("The Deadmines", 1, true) then srcRow = f end
end
ASSERT_T(srcRow ~= nil, "loot browser source rows are clickable")
if srcRow then srcRow._scripts.OnClick(srcRow) end
ASSERT_T(info.journal and info.journal.pack == "deadmines" and info.journal.tab == "loot", "loot browser source opens the instance loot tab")
local slText, slErr = CaptureLoot({ query = "Rockslicer", kind = "all", quality = "all" })
ASSERT_T(slText ~= nil and slText:find("RESULTS (", 1, true) and slText:find("Rockslicer", 1, true) and slText:find("The Deadmines", 1, true) and slText:find("Rhahk'Zor", 1, true), "loot browser searches all drops and shows their sources: " .. tostring(slErr))
local slRow
for _, f in ipairs(WalkFrames(WA.Options.pageFrame)) do
    if f._kind == "Button" and f.label and f.label:GetText() == "Rockslicer" then slRow = f end
end
ASSERT_T(slRow ~= nil, "loot browser result rows are clickable")
if slRow then slRow._scripts.OnClick(slRow) end
ASSERT_T(info.journal and info.journal.pack == "deadmines" and info.journal.tab == "bosses" and info.journal.boss == 1, "loot browser result opens the source boss in the journal")
local raidSrc, raidSrcErr = CaptureLoot({ query = "", kind = "raid", quality = "all" })
ASSERT_T(raidSrc ~= nil and raidSrc:find("SOURCES (", 1, true) and raidSrc:find("The Barrow Deeps", 1, true) and not raidSrc:find("The Deadmines", 1, true), "loot browser raid group shows only raids: " .. tostring(raidSrcErr))
local rareHit, rareHitErr = CaptureLoot({ query = "Rockslicer", kind = "dungeon", quality = "rare" })
ASSERT_T(rareHit ~= nil and rareHit:find("Rockslicer", 1, true) and rareHit:find("RESULTS (", 1, true), "loot browser quality filter keeps matching drops: " .. tostring(rareHitErr))
local rareMiss, rareMissErr = CaptureLoot({ query = "Pattern: Murloc Scale Breastplate", kind = "dungeon", quality = "rare" })
ASSERT_T(rareMiss ~= nil and rareMiss:find("No items or tier sets match", 1, true) and not rareMiss:find("Rockslicer", 1, true), "loot browser quality filter hides lower quality drops: " .. tostring(rareMissErr))
local tierText, tierErr = CaptureLoot({ query = "", kind = "tier", quality = "all", setIndex = 1 })
ASSERT_T(tierText ~= nil and tierText:find("TIER SETS (18)", 1, true) and tierText:find("Battlegear of Glory", 1, true) and tierText:find("SET PIECES", 1, true) and tierText:find("Crafted alternatives", 1, true) and tierText:find("Helm of Glory", 1, true), "loot browser tier sets group shows sets and expands set pieces: " .. tostring(tierErr))
local gloryText, gloryErr = CaptureLoot({ query = "Glory", kind = "all", quality = "all" })
ASSERT_T(gloryText ~= nil and gloryText:find("RESULTS (", 1, true) and gloryText:find("Battlegear of Glory", 1, true), "loot browser search includes raid tier sets: " .. tostring(gloryErr))
local tierRow
for _, f in ipairs(WalkFrames(WA.Options.pageFrame)) do
    if f._kind == "Button" and f.label and f.label:GetText():find("Battlegear of Glory", 1, true) then tierRow = f end
end
ASSERT_T(tierRow ~= nil, "loot browser tier set results are clickable")
if tierRow then tierRow._scripts.OnClick(tierRow) end
ASSERT_T(info.lootBrowser and info.lootBrowser.kind == "tier" and info.lootBrowser.setIndex == 1, "tier set result opens the set in the tier sets group")
local lbSourceText, lbSourceErr = CaptureLoot(nil)
ASSERT_T(lbSourceText ~= nil and HasTexture(WA.Options.pageFrame, dm.icon), "loot browser source rows show instance icons: " .. tostring(lbSourceErr))
local lbItemText, lbItemErr = CaptureLoot({ query = "Rockslicer", kind = "all", quality = "all" })
ASSERT_T(lbItemText ~= nil and HasTexture(WA.Options.pageFrame, "Item_872"), "loot browser result rows show item icons: " .. tostring(lbItemErr))
local qDetailText, qDetailErr = CaptureJournal({ pack = "deadmines", tab = "quests", quest = qWithReward.id })
ASSERT_T(qDetailText ~= nil and HasTexture(WA.Options.pageFrame, questRewardIcon), "quest list and detail show the quest icon: " .. tostring(qDetailErr))
local umbIdx, barrowTrashIdx, barrowQuestIdx
for i, b in ipairs(barrow.bosses) do
    if b.name == "Umbrinoth" then umbIdx = i end
    if b.name == "Trash Drops" then barrowTrashIdx = i end
    if b.name == "Quest Rewards" then barrowQuestIdx = i end
end
local umbText, umbErr = CaptureJournal({ pack = "barrow", tab = "bosses", boss = umbIdx })
ASSERT_T(umbText ~= nil and umbText:find(umbrinoth.tip, 1, true) and HasTexture(WA.Options.pageFrame, umbrinoth.icon), "Umbrinoth detail shows its tip and dedicated icon: " .. tostring(umbErr))
local barrowTrashText, barrowTrashErr = CaptureJournal({ pack = "barrow", tab = "bosses", boss = barrowTrashIdx })
ASSERT_T(barrowTrashText ~= nil and HasTexture(WA.Options.pageFrame, trashIcon), "Trash Drops detail shows the skull icon: " .. tostring(barrowTrashErr))
local barrowQuestText, barrowQuestErr = CaptureJournal({ pack = "barrow", tab = "bosses", boss = barrowQuestIdx })
ASSERT_T(barrowQuestText ~= nil and HasTexture(WA.Options.pageFrame, questRewardIcon), "Quest Rewards detail shows the book icon: " .. tostring(barrowQuestErr))
CaptureLoot(nil)
local lbBox
local lbStack = { WA.Options.pageFrame }
while #lbStack > 0 do
    local f = table.remove(lbStack)
    if f ~= WA.Options.pageFrame and f._kind == "EditBox" then lbBox = f end
    for _, ch in ipairs(f._children or {}) do if ch._children then lbStack[#lbStack + 1] = ch end end
end
ASSERT_T(lbBox ~= nil, "loot browser has a search box")
if lbBox then
    lbBox:SetText("Chillhowl")
    lbBox._scripts.OnEnterPressed(lbBox)
    ASSERT_T(info.lootBrowser and info.lootBrowser.query == "Chillhowl", "loot browser search box Enter runs the search")
end
info.lootBrowser = { query = "Rockslicer", kind = "all", quality = "all" }
WA.Options.searchIndex = nil
WA.Options:EnsureSearchIndex()
local sawLootPage = false
for _, p in ipairs(WA.Options.searchIndex or {}) do
    if p.key == "boss-loot" then
        sawLootPage = true
        for _, line in ipairs(p.lines or {}) do
            if line:find("The Deadmines", 1, true) then sawLootPage = true end
        end
    end
end
ASSERT_T(sawLootPage and info.lootBrowser and info.lootBrowser.query == "Rockslicer", "search index builds the loot browser home and keeps its state")
local lootResult
for _, res in ipairs(WA.Options:RunSearch("Loot Browser") or {}) do if res.key == "boss-loot" then lootResult = res end end
ASSERT_T(lootResult ~= nil and WA.Options:OpenSearchResult(lootResult) == true and info.lootBrowser and info.lootBrowser.query == "" and info.lootBrowser.kind == "all" and info.lootBrowser.quality == "all", "opening a loot browser search result resets the loot browser")
info.journal = nil
info.lootBrowser = nil
WA.Widgets._capture = {}
WA.Options:ShowPage("boss-info")
WA.Widgets._capture = nil
ASSERT_T(info.journal == nil, "journal state resets cleanly")
local bossInfoLines = {}
WA.Widgets._capture = bossInfoLines
WA.Options:ShowPage("boss-info")
WA.Widgets._capture = nil
local bossInfoText = table.concat(bossInfoLines, "\n")
ASSERT_T(bossInfoText:find("Open Boss Journal", 1, true) and bossInfoText:find("drops and quests", 1, true) ~= nil, "Boss Info page links to the full Boss Journal")
WA.Options:Close()
info.journal = nil
end)()

print("errors:", #errors)
for _, e in ipairs(errors) do print("  ERROR:", e) end
if #errors > 0 then os.exit(1) end
print("MOCK TEST PASSED")
