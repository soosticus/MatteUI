local frames, hooks = {}, {}
local time, startMs, endMs, tradeskill = 10, 10000, 12000, true

function GetTime() return time end
function UnitCastingInfo() return nil, nil, nil, startMs, endMs, tradeskill end
function hooksecurefunc(_, name, callback) hooks[name] = callback end
UIParent, C_TradeSkillUI, SlateUIMinimapHeader = {}, {}, {}

local label
local function noOp() end
function CreateFrame()
    local frame = {
        SetSize = noOp, SetFrameStrata = noOp, RegisterEvent = noOp, RegisterUnitEvent = noOp,
        ClearAllPoints = noOp, SetPoint = function(self, _, target) self.anchor = target end,
        SetScript = function(self, event, callback) self[event] = callback end,
        Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end,
        CreateFontString = function()
            return { SetPoint = noOp, SetFormattedText = function(_, ...) label = string.format(...) end }
        end,
    }
    frames[#frames + 1] = frame
    return frame
end

local addon = { Surface = noOp, Paint = noOp, IsLayoutEnabled = function() return true end }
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
assert(indicator.shown and indicator.anchor == SlateUIMinimapHeader)
assert(label == "Crafting 1/3   0:06 left / ~0:06 total")
time = 11
indicator:OnUpdate()
assert(label == "Crafting 1/3   0:05 left / ~0:06 total")

time, startMs, endMs = 12, 12000, 15000
cast("SUCCEEDED", "first")
cast("START", "second")
cast("SUCCEEDED", "first") -- An old notification cannot advance the new cast.
assert(label == "Crafting 2/3   0:06 left / ~0:08 total", "the estimate adapts to the current cast duration")
time, startMs, endMs = 15, 15000, 18000
cast("SUCCEEDED", "second")
cast("START", "third")
cast("SUCCEEDED", "third")
assert(not indicator.shown, "finishing the batch hides the indicator")

hooks.CraftEnchant(42, 2)
cast("START", "enchant")
assert(indicator.shown)
frames[1]:OnEvent("UPDATE_TRADESKILL_CAST_STOPPED", false)
assert(not indicator.shown, "the native batch-stop event clears the indicator")
hooks.CraftRecipe(42, 2)
cast("START", "interrupted")
cast("INTERRUPTED", "interrupted")
assert(not indicator.shown)
print("Batch crafting indicator checks passed")
