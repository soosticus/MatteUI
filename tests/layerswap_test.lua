local methods = {}
function methods:SetPoint(...) self.point = { ... } end
function methods:ClearAllPoints() self.point = nil end
function methods:SetAlpha(alpha) self.alpha = alpha end
function methods:EnableMouse(enabled) self.mouse = enabled end
function methods:SetText(text) self.text = text end
function methods:GetText() return self.text end
function methods:SetVertexColor(...) self.color = { ... } end
function methods:SetTexture(texture) self.texture = texture end
function methods:SetScript(name, callback) self.scripts[name] = callback end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
function methods:GetFrameLevel() return 1 end
function methods:Click(button) self.clicked = button end
for _, name in ipairs({ "SetSize", "SetFrameLevel", "RegisterForClicks" }) do methods[name] = function() end end

local buttons = {}
local function new() return setmetatable({ scripts = {}, shown = true }, { __index = methods }) end
function methods:CreateTexture() return new() end
function CreateFrame()
    buttons[#buttons + 1] = new()
    return buttons[#buttons]
end

local shift, tick = false, nil
function IsShiftKeyDown() return shift end
C_Timer = { NewTicker = function(_, callback) tick = callback end }
unpack = unpack or table.unpack

local addon = {}
local parent = new()
local width = 0
addon.MinimapHeader = { Refresh = function() width = addon.LayerSwap.Arrange(parent, 23) end }
assert(loadfile("SlateUI/LayerSwap.lua"))("SlateUI", addon)

SlateUIDB = {}
local installed, settings = false, 0
C_AddOns = { IsAddOnLoaded = function(name) return installed and name == "LayerSwap" end }
Settings = {
    VarType = {},
    RegisterProxySetting = function() settings = settings + 1 end,
    CreateCheckbox = function() end,
}
addon.LayerSwap.Initialize()
addon.LayerSwap.RegisterSettings({})
assert(SlateUIDB.layerSwap == nil and not tick and settings == 0, "nothing happens without LayerSwap")
installed = true
addon.LayerSwap.Initialize()
addon.LayerSwap.RegisterSettings({})
assert(SlateUIDB.layerSwap and tick and settings == 1)
addon.MinimapHeader.Refresh()
assert(width == 0 and #buttons == 0, "nothing is added without LayerSwap")

-- LayerSwap builds its bar after the title bar, hidden because the player turned it off.
LayerSwapDB = { mini = { hidden = true } }
LayerSwapMini, LayerSwapMiniLogo = new(), new()
LayerSwapMini.shown = false
LayerSwapMini.text, LayerSwapMini.status = new(), new()
LayerSwapMini.text:SetText("Layer B")
LayerSwapMini.state = "on"
tick()
local button = buttons[1]
assert(width == 22 and #buttons == 1 and button.point[1] == "LEFT" and button.point[2] == parent
    and button.point[3] == "LEFT" and button.point[4] == 23)
assert(button.icon.texture:find("Refresh") and button.icon.color[1] == 0.9)
assert(LayerSwapMini.shown and LayerSwapMini.alpha == 0 and not LayerSwapMini.mouse and not LayerSwapMiniLogo.mouse)

LayerSwapMiniLogo.kind, LayerSwapMini.state = "stop", "swap"
tick()
assert(button.icon.texture:find("Stop"))

button.scripts.OnClick(button, "LeftButton")
assert(LayerSwapMiniLogo.clicked == "LeftButton" and not LayerSwapMini.clicked)
shift = true
button.scripts.OnClick(button, "LeftButton")
assert(LayerSwapMini.clicked == "LeftButton")

LayerSwapMenu = new()
LayerSwapMiniLogo.clicked = nil
button.scripts.OnClick(button, "RightButton")
assert(not LayerSwapMiniLogo.clicked, "Shift + right-click does nothing")
shift = false
button.scripts.OnClick(button, "RightButton")
assert(LayerSwapMiniLogo.clicked == "RightButton" and LayerSwapMenu.point[2] == button)

-- The tooltip takes the layer number from LayerSwap's panel, building it if needed and leaving it closed.
local lines = {}
GameTooltip = {
    SetOwner = function() lines = {} end,
    SetText = function(_, text) lines[#lines + 1] = text end,
    AddLine = function(_, text) lines[#lines + 1] = text end,
    Show = function() end,
}
function InCombatLockdown() return false end
local children, toggles, id = {}, 0, "111-1 - Elwynn Forest"
UIParent = { GetChildren = function() return unpack(children) end }
function LayerSwap_PanelKey()
    toggles = toggles + 1
    if not children[1] then
        local panel = new()
        panel.shown = false
        panel.swapButton, panel.layer, panel.detail = new(), new(), new()
        -- Like LayerSwap, only refresh the text when the panel is shown.
        function panel:Show() self.shown = true; self.detail:SetText(id) end
        children[1] = panel
    end
    if children[1].shown then children[1]:Hide() else children[1]:Show() end
end
button.scripts.OnEnter(button)
assert(lines[2] == "111-1 - Elwynn Forest" and toggles == 2 and not children[1].shown)
id = "222-2 - Westfall"
button.scripts.OnEnter(button)
assert(lines[2] == "222-2 - Westfall" and toggles == 2 and not children[1].shown)

SlateUIDB.layerSwap = false
addon.MinimapHeader.Refresh()
assert(width == 0 and not button.shown)
assert(LayerSwapMini.alpha == 1 and LayerSwapMini.mouse and not LayerSwapMini.shown,
    "the player's own LayerSwap choice comes back")
assert(LayerSwapDB.mini.hidden == true)

print("layerswap tests passed")
