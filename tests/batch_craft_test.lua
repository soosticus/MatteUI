local frames, hooks, callbacks = {}, {}, {}
local time, startMs, endMs, tradeskill = 10, 10000, 12000, true

function GetTime() return time end
function UnitCastingInfo() return nil, nil, nil, startMs, endMs, tradeskill end
function hooksecurefunc(_, name, callback) hooks[name] = callback end
UIParent, C_TradeSkillUI, SlateUIMinimapHeader = {}, {}, {}
function UIParent:GetCenter() return 500, 300 end
EventRegistry = { RegisterCallback = function(_, event, handler) callbacks[event] = handler end }
local menu
local menuMethods = {}
function menuMethods:CreateTitle() end
function menuMethods:CreateButton(label, callback)
    if callback then
        self[label] = callback
    else
        self[label] = setmetatable({}, { __index = menuMethods })
    end
    return self[label]
end
function menuMethods:CreateRadio(label, isSelected, select, value)
    self[label] = function() select(value) end
    self[label .. " checked"] = function() return isSelected(value) end
end
MenuUtil = { CreateContextMenu = function(owner, generator)
    menu = setmetatable({}, { __index = menuMethods })
    generator(owner, menu)
end }

local label, marks = nil, {}
local function noOp() end
function CreateFrame()
    local frame = {
        SetSize = noOp, SetFrameStrata = noOp, RegisterEvent = noOp, RegisterUnitEvent = noOp,
        ClearAllPoints = noOp, SetPoint = function(self, _, target, _, x, y) self.anchor, self.x, self.y = target, x, y end,
        SetScript = function(self, event, callback) self[event] = callback end,
        HookScript = function(self, event, callback) self[event] = callback end,
        Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end,
        SetMovable = noOp, SetClampedToScreen = noOp, RegisterForDrag = noOp,
        EnableMouse = function(self, enabled) self.mouse = enabled end,
        IsMouseEnabled = function(self) return self.mouse == true end,
        GetFrameStrata = function() return "MEDIUM" end,
        SetScale = function(self, scale) self.scale = scale end,
        GetScale = function(self) return self.scale or 1 end,
        StartMoving = function(self) self.moving = true end,
        StopMovingOrSizing = function(self) self.moving = false end,
        GetCenter = function(self)
            if self.centerX then return self.centerX, self.centerY end
            -- WoW anchor offsets and GetCenter both use the frame's own scaled units.
            local x, y = UIParent:GetCenter()
            local scale = self:GetScale()
            return (x + self.x * scale) / scale, (y + self.y * scale) / scale
        end,
        SetStatusBarTexture = noOp, SetStatusBarColor = noOp,
        SetMinMaxValues = function(self, _, max) self.max = max end,
        SetValue = function(self, value) self.value = value end,
        CreateTexture = function()
            local mark = {
                SetColorTexture = noOp, SetSize = noOp, ClearAllPoints = noOp,
                SetPoint = function(self, _, _, _, x) self.x = x end,
                Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end,
            }
            marks[#marks + 1] = mark
            return mark
        end,
        CreateFontString = function()
            return { SetPoint = noOp, SetFormattedText = function(_, ...) label = string.format(...) end,
                SetText = function(_, value) label = value end }
        end,
    }
    frames[#frames + 1] = frame
    return frame
end

local function assertVisualCenter(frame, x, y, message)
    local centerX, centerY = frame:GetCenter()
    local scale = frame:GetScale()
    assert(math.abs(centerX * scale - x) < 1e-9 and math.abs(centerY * scale - y) < 1e-9, message)
end

local positions = { batchCraft = {}, second = {} }
local saved = positions.batchCraft
local addon = { Surface = noOp, Paint = noOp, IsLayoutEnabled = function() return true end,
    GetElementPlacement = function(id) return assert(positions[id]) end,
    GetAccentColor = function() return 0.4, 0.8, 0.6 end }
assert(loadfile("SlateUI/EditMode.lua"))("SlateUI", addon)
assert(loadfile("SlateUI/BatchCraft.lua"))("SlateUI", addon)
addon.InitializeBatchCraft()
local function cast(event, guid, spell)
    frames[1]:OnEvent("UNIT_SPELLCAST_" .. event, "player", guid, spell or 42)
end

hooks.CraftRecipe(42, 1)
cast("START", "single")
assert(#frames == 1, "single crafts do not show the batch indicator")
hooks.CraftRecipe(42, 3)
cast("START", "unrelated", 43)
assert(#frames == 1, "unrelated casts do not start a batch")
cast("START", "first")
local indicator = frames[2]
local progress = frames[3]
assert(indicator.shown and indicator.anchor == SlateUIMinimapHeader)
assert(label == "Crafting 1/3   0:06 left / ~0:06 total")
assert(progress.max == 3 and progress.value == 0 and #marks == 2
    and math.abs(marks[1].x - 242 / 3) < 0.01 and math.abs(marks[2].x - 484 / 3) < 0.01)
time = 11
indicator:OnUpdate()
assert(label == "Crafting 1/3   0:05 left / ~0:06 total")
assert(progress.value == 0.5, "the fill interpolates within the current craft")

time, startMs, endMs = 12, 12000, 15000
cast("SUCCEEDED", "first")
cast("START", "second")
cast("SUCCEEDED", "first") -- An old notification cannot advance the new cast.
assert(label == "Crafting 2/3   0:06 left / ~0:08 total", "the estimate adapts to the current cast duration")
assert(progress.value == 1, "the second cast starts at the first milestone")
time, startMs, endMs = 15, 15000, 18000
cast("SUCCEEDED", "second")
cast("START", "third")
cast("SUCCEEDED", "third")
assert(not indicator.shown, "finishing the batch hides the indicator")

hooks.CraftEnchant(42, 2)
cast("START", "enchant")
assert(indicator.shown)
assert(progress.max == 2 and marks[1].x == 121 and not marks[2].shown, "a smaller batch reuses and hides old marks")
frames[1]:OnEvent("UPDATE_TRADESKILL_CAST_STOPPED", false)
assert(not indicator.shown, "the native batch-stop event clears the indicator")
hooks.CraftRecipe(42, 2)
cast("START", "interrupted")
cast("INTERRUPTED", "interrupted")
assert(not indicator.shown)

callbacks["EditMode.Enter"]()
assert(indicator.shown and indicator.mouse and label == "Batch crafting (drag to move)")
indicator:OnDragStart()
assert(indicator.moving)
indicator.centerX, indicator.centerY = 560, 340
indicator:OnDragStop()
assert(not indicator.moving and saved.x == 60 and saved.y == 40)
indicator.centerX, indicator.centerY = nil, nil
indicator:OnMouseUp("RightButton")
menu.Scale["125%"]()
assert(menu.Scale["125% checked"]() and indicator.scale == 1.25 and indicator.x == 48 and indicator.y == 32,
    "scaling preserves the screen position")
assertVisualCenter(indicator, 560, 340, "scaling keeps the visual center in place")
menu["Center horizontally"]()
assert(saved.x == 0 and saved.y == 40)
assertVisualCenter(indicator, 500, 340, "centering horizontally at 125% lands on the screen's center line")
indicator:OnDragStart()
indicator.centerX, indicator.centerY = 448, 272
indicator:OnDragStop()
indicator.centerX, indicator.centerY = nil, nil
assert(saved.x == 60 and saved.y == 40, "dragging at a nondefault scale saves screen-space offsets")
menu["Center vertically"]()
assert(saved.x == 60 and saved.y == 0)
assertVisualCenter(indicator, 560, 300, "centering vertically at 125% keeps the horizontal position")
menu.Scale["75%"]()
assertVisualCenter(indicator, 560, 300, "shrinking keeps the visual center in place")
menu.Scale["125%"]()
menu["Center on screen"]()
assert(saved.x == 0 and saved.y == 0)
callbacks["EditMode.Exit"]()
assert(not indicator.shown and not indicator.mouse)
hooks.CraftRecipe(42, 2)
cast("START", "after-edit")
assert(indicator.shown and indicator.anchor == UIParent and indicator.x == 0 and indicator.y == 0
    and indicator.scale == 1.25)
callbacks["EditMode.Enter"]()
indicator:OnMouseUp("RightButton")
menu["Reset position"]()
callbacks["EditMode.Exit"]()
assert(indicator.shown and not indicator.mouse and indicator.anchor == SlateUIMinimapHeader
    and indicator.scale == 1.25 and not saved.x and not saved.y,
    "reset returns to the automatic anchor without resetting scale, and exiting preserves an active batch")

local second = addon.EditMode.Register({
    id = "second", title = "Second widget", create = CreateFrame,
    anchorDefault = function(frame, scale) frame:SetPoint("CENTER", UIParent, "CENTER", 20 / scale, 20 / scale) end,
    onEditModeChanged = function(active, control)
        if active then control.GetFrame():Show() else control.GetFrame():Hide() end
    end,
})
callbacks["EditMode.Enter"]()
local widget = second.GetFrame()
assert(widget.shown and widget.mouse)
widget:OnMouseUp("RightButton")
menu.Scale["150%"]()
assertVisualCenter(widget, 520, 320, "scaling an element at its default anchor keeps its visual center")
menu["Center on screen"]()
assertVisualCenter(widget, 500, 300)
assert(positions.second.x == 0 and positions.second.y == 0 and widget.scale == 1.5
    and not saved.x and indicator.scale == 1.25, "registered elements use independent placements")
callbacks["EditMode.Exit"]()
assert(not widget.shown and not widget.mouse)
print("Batch crafting indicator checks passed")
