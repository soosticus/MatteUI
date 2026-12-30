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
local bottomPanel
local pendingLayout = false
local minimapHooked = false
local windowHooked = false
local barsHooked = false
local unpack = unpack or table.unpack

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
    return edges
end

local function surface(parent, opacity, borderColor)
    local background = parent:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetAllPoints(parent)
    surfaces[#surfaces + 1] = { background = background, edges = {}, opacity = opacity }
    return flatBorder(parent, borderColor)
end

addon.Surface = surface
addon.Border = flatBorder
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

-- Slots 1-4 are the left rows and 5-8 the right rows, bottom up. Values index barFrames.
local barFrames = {
    "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight",
    "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7",
}
local emptySlot, stancePet = 0, #barFrames + 1
local defaultSlots = { 1, 2, stancePet, emptySlot, 3, 4, 5, emptySlot }

local function validSlots(slots)
    if type(slots) ~= "table" then return false end
    local used = {}
    for i = 1, #defaultSlots do
        local value = slots[i]
        if type(value) ~= "number" or value % 1 ~= 0 or value < emptySlot or value > stancePet or used[value] then
            return false
        end
        if value ~= emptySlot then used[value] = true end
    end
    return true
end

local function sideBars(firstSlot)
    local bars = {}
    for slot = firstSlot, firstSlot + 3 do
        local value = SlateUIDB.barSlots[slot]
        if value == stancePet then
            -- The stance/aura bar takes the lower row only for characters that have one.
            local first, second = "PetActionBar", "StanceBar"
            if GetNumShapeshiftForms() > 0 then first, second = second, first end
            for _, name in ipairs({ first, second }) do
                local bar = _G[name]
                if bar then
                    -- Otherwise Blizzard's bottom frame container takes the bar back whenever it is shown.
                    if bar.BreakFromFrameManager and not bar.ignoreFramePositionManager then
                        bar:BreakFromFrameManager()
                    end
                    bars[#bars + 1] = bar
                end
            end
        elseif value ~= emptySlot and _G[barFrames[value]] then
            bars[#bars + 1] = _G[barFrames[value]]
        end
    end
    return bars
end

local function arrangeBars()
    local left, right = sideBars(1), sideBars(5)
    local barWidth = 454
    for _, bars in ipairs({ left, right }) do
        for _, bar in ipairs(bars) do
            if bar ~= StanceBar and bar ~= PetActionBar then barWidth = math.max(barWidth, bar:GetWidth()) end
        end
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
        -- Leaves room above the map for the icon and title bars.
        math.max(1, UIParent:GetHeight() - 56))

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
    if container and container.PlayerCoords then
        moveFrame(container.PlayerCoords, "BOTTOM", Minimap, "BOTTOM", 0, 4)
    end
    if not minimapHooked then
        minimapHooked = true
        -- The title bar closes the top of the outline.
        flatBorder(Minimap, "accent")[1]:Hide()
        if hooksecurefunc and MinimapCluster.UpdateMinimapConfig then
            hooksecurefunc(MinimapCluster, "UpdateMinimapConfig", squareMinimap)
        end
    end
    addon.MinimapHeader.Apply()
    _G.GetMinimapShape = function() return "SQUARE" end
    squareMinimap()

    for _, value in ipairs(SlateUIDB.barSlots) do
        if barFrames[value] then configureBar(_G[barFrames[value]]) end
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
    local category, categoryLayout = Settings.RegisterVerticalLayoutCategory("SlateUI")
    local colorSettings = {}
    local function section(name)
        categoryLayout:AddInitializer(CreateSettingsListSectionHeaderInitializer(name))
    end

    section("Layout")
    local function layoutEnabled() return SlateUIDB.layout ~= false end
    layoutSetting = Settings.RegisterProxySetting(category, "SLATEUI_LAYOUT", Settings.VarType.String,
        "Layout", "standard", function() return SlateUIDB.layout or "off" end, function(value)
            SlateUIDB.layout = value ~= "off" and value
            if SlateUIDB.layout then
                bottomPanel:Show()
                applyLayout()
            else
                bottomPanel:Hide()
                pendingLayout = false
                print("|cff80c9a0SlateUI:|r Layout turned off. /reload to return the frames to Blizzard's positions.")
            end
        end)
    local layoutControl = Settings.CreateDropdown(category, layoutSetting, function()
        local choices = Settings.CreateControlTextContainer()
        choices:Add("standard", "Standard")
        choices:Add("off", "Off")
        return choices:GetData()
    end, "Standard puts a square minimap at the bottom center with the action, stance and pet bars beside it. "
        .. "Off leaves them to Blizzard's Edit Mode.")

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
        "Size in UI units. Changes made in combat apply afterwards."):SetParentInitializer(layoutControl, layoutEnabled)

    section("Colors")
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
    section("Text")
    addon.Fonts.RegisterSettings(category)

    section("Action bar rows")
    local slotSettings = {}
    local function barChoices()
        local choices = Settings.CreateControlTextContainer()
        choices:Add(emptySlot, "Empty")
        for i = 1, #barFrames do choices:Add(i, "Action Bar " .. i) end
        choices:Add(stancePet, "Stance/aura and pet bars")
        return choices:GetData()
    end
    for slot = 1, #defaultSlots do
        local side, row = slot <= 4 and "Left" or "Right", (slot - 1) % 4 + 1
        slotSettings[slot] = Settings.RegisterProxySetting(category, "SLATEUI_BAR_SLOT" .. slot,
            Settings.VarType.Number, side .. " row " .. row .. (row == 1 and " (bottom)" or ""), defaultSlots[slot],
            function() return SlateUIDB.barSlots[slot] end, function(value)
                local slots = SlateUIDB.barSlots
                local previous = slots[slot]
                -- A bar can only be in one row, so picking one that is already placed swaps the two.
                for other = 1, #defaultSlots do
                    if other ~= slot and value ~= emptySlot and slots[other] == value then
                        slots[other] = previous
                        slotSettings[other]:NotifyUpdate()
                    end
                end
                slots[slot] = value
                if SlateUIDB.layout then applyLayout() end
            end)
        Settings.CreateDropdown(category, slotSettings[slot], barChoices,
            "Bar shown in this row beside the minimap. A bar removed from every row stays put until you /reload.")
            :SetParentInitializer(layoutControl, layoutEnabled)
    end

    section("Minimap buttons and title bar")
    addon.ButtonDrawer.RegisterSettings(category)
    addon.LayerSwap.RegisterSettings(category)

    section("Automation")
    addon.Gossip.RegisterSettings(category)

    Settings.RegisterAddOnCategory(category)
    return category
end

SLASH_SLATEUI1 = "/slate"
SlashCmdList.SLATEUI = function(message)
    message = message:lower():match("^%s*(.-)%s*$")
    if message == "layout" then
        if SlateUIDB.layout then applyLayout() else layoutSetting:SetValue("standard") end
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
        if not validSlots(SlateUIDB.barSlots) then
            SlateUIDB.barSlots = { unpack(defaultSlots) }
        end
        -- false is an explicit "Off"; true was saved by the earlier checkbox.
        if SlateUIDB.layout ~= false then SlateUIDB.layout = "standard" end
        bottomPanel = makePanel()
        if not SlateUIDB.layout then bottomPanel:Hide() end
        addon.ButtonDrawer.Initialize()
        addon.Gossip.Initialize()
        addon.LayerSwap.Initialize()
        addon.Fonts.Initialize()
        settingsCategory = createSettings()
        addon.Fonts.Apply()
        skinFrames()
    elseif SlateUIDB and settingsCategory and event == "ADDON_LOADED" then
        addon.Fonts.Apply()
        if not InCombatLockdown() then skinFrames() end
        if name == "Blizzard_TimeManager" then addon.MinimapHeader.Refresh() end
    elseif SlateUIDB and settingsCategory and event == "PLAYER_ENTERING_WORLD" then
        addon.Fonts.Apply()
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
