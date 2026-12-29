-- WildAuras - Gear & Trinkets: equipment set bar, trinket and weapon bar with
-- item picker, cooldowns and automatic gear swaps with previous-gear restore.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local R = WA.Runtime

local gear = {
    id = "gear",
    secondary = true,
    title = "Gear & Trinkets",
    enabled = false,
    available = true,
    setButtons = {},
    trinketButtons = {},
}
WA.Gear = gear
WA.Host:RegisterModule(gear)

local FIRST_SLOT, LAST_SLOT = 1, 19
local EMPTY_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local DEFAULT_SET_ICON = 134400
local TRINKET_LISTS = { trinkets = { 13, 14 }, both = { 13, 14, 16, 17 }, weapons = { 16, 17 } }
local TRINKET_CHOICES = {
    { key = "trinkets", label = "Trinkets" },
    { key = "both", label = "Trinkets + Weapons" },
    { key = "weapons", label = "Weapons" },
}
local SLOT_NAMES = {
    [13] = "Trinket 1", [14] = "Trinket 2", [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged / Relic",
}
local RULES = {
    { key = "mounted", label = "Mounted", desc = "While you are on a mount (a taxi does not count)." },
    { key = "drinking", label = "Drinking", desc = "While you have a drink aura." },
    { key = "forms", label = "Shapeshift form / stance", desc = "Each form or stance can have its own gear set." },
    { key = "dungeon", label = "Dungeon", desc = "Inside a dungeon." },
    { key = "raid", label = "Raid", desc = "Inside a raid." },
    { key = "battleground", label = "Battleground", desc = "Inside a battleground or arena." },
    { key = "profession", label = "Profession window", desc = "While a crafting window is open." },
    { key = "gathering", label = "Gathering mode", desc = "While Gathering mode is on and you are outdoors." },
    { key = "resting", label = "Resting", desc = "While resting in an inn or city." },
    { key = "primary", label = "Primary talent group", desc = "While talent group 1 is active." },
    { key = "secondary", label = "Secondary talent group", desc = "While talent group 2 is active." },
    { key = "world", label = "Open world", desc = "Outdoors and not in an instance. Used as the base gear to return to." },
}
local RULE_KEYS = {}
for _, rule in ipairs(RULES) do RULE_KEYS[#RULE_KEYS + 1] = rule.key end

local FIT = {
    [13] = { INVTYPE_TRINKET = true },
    [14] = { INVTYPE_TRINKET = true },
    [16] = { INVTYPE_WEAPON = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true },
    [17] = { INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true },
    [18] = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true, INVTYPE_RELIC = true, INVTYPE_WAND = true },
}

local function Trim(text)
    return (tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function Prof()
    local prof = WA.profile
    if type(prof) ~= "table" then return nil end
    local g = prof.gear
    if type(g) ~= "table" then g = {}; prof.gear = g end
    if g.enabled == nil then g.enabled = true end
    if g.bar == nil then g.bar = true end
    if g.trinketBar == nil then g.trinketBar = true end
    if U.Number(g.size) == nil then g.size = 32 end
    if U.Number(g.spacing) == nil then g.spacing = 4 end
    if U.Number(g.trinketSize) == nil then g.trinketSize = 36 end
    if U.Number(g.trinketSpacing) == nil then g.trinketSpacing = 4 end
    if not TRINKET_LISTS[g.trinketSlots] then g.trinketSlots = "trinkets" end
    if g.trinketCooldown == nil then g.trinketCooldown = true end
    if g.trinketCountdown == nil then g.trinketCountdown = true end
    if g.clickOff == nil then g.clickOff = false end
    if type(g.previous) ~= "table" then g.previous = {} end
    if type(g.auto) ~= "table" then g.auto = {} end
    local a = g.auto
    if a.enabled == nil then a.enabled = true end
    for _, key in ipairs(RULE_KEYS) do
        if key ~= "forms" and type(a[key]) ~= "string" then a[key] = "" end
    end
    if type(a.forms) ~= "table" then a.forms = {} end
    return g
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() == true
end

local function Dead()
    if not UnitIsDeadOrGhost then return false end
    local ok, dead = pcall(UnitIsDeadOrGhost, "player")
    if not (ok and dead == true) then return false end
    if UnitIsFeignDeath then
        local okF, feign = pcall(UnitIsFeignDeath, "player")
        if okF and feign == true then return false end
    end
    return true
end

local function SecretsBlocked()
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, v = pcall(C_Secrets.ShouldAurasBeSecret)
        return ok and v == true
    end
    return false
end

local function WornID(slot)
    if not GetInventoryItemID then return nil end
    local ok, v = pcall(GetInventoryItemID, "player", slot)
    return ok and U.Number(v) or nil
end

local function BagCount(id)
    id = tonumber(id)
    if not id then return 0 end
    if C_Item and C_Item.GetItemCount then
        local ok, n = pcall(C_Item.GetItemCount, id)
        if ok then return U.Number(n) or 0 end
    end
    if GetItemCount then
        local ok, n = pcall(GetItemCount, id, true)
        if ok then return U.Number(n) or 0 end
    end
    return 0
end

local function HasItem(id)
    if BagCount(id) > 0 then return true end
    for slot = FIRST_SLOT, LAST_SLOT do
        if WornID(slot) == id then return true end
    end
    return false
end

local function ItemName(id)
    return U.ItemName(id) or ("Item " .. tostring(id or 0))
end

local function ItemTexture(id)
    return U.ItemIcon(id) or EMPTY_ICON
end

local function EquipLoc(id)
    if not (C_Item and C_Item.GetItemInfoInstant) then return nil end
    local ok, a, b, c, d = pcall(C_Item.GetItemInfoInstant, id)
    if not ok then return nil end
    if type(a) == "table" then return U.Str(a.equipLoc or a[4]) end
    return U.Str(d)
end

local function FitsSlot(id, slot)
    local loc = EquipLoc(id)
    local fit = FIT[slot]
    return loc ~= nil and fit ~= nil and fit[loc] == true
end

local function SetInfo(id)
    id = tonumber(id)
    if not id or not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetInfo) then return nil end
    local ok, name, icon, setID, equipped, numItems, _, _, numLost = pcall(C_EquipmentSet.GetEquipmentSetInfo, id)
    if not ok then return nil end
    name = U.Str(name)
    if not name then return nil end
    if U.IsSecret(icon) then icon = nil end
    if type(icon) ~= "string" and type(icon) ~= "number" then icon = nil end
    return {
        id = U.Number(setID) or id,
        name = name,
        icon = icon,
        equipped = equipped == true,
        items = U.Number(numItems) or 0,
        lost = U.Number(numLost) or 0,
    }
end

local function Sets()
    local out = {}
    if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs) then return out end
    local ok, ids = pcall(C_EquipmentSet.GetEquipmentSetIDs)
    if not ok or type(ids) ~= "table" then return out end
    for _, raw in ipairs(ids) do
        local info = SetInfo(U.Number(raw))
        if info then out[#out + 1] = info end
    end
    table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
    return out
end

local function SetByName(name)
    if type(name) ~= "string" or name == "" then return nil end
    if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetID) then return nil end
    local ok, id = pcall(C_EquipmentSet.GetEquipmentSetID, name)
    return ok and U.Number(id) or nil
end

local function IsWorn(id)
    local info = SetInfo(id)
    return info ~= nil and info.equipped == true
end

local function MissingCount(id)
    if not (C_EquipmentSet and C_EquipmentSet.GetItemIDs and C_EquipmentSet.GetIgnoredSlots) then return 0 end
    local ok, ids = pcall(C_EquipmentSet.GetItemIDs, id)
    if not ok or type(ids) ~= "table" then return 0 end
    local okI, ignored = pcall(C_EquipmentSet.GetIgnoredSlots, id)
    if not okI or type(ignored) ~= "table" then ignored = {} end
    local missing = 0
    for slot, rawID in pairs(ids) do
        local itemID = U.Number(rawID)
        local s = U.Number(slot)
        if itemID and itemID > 0 and s and not ignored[slot] and not ignored[s] then
            if not HasItem(itemID) then missing = missing + 1 end
        end
    end
    return missing
end

local function Snapshot()
    local t = {}
    for slot = FIRST_SLOT, LAST_SLOT do
        local id = WornID(slot)
        if id then t[slot] = id end
    end
    return t
end

local function FreeBag()
    local firstBag = BACKPACK_CONTAINER or 0
    local lastBag = NUM_BAG_SLOTS or 4
    if not (C_Container and C_Container.GetContainerNumFreeSlots) then return firstBag end
    for bag = firstBag, lastBag do
        local ok, count, family = pcall(C_Container.GetContainerNumFreeSlots, bag)
        count = ok and U.Number(count) or 0
        if count > 0 and (family == nil or family == 0) then return bag end
    end
    return nil
end

