local addonName = ...
local eventFrame = CreateFrame("Frame")

local themes = {
    { name = "Django-inspired", background = { 0.035, 0.10, 0.08 }, border = { 0.18, 0.37, 0.29 }, accent = { 0.40, 0.78, 0.56 } },
    { name = "Graphite", background = { 0.08, 0.09, 0.10 }, border = { 0.29, 0.32, 0.34 }, accent = { 0.65, 0.75, 0.80 } },
    { name = "Midnight", background = { 0.055, 0.07, 0.14 }, border = { 0.22, 0.29, 0.45 }, accent = { 0.50, 0.68, 0.95 } },
}

local surfaces = {}
local skinnedWindows = {}
local skinnedButtons = {}
local skinnedChats = {}
local options
local pendingLayout = false
local minimapHooked = false
local windowHooked = false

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
        local bg, border = SlateUIDB.background, SlateUIDB.border
        if surface.background then
            surface.background:SetColorTexture(bg[1], bg[2], bg[3], surface.opacity)
        end
        for _, edge in ipairs(surface.edges) do
            edge:SetColorTexture(border[1], border[2], border[3], 1)
        end
    end
    if options then
        local accent = SlateUIDB.accent
        options.title:SetTextColor(accent[1], accent[2], accent[3])
        options.themeLabel:SetText("Theme: " .. themes[SlateUIDB.theme].name)
        for key, swatch in pairs(options.swatches) do
            local color = SlateUIDB[key]
            swatch.texture:SetColorTexture(color[1], color[2], color[3], 1)
        end
    end
end

