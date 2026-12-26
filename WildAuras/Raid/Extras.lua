-- WildAuras - raid pack extras: role and difficulty print on zone-in.
local _, WA = ...
local R = WA.Runtime
local U = WA.Util

local extras = { enabled = false }
WA.RaidExtras = extras

local ROLE_NAMES = { TANK = "Tank", HEALER = "Healer", DAMAGER = "Damage dealer", NONE = "No role" }

local function Prof()
    local prof = WA.profile
    if not prof then return {} end
    prof.raidTools = prof.raidTools or {}
    return prof.raidTools
end

function extras:DifficultyText()
    local id
    if GetRaidDifficultyID then
        local ok, v = pcall(GetRaidDifficultyID)
        if ok and type(v) == "number" then id = v end
    end
    if id and GetDifficultyInfo then
        local ok, name = pcall(GetDifficultyInfo, id)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return nil
end

function extras:AnnounceZone()
    if Prof().announceRole ~= true then return end
    if not GetInstanceInfo then return end
    local ok, name, itype, _, diffName, maxPlayers = pcall(GetInstanceInfo)
    if not ok or itype ~= "raid" then return end
    if U.IsSecret(name) then name = nil end
    if U.IsSecret(diffName) then diffName = nil end
    if U.IsSecret(maxPlayers) then maxPlayers = nil end
    local bits = { "Entered raid: " .. tostring(name or "raid") }
    local diff = diffName or self:DifficultyText()
    if type(diff) == "string" and diff ~= "" then bits[#bits + 1] = diff end
    local size = U.Number(maxPlayers)
    if size and size > 0 then bits[#bits + 1] = tostring(size) .. " players" end
    local msg = table.concat(bits, ", ")
    local role
    if UnitGroupRolesAssigned then
        local okR, r = pcall(UnitGroupRolesAssigned, "player")
        if okR and type(r) == "string" then role = ROLE_NAMES[r] or r end
    end
    if role then msg = msg .. ". Your role: " .. role end
    WA:Print(msg .. ".")
end

function extras:OnEvent(event)
    if event == "PLAYER_ENTERING_WORLD" then
        self:AnnounceZone()
    end
end

function extras:Update()
    -- Called by option toggles; no per-frame work needed here.
end

function extras:TryEnable()
    if self.enabled then return end
    self.enabled = true
    R:AddEvent("PLAYER_ENTERING_WORLD")
    R:Hook(function(event, a1, a2, a3, a4)
        self:OnEvent(event, a1, a2, a3, a4)
    end)
end
