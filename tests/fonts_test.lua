local fontNames = {}

local function fontObject(path, size, parent)
    local font = { path = path, size = size, flags = "" }
    function font:GetFont()
        if not self.path and parent then return parent:GetFont() end
        return self.path, self.size, self.flags
    end
    function font:SetFont(newPath, newSize, flags)
        if newPath:find("Missing") then return false end
        self.path, self.size, self.flags = newPath, newSize, flags
        return true
    end
    return font
end

local function register(name, font)
    fontNames[#fontNames + 1] = name
    _G[name] = font
    return font
end

function CreateFont(name) return register(name, fontObject()) end
function GetFonts() return fontNames end

local custom = "Interface\\AddOns\\Media\\Custom.ttf"
local media = { Custom = custom, Broken = "Interface\\Missing.ttf", ["Arial Narrow"] = "Fonts\\ARIALN.TTF" }
local shared = {}
local library = {
    LOCALE_BIT_western = 128,
    HashTable = function() return media end,
    List = function() return { "Arial Narrow", "Broken", "Custom" } end,
    Register = function(_, kind, name, path, locales)
        shared[#shared + 1] = { kind, name, path, locales }
        return true
    end,
}
function LibStub(_, silent)
    assert(silent, "a missing LibSharedMedia must not raise an error")
    return library
end

Settings = { VarType = { String = "string", Number = "number" } }
MinimalSliderWithSteppersMixin = { Label = { Right = "right" } }
local registered, initializer, getOptions = {}, {}, nil
function Settings.RegisterProxySetting(_, key, _, _, _, getter, setter)
    registered[key] = { GetValue = getter, SetValue = function(_, value) setter(value) end }
    return registered[key]
end
function Settings.CreateDropdown(_, _, options) getOptions = options return initializer end
function Settings.CreateSliderOptions() return { SetLabelFormatter = function() end } end
function Settings.CreateSlider() end
function Settings.CreateControlTextContainer()
    local data = {}
    return {
        Add = function(_, value, label) data[#data + 1] = { value = value, label = label } end,
        GetData = function() return data end,
    }
end
print = function() end

local parent = register("GameFontNormal", fontObject("Fonts\\FRIZQT__.TTF", 12))
local child = register("GameFontChild", fontObject(nil, nil, parent))
local icons = register("AddonIconFont", fontObject("Interface\\AddOns\\Other\\icons.ttf", 10))
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
SlateUIDB = {}

local addon = {}
local locale = "enUS"
function GetLocale() return locale end
assert(loadfile("SlateUI/Fonts.lua"))("SlateUI", addon)
addon.Fonts.RegisterSettings({})
local setting, sizeSetting = registered.SLATEUI_FONT, registered.SLATEUI_FONT_SCALE
addon.Fonts.Apply()
assert(parent.path == "Fonts\\FRIZQT__.TTF", "the Blizzard default leaves fonts alone")
addon.Fonts.Apply()
assert(#shared == 1 and shared[1][1] == "font" and shared[1][2] == "Roundex" and shared[1][3]:find("SlateUI")
    and shared[1][4] == 128, "bundled fonts are shared once with other addons, and only the bundled ones")

local labels = {}
for _, option in ipairs(getOptions()) do labels[#labels + 1] = option.label end
assert(table.concat(labels, ",") == "Blizzard default,Arial Narrow,Custom,Friz Quadrata TT,Morpheus,Roundex,Skurri",
    "fonts are listed once each and unloadable files are left out")

setting:SetValue("Custom")
assert(SlateUIDB.fontPath == custom and parent.path == custom and parent.size == 12)
assert(child:GetFont() == custom and STANDARD_TEXT_FONT == custom)
assert(icons.path == "Interface\\AddOns\\Other\\icons.ttf", "addon fonts are preserved")

local late = register("LateAddonFont", fontObject("Fonts\\ARIALN.TTF", 14))
addon.Fonts.Apply()
assert(late.path == custom and late.size == 14, "fonts created later are replaced too")

setting:SetValue("")
assert(not SlateUIDB.font and parent.path == "Fonts\\FRIZQT__.TTF" and late.path == "Fonts\\ARIALN.TTF")
assert(child:GetFont() == "Fonts\\FRIZQT__.TTF" and STANDARD_TEXT_FONT == "Fonts\\FRIZQT__.TTF")

sizeSetting:SetValue(125)
assert(parent.size == 15 and late.size == 18 and parent.path == "Fonts\\FRIZQT__.TTF",
    "size scales without changing the font")
assert(icons.size == 10)
local copy = register("CopiedFont", fontObject(parent.path, parent.size))
addon.Fonts.Apply()
addon.Fonts.Apply()
assert(parent.size == 15 and copy.size == 15, "scaling never compounds, including for copied fonts")
setting:SetValue("Custom")
assert(parent.path == custom and parent.size == 15)
sizeSetting:SetValue(100)
assert(parent.size == 12 and copy.size == 12 and late.size == 14 and parent.path == custom)
setting:SetValue("")
assert(parent.size == 12 and copy.path == "Fonts\\FRIZQT__.TTF")

local previewed = {}
local root = { SetScrollMode = function() end }
function Settings.CreateDropdownButton(_, data)
    return { AddInitializer = function(_, callback)
        local text = { GetTextColor = function() return 1, 1, 1 end, SetTextColor = function() end,
            SetTextToFit = function() end, GetWidth = function() return 50 end, SetWidth = function() end }
        function text:SetFontObject(font) previewed[data.value] = font:GetFont() end
        callback({ Text = text, Layout = function() end })
    end }
end
initializer.customMenuGenerator(nil, root)
assert(previewed.Custom == custom and previewed.Morpheus == "Fonts\\MORPHEUS.TTF",
    "each option is drawn in its own font")

addon.Fonts.Initialize()
assert(SlateUIDB.font == false, "picking the Blizzard default survives the next login")
SlateUIDB = {}
locale = "ruRU"
addon.Fonts.Initialize()
assert(SlateUIDB.font == nil, "clients Roundex cannot display keep Blizzard's font")
locale = "enUS"
addon.Fonts.Initialize()
addon.Fonts.Apply()
assert(SlateUIDB.font == "Roundex" and parent.path:find("Roundex"), "Roundex is the default")
local later = {}
local savedLibStub = LibStub
LibStub = nil
assert(loadfile("SlateUI/Fonts.lua"))("SlateUI", later)
later.Fonts.Apply()
shared = {}
LibStub = savedLibStub
later.Fonts.Apply()
assert(#shared == 1, "fonts are shared when an addon loaded afterwards brings LibSharedMedia")
io.write("Font tests passed\n")