local function flatBorder(parent)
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
    surfaces[#surfaces + 1] = { edges = edges }
end

local function surface(parent, opacity)
    local background = parent:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetAllPoints(parent)
    surfaces[#surfaces + 1] = { background = background, edges = {}, opacity = opacity }
    flatBorder(parent)
end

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
    for i = 1, 2 do
        local chat = _G["ChatFrame" .. i]
        if chat and not skinnedChats[chat] then
            skinnedChats[chat] = true
            surface(chat, 0.88)
        end
    end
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

local function applyLayout()
    if InCombatLockdown() then
        pendingLayout = true
        print("|cff80c9a0SlateUI:|r Layout will apply after combat.")
        return
    end
    pendingLayout = false
    if not Minimap or not MinimapCluster or not MainActionBar then
        print("|cffff8080SlateUI:|r The Forever minimap or action bars are unavailable; layout was not applied.")
        return
    end
    local screenWidth = UIParent:GetWidth()
    local mapSize = math.min(200, math.max(120, (screenWidth - 48) / 5))
    local width = math.max(1, (screenWidth - mapSize - 48) / 2)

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
        flatBorder(Minimap)
        if hooksecurefunc and MinimapCluster.UpdateMinimapConfig then
            hooksecurefunc(MinimapCluster, "UpdateMinimapConfig", squareMinimap)
        end
    end
    _G.GetMinimapShape = function() return "SQUARE" end
    squareMinimap()

    local leftBars = { MainActionBar, MultiBarBottomLeft, MultiBarLeft }
    local rightBars = { MultiBarBottomRight, MultiBarRight, MultiBar5 }
    local barWidth = 454
    for _, bars in ipairs({ leftBars, rightBars }) do
        for i = 1, 3 do
            local bar = bars[i]
            if bar then
                configureBar(bar)
                barWidth = math.max(barWidth, bar:GetWidth())
            end
        end
    end
    local scale = math.min(1, width / barWidth)
    for _, bars in ipairs({ leftBars, rightBars }) do
        local side = bars == leftBars and "LEFT" or "RIGHT"
        local anchorPoint = side == "LEFT" and "BOTTOMRIGHT" or "BOTTOMLEFT"
        local mapPoint = side == "LEFT" and "BOTTOMLEFT" or "BOTTOMRIGHT"
        local rowPoint = side == "LEFT" and "TOPRIGHT" or "TOPLEFT"
        local previous
        for i = 1, 3 do
            local bar = bars[i]
            if bar then
                bar:SetScale(scale)
                if previous then
                    moveFrame(bar, anchorPoint, previous, rowPoint, 0, 4)
                else
                    moveFrame(bar, anchorPoint, Minimap, mapPoint, side == "LEFT" and -8 or 8, 0)
                end
                previous = bar
            end
        end
    end

    local chats = { ChatFrame1, ChatFrame2 }
    for i, chat in ipairs(chats) do
        if chat then
            if FCF_UnDockFrame and chat.isDocked then FCF_UnDockFrame(chat) end
            chat:SetSize(width, 120)
            if i == 1 then
                moveFrame(chat, "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 16, 140)
            else
                moveFrame(chat, "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -16, 140)
            end
            chat:Show()
            if FCF_SavePositionAndDimensions then FCF_SavePositionAndDimensions(chat) end
        end
    end
    paint()
end

local function makeButton(parent, text, width, x, y, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function chooseColor(key)
    local original = copyColor(SlateUIDB[key])
    local function update()
        local r, g, b = ColorPickerFrame:GetColorRGB()
        SlateUIDB[key] = { r, g, b }
        paint()
    end
    local function cancel()
        SlateUIDB[key] = original
        paint()
    end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r = original[1], g = original[2], b = original[3],
            swatchFunc = update, cancelFunc = cancel,
        })
    else
        ColorPickerFrame.func = update
        ColorPickerFrame.cancelFunc = cancel
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame:SetColorRGB(original[1], original[2], original[3])
        ColorPickerFrame:Show()
    end
end

local function createOptions()
    local frame = CreateFrame("Frame", "SlateUIOptions", UIParent, "BackdropTemplate")
    frame:SetSize(340, 280)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    surface(frame, 1)

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", 16, -16)
    frame.title:SetText("SlateUI")
    frame.themeLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.themeLabel:SetPoint("TOPLEFT", 16, -47)

    makeButton(frame, "Next theme", 110, 210, -40, function()
        setTheme(SlateUIDB.theme % #themes + 1)
        paint()
    end)

    frame.swatches = {}
    local labels = { { "background", "Background" }, { "border", "Border" }, { "accent", "Accent" } }
    for i, entry in ipairs(labels) do
        local key, label = entry[1], entry[2]
        local button = makeButton(frame, label, 105, 16 + (i - 1) * 105, -83, function() chooseColor(key) end)
        local swatch = button:CreateTexture(nil, "OVERLAY")
        swatch:SetSize(12, 12)
        swatch:SetPoint("BOTTOM", button, "BOTTOM", 0, -16)
        frame.swatches[key] = { texture = swatch }
    end

    makeButton(frame, "Apply standard layout", 170, 16, -145, function()
        SlateUIDB.layout = true
        applyLayout()
    end)
    makeButton(frame, "Stop reapplying", 120, 196, -145, function()
        SlateUIDB.layout = false
        pendingLayout = false
        print("|cff80c9a0SlateUI:|r Layout will no longer be reapplied. Existing positions are unchanged.")
    end)
    makeButton(frame, "Close", 80, 240, -240, function() frame:Hide() end)
    local help = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 16, -178)
    help:SetWidth(308)
    help:SetJustifyH("LEFT")
    help:SetText("Layout moves the minimap, first two chat windows, and Blizzard action bars. Stop reapplying leaves current positions unchanged until reload.")
    frame:Hide()
    return frame
end

SLASH_SLATEUI1 = "/slate"
SlashCmdList.SLATEUI = function(message)
    message = message:lower():match("^%s*(.-)%s*$")
    if message == "layout" then
        SlateUIDB.layout = true
        applyLayout()
    elseif message == "" then
        if options:IsShown() then options:Hide() else options:Show() end
    else
        print("|cff80c9a0SlateUI:|r Use /slate for settings or /slate layout to arrange frames.")
    end
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("UI_SCALE_CHANGED")
eventFrame:RegisterEvent("DISPLAY_SIZE_CHANGED")
eventFrame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == addonName then
        SlateUIDB = type(SlateUIDB) == "table" and SlateUIDB or {}
        if not themes[SlateUIDB.theme] or type(SlateUIDB.background) ~= "table"
            or type(SlateUIDB.border) ~= "table" or type(SlateUIDB.accent) ~= "table" then
            setTheme(1)
        end
        makePanel()
        options = createOptions()
        skinFrames()
    elseif SlateUIDB and options and event == "ADDON_LOADED" then
        if not InCombatLockdown() then skinFrames() end
    elseif SlateUIDB and options and event == "PLAYER_ENTERING_WORLD" then
        if not InCombatLockdown() then skinFrames() end
        if SlateUIDB.layout then applyLayout() end
    elseif SlateUIDB and options and (event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED") then
        if SlateUIDB.layout then applyLayout() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if options then skinFrames() end
        if pendingLayout then applyLayout() end
    end
end)
