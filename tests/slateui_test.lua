local objects, buttons = {}, {}
local combat = false
local savedChats = 0

local methods = {}
function methods:SetPoint(...) self.point = { ... } end
function methods:ClearAllPoints() self.point = nil end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:GetWidth() return self.width or 1920 end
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
    return setmetatable({ scripts = {}, events = {} }, { __index = methods })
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
    if kind == "Button" then buttons[#buttons + 1] = object end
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
ColorPickerFrame = {
    SetupColorPickerAndShow = function(self, info) self.info = info end,
    GetColorRGB = function() return 0.2, 0.3, 0.4 end,
}

local chunk = assert(loadfile("SlateUI/SlateUI.lua"))
chunk("SlateUI")
local eventFrame
for _, object in ipairs(objects) do
    if object.events.ADDON_LOADED then eventFrame = object end
end
assert(eventFrame)
local function event(name, arg) eventFrame.scripts.OnEvent(eventFrame, name, arg) end
local function button(text)
    for _, item in ipairs(buttons) do
        if item.text == text then return item end
    end
    error("Missing button: " .. text)
end
local function click(text) button(text).scripts.OnClick() end

event("ADDON_LOADED", "SlateUI")
assert(SlateUIDB.theme == 1 and not SlateUIDB.layout)
assert(not ChatFrame1.point, "layout must be opt-in")
SlashCmdList.SLATEUI("")
assert(SlateUIOptions:IsShown())
click("Next theme")
assert(SlateUIDB.theme == 2 and SlateUIDB.background[1] == 0.08)
click("Background")
ColorPickerFrame.info.swatchFunc()
assert(SlateUIDB.background[1] == 0.2)
ColorPickerFrame.info.cancelFunc()
assert(SlateUIDB.background[1] == 0.08)

TestPanel = CreateFrame("Frame")
TestPanel.Bg = CreateFrame("Frame")
TestPanel.NineSlice = CreateFrame("Frame")
event("ADDON_LOADED", "Blizzard_Test")
assert(TestPanel.textureCount == 5 and TestPanel.Bg.alpha == 0 and TestPanel.NineSlice.alpha == 0)
event("ADDON_LOADED", "Blizzard_Test")
assert(TestPanel.textureCount == 5, "loading another addon must not duplicate window skins")

combat = true
click("Apply standard layout")
assert(SlateUIDB.layout and not ChatFrame1.point and savedChats == 0)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(ChatFrame1.point[1] == "BOTTOMLEFT" and ChatFrame1.width == 836)
assert(ChatFrame2.point[1] == "BOTTOMRIGHT" and not ChatFrame2.isDocked and ChatFrame2.shown)
assert(Minimap.point[1] == "BOTTOM" and Minimap.point[2] == UIParent and Minimap.point[5] == 4)
assert(Minimap.width == 200 and Minimap.height == 200 and MinimapCluster.clamped)
assert(Minimap.mask == "Interface\\ChatFrame\\ChatFrameBackground" and GetMinimapShape() == "SQUARE")
assert(MainActionBar.point[1] == "BOTTOMRIGHT" and MainActionBar.point[2] == Minimap)
assert(MultiBarBottomLeft.point[2] == MainActionBar and MultiBarLeft.point[2] == MultiBarBottomLeft)
assert(MultiBarBottomRight.point[2] == Minimap and MultiBarRight.point[2] == MultiBarBottomRight)
assert(MultiBar5.point[2] == MultiBarRight and MultiBarRight.settings[1] == 3)
assert(savedChats == 2)

Minimap.mask = "round"
MinimapCluster.hooks.UpdateMinimapConfig()
assert(Minimap.mask == "Interface\\ChatFrame\\ChatFrameBackground")
combat = true
Minimap.mask = "round"
MinimapCluster.hooks.UpdateMinimapConfig()
assert(Minimap.mask == "round", "minimap updates must wait for combat to end")
combat = false
event("PLAYER_REGEN_ENABLED")
assert(Minimap.mask == "Interface\\ChatFrame\\ChatFrameBackground" and savedChats == 4)
UIParent.width = 1024
event("DISPLAY_SIZE_CHANGED")
assert(math.abs(ChatFrame1.width - (UIParent.width - Minimap.width - 48) / 2) < 0.001
    and ChatFrame1.width < 836, "chat width should adapt to a narrower screen")
assert(MainActionBar.scale < 1, "bars should scale to fit beside the map")
assert(savedChats == 6, "resizing should save the updated chat positions")

combat = true
SlashCmdList.SLATEUI("layout")
click("Stop reapplying")
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not SlateUIDB.layout and savedChats == 6, "stopping must cancel a queued layout")
event("PLAYER_ENTERING_WORLD")
assert(savedChats == 6, "stopped layouts must not reapply on login")
print("SlateUI mocked behavior checks passed")