local function TakeOffSlot(slot, quiet)
    if not PickupInventoryItem then return false end
    local bag = FreeBag()
    if not bag then
        if not quiet then
            WA:Print("No room in your bags to take off " .. ItemName(WornID(slot) or 0) .. ".")
        end
        return false
    end
    local ok = pcall(PickupInventoryItem, slot)
    if not ok then return false end
    if bag == (BACKPACK_CONTAINER or 0) then
        if PutItemInBackpack then pcall(PutItemInBackpack) end
    elseif PutItemInBag and C_Container and C_Container.ContainerIDToInventoryID then
        local okID, inv = pcall(C_Container.ContainerIDToInventoryID, bag)
        if okID and inv then pcall(PutItemInBag, inv) end
    end
    return true
end

local function EquipByID(id, slot)
    if not id then return false end
    if C_Item and C_Item.EquipItemByName then
        local ok, res = pcall(C_Item.EquipItemByName, id, slot)
        if ok and res ~= false then return true end
    end
    if EquipItemByName then
        local ok, res = pcall(EquipItemByName, id, slot)
        if ok and res ~= false then return true end
    end
    return false
end

local function RestoreSnapshot(snap, quiet)
    if type(snap) ~= "table" then return false end
    local okAll = true
    for slot = FIRST_SLOT, LAST_SLOT do
        local target = tonumber(snap[slot] or snap[tostring(slot)]) or 0
        local worn = WornID(slot) or 0
        if target ~= worn then
            if target == 0 then
                if worn ~= 0 and not TakeOffSlot(slot, quiet) then okAll = false end
            elseif not HasItem(target) then
                okAll = false
                if not quiet then
                    WA:Print(ItemName(target) .. " is not in your bags, so it was not put back.")
                end
            elseif not EquipByID(target, slot) then
                okAll = false
            end
        end
    end
    return okAll
end

local function SendTarget(target)
    if type(target) == "number" then target = { kind = "set", id = target } end
    if type(target) ~= "table" then return false end
    if target.kind == "set" then
        local id = U.Number(target.id)
        if not id then return false end
        if IsWorn(id) then return true end
        if C_EquipmentSet and C_EquipmentSet.UseEquipmentSet then
            local ok, res = pcall(C_EquipmentSet.UseEquipmentSet, id)
            return ok and res ~= false
        end
        return false
    elseif target.kind == "restore" then
        return RestoreSnapshot(target.snapshot)
    end
    return false
end

local function CurrentFormKey()
    if not GetShapeshiftForm then return nil end
    local ok, idx = pcall(GetShapeshiftForm)
    idx = ok and U.Number(idx) or 0
    if not idx or idx <= 0 then return nil end
    if GetShapeshiftFormInfo then
        local okI, a, b, c, d = pcall(GetShapeshiftFormInfo, idx)
        if okI then
            local spellID = U.Number(d)
            if spellID then return tostring(spellID) end
        end
    end
    return "form:" .. tostring(idx)
end

local function ShapeInfo(index)
    if not GetShapeshiftFormInfo then return nil, nil end
    local ok, a, b, c, d = pcall(GetShapeshiftFormInfo, index)
    if not ok then return nil, nil end
    local name = U.Str(b) or U.Str(a)
    local spellID = U.Number(d)
    return name, spellID
end

local function IsMountedNow()
    if not IsMounted then return false end
    local ok, mounted = pcall(IsMounted)
    if not (ok and U.Truthy(mounted)) then return false end
    if UnitOnTaxi then
        local okT, taxi = pcall(UnitOnTaxi, "player")
        if okT and U.Truthy(taxi) then return false end
    end
    return true
end

local function IsRestingNow()
    if not IsResting then return false end
    local ok, resting = pcall(IsResting)
    return ok and U.Truthy(resting) == true
end

local function InstanceNow()
    if not IsInInstance then return false, nil end
    local ok, inside, kind = pcall(IsInInstance)
    if not ok then return false, nil end
    return U.Truthy(inside) == true, U.Str(kind)
end

local function SpecGroupNow()
    if C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup then
        local ok, v = pcall(C_SpecializationInfo.GetActiveSpecGroup)
        if ok and U.Number(v) then return U.Number(v) end
    end
    if GetActiveTalentGroup then
        local ok, v = pcall(GetActiveTalentGroup)
        if ok and U.Number(v) then return U.Number(v) end
    end
    return nil
end

local function DrinkAura()
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local n1, n2 = "Drink", "Nutritious Drink"
        if C_Spell and C_Spell.GetSpellName then
            local ok, v = pcall(C_Spell.GetSpellName, 430)
            n1 = ok and U.Str(v) or n1
            local ok2, v2 = pcall(C_Spell.GetSpellName, 1249920)
            n2 = ok2 and U.Str(v2) or n2
        end
        local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", n1, "HELPFUL")
        if ok and a ~= nil then return true end
        local ok2, b = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", n2, "HELPFUL")
        return ok2 and b ~= nil
    elseif C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, 430)
        if ok and a ~= nil then return true end
        local ok2, b = pcall(C_UnitAuras.GetPlayerAuraBySpellID, 1249920)
        return ok2 and b ~= nil
    end
    return false
end

-- Gear module state and actions ----------------------------------------------
function gear:Active()
    if not self.enabled or type(WA.profile) ~= "table" then return false end
    local g = Prof()
    return g ~= nil and g.enabled ~= false
end

function gear:QueueRefresh()
    if C_Timer and C_Timer.After then
        C_Timer.After(0.4, function()
            if WA.Gear and WA.Gear.RefreshAll then WA.Gear:RefreshAll() end
        end)
    end
end

function gear:RefreshOptions()
    if WA.Options and WA.Options.IsOpen and WA.Options:IsOpen() and WA.Options.RefreshPage then
        WA.Options:RefreshPage()
    end
end

function gear:ClearAutoState()
    self.autoSetID, self.autoRule, self.autoBackup, self.autoWorldName = nil, nil, nil, nil
    local g = Prof()
    if g then g.autoState = nil end
end

function gear:SaveAutoState()
    local g = Prof()
    if not g then return end
    if not self.autoSetID then g.autoState = nil; return end
    g.autoState = {
        setID = self.autoSetID,
        rule = self.autoRule or "",
        worldName = self.autoWorldName or "",
        backup = self.autoBackup,
    }
end

function gear:LoadAutoState()
    local g = Prof()
    local s = g and type(g.autoState) == "table" and g.autoState or nil
    self.autoSetID = s and U.Number(s.setID) or nil
    self.autoRule = s and type(s.rule) == "string" and s.rule ~= "" and s.rule or nil
    self.autoWorldName = s and type(s.worldName) == "string" and s.worldName ~= "" and s.worldName or nil
    local b = s and s.backup
    if type(b) == "table" and ((b.kind == "set" and type(b.name) == "string") or (b.kind == "items" and type(b.slots) == "table")) then
        self.autoBackup = b
    else
        self.autoBackup = nil
    end
    if not self.autoSetID then self.autoRule, self.autoBackup, self.autoWorldName = nil, nil, nil end
end

function gear:QueueOrRun(target, quiet)
    if not self:Active() then return end
    if InCombat() or Dead() then
        self.pending = target
        if not quiet then
            WA:Print(Dead() and "Gear set equips when you are alive again." or "Gear set equips when combat ends.")
        end
        return
    end
    self.pending = nil
    SendTarget(target)
    self:QueueRefresh()
end

function gear:ResolvePending()
    local target = self.pending
    if not target or InCombat() or Dead() then return end
    if type(target) == "table" and target.kind == "set" and not SetInfo(target.id) then
        self.pending = nil
        return
    end
    self.pending = nil
    SendTarget(target)
    self:QueueRefresh()
end

function gear:ClickSet(id)
    local g = Prof()
    if not g or not self:Active() then return end
    local info = SetInfo(id)
    if not info then return end
    if g.clickOff and info.equipped then
        if type(g.previous) == "table" and next(g.previous) then
            local snap = g.previous
            g.previous = {}
            self:ClearAutoState()
            self:QueueOrRun({ kind = "restore", snapshot = snap }, false)
        else
            WA:Print("Nothing to put back. Equip a gear set first.")
        end
        return
    end
    if info.equipped then return end
    g.previous = Snapshot()
    self:ClearAutoState()
    self:QueueOrRun({ kind = "set", id = info.id }, false)
end

function gear:RefreshDrinking()
    if InCombat() or SecretsBlocked() then return end
    self.drinking = DrinkAura() and true or false
end

