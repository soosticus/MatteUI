local addonName, addon = ...
local eventFrame = CreateFrame("Frame")

local themes = {
    { name = "Django-inspired", background = { 0.035, 0.10, 0.08 }, border = { 0.18, 0.37, 0.29 }, accent = { 0.40, 0.78, 0.56 } },
    { name = "Graphite", background = { 0.08, 0.09, 0.10 }, border = { 0.29, 0.32, 0.34 }, accent = { 0.65, 0.75, 0.80 } },
    { name = "Midnight", background = { 0.055, 0.07, 0.14 }, border = { 0.22, 0.29, 0.45 }, accent = { 0.50, 0.68, 0.95 } },
}

local surfaces = {}
local skinnedWindows = {}
local skinnedButtons = {}
local settingsCategory
local layoutSetting
local pendingLayout = false
local minimapHooked = false
local windowHooked = false
local barsHooked = false

local function copyColor(color)
    return { color[1], color[2], color[3] }
end

local function setTheme(index)
    local theme = themes[index]
    SlateUIDB.theme = index
    SlateUIDB.background = copyColor(theme.background)
    SlateUIDB.border = copyColor(theme.border)
    SlateUIDB.accent = copyColor(theme.accent)
end

local function paint()
    for _, surface in ipairs(surfaces) do
        local bg, border = SlateUIDB.background, SlateUIDB[surface.borderColor or "border"]
        if surface.background then
            surface.background:SetColorTexture(bg[1], bg[2], bg[3], surface.opacity)
        end
        for _, edge in ipairs(surface.edges) do
            edge:SetColorTexture(border[1], border[2], border[3], 1)
        end
    end
end

