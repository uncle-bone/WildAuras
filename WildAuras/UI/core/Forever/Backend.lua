local _, Addon = ...
WildAurasNS = Addon
local _, _, _, interface = GetBuildInfo()
local retail = (WOW_PROJECT_ID ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and type(interface) == "number" and interface >= 100000)
local foreverClient = not retail
Addon.IsForever = true
Addon.ForeverClient = foreverClient
Addon.IsRetail = retail and not foreverClient
local fa = ForeverAuras
if type(fa) == "table" and type(fa.GetData) == "function" and type(fa.ScanEvents) == "function" then
    Addon.AuraAPI = fa
    Addon.AuraSaved = type(ForeverAurasSaved) == "table" and ForeverAurasSaved or nil
end
Addon.NoAuras = { GetData = function() return nil end, ScanEvents = function() end }

Addon.Tr = Addon.Tr or function(text) return text end

local reported = {}
function Addon.Report(err)
    err = tostring(err)
    if reported[err] then return end
    reported[err] = true
    local handler = geterrorhandler and geterrorhandler()
    if handler then handler(err) else print(err) end
end

function Addon.Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok then Addon.Report(err) end
    end
end
Addon.Localize = Addon.Localize or function(fs) return fs end
Addon.LocalFont = Addon.LocalFont or function(path) return path end

function Addon.ChatPrefix()
    local key = WildAurasUIDB and WildAurasUIDB.theme
    local rgb = Addon.ThemeRGB and Addon.ThemeRGB(key)
    if not rgb then key, rgb = "wild", { 0.31, 0.71, 1.00 } end
    local hex = ("%02x%02x%02x"):format(math.floor(rgb[1] * 255 + 0.5), math.floor(rgb[2] * 255 + 0.5), math.floor(rgb[3] * 255 + 0.5))
    return ("|TInterface\\AddOns\\WildAuras\\UI\\core\\textures\\UI\\chat\\chat-%s:14:14:0:0|t |cffffffffWild|r|cff%sAuras|r: "):format(key, hex)
end

-- The core layer owns the guard against table and object chat text.
Addon.DropChatObject = type(WildAuras) == "table" and WildAuras.DropChatObject or nil

function Addon.Print(message)
    if Addon.DropChatObject and Addon.DropChatObject("Addon.Print", message) then return end
    print(Addon.ChatPrefix() .. tostring(Addon.TrText and Addon.TrText(message) or message))
end
