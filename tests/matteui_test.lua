local objects, registeredSettings = {}, {}
local combat = false
local layouts = 0

local methods = {}
function methods:SetPoint(...)
    self.point = { ... }
    self.points = self.points or {}
    self.points[self.point[1]] = self.point
end
function methods:ClearAllPoints() self.point, self.points = nil, nil end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:GetWidth() return self.width or 1920 end
function methods:GetHeight() return self.height or 1080 end
function methods:GetTop() return self.top end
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
function methods:SetVertexColor(...) self.color = { ... } end
methods.SetColorTexture = methods.SetVertexColor
function methods:SetAlpha(alpha) self.alpha = alpha end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
function methods:SetHeight(height) self.height = height end
function methods:CreateTexture()
    self.textureCount = (self.textureCount or 0) + 1
    local texture = setmetatable({ scripts = {}, events = {} }, { __index = methods })
    self.textures = self.textures or {}
    self.textures[#self.textures + 1] = texture
    return texture
end
function methods:CreateFontString() return self:CreateTexture() end
for _, name in ipairs({
    "SetAllPoints", "SetWidth", "SetFrameStrata", "EnableMouse",
    "SetMovable", "RegisterForDrag", "RegisterForClicks", "SetTextColor", "SetJustifyH",
    "StartMoving", "StopMovingOrSizing", "SetWordWrap", "SetTexture",
}) do methods[name] = function() end end
function methods:HookScript(name, callback) self.hooks[name] = callback end

function CreateFrame(kind, name, parent, template)
    local object = setmetatable({ scripts = {}, events = {}, hooks = {}, settings = {}, kind = kind, parent = parent }, { __index = methods })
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
function MinimapCluster:SetClampedToScreen(clamped)
    self.clamped = clamped
    layouts = layouts + 1
end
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
    bar.width, bar.height, bar.shown = 454, 45, true
end
PetActionBar = CreateFrame("Frame")
StanceBar = CreateFrame("Frame")
for _, bar in ipairs({ PetActionBar, StanceBar }) do
    bar.height, bar.shown = 30, false
    function bar:BreakFromFrameManager() self.ignoreFramePositionManager = true end
end
EditModeManagerFrame = CreateFrame("Frame")
EditModeManagerFrame.UpdateBottomActionBarPositions = function() end
EditModeManagerFrame.UpdateRightActionBarPositions = function() end
local forms = 0
function GetNumShapeshiftForms() return forms end
ActionButton1 = CreateFrame("Frame")
ActionButton1.SlotArt, ActionButton1.SlotBackground = CreateFrame("Texture"), CreateFrame("Texture")
SlashCmdList = {}
UIPanelWindows = { TestPanel = {} }
Enum = {
    EditModeActionBarSetting = { Orientation = 1, NumRows = 2 },
    ActionBarOrientation = { Horizontal = 3 },
}
function InCombatLockdown() return combat end
function FCF_UnDockFrame() error("chat frames must be left alone") end
function FCF_SavePositionAndDimensions() error("chat frames must be left alone") end
function hooksecurefunc(object, name, callback)
    if type(object) == "table" then object.hooks[name] = callback end
end
Settings = { VarType = { Boolean = "boolean", Number = "number", String = "string" } }
MinimalSliderWithSteppersMixin = { Label = { Right = "right" } }
local panel = {}
local profileButtons, profileDialog = {}
function Settings.RegisterVerticalLayoutCategory(name)
    return { name = name, GetID = function() return name end },
        { AddInitializer = function(_, header) panel[#panel + 1] = "[" .. header .. "]" end }
end
function CreateSettingsListSectionHeaderInitializer(name) return name end
function CreateSettingsButtonInitializer(name, _, onClick)
    profileButtons[name] = onClick
    return name
end
function StaticPopup_Show(dialog, _, _, data)
    assert(dialog == "GENERIC_INPUT_BOX" or dialog == "GENERIC_CONFIRMATION")
    profileDialog = data
    return {}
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
    panel[#panel + 1] = key:gsub("^MATTEUI_", "")
    return setting
end
local parented = {}
local function control(setting)
    return { SetParentInitializer = function(_, _, predicate) parented[setting] = predicate end }
end
function Settings.CreateCheckbox(category, setting) setting.control = "checkbox" return control(setting) end
function Settings.CreateColorSwatch(category, setting) setting.control = "swatch" end
function Settings.CreateDropdown(category, setting, options)
    setting.control, setting.options = "dropdown", options
    return control(setting)
end
function Settings.CreateSlider(category, setting, options)
    setting.control, setting.options = "slider", options
    return control(setting)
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

local chunk = assert(loadfile("MatteUI/MatteUI.lua"))
local addon = {}
function GetLocale() return "enUS" end
function GetFonts() return {} end
function CreateFont() return { SetFont = function() return true end } end
assert(loadfile("MatteUI/Fonts.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/MinimapButtons.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/Gossip.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/Junk.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/LayerSwap.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/MinimapHeader.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/EditMode.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/BatchCraft.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/FlightTimes.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/Flight.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/CastBar.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/StatusBars.lua"))("MatteUI", addon)
assert(loadfile("MatteUI/Windows.lua"))("MatteUI", addon)
C_TradeSkillUI = { CraftRecipe = function() end, CraftEnchant = function() end, hooks = {} }
EventRegistry = { RegisterCallback = function() end }
methods.RegisterUnitEvent = methods.RegisterEvent

GameTimeFrame = CreateFrame("Button")
MinimapZoneText = CreateFrame("Frame")
MinimapCluster.Tracking = CreateFrame("Frame")
MinimapCluster.IndicatorFrame = CreateFrame("Frame")
MinimapCluster.IndicatorFrame.MailFrame = CreateFrame("Frame")
MinimapCluster.IndicatorFrame.MailFrame.MailIcon = CreateFrame("Texture")
MinimapCluster.IndicatorFrame.MailFrame.MailIcon:SetSize(20, 20)
MinimapCluster.DielFrame = CreateFrame("Frame")
MinimapCluster.SetHeaderUnderneath = function() end
RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.75, b = 1 }, WARRIOR = { r = 0.75, g = 0.5, b = 0.25 } }
chunk("MatteUI", addon)
local eventFrame
for _, object in ipairs(objects) do
    if object.events.ADDON_LOADED then eventFrame = object end
end
assert(eventFrame)
local function event(name, arg) eventFrame.scripts.OnEvent(eventFrame, name, arg) end
local function setting(name) return assert(registeredSettings["MATTEUI_" .. name]) end

MatteUIDB = {
    collectButtons = false,
    layout = true,
    minimapSize = 220,
    barSlots = { 1, 2, 9, 0, 3, 4, 5, 0 },
    theme = 1,
    background = { 0.035, 0.10, 0.08 },
    border = { 0.18, 0.37, 0.29 },
    accent = { 0.25, 0.30, 0.35 },
}
event("ADDON_LOADED", "MatteUI")
local defaultLayout = MatteUIDB.layoutProfiles.Default
local defaultColor = defaultLayout.palette
local function barBackground(bar)
    for _, object in ipairs(objects) do
        if object.parent == bar then return object end
    end
end
assert(defaultColor.accent[1] == 0.25 and defaultLayout.layout == "standard" and defaultLayout.minimapSize == 220,
    "legacy layout and custom colors become the default profiles")
assert(not MainActionBar.point, "frames move once the player enters the world")
assert(table.concat(panel, " "):gsub("BAR_SLOT%d ", "") == table.concat({
    "[Profiles] LAYOUT_PROFILE [New layout profile]",
    "[Layout] LAYOUT MINIMAP_SIZE",
    "[Colors] MATCH_PROFILE_THEME THEME BACKGROUND BORDER ACCENT [Custom theme] [Saved theme]",
    "[Text] FONT FONT_SCALE",
    "[Action bar rows]",
    "[Minimap buttons and title bar] COLLECT_BUTTONS DRAWER_DELAY",
    "[Automations] AUTO_GOSSIP AUTO_SELL_JUNK",
}, " "), "settings are grouped under their section headers")
SlashCmdList.MATTEUI("")
assert(Settings.opened == "MatteUI" and Settings.category.name == "MatteUI")
assert(setting("LAYOUT").control == "dropdown" and setting("THEME").control == "dropdown")
assert(#setting("LAYOUT").options() == 2 and parented[setting("MINIMAP_SIZE")]()
    and parented[setting("BAR_SLOT8")]())
setting("LAYOUT"):SetValue("off")
assert(defaultLayout.layout == false and not parented[setting("MINIMAP_SIZE")](),
    "turning the layout off disables its settings")
assert(setting("COLLECT_BUTTONS").control == "checkbox" and not setting("COLLECT_BUTTONS"):GetValue())
setting("AUTO_SELL_JUNK"):SetValue(false)
assert(MatteUIDB.autoSellJunk == false and setting("AUTO_SELL_JUNK").default == true
    and setting("AUTO_SELL_JUNK").valueType == "boolean", "checkboxes save their account-wide flag")
setting("AUTO_SELL_JUNK"):SetValue(true)
assert(setting("FONT_SCALE").options.min == 80 and setting("FONT_SCALE").options.formatter(105) == "105%")
local function hasTheme(id)
    for _, option in ipairs(setting("THEME").options()) do
        if option.value == id then return true end
    end
    return false
end
assert(hasTheme("1") and hasTheme("2") and hasTheme("3") and hasTheme("class:MAGE") and hasTheme("class:WARRIOR"))
assert(setting("MINIMAP_SIZE").options.min == 120 and setting("MINIMAP_SIZE").options.max == 360)
setting("MINIMAP_SIZE"):SetValue(240)
assert(defaultLayout.minimapSize == 240 and not Minimap.point, "disabled layout must not move the minimap")
setting("MINIMAP_SIZE"):SetValue(200)
setting("THEME"):SetValue("2")
assert(defaultColor.theme == "2" and defaultColor.background[1] == 0.08)
assert(setting("BACKGROUND").notified == 1 and setting("BORDER").notified == 1
    and setting("ACCENT").notified == 1, "theme selection must refresh all swatches")
setting("BACKGROUND"):SetValue("ff334d66")
assert(math.abs(defaultColor.background[1] - 0.2) < 0.001)
setting("THEME"):SetValue("1")
assert(defaultColor.background[1] == 0.035)

TestPanel = CreateFrame("Frame")
TestPanel.Bg = CreateFrame("Frame")
TestPanel.NineSlice = CreateFrame("Frame")
event("ADDON_LOADED", "Blizzard_Test")
assert(TestPanel.textureCount == 2 and TestPanel.Bg.alpha == 0 and TestPanel.NineSlice.alpha == 0)
event("ADDON_LOADED", "Blizzard_Test")
assert(TestPanel.textureCount == 2, "loading another addon must not duplicate window skins")
assert(ActionButton1.SlotArt.alpha == 0 and ActionButton1.SlotBackground.alpha == 0
    and ActionButton1.textureCount == 2, "empty action buttons are a flat fill and border")

MicroMenu = CreateFrame("Frame")
MicroMenu.BorderArt, MicroMenu.BackgroundArt = CreateFrame("Texture"), CreateFrame("Texture")
CharacterMicroButton = CreateFrame("Button")
CharacterMicroButton.Background = CreateFrame("Texture")
CharacterBag0Slot = CreateFrame("Button")
local bagNormal, bagPushed, divider = CreateFrame("Texture"), CreateFrame("Texture"), CreateFrame("Texture")
function CharacterBag0Slot:GetNormalTexture() return bagNormal end
function CharacterBag0Slot:GetPushedTexture() return bagPushed end
local function pool(item)
    return { EnumerateActive = function() return pairs(item and { [item] = true } or {}) end }
end
BagsBar = CreateFrame("Frame")
BagsBar.UpdateDividers = function() end
BagsBar.HorizontalDividersPool, BagsBar.VerticalDividersPool = pool(divider), pool()
event("ADDON_LOADED", "Blizzard_MicroMenu")
for _, art in ipairs({ MicroMenu.BorderArt, MicroMenu.BackgroundArt, CharacterMicroButton.Background,
    bagNormal, bagPushed, divider }) do
    assert(art.alpha == 0, "menu and bag bar art is hidden")
end
assert(barBackground(MicroMenu).ignoreInLayout and barBackground(BagsBar))
assert(CharacterBag0Slot.textureCount == 1 and BagsBar.hooks.UpdateDividers)

combat = true
setting("LAYOUT"):SetValue("standard")
assert(defaultLayout.layout and not MainActionBar.point and layouts == 0)
setting("MINIMAP_SIZE"):SetValue(300)
assert(defaultLayout.minimapSize == 300 and not Minimap.point)
combat = false
event("PLAYER_REGEN_ENABLED")
for _, chat in ipairs({ ChatFrame1, ChatFrame2 }) do
    assert(not chat.point and not chat.width and not chat.textureCount, "chat belongs to the user's chat addon")
end
assert(ChatFrame2.isDocked)
assert(Minimap.point[1] == "BOTTOM" and Minimap.point[2] == UIParent and Minimap.point[5] == 4)
assert(Minimap.width == 300 and Minimap.height == 300 and MinimapCluster.clamped)
assert(Minimap.mask == "Interface\\AddOns\\MatteUI\\Media\\Textures\\minimap-mask" and GetMinimapShape() == "SQUARE")
local function barPanel()
    for _, object in ipairs(objects) do
        if object.parent == UIParent and object.points and object.points.BOTTOMLEFT
            and object.points.BOTTOMLEFT[2] == UIParent and object.textures then return object end
    end
end
local panelFrame = assert(barPanel(), "one panel spans the screen")
local mapPanel
for _, object in ipairs(objects) do
    if object.parent == UIParent and object.points and object.points.TOPLEFT
        and object.points.TOPLEFT[2] == MatteUIMinimapHeader then mapPanel = object end
end
assert(mapPanel and mapPanel.shown, "the minimap has a raised background")
-- The taller right side has three 45px rows, two 4px gaps, and 10px of padding.
assert(panelFrame.shown and panelFrame.height == 153)
assert(panelFrame.points.BOTTOMRIGHT[2] == UIParent, "the panel reaches both screen edges")
assert(mapPanel.points.TOPLEFT[4] == -4 and mapPanel.points.TOPLEFT[5] == 4
    and mapPanel.points.BOTTOMRIGHT[4] == 4 and mapPanel.points.BOTTOMRIGHT[5] == 149,
    "the map backing has four units of padding and joins the panel")
assert(not panelFrame.textures[2].shown and not mapPanel.textures[2].shown
    and not Minimap.textureCount, "the joined background has no border around the map")
MultiBarLeft:Hide()
MultiBarLeft.hooks.OnHide()
assert(panelFrame.height == 104, "hidden bars do not count towards the panel height")
assert(mapPanel.points.BOTTOMRIGHT[5] == 100, "the backing follows the panel height")
MultiBarLeft:Show()
MultiBarLeft.height = 300
MultiBarLeft.hooks.OnShow()
assert(not mapPanel.shown, "the raised backing is hidden when the main panel already covers the map")
MultiBarLeft.height = 45
MultiBarLeft.hooks.OnShow()
assert(mapPanel.shown and panelFrame.height == 153)
setting("ACCENT"):SetValue("ff334d66")
assert(math.abs(defaultColor.accent[1] - 0.2) < 0.001)
local titleDivider = MatteUIMinimapHeader.textures[1]
assert(MatteUIMinimapHeader.textureCount == 1 and titleDivider.height == 1
    and titleDivider.points.BOTTOMLEFT[2] == MatteUIMinimapHeader
    and titleDivider.points.BOTTOMRIGHT[2] == MatteUIMinimapHeader,
    "the title bar has just one thin line along its bottom edge")
setting("BORDER"):SetValue("ff334d66")
assert(math.abs(titleDivider.color[1] - 0.2) < 0.001, "the divider follows the border color")
local late = addon.Surface(CreateFrame("Frame"), 0.5)
assert(math.abs(late.ring.color[1] - 0.2) < 0.001 and late.background.color[4] == 0.5,
    "surfaces created after the last repaint start in the current colors")
assert(math.abs(addon.CreateBottomDivider(CreateFrame("Frame")).color[1] - 0.2) < 0.001)
assert(mapPanel.points.TOPLEFT[2] == MatteUIMinimapHeader, "the map backing reaches the title bar")
MatteUIMinimapHeader.top = 500
MultiBarLeft.height = 360
MultiBarLeft.hooks.OnShow()
assert(mapPanel.shown, "a title bar above the bars keeps the raised backing")
MatteUIMinimapHeader.top, MultiBarLeft.height = nil, 45
MultiBarLeft.hooks.OnShow()
local header = MatteUIMinimapHeader
local zone, mail = MinimapCluster.ZoneTextButton, MinimapCluster.IndicatorFrame.MailFrame
assert(header.point[2] == Minimap and MinimapCluster.Tracking.point[2] == header)
assert(zone.point[2] == header and zone.point[4] == -26, "no clock loaded yet and no mail")
assert(not MinimapCluster.DielFrame.shown)
TimeManagerClockButton = CreateFrame("Button")
TimeManagerClockButton:SetSize(40, 16)
event("ADDON_LOADED", "Blizzard_TimeManager")
local clock = TimeManagerClockButton
assert(clock.point[2] == header and clock.scale == 1.20 and math.abs(clock.point[4] * clock.scale + 26) < 0.001
    and zone.point[4] == -74, "a late clock grows without crowding the calendar or zone name")
mail:Show()
mail.hooks.OnShow()
assert(zone.point[4] == -96, "the zone name makes room for new mail")
assert(mail.MailIcon.width == 14 and mail.MailIcon.height == 14 and mail.MailIcon.point[2] == mail,
    "the mail artwork shrinks once and stays centered after refresh")
mail:Hide()
mail.hooks.OnHide()
assert(zone.point[4] == -74 and clock.scale == 1.20)
LayerSwapMini, LayerSwapMiniLogo = CreateFrame("Frame"), CreateFrame("Button")
LayerSwapMini.text, LayerSwapMini.status = {}, {}
MatteUIDB.layerSwap = true
addon.MinimapHeader.Refresh()
local swap = objects[#objects]
local tracking = MinimapCluster.Tracking
assert(swap.parent == header and swap.point[4] == tracking.point[4] + tracking.width
    and zone.points.LEFT[4] > swap.point[4] + swap.width and zone.points.RIGHT[4] == -74,
    "LayerSwap sits between tracking and the zone name without shifting the zone's right edge")
MatteUIDB.layerSwap = false
addon.MinimapHeader.Refresh()
assert(not swap.shown and zone.points.LEFT[4] == tracking.point[4] + tracking.width,
    "disabling LayerSwap leaves no gap before the zone name")
GameTimeFrame.point = nil
MinimapCluster.hooks.SetHeaderUnderneath()
assert(GameTimeFrame.point[2] == header, "Edit Mode must not pull pieces out of the bar")
assert(MainActionBar.point[1] == "BOTTOMRIGHT" and MainActionBar.point[2] == Minimap)
assert(MultiBarBottomLeft.point[2] == MainActionBar)
assert(MultiBarBottomRight.point[2] == Minimap and MultiBarRight.point[2] == MultiBarBottomRight)
assert(MultiBarLeft.point[2] == MultiBarRight and not MultiBar5.point, "bar 5 is top right; bar 6 is unplaced")
assert(MultiBarRight.settings[1] == 3 and MultiBarLeft.settings[1] == 3)
assert(PetActionBar.point[2] == MultiBarBottomLeft and StanceBar.point[2] == PetActionBar)
assert(PetActionBar.ignoreFramePositionManager and StanceBar.ignoreFramePositionManager)
forms = 3
event("UPDATE_SHAPESHIFT_FORMS")
assert(StanceBar.point[2] == MultiBarBottomLeft and PetActionBar.point[2] == StanceBar,
    "characters with forms get the stance bar in the lower slot")
StanceBar.point, PetActionBar.ignoreFramePositionManager = nil, nil
EditModeManagerFrame.hooks.UpdateBottomActionBarPositions()
assert(StanceBar.point[2] == MultiBarBottomLeft and PetActionBar.ignoreFramePositionManager,
    "Blizzard restacking the bars must not undo the layout")
combat = true
StanceBar.point = nil
EditModeManagerFrame.hooks.UpdateBottomActionBarPositions()
assert(not StanceBar.point, "bars must not move in combat")
combat = false
event("PLAYER_REGEN_ENABLED")
assert(StanceBar.point[2] == MultiBarBottomLeft)
assert(layouts == 2)

setting("MINIMAP_SIZE"):SetValue(240)
assert(Minimap.width == 240 and defaultLayout.minimapSize == 240 and layouts == 3,
    "size changes must immediately resize and reposition the active layout")
event("PLAYER_ENTERING_WORLD")
assert(Minimap.width == 240 and defaultLayout.minimapSize == 240 and layouts == 4)
Minimap.mask = "round"
MinimapCluster.hooks.UpdateMinimapConfig()
assert(Minimap.mask == "Interface\\AddOns\\MatteUI\\Media\\Textures\\minimap-mask")
combat = true
Minimap.mask = "round"
MinimapCluster.hooks.UpdateMinimapConfig()
assert(Minimap.mask == "round", "minimap updates must wait for combat to end")
combat = false
event("PLAYER_REGEN_ENABLED")
assert(Minimap.mask == "Interface\\AddOns\\MatteUI\\Media\\Textures\\minimap-mask" and layouts == 5)
UIParent.width = 1024
event("DISPLAY_SIZE_CHANGED")
assert(MainActionBar.scale < 1, "bars should scale to fit beside the map")
assert(layouts == 6, "resizing should reapply the layout")

UIParent.width = 500
UIParent.height = 240
setting("MINIMAP_SIZE"):SetValue(360)
assert(Minimap.width == 184 and Minimap.height == 184 and defaultLayout.minimapSize == 360,
    "the map should fit a small screen without overwriting the selected size")
assert(layouts == 7)

combat = true
SlashCmdList.MATTEUI("layout")
setting("LAYOUT"):SetValue("off")
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not defaultLayout.layout and layouts == 7, "stopping must cancel a queued layout")
event("PLAYER_ENTERING_WORLD")
assert(layouts == 7, "stopped layouts must not reapply on login")

local function slots() return table.concat(MatteUIDB.layoutProfiles[MatteUICharacterDB.layout].barSlots, ",") end
assert(slots() == "1,2,9,0,3,4,5,0")
assert(setting("BAR_SLOT1").control == "dropdown" and #setting("BAR_SLOT8").options() == 10)
setting("LAYOUT"):SetValue("standard")
setting("BAR_SLOT2"):SetValue(3)
assert(slots() == "1,3,9,0,2,4,5,0" and setting("BAR_SLOT5").notified == 1, "picking a placed bar swaps rows")
assert(MultiBarBottomRight.point[2] == MainActionBar and MultiBarBottomLeft.point[2] == Minimap)
setting("BAR_SLOT8"):SetValue(6)
assert(MultiBar5.point[2] == MultiBarLeft)
setting("BAR_SLOT3"):SetValue(0)
StanceBar.point = nil
setting("BAR_SLOT4"):SetValue(0)
assert(not StanceBar.point, "unplaced bars are left alone")
setting("BAR_SLOT7"):SetValue(9)
assert(slots() == "1,3,0,0,2,4,9,6")
assert(StanceBar.point[2] == MultiBarRight and PetActionBar.point[2] == StanceBar)
assert(MultiBar5.point[2] == PetActionBar)
setting("LAYOUT"):SetValue("off")
assert(not panelFrame.shown and not mapPanel.shown, "turning the layout off removes both backgrounds")
defaultLayout.barSlots = { 1, 1 }
defaultLayout.batchCraftX, defaultLayout.batchCraftY, defaultLayout.batchCraftScale = 30, 50, 0.85
defaultLayout.placements = nil
event("ADDON_LOADED", "MatteUI")
assert(slots() == "1,2,9,0,3,4,5,0", "invalid saved order falls back to the default")

local function nameEntry(button, name)
    profileButtons[button]()
    profileDialog.callback(name)
end
nameEntry("New layout profile", " Shared ")
local firstCharacter = MatteUICharacterDB
assert(firstCharacter.layout == "Shared" and #setting("LAYOUT_PROFILE").options() == 2)
local placement = addon.GetElementPlacement("batchCraft")
assert(placement.x == 30 and placement.y == 50 and placement.scale == 0.85,
    "layout copies include the migrated batch indicator position and scale")
placement.x, placement.scale = 75, 1.25
assert(setting("BORDER"):GetValue() == "ff334d66" and setting("MINIMAP_SIZE"):GetValue() == 360,
    "copies start with the source profile's layout and colors")
setting("MINIMAP_SIZE"):SetValue(160)
setting("BAR_SLOT1"):SetValue(2)
setting("LAYOUT"):SetValue("standard")
setting("THEME"):SetValue("class:MAGE")
assert(setting("ACCENT"):GetValue() == "ff40bfff", "class themes use Blizzard's class colors")
setting("MATCH_PROFILE_THEME"):SetValue(false)
setting("BACKGROUND"):SetValue("ff334d66")
nameEntry("Custom theme", " Night ")
assert(hasTheme("custom:Night") and setting("THEME"):GetValue() == "custom:Night")
local beforeColorSwitch = layouts
setting("MATCH_PROFILE_THEME"):SetValue(true)
assert(layouts == beforeColorSwitch and setting("THEME"):GetValue() == "class:MAGE",
    "matching restores the shared theme without reapplying the layout")
setting("MATCH_PROFILE_THEME"):SetValue(false)
assert(setting("BACKGROUND"):GetValue() == "ff334d66"
    and math.abs(panelFrame.textures[1].color[1] - 0.2) < 0.001)
setting("THEME"):SetValue("2")
nameEntry("Custom theme", " night ")
setting("THEME"):SetValue("custom:Night")
assert(setting("BACKGROUND"):GetValue() == "ff334d66", "duplicate names do not overwrite reusable themes")
profileButtons["Saved theme"]()
assert(hasTheme("custom:Night"), "deletion waits for confirmation")
profileDialog.callback()
assert(not hasTheme("custom:Night") and setting("THEME"):GetValue() == "modified"
    and setting("BACKGROUND"):GetValue() == "ff334d66", "deleting a preset keeps applied colors")

setting("LAYOUT_PROFILE"):SetValue("Default")
placement = addon.GetElementPlacement("batchCraft")
assert(placement.x == 30 and placement.scale == 0.85,
    "switching layouts restores that profile's batch indicator position and scale")
assert(setting("MINIMAP_SIZE"):GetValue() == 360 and slots() == "1,2,9,0,3,4,5,0"
    and not panelFrame.shown and setting("BACKGROUND"):GetValue() == "ff334d66",
    "switching profiles while unmatched leaves the character palette alone")
setting("LAYOUT_PROFILE"):SetValue("Shared")
assert(Minimap.width == 160 and slots() == "2,1,9,0,3,4,5,0")

MatteUICharacterDB = { layout = "Shared" }
event("ADDON_LOADED", "MatteUI")
assert(setting("LAYOUT_PROFILE"):GetValue() == "Shared" and setting("MINIMAP_SIZE"):GetValue() == 160
    and setting("MATCH_PROFILE_THEME"):GetValue() and setting("THEME"):GetValue() == "class:MAGE",
    "two characters share a layout while retaining independent color selections")
placement = addon.GetElementPlacement("batchCraft")
assert(placement.x == 75 and placement.scale == 1.25,
    "characters sharing a layout also share the indicator position and scale")
setting("MINIMAP_SIZE"):SetValue(170)
MatteUICharacterDB = firstCharacter
event("ADDON_LOADED", "MatteUI")
assert(setting("MINIMAP_SIZE"):GetValue() == 170 and setting("BACKGROUND"):GetValue() == "ff334d66",
    "the first character gets the shared layout edit but keeps its own colors after reload")

MatteUIDB.customThemes = nil
MatteUIDB.colorProfiles = { Legacy = { theme = 3, background = { 0.5, 0.5, 0.5 } } }
MatteUICharacterDB = { color = "Legacy" }
event("ADDON_LOADED", "MatteUI")
assert(not setting("MATCH_PROFILE_THEME"):GetValue() and setting("THEME"):GetValue() == "custom:Legacy"
    and setting("BACKGROUND"):GetValue() == "ff808080", "old named color profiles become presets and retain character colors")
print("MatteUI mocked behavior checks passed")
