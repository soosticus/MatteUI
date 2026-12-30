local frames, settings, timers = {}, {}, {}
local combat, mouseDown = false, false
local frameMethods = {}
local unpackValues = unpack or table.unpack

function frameMethods:GetName() return self.name end
function frameMethods:GetObjectType() return self.kind end
function frameMethods:IsObjectType(kind)
    return self.kind == kind or (self.kind == "CheckButton" and kind == "Button")
end
function frameMethods:GetParent() return self.parent end
function frameMethods:SetParent(parent)
    if self.parent then
        for i, child in ipairs(self.parent.children) do
            if child == self then table.remove(self.parent.children, i); break end
        end
    end
    self.parent = parent
    if parent then parent.children[#parent.children + 1] = self end
end
function frameMethods:GetChildren() return unpackValues(self.children) end
function frameMethods:GetNumPoints() return #self.points end
function frameMethods:GetPoint(index) return unpackValues(self.points[index] or {}) end
function frameMethods:SetPoint(...) self.points[#self.points + 1] = { ... } end
function frameMethods:ClearAllPoints() self.points = {} end
function frameMethods:SetSize(width, height) self.width, self.height = width, height end
function frameMethods:GetWidth() return self.width or 32 end
function frameMethods:GetHeight() return self.height or 32 end
function frameMethods:SetScale(scale) self.scale = scale end
function frameMethods:GetScale() return self.scale or 1 end
function frameMethods:SetAlpha(alpha) self.alpha = alpha end
function frameMethods:GetAlpha() return self.alpha == nil and 1 or self.alpha end
function frameMethods:SetFrameStrata(strata) self.strata = strata end
function frameMethods:GetFrameStrata() return self.strata or "MEDIUM" end
function frameMethods:SetFrameLevel(level) self.level = level end
function frameMethods:GetFrameLevel() return self.level or 1 end
function frameMethods:SetClampedToScreen(value) self.clamped = value end
function frameMethods:SetClipsChildren(value) self.clipsChildren = value end
function frameMethods:EnableMouse() end
function frameMethods:IsMouseOver() return self.mouseOver end
function frameMethods:IsProtected() return self.protected end
function frameMethods:IsShown() return self.shown end
function frameMethods:Show() self.shown = true; self.shows = (self.shows or 0) + 1 end
function frameMethods:Hide() self.shown = false; self.hides = (self.hides or 0) + 1 end
function frameMethods:SetShown(value) if value then self:Show() else self:Hide() end end
function frameMethods:SetEnabled(value) self.enabled = value end
function frameMethods:SetText(value) self.text = value end
function frameMethods:SetScript(name, callback) self.scripts[name] = callback end
function frameMethods:RegisterEvent(name) self.events[name] = true end
function frameMethods:HookScript(name, callback) self.hooks[name] = callback end
function frameMethods:GetEffectiveScale() return 1 end
function frameMethods:SetHeight(height) self.height = height end
function frameMethods:SetAllPoints() end
function frameMethods:RegisterForDrag() end
function frameMethods:CreateFontString()
    local font = setmetatable({ points = {} }, { __index = frameMethods })
    self.fonts[#self.fonts + 1] = font
    return font
end

function CreateFrame(kind, name, parent)
    local frame = setmetatable({
        kind = kind, name = name, children = {}, points = {}, fonts = {}, scripts = {}, events = {},
        shown = true, hooks = {},
    }, { __index = frameMethods })
    frame:SetParent(parent)
    frames[#frames + 1] = frame
    if name then _G[name] = frame end
    return frame
end
function InCombatLockdown() return combat end
function IsMouseButtonDown() return mouseDown end
C_Timer = {
    NewTicker = function(_, callback)
        local timer = { callback = callback }
        function timer:Cancel() self.cancelled = true end
        timers[#timers + 1] = timer
        return timer
    end,
    After = function(_, callback) callback() end,
}
Settings = { VarType = { Boolean = "boolean", Number = "number" } }
function Settings.RegisterProxySetting(_, key, _, _, _, getter, setter)
    local setting = { getter = getter, setter = setter }
    function setting:SetValue(value) self.setter(value) end
    settings[key] = setting
    return setting
end

UIParent = CreateFrame("Frame", "UIParent")
Minimap = CreateFrame("Minimap", "Minimap", UIParent)
MinimapBackdrop = CreateFrame("Frame", "MinimapBackdrop", Minimap)
MinimapCluster = { MinimapContainer = CreateFrame("Frame", nil, UIParent) }
SlateUIDB = {}
local icons = {}
local library = {}
function library:GetButtonList()
    local names = {}
    for name in pairs(icons) do names[#names + 1] = name end
    return names
end
function library:GetMinimapButton(name) return icons[name] end
function LibStub() return library end

local function makeIcon(name, parent)
    local button = CreateFrame("Button", name, parent or Minimap)
    button:SetSize(32, 32)
    button:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 12, -8)
    button:SetScale(0.9)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(7)
    return button
end

local first = makeIcon("LibDBIcon10_First")
first.icon = CreateFrame("Texture", nil, first)
first.icon:SetSize(17, 17)
first.icon:SetPoint("TOPLEFT", first, "TOPLEFT", 7, -5)
first.border = CreateFrame("Texture", nil, first)
first.border:SetSize(53, 53)
first.border:SetAlpha(0.6)
first.background = CreateFrame("Texture", nil, first)
first.background:SetAlpha(0.8)
icons.First = first
local handler = function() end
first:SetScript("OnClick", handler)
first:SetScript("OnEnter", handler)
local standalone = makeIcon("SimpleCampMinimapButton")
local backdropButton = makeIcon("BackdropMinimapButton", MinimapBackdrop)
local containerButton = makeIcon("ContainerMinimapButton", MinimapCluster.MinimapContainer)
local blizzardButton = makeIcon("ExpansionLandingPageMinimapButton", MinimapBackdrop)
standalone.showOnMouseover = true
standalone:SetAlpha(0)
standalone.fadeOut = {
    HookScript = function(self, _, callback) self.callback = callback end,
    Stop = function(self) self.stopped = true end,
}
local hidden = makeIcon("LibDBIcon10_Hidden")
hidden:Hide()
icons.Hidden = hidden
local protected = makeIcon("ProtectedMinimapButton")
protected.protected = true
local pin = makeIcon("TTMinimapButton17")
local otherParent = CreateFrame("Frame", "OtherAddon")
local ownedElsewhere = makeIcon("LibDBIcon10_Other", otherParent)
icons.Other = ownedElsewhere

local function surface()
    return { ring = CreateFrame("Texture") }
end
local surfaceShown = {}
local divider
local addon = {
    Surface = surface, Border = surface, CreateSlider = function() end,
    Print = function() end, PrintError = function() end,
    CreateCheckbox = function(_, variable, key, _, _, onChange)
        settings[variable] = { checkbox = true, SetValue = function(_, value)
            SlateUIDB[key] = value
            onChange(value)
        end }
    end,
    ShowSurface = function(record, shown) surfaceShown[#surfaceShown + 1] = shown end,
    CreateBottomDivider = function(parent)
        divider = CreateFrame("Texture", nil, parent)
        return divider
    end,
}
GameTooltip = {}
assert(loadfile("SlateUI/MinimapButtons.lua"))("SlateUI", addon)
addon.ButtonDrawer.Initialize()
addon.ButtonDrawer.RegisterSettings({})
assert(SlateUIDB.collectButtons and settings.SLATEUI_COLLECT_BUTTONS.checkbox)
local panel, toggle = SlateUIMinimapDrawer, SlateUIMinimapDrawerToggle
assert(panel and toggle and not panel:IsShown() and toggle:IsShown())
assert(first:GetParent():GetParent() == panel and standalone:GetParent():GetParent() == panel)
assert(backdropButton:GetParent():GetParent() == panel and containerButton:GetParent():GetParent() == panel,
    "standalone buttons on all supported minimap parents must be collected")
assert(first:GetParent().clipsChildren, "oversized launcher artwork must be clipped to its slot")
assert(first.border:GetAlpha() == 0 and first.background:GetAlpha() == 0)
assert(first.icon:GetWidth() == 26 and first.icon:GetHeight() == 26)
local iconPoint, iconRelative = first.icon:GetPoint(1)
assert(iconPoint == "CENTER" and iconRelative == first)
assert(standalone:GetAlpha() == 1 and standalone.fadeOut.stopped)
standalone.fadeOut.stopped = false
standalone.fadeOut.callback(standalone.fadeOut)
assert(standalone.fadeOut.stopped and standalone:GetAlpha() == 1)
assert(first.scripts.OnClick == handler and first.scripts.OnEnter == handler)
assert(not hidden:IsShown(), "collecting must not show buttons hidden by their addon")
assert(protected:GetParent() == Minimap and pin:GetParent() == Minimap and ownedElsewhere:GetParent() == otherParent)
assert(blizzardButton:GetParent() == MinimapBackdrop, "Blizzard's expansion button must remain on the minimap")
local lateButton = makeIcon("LateMinimapButton", MinimapBackdrop)
timers[#timers].callback()
assert(lateButton:GetParent():GetParent() == panel, "buttons added later must also be discovered")
toggle.scripts.OnEnter(toggle)
assert(panel:IsShown(), "hovering the toggle opens the drawer")
local function elapse(seconds) panel.scripts.OnUpdate(panel, seconds) end
panel.mouseOver = true
elapse(10)
panel.mouseOver, toggle.mouseOver = false, true
elapse(10)
assert(panel:IsShown(), "the drawer stays open while the mouse is over it or its toggle")
toggle.mouseOver = false
elapse(1.5)
panel.mouseOver = true
elapse(0.1)
panel.mouseOver = false
elapse(1.5)
assert(panel:IsShown(), "returning to the drawer restarts the countdown")
elapse(0.6)
assert(not panel:IsShown(), "the drawer closes after the mouse has been away")
toggle.scripts.OnEnter(toggle)
elapse(1.5)
assert(panel:IsShown(), "reopening starts a fresh countdown")
toggle.scripts.OnClick()
assert(panel:IsShown(), "clicking after hovering must not close the drawer")
settings.SLATEUI_DRAWER_DELAY:SetValue(5)
elapse(4.5)
assert(panel:IsShown(), "a changed delay applies to the existing drawer")
elapse(0.6)
assert(not panel:IsShown())
toggle.scripts.OnEnter(toggle)

local previous, nextButton
for _, frame in ipairs(frames) do
    if frame.text == "Prev" then previous = frame end
    if frame.text == "Next" then nextButton = frame end
end
assert(previous and nextButton and not previous.enabled and not nextButton.enabled)
assert(not previous:IsShown() and not nextButton:IsShown())
assert(previous:GetFrameLevel() > first:GetFrameLevel() and nextButton:GetFrameLevel() > first:GetFrameLevel())
first.border:SetAlpha(0.4)
first.background:SetAlpha(0.7)
first.icon:SetSize(19, 20)
timers[#timers].callback()
assert(first.border:GetAlpha() == 0 and first.background:GetAlpha() == 0 and first.icon:GetWidth() == 26)
hidden:Show()
timers[#timers].callback()
assert(hidden:GetParent():IsShown(), "an addon can show a previously hidden collected button")
hidden:Hide()
timers[#timers].callback()
assert(not hidden:GetParent():IsShown())
local firstSlot = first:GetParent()
local previousHides, previousShows = firstSlot.hides or 0, firstSlot.shows or 0
timers[#timers].callback()
assert((firstSlot.hides or 0) == previousHides and (firstSlot.shows or 0) == previousShows,
    "refreshing must not hide and re-show unchanged buttons")

for i = 1, 20 do
    local name = "Extra" .. i
    icons[name] = makeIcon("LibDBIcon10_" .. name)
end
timers[#timers].callback()
assert(previous:IsShown() and nextButton:IsShown() and not previous.enabled and nextButton.enabled
    and panel.fonts[1].text == "Page 1 of 2")
nextButton.scripts.OnClick()
assert(previous.enabled and not nextButton.enabled and panel.fonts[1].text == "Page 2 of 2")
assert(not icons.Extra1:GetParent():IsShown(), "buttons from other pages must not remain visible")
for i = 1, 20 do icons["Extra" .. i]:Hide() end
timers[#timers].callback()
assert(panel.fonts[1].text == "Page 1 of 1" and not previous:IsShown() and not nextButton:IsShown(),
    "removing visible buttons must clamp the page and hide unnecessary controls")
for i = 1, 20 do icons["Extra" .. i]:Show() end
timers[#timers].callback()
assert(panel.fonts[1].text == "Page 1 of 2" and nextButton.enabled)
nextButton.scripts.OnClick()
previous.scripts.OnClick()

first:ClearAllPoints()
first:SetPoint("BOTTOM", Minimap, "BOTTOM", 42, 11)
mouseDown = true
timers[#timers].callback()
assert(first:GetPoint(1) == "BOTTOM", "refreshing must not interrupt a mouse drag")
mouseDown = false
timers[#timers].callback()
assert(first:GetPoint(1) == "CENTER")
local eventFrame
for _, frame in ipairs(frames) do
    if frame.events.PLAYER_REGEN_ENABLED then eventFrame = frame end
end
assert(eventFrame)
combat = true
settings.SLATEUI_COLLECT_BUTTONS:SetValue(false)
assert(first:GetParent() == firstSlot, "disabling in combat must be deferred")
combat = false
eventFrame.scripts.OnEvent(eventFrame, "PLAYER_REGEN_ENABLED")
local point, relative, relativePoint, x, y = first:GetPoint(1)
assert(first:GetParent() == Minimap and point == "BOTTOM" and relative == Minimap
    and relativePoint == "BOTTOM" and x == 42 and y == 11)
assert(backdropButton:GetParent() == MinimapBackdrop
    and containerButton:GetParent() == MinimapCluster.MinimapContainer
    and lateButton:GetParent() == MinimapBackdrop,
    "disabling collection restores each button to its original parent")
assert(first:GetScale() == 0.9 and first:GetFrameStrata() == "MEDIUM" and first:GetFrameLevel() == 7)
local restoredPoint, restoredRelative, restoredRelativePoint, restoredX, restoredY = first.icon:GetPoint(1)
assert(first.icon:GetWidth() == 19 and first.icon:GetHeight() == 20 and restoredPoint == "TOPLEFT"
    and restoredRelative == first and restoredRelativePoint == "TOPLEFT" and restoredX == 7 and restoredY == -5)
assert(first.border:GetAlpha() == 0.4 and first.background:GetAlpha() == 0.7)
assert(standalone:GetAlpha() == 0, "disabling must restore a mouseover-only button's alpha")
standalone.fadeOut.stopped = false
standalone.fadeOut.callback(standalone.fadeOut)
assert(not standalone.fadeOut.stopped and standalone:GetAlpha() == 0,
    "disabled collector hooks must not interfere with addon behavior")
assert(first.scripts.OnClick == handler and not hidden:IsShown())
assert(not SlateUIMinimapButtonBar:IsShown() and not panel:IsShown() and timers[#timers].cancelled)

local frameCount = #frames
settings.SLATEUI_COLLECT_BUTTONS:SetValue(true)
assert(#frames == frameCount, "re-enabling should reuse existing drawer slots")
assert(first:GetParent():GetParent() == panel)
assert(first.border:GetAlpha() == 0 and first.icon:GetWidth() == 26)

local bar = SlateUIMinimapButtonBar
assert(toggle:GetParent() == bar)
for i = 1, 20 do icons["Extra" .. i]:Hide() end
backdropButton:Hide()
containerButton:Hide()
lateButton:Hide()
local alpha, bravo, charlie = makeIcon("LibDBIcon10_alpha"), makeIcon("BravoMinimapButton"), makeIcon("LibDBIcon10_Charlie")
icons.alpha, icons.Charlie = alpha, charlie
Minimap:SetSize(74, 74) -- room for two icons and the drawer button
local function tick() timers[#timers].callback() end
local function onBar()
    local names = {}
    for _, frame in ipairs(frames) do
        local slot = frame:GetParent()
        if slot and slot:GetParent() == bar and slot:IsShown() and frame.kind == "Button" and frame.name then
            local x = select(4, slot:GetPoint(1))
            names[(x - 1) / 24 + 1] = (frame.name:gsub("^LibDBIcon10_", ""))
        end
    end
    return table.concat(names, ",")
end
tick()
assert(onBar() == "alpha,BravoMinimapButton", "unused icons are alphabetical by display name: " .. onBar())
assert(charlie:GetParent():GetParent() == panel, "the rest overflow into the drawer")

local function use(button)
    button.mouseOver = true
    button.hooks.OnMouseUp(button)
    button.mouseOver = false
end
bar.mouseOver = true
use(charlie)
tick()
assert(onBar() == "alpha,BravoMinimapButton", "icons must not move under the cursor")
bar.mouseOver = false
tick()
assert(onBar() == "Charlie,alpha", "the most used icon sorts first")

local function click(text)
    for _, frame in ipairs(frames) do
        if frame.text == text then return frame.scripts.OnClick(frame) end
    end
    error("no button " .. text)
end
local function overlay(button) return button:GetParent().overlay end
click("Arrange")
overlay(bravo).scripts.OnClick()
overlay(first).scripts.OnClick()
assert(onBar() == "BravoMinimapButton,First", "favorites precede used icons in the order chosen")
local function drag(source, target)
    local from = overlay(source)
    from.scripts.OnDragStart(from)
    target:GetParent().mouseOver = true
    from.scripts.OnDragStop(from)
    target:GetParent().mouseOver = false
end
drag(first, bravo)
assert(onBar() == "First,BravoMinimapButton", "favorites can be dragged into a new order")
drag(charlie, first)
assert(onBar() == "Charlie,First", "dropping onto a favorite makes the dragged icon one")
overlay(charlie).scripts.OnClick()
assert(table.concat(SlateUIDB.favorites, ",") == "LibDBIcon10_First,BravoMinimapButton")
click("Done")
assert(not overlay(first):IsShown())
assert(surfaceShown[1] == true, "without the title bar, the icon bar keeps its own background")
assert(not divider:IsShown(), "the standalone icon bar needs no divider")
SlateUIMinimapHeader = CreateFrame("Frame")
addon.ButtonDrawer.Anchor()
assert(divider:IsShown() and divider:GetParent() == SlateUIMinimapButtonBar
    and not surfaceShown[#surfaceShown], "the joined icon bar uses a divider instead of its outer border")
print("Minimap button drawer checks passed")