local function flatBorder(parent, colorKey)
    local edges = {}
    for i = 1, 4 do
        edges[i] = parent:CreateTexture(nil, "OVERLAY", nil, 7)
    end
    edges[1]:SetPoint("TOPLEFT")
    edges[1]:SetPoint("TOPRIGHT")
    edges[1]:SetHeight(1)
    edges[2]:SetPoint("BOTTOMLEFT")
    edges[2]:SetPoint("BOTTOMRIGHT")
    edges[2]:SetHeight(1)
    edges[3]:SetPoint("TOPLEFT")
    edges[3]:SetPoint("BOTTOMLEFT")
    edges[3]:SetWidth(1)
    edges[4]:SetPoint("TOPRIGHT")
    edges[4]:SetPoint("BOTTOMRIGHT")
    edges[4]:SetWidth(1)
    surfaces[#surfaces + 1] = { edges = edges, borderColor = colorKey }
end

local function surface(parent, opacity)
    local background = parent:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetAllPoints(parent)
    surfaces[#surfaces + 1] = { background = background, edges = {}, opacity = opacity }
    flatBorder(parent)
end

addon.Surface = surface
addon.Paint = paint

local function makePanel()
    local panel = CreateFrame("Frame", nil, UIParent)
    panel:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
    panel:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
    panel:SetHeight(130)
    panel:SetFrameStrata("BACKGROUND")
    surface(panel, 0.92)
    return panel
end

local windowNames = {
    "CharacterFrame", "SpellBookFrame", "QuestLogFrame", "FriendsFrame",
    "GuildFrame", "GameMenuFrame", "BankFrame", "MerchantFrame",
    "TradeFrame", "MailFrame", "ClassTrainerFrame", "TaxiFrame", "WorldMapFrame",
    "PlayerTalentFrame", "QuestFrame", "GossipFrame", "PVEFrame",
    "AuctionHouseFrame", "AuctionFrame", "ContainerFrameCombinedBags",
    "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
}

local function skinWindow(frame)
    if not frame or skinnedWindows[frame] or not frame.CreateTexture then return end
    skinnedWindows[frame] = true
    surface(frame, 0.97)
    if frame.Bg and frame.Bg.SetAlpha then frame.Bg:SetAlpha(0) end
    if frame.NineSlice and frame.NineSlice.SetAlpha then frame.NineSlice:SetAlpha(0) end
end

local buttonPrefixes = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button",
    "MultiBar6Button", "MultiBar7Button", "PetActionButton", "StanceButton",
    "PossessButton",
}

local function skinRegisteredWindows()
    if not UIPanelWindows then return end
    for name in pairs(UIPanelWindows) do
        skinWindow(_G[name])
    end
end

local function skinFrames()
    for _, name in ipairs(windowNames) do skinWindow(_G[name]) end
    skinRegisteredWindows()
    for i = 1, 13 do skinWindow(_G["ContainerFrame" .. i]) end
    for _, prefix in ipairs(buttonPrefixes) do
        for i = 1, 12 do
            local button = _G[prefix .. i]
            if button and not skinnedButtons[button] then
                skinnedButtons[button] = true
                flatBorder(button)
                local normal = button.NormalTexture or (button.GetNormalTexture and button:GetNormalTexture())
                if normal and normal.SetAlpha then normal:SetAlpha(0) end
            end
        end
    end
    if MainActionBar then
        if MainActionBar.BorderArt then MainActionBar.BorderArt:SetAlpha(0) end
        if MainActionBar.EndCaps then MainActionBar.EndCaps:SetAlpha(0) end
    end
    if not windowHooked and hooksecurefunc then
        windowHooked = true
        hooksecurefunc("ShowUIPanel", function(frame)
            if frame and not InCombatLockdown() then
                skinWindow(frame)
                paint()
            end
        end)
    end
    paint()
end

local function moveFrame(frame, point, relative, relativePoint, x, y)
    if not frame then return end
    frame:ClearAllPoints()
    frame:SetPoint(point, relative, relativePoint, x, y)
end

local function squareMinimap()
    if not SlateUIDB.layout or not Minimap then return end
    if InCombatLockdown() then
        pendingLayout = true
        return
    end
    Minimap:SetMaskTexture("Interface\\ChatFrame\\ChatFrameBackground")
    if MinimapCompassTexture then MinimapCompassTexture:Hide() end
    if MinimapCompassTextureUnderlay then MinimapCompassTextureUnderlay:Hide() end
end

local function configureBar(bar)
    if not bar then return end
    local settings = Enum and Enum.EditModeActionBarSetting
    local orientation = Enum and Enum.ActionBarOrientation
    if bar.UpdateSystemSettingValue and settings and orientation then
        bar:UpdateSystemSettingValue(settings.Orientation, orientation.Horizontal)
        bar:UpdateSystemSettingValue(settings.NumRows, 1)
    end
end

-- Edit Mode overrides these methods; the base versions move a frame without re-entering its layout code.
local function anchorBar(bar, point, relative, relativePoint, x, y)
    (bar.ClearAllPointsBase or bar.ClearAllPoints)(bar)
    ;(bar.SetPointBase or bar.SetPoint)(bar, point, relative, relativePoint, x, y)
end

local function stackBars(bars, side, scale)
    local anchorPoint = side == "LEFT" and "BOTTOMRIGHT" or "BOTTOMLEFT"
    local mapPoint = side == "LEFT" and "BOTTOMLEFT" or "BOTTOMRIGHT"
    local rowPoint = side == "LEFT" and "TOPRIGHT" or "TOPLEFT"
    local previous
    for _, bar in ipairs(bars) do
        (bar.SetScaleBase or bar.SetScale)(bar, scale)
        if previous then
            anchorBar(bar, anchorPoint, previous, rowPoint, 0, 4)
        else
            anchorBar(bar, anchorPoint, Minimap, mapPoint, side == "LEFT" and -8 or 8, 0)
        end
        previous = bar
    end
end

local function existing(...)
    local bars = {}
    for i = 1, select("#", ...) do
        local bar = select(i, ...)
        if bar then bars[#bars + 1] = bar end
    end
    return bars
end

local function arrangeBars()
    local left = existing(MainActionBar, MultiBarBottomLeft)
    local right = existing(MultiBarBottomRight, MultiBarRight, MultiBarLeft, MultiBar5)
    local barWidth = 454
    for _, bars in ipairs({ left, right }) do
        for _, bar in ipairs(bars) do barWidth = math.max(barWidth, bar:GetWidth()) end
    end

    -- The stance/aura bar takes the lower slot only for characters that have one.
    local first, second = PetActionBar, StanceBar
    if GetNumShapeshiftForms() > 0 then first, second = StanceBar, PetActionBar end
    for _, bar in ipairs(existing(first, second)) do
        -- Otherwise Blizzard's bottom frame container takes the bar back whenever it is shown.
        if bar.BreakFromFrameManager and not bar.ignoreFramePositionManager then
            bar:BreakFromFrameManager()
        end
        left[#left + 1] = bar
    end

    local mapSpace = Minimap:GetWidth() + 48
    local scale = math.min(1, math.max(1, (UIParent:GetWidth() - mapSpace) / 2) / barWidth)
    stackBars(left, "LEFT", scale)
    stackBars(right, "RIGHT", scale)
end

local function restackBars()
    if not SlateUIDB.layout or not Minimap or not MainActionBar then return end
    if InCombatLockdown() then
        pendingLayout = true
        return
    end
    arrangeBars()
end

local function applyLayout()
    if InCombatLockdown() then
        if not pendingLayout then
            print("|cff80c9a0SlateUI:|r Layout will apply after combat.")
        end
        pendingLayout = true
        return
    end
    pendingLayout = false
    if not Minimap or not MinimapCluster or not MainActionBar then
        print("|cffff8080SlateUI:|r The Forever minimap or action bars are unavailable; layout was not applied.")
        return
    end
    local screenWidth = UIParent:GetWidth()
    local mapSize = math.min(SlateUIDB.minimapSize, math.max(1, (screenWidth - 48) / 2),
        math.max(1, UIParent:GetHeight() - 48))

    MinimapCluster:ClearAllPoints()
    MinimapCluster:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
    MinimapCluster:SetClampedToScreen(true)
    local container = MinimapCluster.MinimapContainer
    if container then
        Minimap:SetScale(UIParent:GetEffectiveScale() / container:GetEffectiveScale())
    end
    Minimap:ClearAllPoints()
    Minimap:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 4)
    Minimap:SetSize(mapSize, mapSize)
    if MinimapCluster.ZoneTextButton then
        moveFrame(MinimapCluster.ZoneTextButton, "BOTTOM", Minimap, "TOP", 0, 4)
    end
    if container and container.PlayerCoords then
        moveFrame(container.PlayerCoords, "BOTTOM", Minimap, "BOTTOM", 0, 4)
    end
    if not minimapHooked then
        minimapHooked = true
        flatBorder(Minimap, "accent")
        if hooksecurefunc and MinimapCluster.UpdateMinimapConfig then
            hooksecurefunc(MinimapCluster, "UpdateMinimapConfig", squareMinimap)
        end
    end
    _G.GetMinimapShape = function() return "SQUARE" end
    squareMinimap()

    for _, bar in ipairs(existing(MainActionBar, MultiBarBottomLeft, MultiBarBottomRight,
        MultiBarRight, MultiBarLeft, MultiBar5)) do
        configureBar(bar)
    end
    arrangeBars()
    if not barsHooked and hooksecurefunc and EditModeManagerFrame then
        barsHooked = true
        for _, method in ipairs({ "UpdateBottomActionBarPositions", "UpdateRightActionBarPositions" }) do
            if EditModeManagerFrame[method] then hooksecurefunc(EditModeManagerFrame, method, restackBars) end
        end
    end
    paint()
end

local function colorHex(color)
    return string.format("ff%02x%02x%02x",
        math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5),
        math.floor(color[3] * 255 + 0.5))
end

local function createSettings()
    local category = Settings.RegisterVerticalLayoutCategory("SlateUI")
    local colorSettings = {}
    addon.ButtonDrawer.RegisterSettings(category)
    layoutSetting = Settings.RegisterProxySetting(category, "SLATEUI_LAYOUT", Settings.VarType.Boolean,
        "Standard layout", false, function() return not not SlateUIDB.layout end, function(value)
            SlateUIDB.layout = value
            if value then
                applyLayout()
            else
                pendingLayout = false
                print("|cff80c9a0SlateUI:|r Layout will no longer be reapplied. Existing positions are unchanged.")
            end
        end)
    Settings.CreateCheckbox(category, layoutSetting,
        "Move the minimap and the action, stance and pet bars. Disabling does not restore prior positions.")

    local sizeSetting = Settings.RegisterProxySetting(category, "SLATEUI_MINIMAP_SIZE", Settings.VarType.Number,
        "Minimap size", 200, function() return SlateUIDB.minimapSize end, function(value)
            SlateUIDB.minimapSize = value
            if SlateUIDB.layout then applyLayout() end
        end)
    local sliderOptions = Settings.CreateSliderOptions(120, 360, 10)
    sliderOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%d", math.floor(value + 0.5))
    end)
    Settings.CreateSlider(category, sizeSetting, sliderOptions,
        "Size in UI units. The layout must be enabled; changes made in combat apply afterwards.")

    local themeSetting = Settings.RegisterProxySetting(category, "SLATEUI_THEME", Settings.VarType.Number,
        "Theme", 1, function() return SlateUIDB.theme end, function(value)
            setTheme(value)
            paint()
            for _, setting in ipairs(colorSettings) do setting:NotifyUpdate() end
        end)
    Settings.CreateDropdown(category, themeSetting, function()
        local choices = Settings.CreateControlTextContainer()
        for i, theme in ipairs(themes) do choices:Add(i, theme.name) end
        return choices:GetData()
    end, "Selecting a theme replaces the custom colors.")

    for _, entry in ipairs({ { "background", "Background color" }, { "border", "Border color" }, { "accent", "Accent color" } }) do
        local key, label = entry[1], entry[2]
        local setting = Settings.RegisterProxySetting(category, "SLATEUI_" .. key:upper(), Settings.VarType.String,
            label, colorHex(themes[1][key]), function() return colorHex(SlateUIDB[key]) end, function(value)
                local r, g, b = CreateColorFromHexString(value):GetRGB()
                SlateUIDB[key] = { r, g, b }
                paint()
            end)
        colorSettings[#colorSettings + 1] = setting
        Settings.CreateColorSwatch(category, setting)
    end

    Settings.RegisterAddOnCategory(category)
    return category
end

SLASH_SLATEUI1 = "/slate"
SlashCmdList.SLATEUI = function(message)
    message = message:lower():match("^%s*(.-)%s*$")
    if message == "layout" then
        if SlateUIDB.layout then applyLayout() else layoutSetting:SetValue(true) end
    elseif message == "" then
        Settings.OpenToCategory(settingsCategory:GetID())
    else
        print("|cff80c9a0SlateUI:|r Use /slate for settings or /slate layout to arrange frames.")
    end
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("UI_SCALE_CHANGED")
eventFrame:RegisterEvent("DISPLAY_SIZE_CHANGED")
eventFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
eventFrame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == addonName then
        SlateUIDB = type(SlateUIDB) == "table" and SlateUIDB or {}
        if not themes[SlateUIDB.theme] or type(SlateUIDB.background) ~= "table"
            or type(SlateUIDB.border) ~= "table" or type(SlateUIDB.accent) ~= "table" then
            setTheme(1)
        end
        if type(SlateUIDB.minimapSize) ~= "number" or SlateUIDB.minimapSize ~= SlateUIDB.minimapSize then
            SlateUIDB.minimapSize = 200
        else
            SlateUIDB.minimapSize = math.max(120, math.min(360, SlateUIDB.minimapSize))
        end
        makePanel()
        addon.ButtonDrawer.Initialize()
        settingsCategory = createSettings()
        skinFrames()
    elseif SlateUIDB and settingsCategory and event == "ADDON_LOADED" then
        if not InCombatLockdown() then skinFrames() end
    elseif SlateUIDB and settingsCategory and event == "PLAYER_ENTERING_WORLD" then
        if not InCombatLockdown() then skinFrames() end
        if SlateUIDB.layout then applyLayout() end
    elseif SlateUIDB and settingsCategory and (event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED") then
        if SlateUIDB.layout then applyLayout() end
    elseif SlateUIDB and settingsCategory and event == "UPDATE_SHAPESHIFT_FORMS" then
        restackBars()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if settingsCategory then skinFrames() end
        if pendingLayout then applyLayout() end
    end
end)
