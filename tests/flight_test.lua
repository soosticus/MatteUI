local frames, hooks = {}, {}
local time, onTaxi = 0, false
local names = { "Stormwind, Elwynn", "Sentinel Hill, Westfall", "Darkshire, Duskwood" }
local kinds = { "CURRENT", "REACHABLE", "DISTANT" }
local destinationID = 4
local line, label, timer, active = nil, nil, nil, false
local noOp = function() end

function GetTime() return time end
function UnitOnTaxi() return onTaxi end
function UnitFactionGroup() return "Alliance" end
function NumTaxiNodes() return #names end
function TaxiNodeName(i) return names[i] end
function TaxiNodeGetType(i) return kinds[i] end
function GetTaxiMapID() return 1415 end
C_TaxiMap = { GetAllTaxiNodes = function()
    return {
        { name = names[1], nodeID = 2 },
        { name = names[2], nodeID = destinationID },
        { name = names[3], nodeID = 12 },
    }
end }
function TakeTaxiNode() end
function TaxiNodeOnButtonEnter() end
function hooksecurefunc(name, callback) hooks[name] = callback end
UIParent, MatteUIMinimapHeader = {}, {}
MatteUIDB = {}
GameTooltip = {
    AddLine = function(_, value) line = value end,
    Show = noOp,
    IsForbidden = function() return false end,
}

function CreateFrame()
    local validEvents = {
        TAXIMAP_OPENED = true, PLAYER_CONTROL_LOST = true, PLAYER_CONTROL_GAINED = true,
        PLAYER_ENTERING_WORLD = true, PLAYER_DEAD = true, CONFIRM_SUMMON = true,
    }
    local frame = {
        RegisterEvent = function(_, event) assert(validEvents[event], "Unknown event: " .. event) end,
        SetSize = noOp, SetFrameStrata = noOp, SetPoint = noOp,
        SetStatusBarTexture = noOp, SetMinMaxValues = noOp, SetStatusBarColor = noOp,
        SetValue = function(self, value) self.value = value end,
        SetScript = function(self, script, callback) self[script] = callback end,
        Show = function(self) self.shown = true end,
        Hide = function(self) self.shown = false end,
        CreateFontString = function(self)
            self.fonts = (self.fonts or 0) + 1
            local isTimer = self.fonts == 1
            local function set(value)
                if isTimer then timer = value else label = value end
            end
            return {
                SetPoint = noOp, SetJustifyH = noOp, SetWordWrap = noOp,
                SetText = function(_, value) set(value) end,
                SetFormattedText = function(_, ...) set(string.format(...)) end,
            }
        end,
    }
    frames[#frames + 1] = frame
    return frame
end

local options, widget
local addon = {
    Surface = noOp, IsLayoutEnabled = function() return true end,
    GetAccentColor = function() return 0.4, 0.8, 0.6 end,
    EditMode = {
        IsActive = function() return active end,
        Register = function(spec)
            options = spec
            return {
                GetFrame = function() widget = widget or spec.create(); return widget end,
                Refresh = noOp,
            }
        end,
    },
}
assert(loadfile("MatteUI/FlightTimes.lua"))("MatteUI", addon)
assert(addon.FlightTimes.Horde[10][13] == 74, "Forever data overrides Classic Era")
assert(addon.FlightTimes.Alliance[2][4] == 78, "Classic routes provide the base data")
assert(loadfile("MatteUI/Flight.lua"))("MatteUI", addon)
addon.Flight.Initialize()
local events = frames[1]
local function event(name) events:OnEvent(name) end
local function tick(seconds)
    time = time + seconds
    events:OnUpdate(seconds)
end
local function hover(slot)
    line = nil
    hooks.TaxiNodeOnButtonEnter({ GetID = function() return slot end })
    return line
end

event("TAXIMAP_OPENED")
assert(hover(2) == "1:18")
assert(hover(3) == nil, "unreachable nodes do not show estimates")
local getAllNodes = C_TaxiMap.GetAllTaxiNodes
C_TaxiMap.GetAllTaxiNodes = function()
    return {
        { name = names[1], nodeID = 2 },
        { name = names[2], nodeID = 4 },
        { name = names[2], nodeID = 5 },
        { name = names[2], nodeID = 6 },
    }
end
event("TAXIMAP_OPENED")
assert(hover(2) == "Time unknown", "ambiguous names cannot select an unrelated route")
C_TaxiMap.GetAllTaxiNodes = getAllNodes
event("TAXIMAP_OPENED")
hooks.TakeTaxiNode(2)
onTaxi = true
event("PLAYER_CONTROL_LOST")
local bar = frames[3]
assert(widget.shown and label == "Flight: Sentinel Hill, Westfall" and timer == "1:18 left" and bar.value == 0)
tick(30)
assert(timer == "0:48 left" and bar.value == 30 / 78)
onTaxi = false
event("PLAYER_CONTROL_GAINED")
tick(1)
assert(widget.shown and not MatteUIDB.flightTimes, "brief changes in taxi state do not end a flight")
onTaxi = true
tick(1)
onTaxi = false
tick(30)
tick(2)
assert(not widget.shown and MatteUIDB.flightTimes.Alliance[names[1]][names[2]] == 62)
assert(hover(2) == "1:02", "the learned time takes precedence over bundled data")

MatteUIDB.flightTimes = {}
destinationID = 9999
event("TAXIMAP_OPENED")
assert(hover(2) == "Time unknown")
hooks.TakeTaxiNode(2)
onTaxi = true
tick(1)
assert(label == "Flight: Sentinel Hill, Westfall" and timer == "0:00 elapsed")
tick(12)
assert(timer == "0:12 elapsed" and bar.value == 0)
event("PLAYER_ENTERING_WORLD")
assert(not widget.shown and not next(MatteUIDB.flightTimes), "loading discards an incomplete flight")

onTaxi = false
hooks.TakeTaxiNode(2)
tick(6)
onTaxi = true
tick(1)
assert(not widget.shown, "a failed purchase must not start a later taxi")
onTaxi = false
hooks.TakeTaxiNode(2)
onTaxi = true
tick(1)
event("PLAYER_DEAD")
assert(not widget.shown and not next(MatteUIDB.flightTimes), "death discards the measurement")

active = true
options.onEditModeChanged(true)
assert(widget.shown and label == "Flight timer (drag to move)")
active = false
options.onEditModeChanged(false)
assert(not widget.shown)
print("Flight timer checks passed")
