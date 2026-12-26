-- WildAuras - module host: registration, navigation and shared change hooks.
local _, WA = ...
local Host = { modules = {}, moduleOrder = {}, pages = {} }
WA.Host = Host

local TEX = "Interface\\AddOns\\WildAuras\\Media\\textures\\"
WA.Icons = {
    home = TEX .. "glyph_home.tga",
    class = TEX .. "glyph_class.tga",
    layout = TEX .. "glyph_layout.tga",
    click = TEX .. "glyph_click.tga",
    sliders = TEX .. "glyph_sliders.tga",
    user = TEX .. "glyph_user.tga",
    info = TEX .. "glyph_info.tga",
    check = TEX .. "glyph_check.tga",
    chevron = TEX .. "glyph_chevron.tga",
    close = TEX .. "glyph_close.tga",
    edit = TEX .. "glyph_edit.tga",
    play = TEX .. "glyph_play.tga",
    reset = TEX .. "glyph_reset.tga",
    bolt = TEX .. "glyph_bolt.tga",
}

-- Modules register here. A module owns its class condition, displays and pages.
function Host:RegisterModule(def)
    assert(def and def.id, "module needs an id")
    if self.modules[def.id] then return self.modules[def.id] end
    def.enabled = false
    self.modules[def.id] = def
    self.moduleOrder[#self.moduleOrder + 1] = def.id
    -- The class module owns WA.module. Secondary modules (raid packs) add
    -- their own pages and frames without taking over the class HUD runtime.
    if not def.secondary then WA.module = def end
    return def
end

function Host:Init()
    self.initialized = true
end

function Host:GetModule()
    return WA.module
end

-- Called by modules after settings change so HUD and click layer update.
function Host:NotifyChanged(full)
    if WA.Runtime then
        if full then WA.Runtime:RequestFullRefresh() else WA.Runtime:RequestRefresh() end
    end
    if WA.Click then WA.Click:RequestRebuild() end
    if WA.Options and WA.Options:IsOpen() and WA.Options.RefreshPage then
        -- callers usually refresh their own page; avoid recursive rebuilds here
    end
end

-- Navigation model -----------------------------------------------------------
function Host:GetNavEntries()
    local entries = {}
    entries[#entries + 1] = { kind = "item", key = "overview", label = "Home", icon = WA.Icons.home }
    for _, id in ipairs(self.moduleOrder) do
        local mod = self.modules[id]
        entries[#entries + 1] = { kind = "header", label = mod.title or id }
        for _, page in ipairs(mod.pages or {}) do
            entries[#entries + 1] = {
                kind = "item",
                key = page.key,
                label = page.label,
                icon = page.icon or WA.Icons.bolt,
                module = mod,
            }
        end
    end
    entries[#entries + 1] = { kind = "header", label = "Settings" }
    entries[#entries + 1] = { kind = "item", key = "profiles", label = "Profiles", icon = WA.Icons.user }
    entries[#entries + 1] = { kind = "item", key = "about", label = "About", icon = WA.Icons.info }
    return entries
end

function Host:FindPage(pageKey)
    for _, id in ipairs(self.moduleOrder) do
        local mod = self.modules[id]
        for _, page in ipairs(mod.pages or {}) do
            if page.key == pageKey then
                return page, mod
            end
        end
    end
    return nil
end

-- Do not leave the HUD's test state running when the module is not active.
function Host:SetAllClickDefaults()
    if not WA.profile then return end
    WA.profile.click.enabled = WA.profile.click.enabled == true
end

Host:SetAllClickDefaults()
