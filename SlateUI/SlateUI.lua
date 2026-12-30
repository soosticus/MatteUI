local addonName, addon = ...
local eventFrame = CreateFrame("Frame")

local themes = {
    { name = "Django-inspired", background = { 0.035, 0.10, 0.08 }, border = { 0.18, 0.37, 0.29 }, accent = { 0.40, 0.78, 0.56 } },
    { name = "Graphite", background = { 0.08, 0.09, 0.10 }, border = { 0.29, 0.32, 0.34 }, accent = { 0.65, 0.75, 0.80 } },
    { name = "Midnight", background = { 0.055, 0.07, 0.14 }, border = { 0.22, 0.29, 0.45 }, accent = { 0.50, 0.68, 0.95 } },
}

local surfaces = {}
local dividers = {}
local skinnedWindows = {}
local skinnedButtons = {}
local settingsCategory
local layoutSetting
local layoutProfile, colorProfile
local barPanel, mapPanel, panelSides, panelScale
local watchedBars = {}
local media = "Interface\\AddOns\\SlateUI\\Media\\Textures\\"
local pendingLayout = false
local minimapHooked = false
local windowHooked = false
local barsHooked = false
local unpack = unpack or table.unpack

function addon.Print(message) print("|cff80c9a0SlateUI:|r " .. message) end
function addon.PrintError(message) print("|cffff8080SlateUI:|r " .. message) end

local function copyColor(color)
    return { color[1], color[2], color[3] }
end

local classThemes = {}
for token, color in pairs(RAID_CLASS_COLORS or {}) do
    local r, g, b = color.r, color.g, color.b
    classThemes["class:" .. token] = {
        name = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token] or token,
        background = { r * 0.14, g * 0.14, b * 0.14 },
        border = { r * 0.55, g * 0.55, b * 0.55 },
        accent = { r, g, b },
    }
end

