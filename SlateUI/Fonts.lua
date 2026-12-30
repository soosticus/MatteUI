local _, addon = ...

local Fonts = {}
addon.Fonts = Fonts

local ownPrefix = "SlateUIFont"
local builtIn = {
    { name = "Arial Narrow", path = "Fonts\\ARIALN.TTF" },
    { name = "Friz Quadrata TT", path = "Fonts\\FRIZQT__.TTF" },
    { name = "Morpheus", path = "Fonts\\MORPHEUS.TTF" },
    { name = "Roundex", path = "Interface\\AddOns\\SlateUI\\Media\\Fonts\\RoundexRegular-aY94J.otf", bundled = true },
    { name = "Skurri", path = "Fonts\\SKURRI.TTF" },
}
local textGlobals = { "STANDARD_TEXT_FONT", "UNIT_NAME_FONT", "DAMAGE_TEXT_FONT" }
local minScale, maxScale = 0.8, 1.4

local originals, originalGlobals, previews = {}, {}, {}
-- What was last written to fonts, mapped back to the values it replaced.
local written = {}
local previewCount = 0
local shared = false

local function normalize(path) return (path:lower():gsub("/", "\\")) end

-- Returns a font object that draws in the given file, or nil if the client cannot load it.
local function preview(path)
    local key = normalize(path)
    if previews[key] == nil then
        previewCount = previewCount + 1
        local font = CreateFont(ownPrefix .. previewCount)
        previews[key] = font:SetFont(path, 13, "") ~= false and font
    end
    return previews[key] or nil
end

