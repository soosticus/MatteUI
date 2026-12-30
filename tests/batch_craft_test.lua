local frames, hooks = {}, {}
local time, startMs, endMs, tradeskill = 10, 10000, 12000, true

function GetTime() return time end
function UnitCastingInfo() return nil, nil, nil, startMs, endMs, tradeskill end
function hooksecurefunc(_, name, callback) hooks[name] = callback end
UIParent, C_TradeSkillUI, SlateUIMinimapHeader = {}, {}, {}

local label, marks = nil, {}
local function noOp() end
function CreateFrame()
    local frame = {
        SetSize = noOp, SetFrameStrata = noOp, RegisterEvent = noOp, RegisterUnitEvent = noOp,
        ClearAllPoints = noOp, SetPoint = function(self, _, target) self.anchor = target end,
        SetScript = function(self, event, callback) self[event] = callback end,
        Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end,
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
            return { SetPoint = noOp, SetFormattedText = function(_, ...) label = string.format(...) end }
        end,
    }
    frames[#frames + 1] = frame
    return frame
end

local addon = { Surface = noOp, Paint = noOp, IsLayoutEnabled = function() return true end,
    GetAccentColor = function() return 0.4, 0.8, 0.6 end }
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
print("Batch crafting indicator checks passed")