local customPrefix = "custom:"
local function getTheme(id)
    if type(id) ~= "string" then return end
    if id:sub(1, #customPrefix) == customPrefix then
        return SlateUIDB.customThemes[id:sub(#customPrefix + 1)]
    end
    return themes[tonumber(id)] or classThemes[id]
end

local function setTheme(id, theme)
    colorProfile.theme = id
    colorProfile.background = copyColor(theme.background)
    colorProfile.border = copyColor(theme.border)
    colorProfile.accent = copyColor(theme.accent)
end

local function selectedTheme()
    local theme = getTheme(colorProfile.theme)
    if theme then
        for _, key in ipairs({ "background", "border", "accent" }) do
            for i = 1, 3 do
                if theme[key][i] ~= colorProfile[key][i] then return "modified" end
            end
        end
        return colorProfile.theme
    end
    return "modified"
end

function addon.IsLayoutEnabled()
    return layoutProfile ~= nil and layoutProfile.layout ~= false
end

local function paintSurface(surface)
    local bg, border = colorProfile.background, colorProfile[surface.borderColor or "border"]
    if surface.background then
        surface.background:SetVertexColor(bg[1], bg[2], bg[3], surface.opacity)
    end
    surface.ring:SetVertexColor(border[1], border[2], border[3], 1)
end

local function paintDivider(divider)
    local border = colorProfile.border
    divider:SetColorTexture(border[1], border[2], border[3], 0.65)
end

local function paint()
    for _, surface in ipairs(surfaces) do paintSurface(surface) end
    for _, divider in ipairs(dividers) do paintDivider(divider) end
    addon.CastBar.Paint()
    addon.StatusBars.Paint()
    addon.Windows.Paint()
end

-- Sets one of the rounded media textures ("ring", "fill" and their shaped variants).
function addon.SetRoundedTexture(texture, name)
    texture:SetTexture(media .. name)
    -- Nine-slicing keeps the corner radius the same at every size.
    if texture.SetTextureSliceMargins then texture:SetTextureSliceMargins(8, 8, 8, 8) end
    return texture
end

local function roundedTexture(parent, layer, sublevel, name)
    local texture = parent:CreateTexture(nil, layer, nil, sublevel)
    texture:SetAllPoints(parent)
    return addon.SetRoundedTexture(texture, name)
end

local function addSurface(parent, colorKey, shape, opacity)
    -- "top" and "bottom" round only that end, and "middle" neither, for pieces stacked into one shape.
    local suffix = shape and ("-" .. shape) or ""
    local surface = { borderColor = colorKey, opacity = opacity }
    if opacity then surface.background = roundedTexture(parent, "BACKGROUND", -8, "fill" .. suffix) end
    surface.ring = roundedTexture(parent, "OVERLAY", 7, "ring" .. suffix)
    surfaces[#surfaces + 1] = surface
    -- New pieces take the current colors right away instead of waiting for the next repaint.
    if colorProfile then paintSurface(surface) end
    return surface
end

addon.Surface = function(parent, opacity, colorKey, shape) return addSurface(parent, colorKey, shape, opacity) end
addon.Border = addSurface
addon.Paint = paint
function addon.GetAccentColor() return unpack(colorProfile.accent) end
function addon.GetPaletteColor(key) return unpack(colorProfile[key]) end

function addon.CreateBottomDivider(parent)
    local divider = parent:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT")
    divider:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT")
    divider:SetHeight(1)
    dividers[#dividers + 1] = divider
    if colorProfile then paintDivider(divider) end
    return divider
end

function addon.ShowSurface(surface, shown)
    surface.ring:SetShown(shown)
    if surface.background then surface.background:SetShown(shown) end
end

local windowNames = {
    "CharacterFrame", "SpellBookFrame", "QuestLogFrame", "FriendsFrame",
    "GuildFrame", "GameMenuFrame", "BankFrame", "MerchantFrame",
    "TradeFrame", "MailFrame", "ClassTrainerFrame", "TaxiFrame", "WorldMapFrame",
    "PlayerTalentFrame", "QuestFrame", "GossipFrame", "PVEFrame",
    "AuctionHouseFrame", "AuctionFrame", "ContainerFrameCombinedBags",
    "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
}

function addon.SkinIconButton(button, icon)
    -- The fill sits under the icon, so it only shows when the slot is empty.
    addSurface(button, nil, nil, 0.92)
    if icon and icon.AddMaskTexture and button.CreateMaskTexture then
        local mask = button:CreateMaskTexture()
        mask:SetTexture(media .. "mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end
    local normal = button.NormalTexture or (button.GetNormalTexture and button:GetNormalTexture())
    if normal and normal.SetAlpha then normal:SetAlpha(0) end
end

local function skinWindow(frame)
    if not frame or skinnedWindows[frame] or not frame.CreateTexture then return end
    skinnedWindows[frame] = true
    addSurface(frame, nil, nil, 0.97)
    if frame.Bg and frame.Bg.SetAlpha then frame.Bg:SetAlpha(0) end
    if frame.NineSlice and frame.NineSlice.SetAlpha then frame.NineSlice:SetAlpha(0) end
    if not (frame.GetObjectType and frame:GetObjectType() == "GameTooltip") then addon.Windows.Skin(frame) end
end

local buttonPrefixes = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button",
    "MultiBar6Button", "MultiBar7Button", "PetActionButton", "StanceButton",
    "PossessButton",
}

local bagButtons = {
    "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot",
    "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton",
}

local microButtons = {
    "CharacterMicroButton", "ProfessionMicroButton", "SpellbookMicroButton", "TalentMicroButton",
    "LegacyMicroButton", "QuestLogMicroButton", "HousingMicroButton", "GuildMicroButton",
    "LFDMicroButton", "CollectionsMicroButton", "EJMicroButton", "HelpMicroButton",
    "StoreMicroButton", "MainMenuMicroButton",
}

local function hideArt(...)
    for i = 1, select("#", ...) do
        local texture = select(i, ...)
        if texture then texture:SetAlpha(0) end
    end
end

local function skinMenuBar(bar)
    if not bar or skinnedWindows[bar] then return end
    skinnedWindows[bar] = true
    -- A child frame, so the micro menu's grid layout does not treat the art as a button.
    local holder = CreateFrame("Frame", nil, bar)
    holder.ignoreInLayout = true
    holder:SetFrameLevel(bar:GetFrameLevel())
    holder:SetPoint("TOPLEFT", bar, "TOPLEFT", -3, 3)
    holder:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 3, -3)
    addSurface(holder, nil, nil, 0.92)
    hideArt(bar.BorderArt, bar.BackgroundArt)
end

local function hideBagDividers()
    for _, pool in ipairs({ BagsBar.HorizontalDividersPool, BagsBar.VerticalDividersPool }) do
        for divider in pool:EnumerateActive() do divider:SetAlpha(0) end
    end
end

local function skinMenuBars()
    skinMenuBar(MicroMenu)
    for _, name in ipairs(microButtons) do
        local button = _G[name]
        if button then hideArt(button.Background, button.PushedBackground) end
    end

    skinMenuBar(BagsBar)
    for _, name in ipairs(bagButtons) do
        local button = _G[name]
        if button and not skinnedButtons[button] then
            skinnedButtons[button] = true
            addSurface(button)
            hideArt(button:GetNormalTexture(), button:GetPushedTexture())
        end
    end
    if BagsBar and BagsBar.UpdateDividers and hooksecurefunc and not skinnedButtons[BagsBar] then
        skinnedButtons[BagsBar] = true
        hooksecurefunc(BagsBar, "UpdateDividers", hideBagDividers)
        if BagsBar.HorizontalDividersPool then hideBagDividers() end
    end
end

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
                addon.SkinIconButton(button, button.icon)
                hideArt(button.SlotArt, button.SlotBackground)
            end
        end
    end
    skinMenuBars()
    addon.CastBar.Skin()
    addon.StatusBars.Skin()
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
    if not addon.IsLayoutEnabled() or not Minimap then return end
    if InCombatLockdown() then
        pendingLayout = true
        return
    end
    Minimap:SetMaskTexture(media .. "minimap-mask")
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

local function validColor(color)
    if type(color) ~= "table" then return false end
    for channel = 1, 3 do
        local value = color[channel]
        if type(value) ~= "number" or not (value >= 0 and value <= 1) then return false end
    end
    return true
end

local function copyPalette(source)
    local id = type(source.theme) == "number" and tostring(source.theme) or source.theme
    local theme = getTheme(id) or themes[1]
    return {
        theme = type(id) == "string" and id or "1",
        background = copyColor(validColor(source.background) and source.background or theme.background),
        border = copyColor(validColor(source.border) and source.border or theme.border),
        accent = copyColor(validColor(source.accent) and source.accent or theme.accent),
    }
end

local function copyPlacement(source)
    local x, y, scale = source.x, source.y, source.scale
    local hasPosition = type(x) == "number" and type(y) == "number" and math.abs(x) < math.huge and math.abs(y) < math.huge
    return {
        x = hasPosition and x or nil,
        y = hasPosition and y or nil,
        scale = type(scale) == "number" and scale >= 0.75 and scale <= 1.5 and scale or nil,
    }
end

local function copyLayout(source, defaultPalette)
    local size = source.minimapSize
    if type(size) ~= "number" or size ~= size then size = 200 end
    local placements = {}
    if type(source.placements) == "table" then
        for id, placement in pairs(source.placements) do
            if type(id) == "string" and type(placement) == "table" then
                placements[id] = copyPlacement(placement)
            end
        end
    end
    if not placements.batchCraft and (source.batchCraftX or source.batchCraftY or source.batchCraftScale) then
        placements.batchCraft = copyPlacement({ x = source.batchCraftX, y = source.batchCraftY, scale = source.batchCraftScale })
    end
    return {
        -- false is an explicit "Off"; true was saved by the earlier checkbox.
        layout = source.layout ~= false and "standard",
        minimapSize = math.max(120, math.min(360, size)),
        barSlots = { unpack(validSlots(source.barSlots) and source.barSlots or defaultSlots, 1, #defaultSlots) },
        palette = copyPalette(type(source.palette) == "table" and source.palette or defaultPalette or themes[1]),
        placements = placements,
    }
end

function addon.GetElementPlacement(id)
    local placements = layoutProfile.placements
    if not placements[id] then placements[id] = {} end
    return placements[id]
end

local function updateActivePalette()
    if SlateUICharacterDB.matchProfileTheme then
        colorProfile = layoutProfile.palette
    else
        if not SlateUICharacterDB.palette then SlateUICharacterDB.palette = copyPalette(layoutProfile.palette) end
        colorProfile = SlateUICharacterDB.palette
    end
end

local function initializeProfiles()
    SlateUICharacterDB = type(SlateUICharacterDB) == "table" and SlateUICharacterDB or {}
    local legacy = type(SlateUIDB.colorProfiles) == "table" and SlateUIDB.colorProfiles or {}
    if type(SlateUIDB.customThemes) ~= "table" then
        SlateUIDB.customThemes = {}
        for name, palette in pairs(legacy) do
            if type(name) == "string" and name ~= "Default" and type(palette) == "table" then
                SlateUIDB.customThemes[name] = copyPalette(palette)
            end
        end
    end
    local defaultPalette = type(legacy.Default) == "table" and legacy.Default or SlateUIDB
    local profiles = SlateUIDB.layoutProfiles
    if type(profiles) ~= "table" then profiles = {} end
    for name, profile in pairs(profiles) do
        if type(name) == "string" and name ~= "" and type(profile) == "table" then
            profiles[name] = copyLayout(profile, defaultPalette)
        else
            profiles[name] = nil
        end
    end
    if not profiles.Default then profiles.Default = copyLayout(SlateUIDB, defaultPalette) end
    SlateUIDB.layoutProfiles = profiles
    local name = SlateUICharacterDB.layout
    if type(name) ~= "string" or not profiles[name] then name = "Default" end
    SlateUICharacterDB.layout = name
    layoutProfile = profiles[name]
    local legacyName = SlateUICharacterDB.color
    if SlateUICharacterDB.matchProfileTheme == nil then
        local override = legacyName ~= "Default" and legacy[legacyName]
        SlateUICharacterDB.matchProfileTheme = type(override) ~= "table"
        if type(override) == "table" then
            SlateUICharacterDB.palette = copyPalette(override)
            SlateUICharacterDB.palette.theme = customPrefix .. legacyName
        end
    end
    -- Other characters still need the old account palettes until they next log in.
    SlateUICharacterDB.color = nil
    local personal = SlateUICharacterDB.palette
    SlateUICharacterDB.palette = type(personal) == "table" and copyPalette(personal) or nil
    updateActivePalette()
    SlateUIDB.layout, SlateUIDB.minimapSize, SlateUIDB.barSlots = nil, nil, nil
    SlateUIDB.theme, SlateUIDB.background, SlateUIDB.border, SlateUIDB.accent = nil, nil, nil, nil
end

local function sideBars(firstSlot)
    local bars = {}
    for slot = firstSlot, firstSlot + 3 do
        local value = layoutProfile.barSlots[slot]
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

-- Top of the minimap stack (map, icon bar and title bar) in UIParent units.
local function mapStackTop()
    local header = SlateUIMinimapHeader
    local top = header and header:GetTop()
    if top then return top * header:GetEffectiveScale() / UIParent:GetEffectiveScale() end
    return Minimap:GetHeight() + 4
end

-- The raised center joins the full-width panel without overlapping its translucent fill.
local function updateBarPanel()
    if not barPanel or not addon.IsLayoutEnabled() then return end
    local height = 0
    for _, bars in ipairs(panelSides) do
        local top = 0
        for i, bar in ipairs(bars) do
            top = top + (i > 1 and 4 or 0) + bar:GetHeight()
            if bar:IsShown() then
                height = math.max(height, top * panelScale)
            end
        end
    end
    local panelHeight = height > 0 and height + 10 or 0
    if panelHeight == 0 then
        barPanel:Hide()
    else
        barPanel:SetHeight(panelHeight)
        barPanel:Show()
    end
    if mapStackTop() + 4 > panelHeight then
        mapPanel:ClearAllPoints()
        mapPanel:SetPoint("TOPLEFT", SlateUIMinimapHeader or Minimap, "TOPLEFT", -4, 4)
        mapPanel:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 4, panelHeight - 4)
        mapPanel:Show()
    else
        mapPanel:Hide()
    end
end

addon.UpdatePanel = updateBarPanel

local function arrangeBars()
    local left, right = sideBars(1), sideBars(5)
    local barWidth = 454
    for _, bars in ipairs({ left, right }) do
        for _, bar in ipairs(bars) do
            if bar ~= StanceBar and bar ~= PetActionBar then barWidth = math.max(barWidth, bar:GetWidth()) end
            if not watchedBars[bar] and bar.HookScript then
                watchedBars[bar] = true
                -- The pet and stance bars come and go without a layout pass.
                bar:HookScript("OnShow", updateBarPanel)
                bar:HookScript("OnHide", updateBarPanel)
            end
        end
    end

    local mapSpace = Minimap:GetWidth() + 48
    local scale = math.min(1, math.max(1, (UIParent:GetWidth() - mapSpace) / 2) / barWidth)
    stackBars(left, "LEFT", scale)
    stackBars(right, "RIGHT", scale)

    if not barPanel then
        barPanel = CreateFrame("Frame", nil, UIParent)
        barPanel:SetFrameStrata("BACKGROUND")
        barPanel:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT")
        barPanel:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT")
        addSurface(barPanel, nil, "middle", 0.92).ring:Hide()
        mapPanel = CreateFrame("Frame", nil, UIParent)
        mapPanel:SetFrameStrata("BACKGROUND")
        addSurface(mapPanel, nil, "top", 0.92).ring:Hide()
    end
    panelSides, panelScale = { left, right }, scale
    updateBarPanel()
end

local function restackBars()
    if not addon.IsLayoutEnabled() or not Minimap or not MainActionBar then return end
    if InCombatLockdown() then
        pendingLayout = true
        return
    end
    arrangeBars()
end

local function applyLayout()
    if InCombatLockdown() then
        if not pendingLayout then
            addon.Print("Layout will apply after combat.")
        end
        pendingLayout = true
        return
    end
    pendingLayout = false
    if not Minimap or not MinimapCluster or not MainActionBar then
        addon.PrintError("The Forever minimap or action bars are unavailable; layout was not applied.")
        return
    end
    local screenWidth = UIParent:GetWidth()
    local mapSize = math.min(layoutProfile.minimapSize, math.max(1, (screenWidth - 48) / 2),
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
        if hooksecurefunc and MinimapCluster.UpdateMinimapConfig then
            hooksecurefunc(MinimapCluster, "UpdateMinimapConfig", squareMinimap)
        end
    end
    addon.MinimapHeader.Apply()
    _G.GetMinimapShape = function() return "SQUARE" end
    squareMinimap()

    for _, value in ipairs(layoutProfile.barSlots) do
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

local function applyLayoutMode()
    if addon.IsLayoutEnabled() then
        applyLayout()
    else
        if barPanel then barPanel:Hide() end
        if mapPanel then mapPanel:Hide() end
        pendingLayout = false
        addon.Print("Layout turned off. /reload to return the frames to Blizzard's positions.")
    end
    addon.EditMode.Refresh()
end

local function sortedKeys(entries)
    local names = {}
    for name in pairs(entries) do names[#names + 1] = name end
    table.sort(names)
    return names
end

local function promptName(label, entries, save)
    local dialog = StaticPopup_Show("GENERIC_INPUT_BOX", nil, nil, {
        text = "Name the new " .. label .. ":",
        maxLetters = 32,
        callback = function(text)
            local name = text:match("^%s*(.-)%s*$")
            if name == "" or name:find("[%c|]") then
                addon.PrintError("Enter a name without control characters or vertical bars.")
                return
            end
            local folded = name:lower()
            for existing in pairs(entries) do
                if existing:lower() == folded then
                    addon.PrintError("A " .. label .. " with that name already exists.")
                    return
                end
            end
            save(name)
        end,
    })
    if not dialog then addon.PrintError("Couldn't open the name dialog.") end
end

-- A checkbox for an account-wide SlateUIDB flag that defaults to on; onChange runs after the value is saved.
function addon.CreateCheckbox(category, variable, key, label, tooltip, onChange)
    local setting = Settings.RegisterProxySetting(category, variable, Settings.VarType.Boolean, label, true,
        function() return SlateUIDB[key] end, function(value)
            SlateUIDB[key] = value
            if onChange then onChange(value) end
        end)
    Settings.CreateCheckbox(category, setting, tooltip)
    return setting
end

-- A slider whose value label is drawn by formatLabel(value).
function addon.CreateSlider(category, setting, minimum, maximum, step, formatLabel, tooltip)
    local options = Settings.CreateSliderOptions(minimum, maximum, step)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatLabel)
    return Settings.CreateSlider(category, setting, options, tooltip)
end

local function registerProfileControls(category, categoryLayout, apply)
    local profiles = SlateUIDB.layoutProfiles
    local setting = Settings.RegisterProxySetting(category, "SLATEUI_LAYOUT_PROFILE",
        Settings.VarType.String, "Layout profile", "Default", function() return SlateUICharacterDB.layout end, function(name)
            local profile = profiles[name]
            if not profile then
                addon.PrintError("This profile no longer exists.")
                return
            end
            SlateUICharacterDB.layout = name
            apply(profile)
        end)
    local tooltip = "Selected for this character. Edits also affect characters using the same profile."
        .. " If a bar isn't assigned in the new profile, /reload to return it to its Blizzard position."
    Settings.CreateDropdown(category, setting, function()
        local choices = Settings.CreateControlTextContainer()
        for _, name in ipairs(sortedKeys(profiles)) do choices:Add(name, name) end
        return choices:GetData()
    end, tooltip)

    local function createProfile()
        promptName("layout profile", profiles, function(name)
            profiles[name] = copyLayout(layoutProfile)
            setting:SetValue(name)
        end)
    end
    categoryLayout:AddInitializer(CreateSettingsButtonInitializer("New layout profile", "Copy current",
        createProfile, "Create and select a named copy of this layout profile, including its palette.", true))
end

local function createSettings()
    local category, categoryLayout = Settings.RegisterVerticalLayoutCategory("SlateUI")
    local colorSettings, slotSettings = {}, {}
    local sizeSetting, themeSetting
    local function section(name)
        categoryLayout:AddInitializer(CreateSettingsListSectionHeaderInitializer(name))
    end
    local function refreshColors()
        paint()
        themeSetting:NotifyUpdate()
        for _, setting in ipairs(colorSettings) do setting:NotifyUpdate() end
    end

    section("Profiles")
    registerProfileControls(category, categoryLayout, function(profile)
        layoutProfile = profile
        updateActivePalette()
        applyLayoutMode()
        layoutSetting:NotifyUpdate()
        sizeSetting:NotifyUpdate()
        for _, setting in ipairs(slotSettings) do setting:NotifyUpdate() end
        refreshColors()
    end)

    section("Layout")
    layoutSetting = Settings.RegisterProxySetting(category, "SLATEUI_LAYOUT", Settings.VarType.String,
        "Layout", "standard", function() return layoutProfile.layout or "off" end, function(value)
            layoutProfile.layout = value ~= "off" and value
            applyLayoutMode()
        end)
    local layoutControl = Settings.CreateDropdown(category, layoutSetting, function()
        local choices = Settings.CreateControlTextContainer()
        choices:Add("standard", "Standard")
        choices:Add("off", "Off")
        return choices:GetData()
    end, "Standard puts a square minimap at the bottom center with the action, stance and pet bars beside it. "
        .. "Off leaves them to Blizzard's Edit Mode.")

    sizeSetting = Settings.RegisterProxySetting(category, "SLATEUI_MINIMAP_SIZE", Settings.VarType.Number,
        "Minimap size", 200, function() return layoutProfile.minimapSize end, function(value)
            layoutProfile.minimapSize = value
            if addon.IsLayoutEnabled() then applyLayout() end
        end)
    addon.CreateSlider(category, sizeSetting, 120, 360, 10, function(value)
        return string.format("%d", math.floor(value + 0.5))
    end, "Size in UI units. Changes made in combat apply afterwards."):SetParentInitializer(layoutControl, addon.IsLayoutEnabled)

    section("Colors")
    local matchSetting = Settings.RegisterProxySetting(category, "SLATEUI_MATCH_PROFILE_THEME", Settings.VarType.Boolean,
        "Match profile theme", true, function() return SlateUICharacterDB.matchProfileTheme end, function(value)
            SlateUICharacterDB.matchProfileTheme = value
            updateActivePalette()
            refreshColors()
        end)
    Settings.CreateCheckbox(category, matchSetting,
        "Use and edit the layout profile's colors. Turn off to use and edit colors just for this character.")
    themeSetting = Settings.RegisterProxySetting(category, "SLATEUI_THEME", Settings.VarType.String,
        "Theme", "1", selectedTheme, function(value)
            local theme = getTheme(value)
            if not theme then
                addon.PrintError("This color theme is unavailable.")
                return
            end
            setTheme(value, theme)
            paint()
            for _, setting in ipairs(colorSettings) do setting:NotifyUpdate() end
        end)
    local themeControl = Settings.CreateDropdown(category, themeSetting, function()
        local choices = Settings.CreateControlTextContainer()
        if selectedTheme() == "modified" then choices:Add("modified", "Unsaved colors") end
        for i, theme in ipairs(themes) do choices:Add(tostring(i), theme.name) end
        for _, id in ipairs(sortedKeys(classThemes)) do choices:Add(id, classThemes[id].name) end
        for _, name in ipairs(sortedKeys(SlateUIDB.customThemes)) do choices:Add(customPrefix .. name, name .. " (Custom)") end
        return choices:GetData()
    end, "Selecting a theme replaces the current colors with that theme.")
    themeControl.reinitializeOnValueChanged = true

    for _, entry in ipairs({ { "background", "Background color" }, { "border", "Border color" }, { "accent", "Accent color" } }) do
        local key, label = entry[1], entry[2]
        local setting = Settings.RegisterProxySetting(category, "SLATEUI_" .. key:upper(), Settings.VarType.String,
            label, colorHex(themes[1][key]), function() return colorHex(colorProfile[key]) end, function(value)
                local r, g, b = CreateColorFromHexString(value):GetRGB()
                colorProfile[key] = { r, g, b }
                paint()
                themeSetting:NotifyUpdate()
            end)
        colorSettings[#colorSettings + 1] = setting
        Settings.CreateColorSwatch(category, setting)
    end
    categoryLayout:AddInitializer(CreateSettingsButtonInitializer("Custom theme", "Save current colors", function()
        promptName("color theme", SlateUIDB.customThemes, function(name)
            SlateUIDB.customThemes[name] = copyPalette(colorProfile)
            themeSetting:SetValue(customPrefix .. name)
        end)
    end, "Save these colors as an account-wide theme that any character or profile can select.", true))
    categoryLayout:AddInitializer(CreateSettingsButtonInitializer("Saved theme", "Delete selected theme", function()
        local id = selectedTheme()
        if id:sub(1, #customPrefix) ~= customPrefix then
            addon.PrintError("Select a saved custom theme before deleting it.")
            return
        end
        local name = id:sub(#customPrefix + 1)
        local dialog = StaticPopup_Show("GENERIC_CONFIRMATION", nil, nil, {
            text = "Delete the custom theme \"%s\"? Current colors will stay the same.",
            text_arg1 = name,
            callback = function()
                SlateUIDB.customThemes[name] = nil
                themeSetting:NotifyUpdate()
            end,
        })
        if not dialog then addon.PrintError("Couldn't open the theme deletion dialog.") end
    end, "Remove the selected custom theme from the list without changing colors already applied.", true))
    section("Text")
    addon.Fonts.RegisterSettings(category)

    section("Action bar rows")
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
            function() return layoutProfile.barSlots[slot] end, function(value)
                local slots = layoutProfile.barSlots
                local previous = slots[slot]
                -- A bar can only be in one row, so picking one that is already placed swaps the two.
                for other = 1, #defaultSlots do
                    if other ~= slot and value ~= emptySlot and slots[other] == value then
                        slots[other] = previous
                        slotSettings[other]:NotifyUpdate()
                    end
                end
                slots[slot] = value
                if addon.IsLayoutEnabled() then applyLayout() end
            end)
        Settings.CreateDropdown(category, slotSettings[slot], barChoices,
            "Bar shown in this row beside the minimap. A bar removed from every row stays put until you /reload.")
            :SetParentInitializer(layoutControl, addon.IsLayoutEnabled)
    end

    section("Minimap buttons and title bar")
    addon.ButtonDrawer.RegisterSettings(category)
    addon.LayerSwap.RegisterSettings(category)

    section("Automations")
    addon.Gossip.RegisterSettings(category)
    addon.Junk.RegisterSettings(category)

    Settings.RegisterAddOnCategory(category)
    return category
end

SLASH_SLATEUI1 = "/slate"
SlashCmdList.SLATEUI = function(message)
    message = message:lower():match("^%s*(.-)%s*$")
    if message == "layout" then
        if addon.IsLayoutEnabled() then applyLayout() else layoutSetting:SetValue("standard") end
    elseif message == "" then
        Settings.OpenToCategory(settingsCategory:GetID())
    else
        addon.Print("Use /slate for settings or /slate layout to arrange frames.")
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
        initializeProfiles()
        addon.ButtonDrawer.Initialize()
        addon.Gossip.Initialize()
        addon.Junk.Initialize()
        addon.LayerSwap.Initialize()
        addon.Fonts.Initialize()
        addon.InitializeBatchCraft()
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
        if addon.IsLayoutEnabled() then applyLayout() end
    elseif SlateUIDB and settingsCategory and (event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED") then
        if addon.IsLayoutEnabled() then applyLayout() end
    elseif SlateUIDB and settingsCategory and event == "UPDATE_SHAPESHIFT_FORMS" then
        restackBars()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if settingsCategory then skinFrames() end
        if pendingLayout then applyLayout() end
    end
end)
