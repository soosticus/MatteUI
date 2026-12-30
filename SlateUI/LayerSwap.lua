local _, addon = ...

local integration = {}
addon.LayerSwap = integration

-- LayerSwap's floating bar stays shown but invisible: it only refreshes its text while shown, and
-- its own click handlers keep every one of its rules in force. Nothing it saves is written here.
local button
local hidden = false
local size = 20
local colors = { swap = { 0.38, 0.88, 0.44 }, on = { 0.9, 0.7, 0.3 }, off = { 0.6, 0.6, 0.6 } }

local function loaded()
    local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return isLoaded ~= nil and isLoaded("LayerSwap") and true or false
end

local function source()
    local mini = LayerSwapMini
    if mini and mini.text and mini.status and LayerSwapMiniLogo then return mini, LayerSwapMiniLogo end
end

local function setFloatingHidden(mini, logo, value)
    hidden = value
    mini:SetAlpha(value and 0 or 1)
    mini:EnableMouse(not value)
    logo:EnableMouse(not value)
    if value then return end
    local saved = LayerSwapDB and LayerSwapDB.mini
    if saved and saved.hidden then mini:Hide() end
end

local function update()
    local mini, logo = source()
    if not mini or not button or not button:IsShown() then return end
    if not mini:IsShown() then mini:Show() end
    button.icon:SetTexture(logo.kind == "stop" and "Interface\\Buttons\\UI-StopButton"
        or "Interface\\Buttons\\UI-RefreshButton")
    button.icon:SetVertexColor(unpack(colors[mini.state] or colors.off))
end

local panel
local function findPanel()
    for _, child in ipairs({ UIParent:GetChildren() }) do
        if not (child.IsForbidden and child:IsForbidden()) and child.swapButton and child.layer and child.detail then
            return child
        end
    end
end

-- The layer number is only on LayerSwap's panel, which is unnamed and refreshes only while shown.
local function panelDetail()
    panel = panel or findPanel()
    if not panel and LayerSwap_PanelKey then
        -- LayerSwap builds the panel the first time it is opened.
        LayerSwap_PanelKey()
        LayerSwap_PanelKey()
        panel = findPanel()
    end
    if not panel then return end
    if not panel:IsShown() and not (InCombatLockdown() and panel:IsProtected()) then
        panel:Show()
        panel:Hide()
    end
    return panel.detail:GetText()
end

local function showTooltip()
    local mini = source()
    if not mini then return end
    local detail = panelDetail()
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    -- LayerSwap's text is the layer name, plus the status when its bar is set to one line.
    GameTooltip:SetText(mini.text:GetText() or "LayerSwap")
    if detail and detail ~= "" then GameTooltip:AddLine(detail, 1, 1, 1) end
    local status = mini.status:GetText()
    if status and status ~= "" then GameTooltip:AddLine(status, 1, 1, 1) end
    GameTooltip:AddLine("Click: swap layer, or stop a swap", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Shift-click: LayerSwap panel", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Right-click: LayerSwap menu", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end

local function onClick(_, mouseButton)
    local mini, logo = source()
    if not mini then return end
    if mouseButton == "RightButton" then
        -- LayerSwap treats Shift + right-click as "hide the bar", which means nothing here.
        if IsShiftKeyDown() then return end
        logo:Click("RightButton")
        local menu = LayerSwapMenu
        if menu and menu:IsShown() then
            menu:ClearAllPoints()
            menu:SetPoint("BOTTOMRIGHT", button, "TOPRIGHT", 0, 2)
        end
    else
        (IsShiftKeyDown() and mini or logo):Click("LeftButton")
    end
    update()
end

local function createButton(parent)
    button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    button:SetFrameLevel(parent:GetFrameLevel() + 2)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetSize(16, 16)
    button.icon:SetPoint("CENTER")
end

local function available()
    return SlateUIDB.layerSwap and source() ~= nil
end

-- Places the button from the right of the title bar and returns the width it takes up.
function integration.Arrange(parent, right)
    local mini, logo = source()
    if not available() then
        if button then button:Hide() end
        if mini and hidden then setFloatingHidden(mini, logo, false) end
        return 0
    end
    if not button then createButton(parent) end
    button:ClearAllPoints()
    button:SetPoint("RIGHT", parent, "RIGHT", -right, 0)
    button:Show()
    setFloatingHidden(mini, logo, true)
    update()
    return size + 2
end

function integration.RegisterSettings(category)
    if not loaded() then return end
    local setting = Settings.RegisterProxySetting(category, "SLATEUI_LAYERSWAP", Settings.VarType.Boolean,
        "LayerSwap in the minimap title bar", true, function() return SlateUIDB.layerSwap end, function(value)
            SlateUIDB.layerSwap = value
            addon.MinimapHeader.Refresh()
        end)
    Settings.CreateCheckbox(category, setting,
        "Add a layer swap button to the title bar and hide LayerSwap's floating bar.")
end

function integration.Initialize()
    if not loaded() then return end
    if SlateUIDB.layerSwap == nil then SlateUIDB.layerSwap = true end
    if not C_Timer then return end
    local shown = false
    -- LayerSwap builds its bar at login, which can be after the title bar is first arranged.
    C_Timer.NewTicker(1, function()
        if available() and not shown or hidden and not available() then
            addon.MinimapHeader.Refresh()
        end
        shown = button ~= nil and button:IsShown() or false
        update()
    end)
end
