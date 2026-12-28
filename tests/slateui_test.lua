local objects, registeredSettings = {}, {}
local combat = false
local savedChats = 0

local methods = {}
function methods:SetPoint(...) self.point = { ... } end
function methods:ClearAllPoints() self.point = nil end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:GetWidth() return self.width or 1920 end
function methods:GetHeight() return self.height or 1080 end
function methods:GetEffectiveScale() return self.effectiveScale or 1 end
function methods:SetScale(scale) self.scale = scale end
function methods:SetClampedToScreen(clamped) self.clamped = clamped end
function methods:SetMaskTexture(texture) self.mask = texture end
function methods:UpdateSystemSettingValue(setting, value) self.settings[setting] = value end
function methods:GetFrameLevel() return self.level or 1 end
function methods:SetFrameLevel(level) self.level = level end
function methods:SetScript(name, callback) self.scripts[name] = callback end
function methods:RegisterEvent(name) self.events[name] = true end
function methods:SetText(text) self.text = text end
function methods:SetColorTexture(...) self.color = { ... } end
function methods:SetAlpha(alpha) self.alpha = alpha end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
function methods:CreateTexture()
    self.textureCount = (self.textureCount or 0) + 1
    local texture = setmetatable({ scripts = {}, events = {} }, { __index = methods })
    self.textures = self.textures or {}
    self.textures[#self.textures + 1] = texture
    return texture
end
function methods:CreateFontString() return self:CreateTexture() end
for _, name in ipairs({
    "SetAllPoints", "SetHeight", "SetWidth", "SetFrameStrata", "EnableMouse",
    "SetMovable", "RegisterForDrag", "SetTextColor", "SetJustifyH",
    "StartMoving", "StopMovingOrSizing",
}) do methods[name] = function() end end

function CreateFrame(kind, name, parent, template)
    local object = setmetatable({ scripts = {}, events = {}, hooks = {}, settings = {}, kind = kind }, { __index = methods })
    objects[#objects + 1] = object
    if name then _G[name] = object end
    return object
end

UIParent = CreateFrame("Frame")
UIParent.width = 1920
ChatFrame1 = CreateFrame("Frame")
ChatFrame2 = CreateFrame("Frame")
ChatFrame2.isDocked = true
Minimap = CreateFrame("Minimap")
MinimapCluster = CreateFrame("Frame")
MinimapCluster.MinimapContainer = CreateFrame("Frame")
MinimapCluster.MinimapContainer.PlayerCoords = CreateFrame("Frame")
MinimapCluster.ZoneTextButton = CreateFrame("Button")
MinimapCluster.UpdateMinimapConfig = function() end
MinimapCompassTexture = CreateFrame("Frame")
MinimapCompassTextureUnderlay = CreateFrame("Frame")
MainActionBar = CreateFrame("Frame")
MultiBarBottomLeft = CreateFrame("Frame")
MultiBarBottomRight = CreateFrame("Frame")
MultiBarLeft = CreateFrame("Frame")
MultiBarRight = CreateFrame("Frame")
MultiBar5 = CreateFrame("Frame")
for _, bar in ipairs({ MainActionBar, MultiBarBottomLeft, MultiBarBottomRight, MultiBarLeft, MultiBarRight, MultiBar5 }) do
    bar.width = 454
end
ActionButton1 = CreateFrame("Frame")
SlashCmdList = {}
UIPanelWindows = { TestPanel = {} }
Enum = {
    EditModeActionBarSetting = { Orientation = 1, NumRows = 2 },
    ActionBarOrientation = { Horizontal = 3 },
}
function InCombatLockdown() return combat end
function FCF_UnDockFrame(frame) frame.isDocked = false end
function FCF_SavePositionAndDimensions() savedChats = savedChats + 1 end
function hooksecurefunc(object, name, callback)
    if type(object) == "table" then object.hooks[name] = callback end
end
Settings = { VarType = { Boolean = "boolean", Number = "number", String = "string" } }
MinimalSliderWithSteppersMixin = { Label = { Right = "right" } }
function Settings.RegisterVerticalLayoutCategory(name)
    return { name = name, GetID = function() return name end }
end
function Settings.RegisterAddOnCategory(category) Settings.category = category end
function Settings.OpenToCategory(id) Settings.opened = id end
function Settings.RegisterProxySetting(category, key, valueType, label, default, getter, setter)
    local setting = { getter = getter, setter = setter, default = default, valueType = valueType }
    function setting:GetValue() return self.getter() end
    function setting:SetValue(value)
        if self.getter() ~= value then self.setter(value) end
    end
    function setting:NotifyUpdate() self.notified = (self.notified or 0) + 1 end
    registeredSettings[key] = setting
    return setting
end
function Settings.CreateCheckbox(category, setting) setting.control = "checkbox" end
function Settings.CreateColorSwatch(category, setting) setting.control = "swatch" end
function Settings.CreateDropdown(category, setting, options)
    setting.control, setting.options = "dropdown", options
end
function Settings.CreateSlider(category, setting, options)
    setting.control, setting.options = "slider", options
end
function Settings.CreateSliderOptions(minimum, maximum, step)
    local options = { min = minimum, max = maximum, step = step }
    function options:SetLabelFormatter(_, formatter) self.formatter = formatter end
    return options
end
function Settings.CreateControlTextContainer()
    local options = {}
    return {
        Add = function(_, value, label) options[#options + 1] = { value = value, label = label } end,
        GetData = function() return options end,
    }
end
function CreateColorFromHexString(hex)
    return { GetRGB = function()
        return tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255,
            tonumber(hex:sub(7, 8), 16) / 255
    end }
end

local chunk = assert(loadfile("SlateUI/SlateUI.lua"))
local addon = {}
assert(loadfile("SlateUI/MinimapButtons.lua"))("SlateUI", addon)
chunk("SlateUI", addon)
local eventFrame
for _, object in ipairs(objects) do
    if object.events.ADDON_LOADED then eventFrame = object end
end
assert(eventFrame)
local function event(name, arg) eventFrame.scripts.OnEvent(eventFrame, name, arg) end
local function setting(name) return assert(registeredSettings["SLATEUI_" .. name]) end

SlateUIDB = { collectButtons = false }
event("ADDON_LOADED", "SlateUI")
assert(SlateUIDB.theme == 1 and not SlateUIDB.layout and SlateUIDB.minimapSize == 200)
assert(not ChatFrame1.point, "layout must be opt-in")
SlashCmdList.SLATEUI("")
assert(Settings.opened == "SlateUI" and Settings.category.name == "SlateUI")
assert(setting("LAYOUT").control == "checkbox" and setting("THEME").control == "dropdown")
assert(setting("COLLECT_BUTTONS").control == "checkbox" and not setting("COLLECT_BUTTONS"):GetValue())
assert(#setting("THEME").options() == 3)
assert(setting("MINIMAP_SIZE").options.min == 120 and setting("MINIMAP_SIZE").options.max == 360)
setting("MINIMAP_SIZE"):SetValue(240)
assert(SlateUIDB.minimapSize == 240 and not Minimap.point, "disabled layout must not move the minimap")
setting("MINIMAP_SIZE"):SetValue(200)
setting("THEME"):SetValue(2)
assert(SlateUIDB.theme == 2 and SlateUIDB.background[1] == 0.08)
assert(setting("BACKGROUND").notified == 1 and setting("BORDER").notified == 1
    and setting("ACCENT").notified == 1, "theme selection must refresh all swatches")
setting("BACKGROUND"):SetValue("ff334d66")
assert(math.abs(SlateUIDB.background[1] - 0.2) < 0.001)
setting("THEME"):SetValue(1)
assert(SlateUIDB.background[1] == 0.035)

TestPanel = CreateFrame("Frame")
TestPanel.Bg = CreateFrame("Frame")
TestPanel.NineSlice = CreateFrame("Frame")
event("ADDON_LOADED", "Blizzard_Test")
assert(TestPanel.textureCount == 5 and TestPanel.Bg.alpha == 0 and TestPanel.NineSlice.alpha == 0)
event("ADDON_LOADED", "Blizzard_Test")
assert(TestPanel.textureCount == 5, "loading another addon must not duplicate window skins")

combat = true
setting("LAYOUT"):SetValue(true)
assert(SlateUIDB.layout and not ChatFrame1.point and savedChats == 0)
setting("MINIMAP_SIZE"):SetValue(300)
assert(SlateUIDB.minimapSize == 300 and not Minimap.point)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(ChatFrame1.point[1] == "BOTTOMLEFT" and ChatFrame1.width == 786)
assert(ChatFrame2.point[1] == "BOTTOMRIGHT" and not ChatFrame2.isDocked and ChatFrame2.shown)
assert(Minimap.point[1] == "BOTTOM" and Minimap.point[2] == UIParent and Minimap.point[5] == 4)
assert(Minimap.width == 300 and Minimap.height == 300 and MinimapCluster.clamped)
assert(Minimap.mask == "Interface\\ChatFrame\\ChatFrameBackground" and GetMinimapShape() == "SQUARE")
setting("ACCENT"):SetValue("ff334d66")
assert(math.abs(Minimap.textures[1].color[1] - 0.2) < 0.001, "accent color must update the minimap border")
assert(MainActionBar.point[1] == "BOTTOMRIGHT" and MainActionBar.point[2] == Minimap)
assert(MultiBarBottomLeft.point[2] == MainActionBar and MultiBarLeft.point[2] == MultiBarBottomLeft)
assert(MultiBarBottomRight.point[2] == Minimap and MultiBarRight.point[2] == MultiBarBottomRight)
assert(MultiBar5.point[2] == MultiBarRight and MultiBarRight.settings[1] == 3)
assert(savedChats == 2)

setting("MINIMAP_SIZE"):SetValue(240)
assert(Minimap.width == 240 and SlateUIDB.minimapSize == 240 and savedChats == 4,
    "size changes must immediately resize and reposition the active layout")
event("PLAYER_ENTERING_WORLD")
assert(Minimap.width == 240 and SlateUIDB.minimapSize == 240 and savedChats == 6)
Minimap.mask = "round"
MinimapCluster.hooks.UpdateMinimapConfig()
assert(Minimap.mask == "Interface\\ChatFrame\\ChatFrameBackground")
combat = true
Minimap.mask = "round"
MinimapCluster.hooks.UpdateMinimapConfig()
assert(Minimap.mask == "round", "minimap updates must wait for combat to end")
combat = false
event("PLAYER_REGEN_ENABLED")
assert(Minimap.mask == "Interface\\ChatFrame\\ChatFrameBackground" and savedChats == 8)
UIParent.width = 1024
event("DISPLAY_SIZE_CHANGED")
assert(math.abs(ChatFrame1.width - (UIParent.width - Minimap.width - 48) / 2) < 0.001
    and ChatFrame1.width < 786, "chat width should adapt to a narrower screen")
assert(MainActionBar.scale < 1, "bars should scale to fit beside the map")
assert(savedChats == 10, "resizing should save the updated chat positions")

UIParent.width = 500
UIParent.height = 240
setting("MINIMAP_SIZE"):SetValue(360)
assert(Minimap.width == 192 and Minimap.height == 192 and SlateUIDB.minimapSize == 360,
    "the map should fit a small screen without overwriting the selected size")
assert(savedChats == 12)

combat = true
SlashCmdList.SLATEUI("layout")
setting("LAYOUT"):SetValue(false)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not SlateUIDB.layout and savedChats == 12, "stopping must cancel a queued layout")
event("PLAYER_ENTERING_WORLD")
assert(savedChats == 12, "stopped layouts must not reapply on login")
print("SlateUI mocked behavior checks passed")