function Fonts.List()
    local list, seen = {}, {}
    local function add(name, path)
        if type(path) == "string" and not seen[normalize(path)] and preview(path) then
            seen[normalize(path)] = true
            list[#list + 1] = { name = name, path = path }
        end
    end
    for _, font in ipairs(builtIn) do add(font.name, font.path) end
    local media = LibStub and LibStub("LibSharedMedia-3.0", true)
    if media then
        local paths = media:HashTable("font")
        for _, name in ipairs(media:List("font")) do add(name, paths[name]) end
    end
    table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
    return list
end

local function signature(path, size, flags)
    return normalize(path) .. "|" .. math.floor(size * 10 + 0.5) .. "|" .. (flags or "")
end

local function scale()
    local value = SlateUIDB.fontScale
    if type(value) ~= "number" or value ~= value then return 1 end
    return math.max(minScale, math.min(maxScale, value))
end

-- Only text using the game's own font files is changed, so icon and addon-specific fonts survive.
local function collect()
    -- Nothing is written until everything is read: changing a parent also changes its children.
    for _, name in ipairs(GetFonts()) do
        local font = _G[name]
        if name:sub(1, #ownPrefix) ~= ownPrefix and type(font) == "table" and font.GetFont
            and not originals[font] and not (font.IsForbidden and font:IsForbidden()) then
            local path, size, flags = font:GetFont()
            if path and size and size > 0 then
                -- A font copied from one we changed must not be scaled a second time.
                local original = written[signature(path, size, flags)]
                if not original and normalize(path):match("^fonts\\") then
                    original = { path, size, flags or "" }
                end
                originals[font] = original
            end
        end
    end
end

-- SlateUI does not ship LibSharedMedia; its fonts are offered once any loaded addon provides it.
function Fonts.Share()
    if shared then return end
    local media = LibStub and LibStub("LibSharedMedia-3.0", true)
    if not media then return end
    shared = true
    for _, font in ipairs(builtIn) do
        if font.bundled then media:Register("font", font.name, font.path, media.LOCALE_BIT_western) end
    end
end

-- Safe to call repeatedly; addons that load later may bring new font objects.
function Fonts.Apply()
    Fonts.Share()
    local path = SlateUIDB.font and SlateUIDB.fontPath
    if path and not preview(path) then path = nil end
    local factor = scale()
    if not path and factor == 1 and not next(originals) then return end
    collect()
    written = {}
    for font, original in pairs(originals) do
        local target = path or original[1]
        local size = factor == 1 and original[2] or math.floor(original[2] * factor + 0.5)
        local flags = original[3]
        local currentPath, currentSize, currentFlags = font:GetFont()
        if not currentPath or signature(currentPath, currentSize, currentFlags) ~= signature(target, size, flags) then
            font:SetFont(target, size, flags)
        end
        written[signature(target, size, flags)] = original
    end
    for _, name in ipairs(textGlobals) do
        originalGlobals[name] = originalGlobals[name] or _G[name]
        _G[name] = path or originalGlobals[name]
    end
end

local function defaultFont()
    -- Roundex has no glyphs for these clients' languages.
    local locale = GetLocale()
    if locale == "ruRU" or locale == "koKR" or locale == "zhCN" or locale == "zhTW" then return "" end
    return "Roundex"
end

local function choose(name)
    -- false records that Blizzard's font was picked; nil means nothing has been picked yet.
    SlateUIDB.font, SlateUIDB.fontPath = false, nil
    for _, font in ipairs(Fonts.List()) do
        if font.name == name then SlateUIDB.font, SlateUIDB.fontPath = font.name, font.path end
    end
    Fonts.Apply()
    print("|cff80c9a0SlateUI:|r Font changed. /reload to update all text; combat numbers and unit names need a relog.")
end

function Fonts.Initialize()
    if SlateUIDB.font ~= nil or defaultFont() == "" then return end
    for _, font in ipairs(builtIn) do
        if font.name == defaultFont() then SlateUIDB.font, SlateUIDB.fontPath = font.name, font.path end
    end
end

local function options()
    local choices = Settings.CreateControlTextContainer()
    choices:Add("", "Blizzard default")
    for _, font in ipairs(Fonts.List()) do choices:Add(font.name, font.name) end
    return choices:GetData()
end

function Fonts.RegisterSettings(category)
    local setting = Settings.RegisterProxySetting(category, "SLATEUI_FONT", Settings.VarType.String,
        "Font", defaultFont(), function() return SlateUIDB.font or "" end, choose)
    local initializer = Settings.CreateDropdown(category, setting, options,
        "Font for Blizzard's text and for addons that use it. Addons with their own font setting keep their choice.")

    local sizeSetting = Settings.RegisterProxySetting(category, "SLATEUI_FONT_SCALE", Settings.VarType.Number,
        "Font size", 100, function() return math.floor(scale() * 100 + 0.5) end, function(value)
            SlateUIDB.fontScale = value / 100
            Fonts.Apply()
        end)
    local sliderOptions = Settings.CreateSliderOptions(minScale * 100, maxScale * 100, 5)
    sliderOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%d%%", math.floor(value + 0.5))
    end)
    Settings.CreateSlider(category, sizeSetting, sliderOptions,
        "Size of the same text the font choice applies to. /reload afterwards to update all of it.")

    initializer.customMenuGenerator = function(_, rootDescription)
        rootDescription:SetScrollMode(400)
        local paths = {}
        for _, font in ipairs(Fonts.List()) do paths[font.name] = font.path end
        local function isSelected(data) return setting:GetValue() == data.value end
        local function setSelected(data) setting:SetValue(data.value) end
        for _, data in ipairs(options()) do
            local element = Settings.CreateDropdownButton(rootDescription, data, isSelected, setSelected)
            local path = paths[data.value]
            if path then
                element:AddInitializer(function(button)
                    local r, g, b = button.Text:GetTextColor()
                    button.Text:SetFontObject(preview(path))
                    button.Text:SetTextColor(r, g, b)
                    button.Text:SetTextToFit(data.label)
                    button.Text:SetWidth(button.Text:GetWidth() + 15)
                    button:Layout()
                end)
            end
        end
    end
end