function gear:EvaluateRule()
    local g = Prof()
    if not g or g.auto.enabled == false then return nil end
    local a = g.auto
    local function Valid(name)
        if type(name) ~= "string" or name == "" then return nil end
        if not SetByName(name) then return nil end
        return name
    end
    local setName
    if a.mounted ~= "" and IsMountedNow() then
        setName = Valid(a.mounted)
        if setName then return setName, "mounted" end
    end
    if a.drinking ~= "" and self.drinking then
        setName = Valid(a.drinking)
        if setName then return setName, "drinking" end
    end
    if next(a.forms) then
        local formKey = CurrentFormKey()
        if formKey then
            setName = Valid(a.forms[formKey])
            if setName then return setName, "forms" end
        end
    end
    local inside, zone = InstanceNow()
    if a.dungeon ~= "" and inside and zone == "party" then
        setName = Valid(a.dungeon)
        if setName then return setName, "dungeon" end
    end
    if a.raid ~= "" and inside and zone == "raid" then
        setName = Valid(a.raid)
        if setName then return setName, "raid" end
    end
    if a.battleground ~= "" and inside and (zone == "pvp" or zone == "arena") then
        setName = Valid(a.battleground)
        if setName then return setName, "battleground" end
    end
    if a.profession ~= "" and self.profession then
        setName = Valid(a.profession)
        if setName then return setName, "profession" end
    end
    if a.gathering ~= "" and self.gathering and not inside then
        setName = Valid(a.gathering)
        if setName then return setName, "gathering" end
    end
    if a.resting ~= "" and IsRestingNow() then
        setName = Valid(a.resting)
        if setName then return setName, "resting" end
    end
    local group = SpecGroupNow()
    if group == 1 and a.primary ~= "" then
        setName = Valid(a.primary)
        if setName then return setName, "primary" end
    elseif group == 2 and a.secondary ~= "" then
        setName = Valid(a.secondary)
        if setName then return setName, "secondary" end
    end
    if a.world ~= "" and not inside then
        setName = Valid(a.world)
        if setName then return setName, "world" end
    end
    return nil
end

function gear:AutoSwap()
    if not self:Active() then return end
    local g = Prof()
    if not g or g.auto.enabled == false then return end
    if self.pending then return end
    if InCombat() or Dead() then return end
    local wantName, ruleKey = self:EvaluateRule()
    local wantID = wantName and SetByName(wantName) or nil
    if wantID and wantID == self.autoSetID and (ruleKey or nil) == (self.autoRule or nil) and IsWorn(wantID) then return end
    if not wantID then
        local backup = self.autoBackup
        if backup then
            if backup.kind == "set" then
                local baseID = backup.name and SetByName(backup.name)
                if baseID and not IsWorn(baseID) then
                    if not SendTarget({ kind = "set", id = baseID }) then self:QueueRefresh(); return end
                end
            elseif backup.kind == "items" then
                if not RestoreSnapshot(backup.slots, true) then self:QueueRefresh(); return end
            end
        end
        self:ClearAutoState()
    elseif ruleKey == "world" then
        if not IsWorn(wantID) and not SendTarget({ kind = "set", id = wantID }) then self:QueueRefresh(); return end
        self.autoBackup = nil
        self.autoSetID, self.autoRule, self.autoWorldName = wantID, "world", wantName
        self:SaveAutoState()
    else
        local newBackup
        if not self.autoSetID then
            if not IsWorn(wantID) then newBackup = { kind = "items", slots = Snapshot() } end
        elseif self.autoRule == "world" then
            newBackup = { kind = "set", name = self.autoWorldName }
        end
        if not IsWorn(wantID) and not SendTarget({ kind = "set", id = wantID }) then self:QueueRefresh(); return end
        if newBackup ~= nil then self.autoBackup = newBackup end
        self.autoSetID, self.autoRule = wantID, ruleKey
        self:SaveAutoState()
    end
    self:QueueRefresh()
end

function gear:ToggleGathering()
    local g = Prof()
    if not g then return end
    if not self.gathering then
        local setName = g.auto.gathering
        if type(setName) ~= "string" or setName == "" or not SetByName(setName) then
            WA:Print("Choose a gathering set under Automatic Swaps first.")
            return
        end
    end
    self.gathering = not self.gathering
    WA:Print(self.gathering and "Gathering mode on." or "Gathering mode off.")
    self:AutoSwap()
    self:RefreshOptions()
end

function gear:RunAutoNow()
    self:RefreshDrinking()
    self:AutoSwap(true)
    WA:Print(self:StatusText())
    self:RefreshOptions()
end

