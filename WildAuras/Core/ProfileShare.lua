-- WildAuras - settings import and export for character, spec, class or account.
local _, WA = ...

local ProfileShare = {
    scope = "spec",
    code = "",
    status = "",
    statusKind = "info",
}
WA.ProfileShare = ProfileShare

local PREFIX = "WAS1"
local LAYOUT_PREFIX = "WAL1"
local MAX_CODE_BYTES = 400000
local MAX_DEPTH = 24
local MAX_ENTRIES = 4000
local MAX_TOTAL = 12000

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64VAL = {}
for i = 1, #B64 do B64VAL[B64:sub(i, i)] = i - 1 end

local function Encode64(s)
    local out = {}
    local i = 1
    while i <= #s do
        local a = s:byte(i) or 0
        local b = s:byte(i + 1)
        local c = s:byte(i + 2)
        local v = a * 65536 + (b or 0) * 256 + (c or 0)
        local c1 = math.floor(v / 262144) % 64
        local c2 = math.floor(v / 4096) % 64
        local c3 = math.floor(v / 64) % 64
        local c4 = v % 64
        out[#out + 1] = B64:sub(c1 + 1, c1 + 1) .. B64:sub(c2 + 1, c2 + 1)
            .. (b and B64:sub(c3 + 1, c3 + 1) or "=") .. (c and B64:sub(c4 + 1, c4 + 1) or "=")
        i = i + 3
    end
    return table.concat(out)
end

local function Decode64(s)
    if #s == 0 or #s % 4 ~= 0 then return nil, "The settings code is damaged or incomplete." end
    local out = {}
    for i = 1, #s, 4 do
        local x1, x2, x3, x4 = s:sub(i, i), s:sub(i + 1, i + 1), s:sub(i + 2, i + 2), s:sub(i + 3, i + 3)
        local v1, v2, v3, v4 = B64VAL[x1], B64VAL[x2], B64VAL[x3], B64VAL[x4]
        if not v1 or not v2 then return nil, "The settings code is damaged or incomplete." end
        if not v3 and x3 ~= "=" then return nil, "The settings code is damaged or incomplete." end
        if not v4 and x4 ~= "=" then return nil, "The settings code is damaged or incomplete." end
        if x3 == "=" and x4 ~= "=" then return nil, "The settings code is damaged or incomplete." end
        local v = v1 * 262144 + v2 * 4096 + (v3 or 0) * 64 + (v4 or 0)
        out[#out + 1] = string.char(math.floor(v / 65536) % 256)
        if x3 ~= "=" then out[#out + 1] = string.char(math.floor(v / 256) % 256) end
        if x4 ~= "=" then out[#out + 1] = string.char(v % 256) end
    end
    return table.concat(out)
end

-- Adler-32 checksum, written out as 8 lower-case hex digits.
local function Checksum(s)
    local a, b = 1, 0
    for i = 1, #s do
        a = (a + s:byte(i)) % 65521
        b = (b + a) % 65521
    end
    local n = b * 65536 + a
    local hex = "0123456789abcdef"
    local out = {}
    for i = 1, 8 do
        local d = n % 16
        out[9 - i] = hex:sub(d + 1, d + 1)
        n = math.floor(n / 16)
    end
    return table.concat(out)
end

local function IsFiniteNumber(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function EncodeString(s)
    return '"' .. s:gsub('[%z\1-\31\\"]', function(c)
        if c == '"' then return '\\"'
        elseif c == "\\" then return "\\\\"
        elseif c == "\n" then return "\\n"
        elseif c == "\r" then return "\\r"
        elseif c == "\t" then return "\\t"
        else return string.format("\\u%04x", c:byte()) end
    end) .. '"'
end

local function IsArray(t)
    local count, max = 0, 0
    for k in pairs(t) do
        if type(k) ~= "number" or k < 1 or k % 1 ~= 0 then return false end
        count = count + 1
        if k > max then max = k end
    end
    return count > 0 and max <= MAX_ENTRIES
end

local function EncodeValue(v, depth, seen)
    local tv = type(v)
    if tv == "boolean" then return v and "true" or "false" end
    if tv == "number" then
        if not IsFiniteNumber(v) then return "0" end
        return string.format("%.14g", v)
    end
    if tv == "string" then return EncodeString(v) end
    if tv ~= "table" or seen[v] or depth > MAX_DEPTH then return "{}" end
    seen[v] = true
    local out = {}
    if IsArray(v) then
        local max = 0
        for k in pairs(v) do if k > max then max = k end end
        for i = 1, max do
            local val = v[i]
            out[#out + 1] = val == nil and "null" or EncodeValue(val, depth + 1, seen)
        end
        seen[v] = nil
        return "[" .. table.concat(out, ",") .. "]"
    end
    local keys = {}
    for k in pairs(v) do
        if type(k) == "string" or type(k) == "number" then keys[#keys + 1] = k end
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
        out[#out + 1] = EncodeString(tostring(k)) .. ":" .. EncodeValue(v[k], depth + 1, seen)
    end
    seen[v] = nil
    return "{" .. table.concat(out, ",") .. "}"
end

local function Utf8Char(code)
    if code < 0x80 then return string.char(code) end
    if code < 0x800 then
        return string.char(0xC0 + math.floor(code / 64), 0x80 + code % 64)
    end
    if code < 0x10000 then
        return string.char(0xE0 + math.floor(code / 4096), 0x80 + math.floor(code / 64) % 64, 0x80 + code % 64)
    end
    return string.char(0xF0 + math.floor(code / 262144), 0x80 + math.floor(code / 4096) % 64,
        0x80 + math.floor(code / 64) % 64, 0x80 + code % 64)
end

local function DecodeJSON(text)
    local pos, len = 1, #text
    local function fail() error({ json = true }, 0) end
    local function skip()
        while pos <= len do
            local c = text:sub(pos, pos)
            if c == " " or c == "\n" or c == "\r" or c == "\t" then pos = pos + 1 else break end
        end
    end
    local parseValue
    local function parseString()
        pos = pos + 1
        local out = {}
        while true do
            if pos > len then fail() end
            local c = text:sub(pos, pos)
            if c == '"' then
                pos = pos + 1
                break
            elseif c == "\\" then
                pos = pos + 1
                local e = text:sub(pos, pos)
                if e == '"' or e == "\\" or e == "/" then out[#out + 1] = e; pos = pos + 1
                elseif e == "b" then out[#out + 1] = "\b"; pos = pos + 1
                elseif e == "f" then out[#out + 1] = "\f"; pos = pos + 1
                elseif e == "n" then out[#out + 1] = "\n"; pos = pos + 1
                elseif e == "r" then out[#out + 1] = "\r"; pos = pos + 1
                elseif e == "t" then out[#out + 1] = "\t"; pos = pos + 1
                elseif e == "u" then
                    local hex = text:sub(pos + 1, pos + 4)
                    if not hex:match("^%x%x%x%x$") then fail() end
                    local code = tonumber(hex, 16)
                    pos = pos + 5
                    if code >= 0xD800 and code <= 0xDBFF and text:sub(pos, pos + 1) == "\\u" then
                        local low = text:sub(pos + 2, pos + 5)
                        if low:match("^%x%x%x%x$") then
                            local lo = tonumber(low, 16)
                            if lo >= 0xDC00 and lo <= 0xDFFF then
                                code = 0x10000 + (code - 0xD800) * 1024 + (lo - 0xDC00)
                                pos = pos + 6
                            end
                        end
                    end
                    out[#out + 1] = Utf8Char(code)
                else fail() end
            else
                if c:byte() < 32 then fail() end
                out[#out + 1] = c
                pos = pos + 1
            end
        end
        return table.concat(out)
    end
    parseValue = function(depth)
        if depth > MAX_DEPTH then fail() end
        skip()
        local c = text:sub(pos, pos)
        if c == '"' then return parseString() end
        if c == "{" then
            pos = pos + 1
            local t = {}
            skip()
            if text:sub(pos, pos) == "}" then pos = pos + 1; return t end
            while true do
                skip()
                if text:sub(pos, pos) ~= '"' then fail() end
                local k = parseString()
                skip()
                if text:sub(pos, pos) ~= ":" then fail() end
                pos = pos + 1
                t[k] = parseValue(depth + 1)
                skip()
                local d = text:sub(pos, pos)
                if d == "," then pos = pos + 1
                elseif d == "}" then pos = pos + 1; break
                else fail() end
            end
            return t
        end
        if c == "[" then
            pos = pos + 1
            local t, n = {}, 0
            skip()
            if text:sub(pos, pos) == "]" then pos = pos + 1; return t end
            while true do
                n = n + 1
                t[n] = parseValue(depth + 1)
                skip()
                local d = text:sub(pos, pos)
                if d == "," then pos = pos + 1
                elseif d == "]" then pos = pos + 1; break
                else fail() end
            end
            return t
        end
        if text:sub(pos, pos + 3) == "true" then pos = pos + 4; return true end
        if text:sub(pos, pos + 4) == "false" then pos = pos + 5; return false end
        if text:sub(pos, pos + 3) == "null" then pos = pos + 4; return nil end
        local rest = text:sub(pos)
        local num = rest:match("^-?%d+%.?%d*[eE][+-]?%d+") or rest:match("^-?%d+%.?%d*")
        if not num or num == "" or num == "-" or num == "." then fail() end
        local n = tonumber(num)
        if not n then fail() end
        pos = pos + #num
        return n
    end
    local ok, result = pcall(function()
        local v = parseValue(0)
        skip()
        if pos <= len then fail() end
        return v
    end)
    if not ok then return nil, "The settings code is damaged or incomplete." end
    return result
end

-- Keep only known profile keys, with the same types as the defaults.
local function CopyDynamic(v, depth, budget)
    local tv = type(v)
    if tv == "boolean" or tv == "string" then
        if tv == "string" and #v > 4096 then return nil end
        return v
    end
    if tv == "number" then
        if IsFiniteNumber(v) then return v end
        return nil
    end
    if tv ~= "table" or depth > 10 then return nil end
    budget.nodes = budget.nodes - 1
    if budget.nodes < 0 then return nil end
    local out, count = {}, 0
    for k, val in pairs(v) do
        count = count + 1
        if count > MAX_ENTRIES then break end
        local kt = type(k)
        if kt == "string" or (kt == "number" and IsFiniteNumber(k)) then
            local copied = CopyDynamic(val, depth + 1, budget)
            if copied ~= nil then out[k] = copied end
        end
    end
    return out
end

local function CopyFixed(src, def, depth, budget)
    local out = {}
    for k, dv in pairs(def) do
        local v = src[k]
        if v ~= nil then
            if type(dv) == "table" then
                if type(v) == "table" then
                    if next(dv) == nil then
                        local c = CopyDynamic(v, depth + 1, budget)
                        if c then out[k] = c end
                    else
                        out[k] = CopyFixed(v, dv, depth + 1, budget)
                    end
                end
            elseif type(v) == type(dv) then
                if type(dv) == "number" then
                    if IsFiniteNumber(v) then out[k] = v end
                elseif type(dv) == "string" then
                    if #v <= 4096 then out[k] = v end
                else
                    out[k] = v
                end
            end
        end
    end
    return out
end

local function FillFromDefaults(dst, def)
    for k, dv in pairs(def) do
        if type(dv) == "table" then
            if dst[k] == nil then
                dst[k] = WA.CopyDefaults(dv)
            elseif type(dst[k]) == "table" and next(dv) ~= nil then
                FillFromDefaults(dst[k], dv)
            end
        elseif dst[k] == nil then
            dst[k] = dv
        end
    end
    return dst
end

function ProfileShare:Sanitize(input, defaults)
    if type(input) ~= "table" then return nil, "This settings code does not contain WildAuras settings." end
    defaults = defaults or WA.DefaultProfile()
    local clean = CopyFixed(input, defaults, 0, { nodes = MAX_TOTAL })
    local known = false
    for k in pairs(defaults) do
        if input[k] ~= nil then known = true; break end
    end
    if not known then return nil, "This settings code does not contain WildAuras settings." end
    FillFromDefaults(clean, defaults)
    clean.hud = clean.hud or {}
    clean.hud.test = false
    if type(clean.hud.scale) == "number" then
        clean.hud.scale = math.max(0.25, math.min(3, clean.hud.scale))
    end
    return clean
end

function ProfileShare:Encode(profile, info)
    local clean = self:Sanitize(profile)
    if not clean then return nil, "Could not export these settings." end
    info = info or WA:CurrentCharInfo()
    local payload = {
        v = 1,
        kind = "wildauras",
        meta = {
            class = info.class,
            classLabel = info.className,
            spec = info.spec,
            specName = info.specName,
            version = WA.version,
        },
        profile = clean,
    }
    local json = EncodeValue(payload, 0, {})
    if #json > MAX_CODE_BYTES then return nil, "These settings are too large to export." end
    return PREFIX .. "." .. Encode64(json) .. "." .. Checksum(json)
end

function ProfileShare:Decode(code)
    if type(code) ~= "string" then return nil, "Paste a WildAuras settings code first." end
    local trimmed = code:gsub("%s+", "")
    if trimmed == "" then return nil, "Paste a WildAuras settings code first." end
    if #trimmed > MAX_CODE_BYTES * 2 then return nil, "The settings code is too large." end
    local prefix, b64, sum = trimmed:match("^([%w]+)%.([%w%+/%=]+)%.([0-9a-fA-F]+)$")
    if not prefix or prefix ~= PREFIX then
        return nil, "This is not a WildAuras settings code. It must start with WAS1."
    end
    if #sum ~= 8 then return nil, "The settings code is damaged or incomplete." end
    local json, derr = Decode64(b64)
    if not json then return nil, derr end
    if #json > MAX_CODE_BYTES then return nil, "The settings code is too large." end
    if Checksum(json):lower() ~= sum:lower() then
        return nil, "The settings code is damaged or incomplete."
    end
    local payload = DecodeJSON(json)
    if type(payload) ~= "table" then return nil, "The settings code is damaged or incomplete." end
    if payload.kind ~= "wildauras" or tonumber(payload.v) ~= 1 or type(payload.profile) ~= "table" then
        return nil, "This settings code is not a WildAuras settings profile."
    end
    local profile, perr = self:Sanitize(payload.profile)
    if not profile then return nil, perr end
    local pm = type(payload.meta) == "table" and payload.meta or {}
    local meta = {
        class = type(pm.class) == "string" and pm.class or nil,
        classLabel = type(pm.classLabel) == "string" and pm.classLabel or nil,
        spec = tonumber(pm.spec),
        specName = type(pm.specName) == "string" and pm.specName or nil,
    }
    return profile, meta
end

function ProfileShare:SetStatus(text, kind)
    self.status = text or ""
    self.statusKind = kind or "info"
end

function ProfileShare:CurrentScopeInfo(scope)
    scope = scope or self.scope or "spec"
    local info = WA:CurrentCharInfo()
    local DB = WA.db or {}
    local chars = type(DB.chars) == "table" and DB.chars or {}
    local profiles = type(DB.profiles) == "table" and DB.profiles or {}
    local currentKey = WA:CurrentProfileKey()
    local classLabel = info.className or "class"
    local specLabel = info.specName or "spec"
    local ready = info.class ~= nil and info.spec ~= nil
    if scope == "character" then
        return {
            key = "character", label = "This character", short = "Character", target = currentKey,
            count = 1, ready = true,
            desc = "Only " .. tostring(currentKey) .. " changes. Other characters keep their settings.",
        }
    end
    local count = 0
    for key in pairs(profiles) do
        if scope == "account" or key == currentKey then
            count = count + 1
        else
            local meta = chars[key]
            if type(meta) == "table" and meta.class == info.class then
                if scope == "class" or meta.spec == info.spec then
                    count = count + 1
                end
            end
        end
    end
    if scope == "spec" then
        return {
            key = "spec", label = "Spec", short = specLabel .. " " .. classLabel,
            target = specLabel .. " " .. classLabel, count = count, ready = ready,
            desc = "Replaces settings on saved " .. specLabel .. " " .. classLabel .. " characters ("
                .. tostring(count) .. "). Also becomes the starting settings for new characters of this spec.",
        }
    elseif scope == "class" then
        return {
            key = "class", label = "Class", short = classLabel, target = classLabel,
            count = count, ready = ready,
            desc = "Replaces settings on saved " .. classLabel .. " characters (" .. tostring(count)
                .. "). Also becomes the starting settings for new " .. classLabel .. " characters.",
        }
    end
    return {
        key = "account", label = "Account", short = "All characters", target = "All characters",
        count = count, ready = ready,
        desc = "Replaces settings on every saved character (" .. tostring(count)
            .. "). Also becomes the starting settings for new characters.",
    }
end

function ProfileShare:ExportCurrent()
    WA:RefreshProfileKey()
    local code, err = self:Encode(WA.profile, WA:CurrentCharInfo())
    if not code then
        self:SetStatus(err or "Could not export these settings.", "error")
        return nil
    end
    self.code = code
    self:SetStatus("Exported this character's settings (" .. tostring(#code)
        .. " characters of code). Press Ctrl+A, then Ctrl+C, to copy the code.", "ok")
    return code
end

-- Layout-only codes: anchors, scale, bar direction, group visibility, swing options and bar text.
local function LayoutDefaults()
    local def = WA.DefaultProfile()
    return {
        anchors = def.anchors,
        anchorsLocked = def.anchorsLocked,
        groups = def.groups,
        vertical = def.vertical,
        verticalBars = def.verticalBars,
        barScales = def.barScales,
        swingStyle = def.swingStyle,
        swingPreset = def.swingPreset,
        swingLook = def.swingLook,
        swingOpts = def.swingOpts,
        castStyle = def.castStyle,
        castLook = def.castLook,
        targetStyle = def.targetStyle,
        targetLook = def.targetLook,
        barText = def.barText,
        resource = def.resource,
        hud = { scale = def.hud.scale },
    }
end

function ProfileShare:SanitizeLayout(input)
    if type(input) ~= "table" then return nil, "This layout code does not contain WildAuras layout settings." end
    local defaults = LayoutDefaults()
    local clean = CopyFixed(input, defaults, 0, { nodes = MAX_TOTAL })
    local known = false
    for k in pairs(defaults) do
        if input[k] ~= nil then known = true; break end
    end
    if not known then return nil, "This layout code does not contain WildAuras layout settings." end
    FillFromDefaults(clean, defaults)
    clean.hud = clean.hud or {}
    if type(clean.hud.scale) == "number" then
        clean.hud.scale = math.max(0.25, math.min(3, clean.hud.scale))
    end
    return clean
end

function ProfileShare:ExtractLayout(profile)
    profile = type(profile) == "table" and profile or WA.profile
    if type(profile) ~= "table" then return nil, "Could not export this layout." end
    local raw = {
        anchors = profile.anchors,
        anchorsLocked = profile.anchorsLocked,
        groups = profile.groups,
        vertical = profile.vertical,
        verticalBars = profile.verticalBars,
        barScales = profile.barScales,
        swingStyle = profile.swingStyle,
        swingPreset = profile.swingPreset,
        swingLook = profile.swingLook,
        swingOpts = profile.swingOpts,
        castStyle = profile.castStyle,
        castLook = profile.castLook,
        targetStyle = profile.targetStyle,
        targetLook = profile.targetLook,
        barText = profile.barText,
        resource = profile.resource,
        hud = { scale = type(profile.hud) == "table" and profile.hud.scale or 1 },
    }
    return self:SanitizeLayout(raw)
end

function ProfileShare:ApplyLayoutTo(profile, layout)
    if type(profile) ~= "table" then return profile end
    local clean = self:SanitizeLayout(layout)
    if not clean then return profile end
    profile.anchors = WA.CopyDefaults(clean.anchors)
    profile.anchorsLocked = WA.CopyDefaults(clean.anchorsLocked)
    profile.groups = WA.CopyDefaults(clean.groups)
    profile.vertical = clean.vertical == true
    profile.verticalBars = WA.CopyDefaults(clean.verticalBars)
    profile.barScales = WA.CopyDefaults(clean.barScales)
    profile.swingStyle = clean.swingStyle
    profile.swingPreset = clean.swingPreset
    profile.swingLook = WA.CopyDefaults(clean.swingLook)
    profile.swingOpts = WA.CopyDefaults(clean.swingOpts)
    profile.castStyle = clean.castStyle
    profile.castLook = WA.CopyDefaults(clean.castLook)
    profile.targetStyle = clean.targetStyle
    profile.targetLook = WA.CopyDefaults(clean.targetLook)
    profile.barText = WA.CopyDefaults(clean.barText)
    profile.resource = WA.CopyDefaults(clean.resource)
    profile.hud = type(profile.hud) == "table" and profile.hud or {}
    profile.hud.scale = clean.hud and clean.hud.scale or 1
    if WA.Anchors and WA.Anchors.RefreshLocks then WA.Anchors:RefreshLocks() end
    return profile
end

function ProfileShare:EncodeLayout(profile, info)
    local layout, lerr = self:ExtractLayout(profile)
    if not layout then return nil, lerr end
    info = info or WA:CurrentCharInfo()
    local payload = {
        v = 1,
        kind = "wildauras-layout",
        meta = {
            class = info.class,
            classLabel = info.className,
            spec = info.spec,
            specName = info.specName,
            version = WA.version,
        },
        layout = layout,
    }
    local json = EncodeValue(payload, 0, {})
    if #json > MAX_CODE_BYTES then return nil, "This layout is too large to export." end
    return LAYOUT_PREFIX .. "." .. Encode64(json) .. "." .. Checksum(json)
end

function ProfileShare:DecodeLayout(code)
    if type(code) ~= "string" then return nil, "Paste a WildAuras layout code first." end
    local trimmed = code:gsub("%s+", "")
    if trimmed == "" then return nil, "Paste a WildAuras layout code first." end
    if #trimmed > MAX_CODE_BYTES * 2 then return nil, "The layout code is too large." end
    local prefix, b64, sum = trimmed:match("^([%w]+)%.([%w%+/%=]+)%.([0-9a-fA-F]+)$")
    if not prefix or prefix ~= LAYOUT_PREFIX then
        return nil, "This is not a WildAuras layout code. It must start with WAL1."
    end
    if #sum ~= 8 then return nil, "The layout code is damaged or incomplete." end
    local json, derr = Decode64(b64)
    if not json then return nil, derr end
    if #json > MAX_CODE_BYTES then return nil, "The layout code is too large." end
    if Checksum(json):lower() ~= sum:lower() then
        return nil, "The layout code is damaged or incomplete."
    end
    local payload = DecodeJSON(json)
    if type(payload) ~= "table" then return nil, "The layout code is damaged or incomplete." end
    if payload.kind ~= "wildauras-layout" or tonumber(payload.v) ~= 1 or type(payload.layout) ~= "table" then
        return nil, "This layout code is not a WildAuras layout."
    end
    local layout, lerr = self:SanitizeLayout(payload.layout)
    if not layout then return nil, lerr end
    local pm = type(payload.meta) == "table" and payload.meta or {}
    local meta = {
        class = type(pm.class) == "string" and pm.class or nil,
        classLabel = type(pm.classLabel) == "string" and pm.classLabel or nil,
        spec = tonumber(pm.spec),
        specName = type(pm.specName) == "string" and pm.specName or nil,
    }
    return layout, meta
end

function ProfileShare:ExportLayout()
    WA:RefreshProfileKey()
    local code, err = self:EncodeLayout(WA.profile, WA:CurrentCharInfo())
    if not code then
        self:SetStatus(err or "Could not export this layout.", "error")
        return nil
    end
    self.code = code
    self:SetStatus("Exported this character's layout (" .. tostring(#code)
        .. " characters of code). Paste it on any character and press Import settings. Layout codes apply to all characters and new characters. Class settings stay unchanged.", "ok")
    return code
end

function ProfileShare:ImportLayout(code)
    local layout, metaOrErr = self:DecodeLayout(code == nil and self.code or code)
    if not layout then
        self:SetStatus(metaOrErr or "Import failed.", "error")
        return false
    end
    local DB = WA.db
    if not DB or type(DB.profiles) ~= "table" then
        self:SetStatus("Settings are not loaded yet.", "error")
        return false
    end
    WA:RefreshProfileKey()
    local currentKey = WA:CurrentProfileKey()
    if type(DB.profiles[currentKey]) ~= "table" then DB.profiles[currentKey] = WA.DefaultProfile() end
    if type(DB.shared) ~= "table" then DB.shared = { class = {}, spec = {} } end
    if type(DB.shared.class) ~= "table" then DB.shared.class = {} end
    if type(DB.shared.spec) ~= "table" then DB.shared.spec = {} end
    local updated = 0
    for _, profile in pairs(DB.profiles) do
        if type(profile) == "table" then
            self:ApplyLayoutTo(profile, layout)
            updated = updated + 1
        end
    end
    DB.shared.layout = WA.CopyDefaults(layout)
    WA.profile = DB.profiles[currentKey]
    WA.profileBound = true
    self:SetStatus("Imported layout to all characters (" .. tostring(updated)
        .. (updated == 1 and " character updated" or " characters updated") .. ". New characters also start with this layout. Class settings stay unchanged.", "ok")
    self.lastImportCount = updated
    self.lastImportScope = "layout"
    WA:OnProfileChanged()
    return true, updated
end

function ProfileShare:Import(code, scope)
    scope = scope or self.scope or "spec"
    WA:RefreshProfileKey()
    if code == nil then code = self.code end
    if type(code) == "string" then
        local probe = code:gsub("%s+", "")
        if probe:sub(1, #LAYOUT_PREFIX + 1) == LAYOUT_PREFIX .. "." then
            return self:ImportLayout(probe)
        end
    end
    local profile, metaOrErr = self:Decode(code)
    if not profile then
        self:SetStatus(metaOrErr or "Import failed.", "error")
        return false
    end
    local DB = WA.db
    if not DB or type(DB.profiles) ~= "table" then
        self:SetStatus("Settings are not loaded yet.", "error")
        return false
    end
    local info = WA:CurrentCharInfo()
    local currentKey = WA:CurrentProfileKey()
    if scope ~= "character" and (not info.class or not info.spec) then
        self:SetStatus("WildAuras cannot read your class and spec right now. Try again in a moment.", "error")
        return false
    end
    if type(DB.chars) ~= "table" then DB.chars = {} end
    if type(DB.shared) ~= "table" then DB.shared = { class = {}, spec = {} } end
    if type(DB.shared.class) ~= "table" then DB.shared.class = {} end
    if type(DB.shared.spec) ~= "table" then DB.shared.spec = {} end
    WA:UpdateCharMeta(currentKey)
    local updated = 0
    local function Replace(key)
        DB.profiles[key] = WA.CopyDefaults(profile)
        updated = updated + 1
    end
    Replace(currentKey)
    if scope ~= "character" then
        local chars = DB.chars
        for key in pairs(DB.profiles) do
            if key ~= currentKey then
                local meta = chars[key]
                local matches = false
                if scope == "account" then
                    matches = true
                elseif type(meta) == "table" and meta.class == info.class then
                    matches = scope == "class" or meta.spec == info.spec
                end
                if matches then Replace(key) end
            end
        end
        if scope == "spec" then
            DB.shared.spec[info.class .. ":" .. tostring(info.spec)] = WA.CopyDefaults(profile)
        elseif scope == "class" then
            DB.shared.class[info.class] = WA.CopyDefaults(profile)
            for k in pairs(DB.shared.spec) do
                if k:sub(1, #info.class + 1) == info.class .. ":" then DB.shared.spec[k] = nil end
            end
        else
            DB.shared.account = WA.CopyDefaults(profile)
            DB.shared.class = {}
            DB.shared.spec = {}
            DB.shared.layout = nil
        end
    end
    WA.profile = DB.profiles[currentKey]
    WA.profileBound = true
    local scopeInfo = self:CurrentScopeInfo(scope)
    local message
    if scope == "character" then
        message = "Imported settings to " .. tostring(currentKey) .. "."
    else
        message = "Imported settings to " .. scopeInfo.label .. " (" .. tostring(scopeInfo.target) .. "). "
            .. tostring(updated) .. (updated == 1 and " character updated." or " characters updated.")
    end
    self:SetStatus(message, "ok")
    self.lastImportCount = updated
    self.lastImportScope = scope
    WA:OnProfileChanged()
    return true, updated
end

function ProfileShare:ScopeCount()
    local DB = WA.db
    if not DB or type(DB.profiles) ~= "table" then return 0 end
    local n = 0
    for _ in pairs(DB.profiles) do n = n + 1 end
    return n
end