function gear:StatusText()
    local g = Prof()
    if not g then return "Gear & Trinkets is not ready." end
    local enabled = self.enabled and g.enabled ~= false
    local bits = { "Gear & Trinkets " .. (enabled and "on" or "off") }
    if not enabled then return table.concat(bits, ", ") .. "." end
    bits[#bits + 1] = "automatic swaps " .. (g.auto.enabled ~= false and "on" or "off")
    if self.autoSetID then
        local info = SetInfo(self.autoSetID)
        bits[#bits + 1] = "current automatic set: " .. (info and info.name or "?")
    elseif self.pending then
        bits[#bits + 1] = "a gear change is waiting for combat to end"
    else
        bits[#bits + 1] = "no automatic set active"
    end
    bits[#bits + 1] = "gathering mode " .. (self.gathering and "on" or "off")
    bits[#bits + 1] = tostring(#Sets()) .. " gear sets"
    return table.concat(bits, ", ") .. "."
end

function gear:SetEnabled(on)
    local g = Prof()
    if not g then return end
    g.enabled = on == true
    if on and not self.enabled then self:TryEnable() end
    self:Apply()
    WA:Print(on and "Gear & Trinkets on." or "Gear & Trinkets off.")
    self:RefreshOptions()
end

function gear:SetBarOn(on)
    local g = Prof()
    if not g then return end
    g.bar = on == true
    self:RefreshBar()
end

function gear:SetTrinketBarOn(on)
    local g = Prof()
    if not g then return end
    g.trinketBar = on == true
    self:RefreshTrinkets()
end

function gear:AdjustSize(field, delta)
    local g = Prof()
    if not g then return end
    local limits = field == "size" and { 20, 64 } or { 24, 64 }
    local value = (U.Number(g[field]) or 32) + delta
    g[field] = math.max(limits[1], math.min(limits[2], value))
    self:RefreshAll()
    self:RefreshOptions()
end

function gear:CycleTrinketSlots()
    local g = Prof()
    if not g then return end
    local current = g.trinketSlots
    local index = 1
    for i, choice in ipairs(TRINKET_CHOICES) do
        if choice.key == current then index = i; break end
    end
    local nextChoice = TRINKET_CHOICES[(index % #TRINKET_CHOICES) + 1]
    g.trinketSlots = nextChoice.key
    self:RefreshTrinkets()
    self:RefreshOptions()
end

function gear:SetAutoRule(key, setName)
    local g = Prof()
    if not g or type(key) ~= "string" then return end
    setName = Trim(setName)
    if key:sub(1, 5) == "form:" then
        g.auto.forms[key:sub(6)] = setName ~= "" and setName or nil
    elseif key == "forms" then
        return
    else
        g.auto[key] = setName
    end
    self:AutoSwap()
    self:RefreshOptions()
end

function gear:ShapeForms()
    local out = {}
    if not GetNumShapeshiftForms then return out end
    local ok, num = pcall(GetNumShapeshiftForms)
    num = ok and U.Number(num) or 0
    for i = 1, math.min(num or 0, 12) do
        local name, spellID = ShapeInfo(i)
        out[#out + 1] = { key = spellID and tostring(spellID) or ("form:" .. tostring(i)), name = name or ("Form " .. tostring(i)) }
    end
    return out
end

-- Events and profile changes --------------------------------------------------
function gear:CreateEvents()
    if self.events then return end
    local f = CreateFrame("Frame")
    self.events = f
    f:SetScript("OnEvent", function(_, event, ...) gear:OnEvent(event, ...) end)
    local events = {
        "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_MOUNT_DISPLAY_CHANGED",
        "PLAYER_UPDATE_RESTING", "UPDATE_SHAPESHIFT_FORM", "ACTIVE_TALENT_GROUP_CHANGED",
        "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "PLAYER_ALIVE", "PLAYER_UNGHOST",
        "PLAYER_EQUIPMENT_CHANGED", "EQUIPMENT_SETS_CHANGED", "EQUIPMENT_SWAP_FINISHED",
        "BAG_UPDATE_COOLDOWN", "BAG_UPDATE_DELAYED", "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE",
    }
    for _, event in ipairs(events) do f:RegisterEvent(event) end
    if f.RegisterUnitEvent then
        pcall(f.RegisterUnitEvent, f, "UNIT_AURA", "player")
    else
        f:RegisterEvent("UNIT_AURA")
    end
end

function gear:OnTradeSkill(open)
    if open and C_TradeSkillUI then
        for _, name in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsNPCCrafting" }) do
            local fn = C_TradeSkillUI[name]
            if type(fn) == "function" then
                local ok, v = pcall(fn)
                if ok and v == true then return end
            end
        end
    end
    self.profession = open and true or false
    self:AutoSwap()
end

function gear:OnEvent(event, arg1)
    if not self:Active() then
        if event == "PLAYER_REGEN_ENABLED" then self:RefreshAll() end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        self:ResolvePending()
        self:AutoSwap()
        self:RefreshAll()
    elseif event == "PLAYER_REGEN_DISABLED" then
        self:ClosePicker()
        self:RefreshAll()
    elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        self:ResolvePending()
        self:AutoSwap()
        self:RefreshAll()
    elseif event == "UNIT_AURA" then
        -- The unit token can be hidden in combat; treat it as the player.
        if arg1 == nil or U.IsSecret(arg1) or arg1 == "player" then
            local before = self.drinking
            self:RefreshDrinking()
            if before ~= self.drinking then self:AutoSwap() end
        end
    elseif event == "TRADE_SKILL_SHOW" then
        self:OnTradeSkill(true)
    elseif event == "TRADE_SKILL_CLOSE" then
        self:OnTradeSkill(false)
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        self:UpdateTrinketIcons()
        self:RefreshAll()
    elseif event == "BAG_UPDATE_COOLDOWN" or event == "BAG_UPDATE_DELAYED" then
        self:UpdateCooldowns()
        self:UpdatePickerCooldowns()
    elseif event == "EQUIPMENT_SWAP_FINISHED" then
        self:QueueRefresh()
    elseif event == "EQUIPMENT_SETS_CHANGED" then
        self:RefreshAll()
    elseif event == "PLAYER_MOUNT_DISPLAY_CHANGED" or event == "PLAYER_UPDATE_RESTING" or event == "UPDATE_SHAPESHIFT_FORM"
        or event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" then
        self:RefreshDrinking()
        self:AutoSwap()
        self:RefreshAll()
    else
        self:RefreshAll()
    end
end

function gear:TryEnable()
    if self.enabled then return end
    self.enabled = true
    self:CreateEvents()
    if type(WA.profile) == "table" then
        self:CreateFrames()
        self:Apply()
    end
end

function gear:CreateFrames()
    if self.barFrame then return end
    self.barFrame = R:CreateGroupFrame("gearSets")
    WA.Anchors:RegisterGroup("gearSets", self.barFrame, "GEAR SETS")
    self.trinketFrame = R:CreateGroupFrame("gearTrinkets")
    WA.Anchors:RegisterGroup("gearTrinkets", self.trinketFrame, "TRINKETS")
    self.barFrame:Hide()
    self.trinketFrame:Hide()
end

function gear:Apply()
    if type(WA.profile) ~= "table" then return end
    self:CreateFrames()
    self:ClosePicker()
    self.pending = nil
    self:LoadAutoState()
    self.drinking, self.profession = false, false
    self:RefreshDrinking()
    if not self:Active() then
        if not InCombat() then
            self.barFrame:Hide()
            self.trinketFrame:Hide()
        end
        WA.Anchors:SetGroupEnabled("gearSets", false)
        WA.Anchors:SetGroupEnabled("gearTrinkets", false)
        return
    end
    self:RefreshAll()
    self:AutoSwap()
end

function gear:OnProfileChanged()
    if not self.enabled then return end
    if type(WA.profile) == "table" then
        self:CreateFrames()
        self:Apply()
    end
end

function gear:OnProfileReset()
    self:OnProfileChanged()
end

function gear:SetEditMode(on)
    self.editMode = on == true
    self:ClosePicker()
    self:RefreshAll()
end

function gear:RefreshAll()
    if not self.barFrame then return end
    self:RefreshBar()
    self:RefreshTrinkets()
end

-- Gear set bar ---------------------------------------------------------------
local function MakeBorder(btn)
    local edges = {}
    for i = 1, 4 do
        local tex = btn:CreateTexture(nil, "OVERLAY")
        tex:SetTexture(M.white)
        edges[i] = tex
    end
    edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(2)
    edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(2)
    edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(2)
    edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(2)
    return edges
end

local function SetBorder(edges, r, g, b, a)
    for _, tex in ipairs(edges or {}) do tex:SetVertexColor(r, g, b, a) end
end

function gear:SetButtonTooltip(btn)
    if not GameTooltip or not btn.info then return end
    local set = btn.info
    GameTooltip:SetOwner(btn, "ANCHOR_TOP")
    GameTooltip:SetText(set.name, 0.95, 0.97, 1)
    if set.equipped then GameTooltip:AddLine("Equipped", 0.40, 0.87, 0.62) end
    if (btn.missing or 0) > 0 then
        GameTooltip:AddLine(tostring(btn.missing) .. ((btn.missing == 1) and " item missing from your bags." or " items missing from your bags."),
            0.96, 0.42, 0.42)
    end
    if set.equipped and (Prof() or {}).clickOff then
        GameTooltip:AddLine("Click again to take it off and put back what you wore before.", 0.62, 0.70, 0.80, true)
    end
    GameTooltip:AddLine("Left click: equip. Shift+click: save current gear. Ctrl+click: rename. Right click: settings.",
        0.62, 0.70, 0.80, true)
    GameTooltip:Show()
end

local function NewSetButton(self)
    local btn = CreateFrame("Button", nil, self.barFrame)
    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints(btn)
    btn.bg:SetTexture(M.white)
    btn.bg:SetVertexColor(0.03, 0.05, 0.08, 0.95)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 2, -2)
    btn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.edges = MakeBorder(btn)
    btn.badge = W.FS(btn, "displaySemi", 11, C.red, "", "OUTLINE")
    btn.badge:SetPoint("BOTTOMRIGHT", -3, 3)
    btn.badge:SetJustifyH("RIGHT")
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("OnClick", function(self, mouse, down)
        if down == true or not self.setID then return end
        if mouse == "RightButton" then
            if WA.Options and WA.Options.Open then WA.Options:Open("gear-sets") end
        elseif IsShiftKeyDown and IsShiftKeyDown() then
            local ok, err = gear:SaveSet(self.setID)
            if not ok then WA:Print(err) end
        elseif IsControlKeyDown and IsControlKeyDown() then
            gear:PromptRename(self.setID)
        else
            gear:ClickSet(self.setID)
        end
    end)
    btn:SetScript("OnEnter", function(self) gear:SetButtonTooltip(self) end)
    btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return btn
end

function gear:RefreshBar()
    local g = Prof()
    if not g or not self.barFrame then return end
    local on = self:Active() and g.bar ~= false
    if WA.Anchors then WA.Anchors:SetGroupEnabled("gearSets", on) end
    if not on then
        if not InCombat() then self.barFrame:Hide() end
        return
    end
    local sets = Sets()
    local size = math.max(20, math.min(64, U.Number(g.size) or 32))
    local spacing = math.max(0, math.min(24, U.Number(g.spacing) or 4))
    for i, set in ipairs(sets) do
        local btn = self.setButtons[i]
        if not btn then btn = NewSetButton(self); self.setButtons[i] = btn end
        btn.setID = set.id
        btn.info = set
        btn.missing = MissingCount(set.id)
        btn.icon:SetTexture(set.icon or EMPTY_ICON)
        if set.equipped then
            SetBorder(btn.edges, 0.40, 0.87, 0.62, 1)
        elseif (btn.missing or 0) > 0 then
            SetBorder(btn.edges, 0.96, 0.42, 0.42, 0.9)
        else
            SetBorder(btn.edges, 0, 0, 0, 0.9)
        end
        btn.badge:SetText((btn.missing or 0) > 0 and tostring(btn.missing) or "")
        btn:Show()
        btn:SetSize(size, size)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", (i - 1) * (size + spacing), 0)
    end
    for i = #sets + 1, #self.setButtons do self.setButtons[i]:Hide() end
    local addSize = math.min(24, size)
    if not self.addButton then
        self.addButton = CreateFrame("Button", nil, self.barFrame)
        self.addButton.bg = self.addButton:CreateTexture(nil, "BACKGROUND")
        self.addButton.bg:SetAllPoints()
        self.addButton.bg:SetTexture(M.pill)
        W.Slice(self.addButton.bg, 8)
        self.addButton.bg:SetVertexColor(0.06, 0.10, 0.15, 0.95)
        self.addButton.label = W.FS(self.addButton, "displaySemi", 14, C.text, "+")
        self.addButton.label:SetPoint("CENTER", 0, 0)
        self.addButton:SetScript("OnClick", function() gear:PromptNewSet() end)
        self.addButton:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("New gear set", 0.95, 0.97, 1)
            GameTooltip:AddLine("Saves what you are wearing now as a new gear set.", 0.62, 0.70, 0.80, true)
            GameTooltip:Show()
        end)
        self.addButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    local addX = #sets > 0 and (#sets * size + (#sets - 1) * spacing + spacing) or 0
    self.addButton:Show()
    self.addButton:SetSize(addSize, addSize)
    self.addButton:ClearAllPoints()
    self.addButton:SetPoint("TOPLEFT", addX, -(size - addSize) / 2)
    local totalW = math.max(addSize, addX + addSize)
    WA.Anchors:SetBounds("gearSets", totalW, size, true)
    if not InCombat() then self.barFrame:Show() end
end

-- Trinket and weapon bar -----------------------------------------------------
function gear:SetTrinketTooltip(btn)
    if not GameTooltip then return end
    local slot = btn.inventorySlot
    local worn = WornID(slot)
    GameTooltip:SetOwner(btn, "ANCHOR_TOP")
    if worn and GameTooltip.SetItemByID then
        pcall(GameTooltip.SetItemByID, GameTooltip, worn)
    elseif worn then
        GameTooltip:SetText(ItemName(worn), 1, 1, 1)
    else
        GameTooltip:SetText(SLOT_NAMES[slot] or ("Slot " .. tostring(slot)), 0.95, 0.97, 1)
    end
    GameTooltip:AddLine("Left click to use this item. Right click to choose another item from your bags.", 0.62, 0.70, 0.80, true)
    GameTooltip:Show()
end

local function NewTrinketButton(self, slot)
    local btn = CreateFrame("Button", nil, self.trinketFrame, "SecureActionButtonTemplate")
    btn.inventorySlot = slot
    btn:RegisterForClicks("AnyUp")
    if btn.SetAttribute then btn:SetAttribute("item1", tostring(slot)) end
    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints(btn)
    btn.bg:SetTexture(M.white)
    btn.bg:SetVertexColor(0.03, 0.05, 0.08, 0.95)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 2, -2)
    btn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.edges = MakeBorder(btn)
    SetBorder(btn.edges, 0, 0, 0, 0.9)
    btn.cooldown = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
    btn.cooldown:SetAllPoints(btn)
    if btn.cooldown.SetDrawEdge then pcall(btn.cooldown.SetDrawEdge, btn.cooldown, false) end
    if btn.cooldown.SetSwipeColor then pcall(btn.cooldown.SetSwipeColor, btn.cooldown, 0.02, 0.03, 0.05, 0.72) end
    btn:SetScript("PostClick", function(self, mouse, down)
        if mouse == "RightButton" and down ~= true then gear:OpenPicker(self, self.inventorySlot) end
    end)
    btn:SetScript("OnEnter", function(self) gear:SetTrinketTooltip(self) end)
    btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return btn
end

function gear:UpdateTrinketIcons()
    for _, btn in pairs(self.trinketButtons) do
        if btn:IsShown() then
            local slot = btn.inventorySlot
            local worn = WornID(slot)
            local tex = EMPTY_ICON
            if worn then
                if GetInventoryItemTexture then
                    local ok, t = pcall(GetInventoryItemTexture, "player", slot)
                    if ok and t ~= nil and not U.IsSecret(t) then tex = t end
                end
                if tex == EMPTY_ICON then tex = ItemTexture(worn) end
            end
            btn.icon:SetTexture(tex)
        end
    end
end

function gear:UpdateCooldowns()
    local g = Prof()
    if not g then return end
    for _, btn in pairs(self.trinketButtons) do
        local cd = btn.cooldown
        if cd then
            if g.trinketCooldown == false then
                cd:Hide()
            elseif GetInventoryItemCooldown then
                local ok, start, duration, enable = pcall(GetInventoryItemCooldown, "player", btn.inventorySlot)
                start, duration, enable = ok and U.Number(start) or nil, ok and U.Number(duration) or nil, ok and U.Number(enable) or nil
                if start and duration and enable then
                    if enable ~= 0 and duration > 1.5 and start + duration > GetTime() then
                        cd:SetCooldown(start, duration)
                        cd:Show()
                    else
                        cd:Hide()
                    end
                end
            end
        end
    end
end

function gear:RefreshTrinkets()
    local g = Prof()
    if not g or not self.trinketFrame then return end
    local on = self:Active() and g.trinketBar ~= false
    if WA.Anchors then WA.Anchors:SetGroupEnabled("gearTrinkets", on) end
    if not on then
        self:ClosePicker()
        if not InCombat() then self.trinketFrame:Hide() end
        return
    end
    if InCombat() then
        self:UpdateTrinketIcons()
        self:UpdateCooldowns()
        return
    end
    self:ClosePicker()
    local list = TRINKET_LISTS[g.trinketSlots] or TRINKET_LISTS.trinkets
    local size = math.max(24, math.min(64, U.Number(g.trinketSize) or 36))
    local spacing = math.max(0, math.min(20, U.Number(g.trinketSpacing) or 4))
    local shown = 0
    for _, slot in ipairs(list) do
        local btn = self.trinketButtons[slot]
        if not btn then btn = NewTrinketButton(self, slot); self.trinketButtons[slot] = btn end
        local worn = WornID(slot)
        if worn or self.editMode then
            shown = shown + 1
            btn:Show()
            btn:SetSize(size, size)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", (shown - 1) * (size + spacing), 0)
            local tex = EMPTY_ICON
            if worn then
                if GetInventoryItemTexture then
                    local ok, t = pcall(GetInventoryItemTexture, "player", slot)
                    if ok and t ~= nil and not U.IsSecret(t) then tex = t end
                end
                if tex == EMPTY_ICON then tex = ItemTexture(worn) end
            end
            btn.icon:SetTexture(tex)
            if btn.SetAttribute then
                btn:SetAttribute("item1", tostring(slot))
                btn:SetAttribute("type1", worn and "item" or nil)
            end
            if btn.cooldown and btn.cooldown.SetHideCountdownNumbers then
                pcall(btn.cooldown.SetHideCountdownNumbers, btn.cooldown, g.trinketCountdown == false)
            end
        else
            btn:Hide()
        end
    end
    for slot, btn in pairs(self.trinketButtons) do
        local listed = false
        for _, s in ipairs(list) do if s == slot then listed = true; break end end
        if not listed then btn:Hide() end
    end
    local totalW = math.max(size, shown * size + math.max(0, shown - 1) * spacing)
    WA.Anchors:SetBounds("gearTrinkets", totalW, size, true)
    if not InCombat() then
        if shown == 0 and not self.editMode then self.trinketFrame:Hide() else self.trinketFrame:Show() end
    end
    self:UpdateCooldowns()
end

-- Item picker for a trinket or weapon slot ------------------------------------
local function NewPickerButton(picker)
    local btn = CreateFrame("Button", nil, picker)
    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints(btn)
    btn.bg:SetTexture(M.white)
    btn.bg:SetVertexColor(0.03, 0.05, 0.08, 0.95)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 2, -2)
    btn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.edges = MakeBorder(btn)
    btn.cooldown = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
    btn.cooldown:SetAllPoints(btn)
    if btn.cooldown.SetDrawEdge then pcall(btn.cooldown.SetDrawEdge, btn.cooldown, false) end
    btn:SetScript("OnClick", function(self)
        if InCombat() then WA:Print("Cannot change trinkets in combat."); return end
        local slot = gear.pickerSlot
        local id = self.itemID
        gear:ClosePicker()
        if slot and id and WornID(slot) ~= id then
            if EquipByID(id, slot) then gear:QueueRefresh() end
        end
    end)
    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetItemByID then
            pcall(GameTooltip.SetItemByID, GameTooltip, self.itemID)
        else
            GameTooltip:SetText(ItemName(self.itemID), 1, 1, 1)
        end
        GameTooltip:AddLine("Click to equip this item.", 0.62, 0.70, 0.80, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return btn
end

function gear:EnsurePicker()
    if self.picker then return self.picker end
    local f = CreateFrame("Frame", "WildAurasGearPicker", UIParent)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints(f)
    f.bg:SetTexture(M.card)
    W.Slice(f.bg, 12)
    f.bg:SetVertexColor(0.04, 0.06, 0.09, 0.98)
    f.title = W.FS(f, "bodySemi", 11, C.accent, "CHOOSE ITEM")
    f.title:SetPoint("TOPLEFT", 12, -10)
    f.empty = W.FS(f, "body", 11, C.dim, "No items in your bags fit this slot.")
    f.empty:SetPoint("CENTER", 0, 8)
    f.empty:Hide()
    f.buttons = {}
    f.close = W.Button(f, "Close", { height = 24, width = 74, fontSize = 11, onClick = function() gear:ClosePicker() end })
    f.close:SetPoint("BOTTOMRIGHT", -10, 8)
    if UISpecialFrames and not f._special then
        table.insert(UISpecialFrames, "WildAurasGearPicker")
        f._special = true
    end
    self.picker = f
    return f
end

function gear:ClosePicker()
    if self.picker and self.picker.Hide then self.picker:Hide() end
    self.pickerSlot = nil
    self.pickerAnchor = nil
end

function gear:UpdatePickerCooldowns()
    local picker = self.picker
    if not picker or not picker:IsShown() then return end
    local g = Prof()
    if not g then return end
    for _, btn in ipairs(picker.buttons) do
        if btn:IsShown() and btn.cooldown then
            if g.trinketCooldown == false then
                btn.cooldown:Hide()
            else
                local cd = btn.cooldown
                local start, duration
                if U.ItemCooldown then start, duration = U.ItemCooldown(btn.itemID) end
                if start and duration then
                    cd:SetCooldown(start, duration)
                    cd:Show()
                else
                    cd:Hide()
                end
            end
        end
    end
end

function gear:OpenPicker(btn, slot)
    if not self:Active() then return end
    if InCombat() then WA:Print("Cannot change trinkets in combat."); return end
    local picker = self:EnsurePicker()
    if picker:IsShown() and self.pickerSlot == slot and self.pickerAnchor == btn then
        self:ClosePicker()
        return
    end
    self.pickerSlot, self.pickerAnchor = slot, btn
    local items, seen = {}, {}
    local worn = WornID(slot)
    if worn then seen[worn] = true; items[1] = worn end
    if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemID then
        local firstBag, lastBag = BACKPACK_CONTAINER or 0, NUM_BAG_SLOTS or 4
        for bag = firstBag, lastBag do
            local ok, count = pcall(C_Container.GetContainerNumSlots, bag)
            count = ok and U.Number(count) or 0
            for i = 1, math.min(count or 0, 200) do
                local ok2, id = pcall(C_Container.GetContainerItemID, bag, i)
                id = ok2 and U.Number(id) or nil
                if id and not seen[id] and FitsSlot(id, slot) then
                    seen[id] = true
                    items[#items + 1] = id
                end
            end
        end
    end
    local cols = math.max(1, math.min(6, #items))
    local rows = math.max(1, math.ceil(#items / cols))
    local cell, gap, pad, top, bottom = 34, 5, 12, 28, 38
    local width = math.max(196, cols * cell + (cols - 1) * gap + pad * 2)
    local height = top + rows * cell + (rows - 1) * gap + 8 + bottom
    picker:SetSize(width, height)
    for i, itemID in ipairs(items) do
        local pb = picker.buttons[i]
        if not pb then pb = NewPickerButton(picker); picker.buttons[i] = pb end
        pb.itemID = itemID
        pb:Show()
        pb:ClearAllPoints()
        pb:SetSize(cell, cell)
        pb:SetPoint("TOPLEFT", pad + ((i - 1) % cols) * (cell + gap), -(top + math.floor((i - 1) / cols) * (cell + gap)))
        pb.icon:SetTexture(ItemTexture(itemID))
        if itemID == worn then
            SetBorder(pb.edges, 0.96, 0.78, 0.42, 1)
        else
            SetBorder(pb.edges, 0, 0, 0, 0.9)
        end
    end
    for i = #items + 1, #picker.buttons do picker.buttons[i]:Hide() end
    if #items == 0 then picker.empty:Show() else picker.empty:Hide() end
    picker.title:SetText((SLOT_NAMES[slot] or "Slot") .. "  \194\183  Choose from bags")
    picker.close:ClearAllPoints()
    picker.close:SetPoint("BOTTOMRIGHT", -pad, 8)
    picker:ClearAllPoints()
    local cy = 400
    if btn and btn.GetCenter then
        local ok, cx, y = pcall(btn.GetCenter, btn)
        if ok and U.Number(cx) and U.Number(y) then cy = y end
    end
    local screenH = 768
    if UIParent and UIParent.GetHeight then
        local ok, h = pcall(UIParent.GetHeight, UIParent)
        h = ok and U.Number(h) or nil
        if h and h > 0 then screenH = h end
    end
    if cy and cy > screenH * 0.58 then
        picker:SetPoint("TOP", btn, "BOTTOM", 0, -8)
    else
        picker:SetPoint("BOTTOM", btn, "TOP", 0, 8)
    end
    picker:Show()
    self:UpdatePickerCooldowns()
end

-- Set management -------------------------------------------------------------
function gear:CreateSet(name)
    name = Trim(name)
    if name == "" then return false, "Enter a set name first." end
    if InCombat() then return false, "Cannot change gear sets in combat." end
    if not (C_EquipmentSet and C_EquipmentSet.CreateEquipmentSet) then return false, "Equipment sets are not available." end
    if SetByName(name) then return false, "A gear set called " .. name .. " already exists." end
    local ok = pcall(C_EquipmentSet.CreateEquipmentSet, name, DEFAULT_SET_ICON)
    if not ok then return false, "Could not create the gear set." end
    self:RefreshAll()
    return true
end

function gear:SaveSet(id)
    local info = SetInfo(id)
    if not info then return false, "Gear set not found." end
    if InCombat() then return false, "Cannot change gear sets in combat." end
    if not (C_EquipmentSet and C_EquipmentSet.SaveEquipmentSet) then return false, "Equipment sets are not available." end
    local ok = pcall(C_EquipmentSet.SaveEquipmentSet, id)
    if not ok then return false, "Could not save the gear set." end
    WA:Print("Saved current gear into " .. info.name .. ".")
    self:RefreshAll()
    return true
end

function gear:RenameRuleReferences(oldName, newName)
    local g = Prof()
    if not g then return end
    for _, key in ipairs(RULE_KEYS) do
        if key ~= "forms" and g.auto[key] == oldName then g.auto[key] = newName end
    end
    for key, value in pairs(g.auto.forms) do
        if value == oldName then g.auto.forms[key] = newName end
    end
    local changed = false
    if self.autoWorldName == oldName then self.autoWorldName = newName; changed = true end
    if type(self.autoBackup) == "table" and self.autoBackup.kind == "set" and self.autoBackup.name == oldName then
        self.autoBackup.name = newName
        changed = true
    end
    if changed then self:SaveAutoState() end
end

function gear:ClearRuleReferences(name)
    local g = Prof()
    if not g then return end
    for _, key in ipairs(RULE_KEYS) do
        if key ~= "forms" and g.auto[key] == name then g.auto[key] = "" end
    end
    for key, value in pairs(g.auto.forms) do
        if value == name then g.auto.forms[key] = nil end
    end
    if self.autoWorldName == name then self.autoWorldName = nil end
end

function gear:RenameSet(id, newName)
    newName = Trim(newName)
    local info = SetInfo(id)
    if not info then return false, "Gear set not found." end
    if newName == "" then return false, "Enter a set name first." end
    if newName == info.name then return true end
    if InCombat() then return false, "Cannot change gear sets in combat." end
    local other = SetByName(newName)
    if other and other ~= id then return false, "A gear set called " .. newName .. " already exists." end
    if not (C_EquipmentSet and C_EquipmentSet.ModifyEquipmentSet) then return false, "Equipment sets are not available." end
    local icon = info.icon or DEFAULT_SET_ICON
    local ok = pcall(C_EquipmentSet.ModifyEquipmentSet, id, newName, icon)
    if not ok then return false, "Could not rename the gear set." end
    self:RenameRuleReferences(info.name, newName)
    self:RefreshAll()
    self:AutoSwap()
    return true
end

function gear:DeleteSet(id)
    local info = SetInfo(id)
    if not info then return false, "Gear set not found." end
    if InCombat() then return false, "Cannot change gear sets in combat." end
    if not (C_EquipmentSet and C_EquipmentSet.DeleteEquipmentSet) then return false, "Equipment sets are not available." end
    local ok = pcall(C_EquipmentSet.DeleteEquipmentSet, id)
    if not ok then return false, "Could not delete the gear set." end
    self:ClearRuleReferences(info.name)
    if self.autoSetID == id or (type(self.autoBackup) == "table" and self.autoBackup.kind == "set" and self.autoBackup.name == info.name) then
        self:ClearAutoState()
    end
    self:RefreshAll()
    return true
end

function gear:DisableGroup(key)
    local g = Prof()
    if key == "gearSets" then
        if g then g.bar = false end
        self:RefreshAll()
        self:RefreshOptions()
        return true
    elseif key == "gearTrinkets" then
        if g then g.trinketBar = false end
        self:RefreshAll()
        self:RefreshOptions()
        return true
    end
    return false
end

-- Prompt and confirm dialog ---------------------------------------------------
local prompt
local function EnsurePrompt()
    if prompt then return prompt end
    local f = CreateFrame("Frame", "WildAurasGearPrompt", UIParent)
    f:SetSize(380, 170)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(M.card)
    W.Slice(bg, 12)
    bg:SetVertexColor(0.04, 0.06, 0.09, 0.98)
    f.title = W.FS(f, "displaySemi", 15, C.text, "")
    f.title:SetPoint("TOPLEFT", 18, -14)
    f.message = W.FS(f, "body", 12, C.dim, "")
    f.message:SetPoint("TOPLEFT", 18, -56)
    f.message:SetWidth(344)
    f.message:SetWordWrap(true)
    f.message:SetJustifyH("LEFT")
    f.box = CreateFrame("EditBox", nil, f)
    f.box:SetSize(344, 32)
    f.box:SetPoint("TOPLEFT", 18, -56)
    local boxBG = f.box:CreateTexture(nil, "BACKGROUND")
    boxBG:SetAllPoints(f.box)
    boxBG:SetTexture(M.pillSoft)
    W.Slice(boxBG, 10)
    if f.box.SetAutoFocus then f.box:SetAutoFocus(false) end
    if f.box.SetMaxLetters then f.box:SetMaxLetters(48) end
    if f.box.SetTextInsets then f.box:SetTextInsets(10, 10, 6, 6) end
    if f.box.SetTextColor then f.box:SetTextColor(0.91, 0.93, 0.97, 1) end
    if f.box.SetFont then pcall(f.box.SetFont, f.box, M.fonts.body, 12.5, "") end
    f.accept = function()
        local text = f.box:GetText() or ""
        if f.onAccept then
            local ok = f.onAccept(text)
            if ok == false then return end
        end
        f:Hide()
    end
    f.ok = W.Button(f, "Save", { height = 28, width = 92, fontSize = 12, primary = true, onClick = function() f.accept() end })
    f.ok:SetPoint("BOTTOMRIGHT", -18, 14)
    f.cancel = W.Button(f, "Cancel", { height = 28, width = 92, fontSize = 12, onClick = function() f:Hide() end })
    f.cancel:SetPoint("RIGHT", f.ok, "LEFT", -8, 0)
    f.box:SetScript("OnEnterPressed", function() f.accept() end)
    f.box:SetScript("OnEscapePressed", function() f:Hide() end)
    f:SetScript("OnHide", function()
        if f.box.ClearFocus then f.box:ClearFocus() end
        f.onAccept = nil
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "WildAurasGearPrompt") end
    prompt = f
    return f
end

local function ShowPrompt(title, initial, okLabel, onAccept, message)
    local f = EnsurePrompt()
    f.title:SetText(title or "")
    f.onAccept = onAccept
    f.ok:SetButtonText(okLabel or "Save")
    if message then
        f.message:SetText(message)
        f.message:Show()
        f.box:Hide()
    else
        f.message:SetText("")
        f.message:Hide()
        f.box:SetText(initial or "")
        f.box:Show()
        if f.box.SetFocus then pcall(f.box.SetFocus, f.box) end
    end
    f:Show()
end

function gear:PromptNewSet()
    ShowPrompt("New gear set", "", "Create", function(text)
        local ok, err = gear:CreateSet(text)
        if not ok then WA:Print(err); return false end
        WA:Print("Gear set created: " .. Trim(text))
        gear:RefreshOptions()
        return true
    end)
end

function gear:PromptRename(id)
    local info = SetInfo(id)
    if not info then return end
    ShowPrompt("Rename gear set", info.name, "Rename", function(text)
        local ok, err = gear:RenameSet(id, text)
        if not ok then WA:Print(err); return false end
        gear:RefreshOptions()
        return true
    end)
end

function gear:PromptDelete(id)
    local info = SetInfo(id)
    if not info then return end
    ShowPrompt("Delete gear set", "", "Delete", function()
        local ok, err = gear:DeleteSet(id)
        if not ok then WA:Print(err); return false end
        gear:RefreshOptions()
        return true
    end, "Delete the gear set " .. info.name .. "? This cannot be undone.")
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

local function InfoCard(parent, y, text, width)
    width = width or 800
    local card = Card(parent, y, 52, M.cardSoft, width)
    local dot = card:CreateTexture(nil, "ARTWORK")
    dot:SetTexture(M.white)
    dot:SetSize(7, 7)
    dot:SetPoint("TOPLEFT", 18, -18)
    dot:SetVertexColor(0.31, 0.71, 1, 1)
    local fs = W.FS(card, "body", 11.5, C.dim, text)
    fs:SetPoint("TOPLEFT", 34, -13)
    fs:SetWidth(width - 62)
    fs:SetWordWrap(true)
    fs:SetJustifyH("LEFT")
    return y + 52 + 16
end

local function MakeEditBox(parent, x, y, width, height, text)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetSize(width, height)
    box:SetPoint("TOPLEFT", x, -y)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetTexture(M.pillSoft)
    W.Slice(bg, 10)
    if box.SetAutoFocus then box:SetAutoFocus(false) end
    if box.SetMaxLetters then box:SetMaxLetters(48) end
    if box.SetTextInsets then box:SetTextInsets(10, 10, 6, 6) end
    if box.SetTextColor then box:SetTextColor(0.91, 0.93, 0.97, 1) end
    if box.SetFont then pcall(box.SetFont, box, M.fonts.body, 12.5, "") end
    box:SetText(text or "")
    box:SetScript("OnEscapePressed", function(self) if self.ClearFocus then self:ClearFocus() end end)
    return box
end

local function RenderGearPage(page, width)
    width = width or 800
    local y = 2
    local g = Prof() or {}
    y = Heading(page, y, "Gear & Trinkets", "Gear sets, trinket bar and quick swaps",
        "Use your character's equipment sets from a movable bar. Use trinkets and weapons from a secure click bar, right click a slot to pick another item from your bags, and see cooldowns on the icons. Set automatic swaps on the Automatic Swaps page.", width)
    local rows = {
        { title = "Gear & Trinkets", desc = "Master switch for the gear sets bar, trinket bar, automatic swaps and both options pages.",
            on = g.enabled ~= false, onChange = function(on) gear:SetEnabled(on) end },
        { title = "Show gear sets bar", desc = "A button for each equipment set. Click to equip; the + button creates a new set from what you wear.",
            on = g.bar ~= false, onChange = function(on) gear:SetBarOn(on) end },
        { title = "Show trinket bar", desc = "Trinket and weapon buttons. Left click uses the item; right click opens a picker of items in your bags that fit the slot.",
            on = g.trinketBar ~= false, onChange = function(on) gear:SetTrinketBarOn(on) end },
        { title = "Trinket cooldowns and countdown", desc = "Show the cooldown sweep and countdown numbers on the trinket bar.",
            on = g.trinketCooldown ~= false, onChange = function(on)
                g.trinketCooldown = on
                g.trinketCountdown = on
                gear:RefreshAll()
                gear:RefreshOptions()
            end },
        { title = "Click equipped set to take it off", desc = "Click the equipped set again to put back what you wore before that set.",
            on = g.clickOff == true, onChange = function(on) g.clickOff = on; gear:RefreshAll(); gear:RefreshOptions() end },
    }
    local cardH = 56 * #rows + 12
    local swCard = Card(page, y, cardH, M.card, width)
    for i, row in ipairs(rows) do
        local r = W.ToggleRow(swCard, {
            width = width - 28, height = 56, title = row.title, desc = row.desc,
            on = row.on, onChange = row.onChange,
        })
        r:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 56)
    end
    y = y + cardH + 12

    y = Heading(page, y, "Bar options", "Icon size and trinket bar slots", "Sizes and slots are saved for this character. Both bars can be moved in edit mode.", width)
    local optCard = Card(page, y, 108, M.card, width)
    local function sizeControls(field, label, x)
        local lbl = W.FS(optCard, "bodySemi", 12, C.text, label)
        lbl:SetPoint("TOPLEFT", x, -16)
        local minus = W.Button(optCard, "-", { height = 26, width = 30, fontSize = 14, onClick = function() gear:AdjustSize(field, -2) end })
        minus:SetPoint("TOPLEFT", x + 150, -10)
        local value = W.FS(optCard, "bodySemi", 12, C.gold, tostring(U.Number(g[field]) or 32))
        value:SetPoint("LEFT", minus, "RIGHT", 10, 0)
        local plus = W.Button(optCard, "+", { height = 26, width = 30, fontSize = 14, onClick = function() gear:AdjustSize(field, 2) end })
        plus:SetPoint("LEFT", value, "RIGHT", 14, 0)
    end
    sizeControls("size", "Gear bar icon size", 18)
    sizeControls("trinketSize", "Trinket icon size", 408)
    local slotLbl = W.FS(optCard, "bodySemi", 12, C.text, "Trinket bar shows")
    slotLbl:SetPoint("TOPLEFT", 18, -62)
    local slotLabel = "Trinkets"
    for _, choice in ipairs(TRINKET_CHOICES) do
        if choice.key == g.trinketSlots then slotLabel = choice.label end
    end
    local slotBtn = W.Button(optCard, slotLabel, { height = 28, width = 214, fontSize = 11.5, onClick = function() gear:CycleTrinketSlots() end })
    slotBtn:SetPoint("TOPLEFT", 170, -54)
    local slotHint = W.FS(optCard, "body", 11, C.dim, "Click to cycle: Trinkets, Trinkets + Weapons, or Weapons.")
    slotHint:SetPoint("LEFT", slotBtn, "RIGHT", 14, 0)
    y = y + 108 + 12

    local sets = Sets()
    local rowTop = 76
    local setH = rowTop + math.max(1, #sets) * 32 + 12
    y = Heading(page, y, "Gear sets", "Create, save, rename and delete sets",
        "These are the same sets as the character sheet's equipment sets. Create saves what you are wearing now as a new set.", width)
    local setCard = Card(page, y, setH, M.card, width)
    local nameBox = MakeEditBox(setCard, 18, 16, 280, 30, "")
    local createBtn = W.Button(setCard, "Create from current gear", {
        height = 30, width = 196, fontSize = 12, primary = true,
        onClick = function()
            local ok, err = gear:CreateSet(nameBox:GetText())
            if not ok then WA:Print(err) else WA:Print("Gear set created: " .. Trim(nameBox:GetText())) end
            gear:RefreshOptions()
        end,
    })
    createBtn:SetPoint("TOPLEFT", 308, -16)
    local hint = W.FS(setCard, "body", 11, C.dim, "New sets save what you wear now. Shift-click a gear bar button to overwrite its set. Right click a gear bar button to open this page.")
    hint:SetPoint("TOPLEFT", 18, -54)
    hint:SetWidth(width - 36)
    hint:SetWordWrap(false)
    if #sets == 0 then
        local none = W.FS(setCard, "body", 11.5, C.faint, "No gear sets yet. Type a name and press Create from current gear.")
        none:SetPoint("TOPLEFT", 18, -rowTop - 6)
    else
        for i, set in ipairs(sets) do
            local rowY = rowTop + (i - 1) * 32
            local box = CreateFrame("Frame", nil, setCard)
            box:SetSize(22, 22)
            box:SetPoint("TOPLEFT", 18, -rowY)
            local bg = box:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints(box)
            bg:SetTexture(M.white)
            bg:SetVertexColor(0.03, 0.05, 0.08, 1)
            local tex = box:CreateTexture(nil, "ARTWORK")
            tex:SetPoint("TOPLEFT", 1, -1)
            tex:SetPoint("BOTTOMRIGHT", -1, 1)
            tex:SetTexture(set.icon or EMPTY_ICON)
            tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local nameFS = W.FS(setCard, "bodySemi", 12, set.equipped and C.green or C.text, set.name)
            nameFS:SetPoint("TOPLEFT", 50, -(rowY + 3))
            nameFS:SetWidth(300)
            nameFS:SetWordWrap(false)
            local missing = MissingCount(set.id)
            local metaText = set.equipped and "Equipped" or ((missing > 0) and (tostring(missing) .. " missing") or "Ready")
            local metaColor = set.equipped and C.green or ((missing > 0) and C.red or C.dim)
            local metaFS = W.FS(setCard, "bodySemi", 10.5, metaColor, metaText)
            metaFS:SetPoint("TOPRIGHT", -260, -(rowY + 4))
            metaFS:SetWidth(140)
            metaFS:SetJustifyH("RIGHT")
            local delBtn = W.Button(setCard, "Delete", { height = 24, width = 70, fontSize = 11, danger = true, onClick = function() gear:PromptDelete(set.id) end })
            delBtn:SetPoint("TOPRIGHT", -18, -(rowY + 2))
            local renBtn = W.Button(setCard, "Rename", { height = 24, width = 74, fontSize = 11, onClick = function() gear:PromptRename(set.id) end })
            renBtn:SetPoint("TOPRIGHT", -94, -(rowY + 2))
            local saveBtn = W.Button(setCard, "Save", { height = 24, width = 64, fontSize = 11, onClick = function()
                local ok, err = gear:SaveSet(set.id)
                if not ok then WA:Print(err) end
                gear:RefreshOptions()
            end })
            saveBtn:SetPoint("TOPRIGHT", -174, -(rowY + 2))
        end
    end
    y = y + setH + 12
    y = InfoCard(page, y,
        "The gear sets bar shows your character's equipment sets. Click a set to equip it; in combat the swap waits until combat ends. Edit mode shows both bars so you can move them. Trinket buttons use the secure action system, so left click uses the equipped trinket or weapon.", width)
    return y
end

local function CurrentRuleValue(getter)
    local value = getter() or ""
    if value ~= "" and not SetByName(value) then return value .. " (missing)" end
    return value ~= "" and value or "None"
end

local function AddRuleRow(card, y, width, label, desc, getter, setter, choices)
    local title = W.FS(card, "bodySemi", 12.5, C.text, label)
    title:SetPoint("TOPLEFT", 18, -(y + 8))
    local info = W.FS(card, "body", 10.5, C.dim, desc)
    info:SetPoint("TOPLEFT", 18, -(y + 25))
    info:SetWidth(width - 274)
    info:SetWordWrap(false)
    local btn = W.Button(card, CurrentRuleValue(getter), {
        height = 28, width = 220, fontSize = 11.5,
        tip = label,
        tipDesc = "Click to cycle through your gear sets.",
        onClick = function()
            local current = getter() or ""
            local index = 0
            for i, name in ipairs(choices) do if name == current then index = i; break end end
            local nextName = choices[(index % #choices) + 1] or ""
            if nextName == "" then
                setter("")
            else
                setter(nextName)
            end
        end,
    })
    btn:SetPoint("TOPRIGHT", -18, -(y + 7))
    return btn
end

local function RenderAutoPage(page, width)
    width = width or 800
    local y = 2
    local g = Prof() or {}
    local a = g.auto or {}
    y = Heading(page, y, "Automatic swaps", "Choose a gear set for each activity",
        "When an activity starts, the matching set is equipped. When it ends, the gear you wore before is put back. Rules are checked in this order: mount, drinking, form, dungeon, raid, battleground, profession, gathering, resting, talent group, open world.", width)
    local swCard = Card(page, y, 70, M.card, width)
    local toggle = W.ToggleRow(swCard, {
        width = width - 28, height = 58, title = "Automatic gear swaps",
        desc = "Equip the chosen set when an activity starts, and restore your previous gear when it ends.",
        on = a.enabled ~= false, onChange = function(on)
            a.enabled = on
            gear:AutoSwap()
            gear:RefreshOptions()
        end,
    })
    toggle:SetPoint("TOPLEFT", 8, -8)
    y = y + 70 + 12

    local stCard = Card(page, y, 82, M.cardSoft, width)
    local status = W.FS(stCard, "body", 11.5, C.dim, gear:StatusText())
    status:SetPoint("TOPLEFT", 18, -14)
    status:SetWidth(width - 236)
    status:SetWordWrap(true)
    local gather = W.Button(stCard, gear.gathering and "Gathering mode: On" or "Gathering mode: Off", {
        height = 28, width = 190, fontSize = 11.5, primary = gear.gathering == true,
        onClick = function() gear:ToggleGathering() end,
    })
    gather:SetPoint("TOPRIGHT", -18, -12)
    local check = W.Button(stCard, "Run swap check", { height = 28, width = 130, fontSize = 11.5, onClick = function() gear:RunAutoNow() end })
    check:SetPoint("BOTTOMRIGHT", -18, 10)
    y = y + 82 + 12

    local setNames = {}
    for _, set in ipairs(Sets()) do setNames[#setNames + 1] = set.name end
    local choices = { "" }
    for _, name in ipairs(setNames) do choices[#choices + 1] = name end
    local rows = {}
    local forms = gear:ShapeForms()
    for _, rule in ipairs(RULES) do
        if rule.key == "forms" then
            for _, form in ipairs(forms) do
                local formKey = form.key
                rows[#rows + 1] = {
                    label = form.name,
                    desc = "Gear set for " .. form.name .. ".",
                    getter = function() return a.forms and a.forms[formKey] or "" end,
                    setter = function(name) gear:SetAutoRule("form:" .. formKey, name) end,
                }
            end
        else
            local ruleKey = rule.key
            rows[#rows + 1] = {
                label = rule.label,
                desc = rule.desc,
                getter = function() return a[ruleKey] or "" end,
                setter = function(name) gear:SetAutoRule(ruleKey, name) end,
            }
        end
    end
    local ruleH = 14 + #rows * 44 + 6
    local ruleCard = Card(page, y, ruleH, M.card, width)
    if #rows == 0 then
        local none = W.FS(ruleCard, "body", 11.5, C.faint, "No rules are available.")
        none:SetPoint("TOPLEFT", 18, -18)
    else
        for i, row in ipairs(rows) do
            AddRuleRow(ruleCard, 6 + (i - 1) * 44, width, row.label, row.desc, row.getter, row.setter, choices)
        end
    end
    y = y + ruleH + 12
    if #forms == 0 then
        y = InfoCard(page, y, "This class has no shapeshift forms or stances available.", width)
    end
    y = InfoCard(page, y,
        "Gathering mode is a manual switch. When it is on and you are outdoors, the gathering set is used. Open world is the base set: other rules swap from it and return to it when they end. Shift-click a gear bar button to save your current gear into that set.", width)
    return y
end

gear.pages = {
    { key = "gear-sets", label = "Gear & Trinkets", title = "Gear & Trinkets", subtitle = "Gear sets bar, trinket bar, cooldowns and set management.", icon = WA.Icons.check, render = RenderGearPage },
    { key = "gear-auto", label = "Automatic Swaps", title = "Automatic Swaps", subtitle = "Automatic gear sets for mounts, drinking, instances, professions, forms and more.", icon = WA.Icons.bolt, render = RenderAutoPage },
}

function gear:GetSummary()
    return {
        title = "GEAR & TRINKETS",
        pack = "Gear sets and quick swaps",
        description = "Movable gear set bar, secure trinket and weapon bar with item picker and cooldowns, and automatic swaps that restore your previous gear.",
        slotSummary = "2 bars + auto swaps",
        slots = "Gear sets + trinkets",
        packShort = "Gear sets + trinkets",
        icon = M.hunter,
    }
end

function gear:Slash(msg)
    msg = Trim(msg)
    local first, rest = msg:match("^(%S+)%s*(.-)$")
    first = first and first:lower() or ""
    rest = Trim(rest)
    if first == "" or first == "status" then
        WA:Print(self:StatusText())
    elseif first == "on" or first == "off" then
        self:SetEnabled(first == "on")
    elseif first == "gathering" then
        self:ToggleGathering()
    elseif first == "auto" then
        local g = Prof()
        if g then
            g.auto.enabled = rest:lower() ~= "off"
            self:AutoSwap()
            WA:Print("Automatic swaps " .. (g.auto.enabled and "on" or "off") .. ".")
            self:RefreshOptions()
        end
    elseif first == "equip" then
        local id = SetByName(rest)
        if id then self:ClickSet(id) else WA:Print("No gear set called " .. rest .. ".") end
    else
        WA:Print("Commands: /wa gear, /wa gear on|off, /wa gear gathering, /wa gear auto on|off, /wa gear equip <set name>")
    end
end
