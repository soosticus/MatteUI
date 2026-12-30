local _, addon = ...

local drawer = {}
addon.ButtonDrawer = drawer

local records = {}
local byButton = {}
local freeSlots = {}
local fadeHooked, clickHooked = {}, {}
local panel, toggle, pageLabel, previousButton, nextButton, arrangeButton, ticker
local bar, barSurface, barDivider
local page = 1
local deferred = false
local arranging, dragging = false, nil
-- Usage counts as of the last time the mouse was elsewhere, so icons don't move under the cursor.
local ranked = {}
local perPage = 18
local columns = 6
local unpackValues = unpack or table.unpack
local iconSize = 26
local defaultDelay, minDelay, maxDelay = 2, 0.5, 10
local barHeight, barPitch = 26, 24

local function savePoints(button)
    local points = {}
    for i = 1, button:GetNumPoints() do
        points[i] = { button:GetPoint(i) }
    end
    return points
end

local function restorePoints(region, points)
    region:ClearAllPoints()
    for _, point in ipairs(points) do
        region:SetPoint(unpackValues(point, 1, 5))
    end
end

local function styleLauncher(record)
    if not record.icon then return end
    for _, decoration in ipairs(record.decorations) do
        local alpha = decoration.region:GetAlpha()
        if alpha ~= 0 then
            decoration.alpha = alpha
            decoration.region:SetAlpha(0)
        end
    end
    local icon = record.icon.region
    local point, relative, relativePoint, x, y = icon:GetPoint(1)
    local sizeChanged = icon:GetWidth() ~= iconSize or icon:GetHeight() ~= iconSize
    local pointChanged = icon:GetNumPoints() ~= 1 or point ~= "CENTER" or relative ~= record.button
        or relativePoint ~= "CENTER" or x ~= 0 or y ~= 0
    if record.icon.styled then
        if sizeChanged then
            record.icon.width, record.icon.height = icon:GetWidth(), icon:GetHeight()
        end
        if pointChanged then record.icon.points = savePoints(icon) end
    end
    if sizeChanged then icon:SetSize(iconSize, iconSize) end
    if pointChanged then
        icon:ClearAllPoints()
        icon:SetPoint("CENTER", record.button, "CENTER", 0, 0)
    end
    record.icon.styled = true
end

local function rememberExternalPosition(record)
    local button = record.button
    local _, relative = button:GetPoint(1)
    if button:GetNumPoints() > 0 and relative ~= record.slot then
        record.points = savePoints(button)
    end
end

local function positionButton(record)
    local button = record.button
    local point, relative, relativePoint, x, y = button:GetPoint(1)
    if point ~= "CENTER" or relative ~= record.slot or relativePoint ~= "CENTER" or x ~= 0 or y ~= 0 then
        rememberExternalPosition(record)
        button:ClearAllPoints()
        button:SetPoint("CENTER", record.slot, "CENTER", 0, 0)
    end
end

local function restoreButton(record)
    local button = record.button
    rememberExternalPosition(record)
    button:SetParent(record.parent)
    button:SetScale(record.scale)
    button:SetFrameStrata(record.strata)
    button:SetFrameLevel(record.level)
    if record.forcedAlpha then button:SetAlpha(record.alpha) end
    restorePoints(button, record.points)
    if record.icon then
        local icon = record.icon.region
        icon:SetSize(record.icon.width, record.icon.height)
        restorePoints(icon, record.icon.points)
        for _, decoration in ipairs(record.decorations) do
            decoration.region:SetAlpha(decoration.alpha)
        end
    end
    record.slot:Hide()
end

local function isMinimapParent(parent)
    return parent == Minimap or parent == MinimapBackdrop
        or (MinimapCluster and parent == MinimapCluster.MinimapContainer)
end

local function isLauncher(button)
    if not button or byButton[button] or not button.GetName or not button.GetObjectType then return false end
    if not button:IsObjectType("Button") or not isMinimapParent(button:GetParent()) then return false end
    if button.IsProtected and button:IsProtected() then return false end
    local name = button:GetName()
    if not name or button == toggle or name == "ExpansionLandingPageMinimapButton" then return false end
    local lower = name:lower()
    return name:match("^LibDBIcon10_") ~= nil
        or lower:match("minimapbutton$") ~= nil
        or lower:match("%-minimap$") ~= nil
end

local function collect(button)
    if not isLauncher(button) then return end
    local slot = table.remove(freeSlots)
    if not slot then
        slot = CreateFrame("Frame", nil, panel)
        slot:SetClipsChildren(true)
    end
    local record = {
        button = button,
        slot = slot,
        name = button:GetName(),
        parent = button:GetParent(),
        points = savePoints(button),
        scale = button:GetScale(),
        strata = button:GetFrameStrata(),
        level = button:GetFrameLevel(),
        alpha = button:GetAlpha(),
    }
    records[#records + 1] = record
    byButton[button] = record
    if record.name:match("^LibDBIcon10_") and button.icon
        and button.icon.IsObjectType and button.icon:IsObjectType("Texture") then
        record.icon = {
            region = button.icon, width = button.icon:GetWidth(), height = button.icon:GetHeight(),
            points = savePoints(button.icon),
        }
        record.decorations = {}
        for _, region in pairs({ border = button.border, background = button.background }) do
            if region.GetAlpha and region.SetAlpha then
                record.decorations[#record.decorations + 1] = { region = region, alpha = region:GetAlpha() }
            end
        end
        styleLauncher(record)
    end
    if not clickHooked[button] and button.HookScript then
        clickHooked[button] = true
        -- OnMouseUp sees every mouse button, including ones the addon never registered for OnClick.
        button:HookScript("OnMouseUp", function()
            if byButton[button] and SlateUIDB.collectButtons and button:IsMouseOver() then
                local name = byButton[button].name
                SlateUIDB.iconUsage[name] = (SlateUIDB.iconUsage[name] or 0) + 1
            end
        end)
    end
    button:SetParent(slot)
    button:ClearAllPoints()
    button:SetPoint("CENTER", slot, "CENTER", 0, 0)
end

local function keepVisible(record)
    local button = record.button
    if not button.showOnMouseover then return end
    record.forcedAlpha = true
    local fade = button.fadeOut
    if fade and fade.HookScript and not fadeHooked[button] then
        fadeHooked[button] = true
        fade:HookScript("OnPlay", function(animation)
            if byButton[button] and SlateUIDB.collectButtons and button.showOnMouseover and not InCombatLockdown() then
                animation:Stop()
                button:SetAlpha(1)
            end
        end)
    end
    if fade and fade.Stop then fade:Stop() end
    button:SetAlpha(1)
end

local function displayName(name)
    return (name:gsub("^LibDBIcon10_", ""))
end

local function favoriteIndex(name)
    for index, favorite in ipairs(SlateUIDB.favorites) do
        if favorite == name then return index end
    end
end

local function comesBefore(a, b)
    local favoriteA, favoriteB = favoriteIndex(a.name), favoriteIndex(b.name)
    if favoriteA or favoriteB then
        if favoriteA and favoriteB then return favoriteA < favoriteB end
        return favoriteA ~= nil
    end
    local usesA, usesB = ranked[a.name] or 0, ranked[b.name] or 0
    if usesA ~= usesB then return usesA > usesB end
    local nameA, nameB = displayName(a.name):lower(), displayName(b.name):lower()
    if nameA ~= nameB then return nameA < nameB end
    return a.name < b.name
end

local function placeSlot(record, container, size, point, x, y)
    local slot, button = record.slot, record.button
    if record.container ~= container then
        record.container = container
        local level = container:GetFrameLevel() + 1
        slot:SetParent(container)
        slot:SetSize(size, size)
        slot:SetFrameStrata(container:GetFrameStrata())
        slot:SetFrameLevel(level)
        local target = container == bar and 26 or 28
        button:SetScale(target / math.max(1, button:GetWidth(), button:GetHeight()))
        button:SetFrameStrata(container:GetFrameStrata())
        button:SetFrameLevel(level + 1)
        if slot.overlay then
            slot.overlay:SetFrameStrata(container:GetFrameStrata())
            slot.overlay:SetFrameLevel(level + 10)
        end
    end
    local oldPoint, relative, relativePoint, oldX, oldY = slot:GetPoint(1)
    if oldPoint ~= point or relative ~= container or relativePoint ~= point or oldX ~= x or oldY ~= y then
        slot:ClearAllPoints()
        slot:SetPoint(point, container, point, x, y)
    end
    if not slot:IsShown() then slot:Show() end
end

local redraw

local function toggleFavorite(name)
    local index = favoriteIndex(name)
    if index then
        table.remove(SlateUIDB.favorites, index)
    else
        table.insert(SlateUIDB.favorites, name)
    end
    redraw()
end

local function moveFavorite(name, target)
    if name == target then return end
    local from, to = favoriteIndex(name), favoriteIndex(target)
    if not from and not to then return end
    if from then table.remove(SlateUIDB.favorites, from) end
    -- Dropping onto a non-favorite sends the favorite to the end of the list.
    table.insert(SlateUIDB.favorites, to or #SlateUIDB.favorites + 1, name)
    redraw()
end

local function makeOverlay(slot)
    local overlay = CreateFrame("Button", nil, slot)
    overlay:SetAllPoints(slot)
    overlay:SetFrameStrata(slot:GetFrameStrata())
    overlay:SetFrameLevel(slot:GetFrameLevel() + 10)
    overlay.outline = addon.Border(overlay, "accent")
    overlay:RegisterForDrag("LeftButton")
    overlay:SetScript("OnClick", function() toggleFavorite(slot.record.name) end)
    overlay:SetScript("OnDragStart", function() dragging = slot.record.name end)
    overlay:SetScript("OnDragStop", function()
        local name = dragging
        dragging = nil
        if not name then return end
        for _, record in ipairs(records) do
            if record.slot:IsShown() and record.slot:IsMouseOver() then
                moveFavorite(name, record.name)
                return
            end
        end
    end)
    overlay:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(displayName(slot.record.name))
        GameTooltip:AddLine(favoriteIndex(slot.record.name) and "Click to unfavorite" or "Click to favorite", 1, 1, 1)
        GameTooltip:AddLine("Drag to reorder favorites", 1, 1, 1)
        GameTooltip:Show()
    end)
    overlay:SetScript("OnLeave", function() GameTooltip:Hide() end)
    slot.overlay = overlay
    return overlay
end

local function updateOverlay(record)
    local slot = record.slot
    slot.record = record
    local overlay = slot.overlay
    if not arranging then
        if overlay then overlay:Hide() end
        return
    end
    overlay = overlay or makeOverlay(slot)
    local favorite = favoriteIndex(record.name) ~= nil
    overlay.outline.ring:SetShown(favorite)
    overlay:Show()
    addon.Paint()
end

local function barCapacity()
    local width = Minimap:GetWidth() * Minimap:GetEffectiveScale() / UIParent:GetEffectiveScale()
    -- The last position belongs to the drawer button.
    return math.max(0, math.floor((width - 2) / barPitch) - 1)
end

function redraw()
    if not panel then return end
    if not (bar:IsMouseOver() or (panel:IsShown() and panel:IsMouseOver())) then
        ranked = {}
        for name, uses in pairs(SlateUIDB.iconUsage) do ranked[name] = uses end
    end
    table.sort(records, comesBefore)
    local visible = {}
    for _, record in ipairs(records) do
        if record.button:IsShown() then
            visible[#visible + 1] = record
        end
    end
    local onBar = math.min(barCapacity(), #visible)
    local overflow = #visible - onBar
    local pageCount = math.max(1, math.ceil(overflow / perPage))
    page = math.max(1, math.min(page, pageCount))
    local displayed = {}
    for index = 1, onBar do
        local record = visible[index]
        displayed[record] = true
        placeSlot(record, bar, barPitch, "LEFT", 1 + (index - 1) * barPitch, 0)
    end
    local first = onBar + (page - 1) * perPage
    for index = first + 1, math.min(first + perPage, #visible) do
        local record = visible[index]
        displayed[record] = true
        local offset = index - first - 1
        placeSlot(record, panel, 32, "TOPLEFT",
            8 + (offset % columns) * 34, -8 - math.floor(offset / columns) * 34)
    end
    for _, record in ipairs(records) do
        if displayed[record] then
            updateOverlay(record)
        elseif record.slot:IsShown() then
            record.slot:Hide()
        end
    end
    if #visible == 0 then
        pageLabel:SetText("No addon buttons")
    elseif overflow == 0 then
        pageLabel:SetText("All on the bar")
    else
        pageLabel:SetText("Page " .. page .. " of " .. pageCount)
    end
    if previousButton:IsShown() ~= (pageCount > 1) then
        previousButton:SetShown(pageCount > 1)
        nextButton:SetShown(pageCount > 1)
    end
    previousButton:SetEnabled(page > 1)
    nextButton:SetEnabled(page < pageCount)
end

local function refresh()
    if not SlateUIDB.collectButtons or not panel then return end
    if InCombatLockdown() then
        deferred = true
        return
    end
    for _, parent in pairs({
        minimap = Minimap,
        backdrop = MinimapBackdrop,
        container = MinimapCluster and MinimapCluster.MinimapContainer,
    }) do
        for _, child in ipairs({ parent:GetChildren() }) do collect(child) end
    end
    if LibStub then
        local library = LibStub("LibDBIcon-1.0", true)
        if library and library.GetButtonList and library.GetMinimapButton then
            for _, name in ipairs(library:GetButtonList()) do
                collect(library:GetMinimapButton(name))
            end
        end
    end
    if not IsMouseButtonDown("LeftButton") then
        for _, record in ipairs(records) do positionButton(record) end
    end
    for _, record in ipairs(records) do
        styleLauncher(record)
        keepVisible(record)
    end
    redraw()
end

local function makePageButton(text, point, x, onClick)
    local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    button:SetSize(50, 20)
    button:SetFrameLevel(panel:GetFrameLevel() + 5)
    button:SetPoint(point, panel, point, x, 7)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

function drawer.GetBar()
    return SlateUIDB.collectButtons and bar or nil
end

-- The bar sits between the map and its title bar, or under the map while Blizzard's header is in place.
function drawer.Anchor()
    if not bar then return end
    local title = SlateUIMinimapHeader
    bar:ClearAllPoints()
    panel:ClearAllPoints()
    if title then
        bar:SetPoint("BOTTOMLEFT", Minimap, "TOPLEFT", 0, 0)
        bar:SetPoint("BOTTOMRIGHT", Minimap, "TOPRIGHT", 0, 0)
        panel:SetPoint("BOTTOMRIGHT", title, "TOPRIGHT", 0, 4)
    else
        bar:SetPoint("TOPLEFT", Minimap, "BOTTOMLEFT", 0, 0)
        bar:SetPoint("TOPRIGHT", Minimap, "BOTTOMRIGHT", 0, 0)
        panel:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -4)
    end
    -- Under the title bar, the panel behind the map is the bar's background.
    addon.ShowSurface(barSurface, not title)
    barDivider:SetShown(title ~= nil)
    addon.Paint()
    redraw()
end

local function setArranging(value)
    arranging, dragging = value, nil
    arrangeButton:SetText(value and "Done" or "Arrange")
    redraw()
end

local function createDrawer()
    bar = CreateFrame("Frame", "SlateUIMinimapButtonBar", UIParent)
    bar:SetHeight(barHeight)
    bar:SetFrameStrata("MEDIUM")
    bar:SetFrameLevel(5)
    bar:EnableMouse(true)
    barSurface = addon.Surface(bar, 0.97, "accent")
    barDivider = addon.CreateBottomDivider(bar)

    panel = CreateFrame("Frame", "SlateUIMinimapDrawer", UIParent)
    panel:SetSize(220, 170)
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(50)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    addon.Surface(panel, 0.97)

    toggle = CreateFrame("Button", "SlateUIMinimapDrawerToggle", bar)
    toggle:SetSize(barPitch, barPitch)
    toggle:SetPoint("RIGHT", bar, "RIGHT", -1, 0)
    toggle:SetFrameLevel(8)
    addon.Surface(toggle, 1)
    local label = toggle:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("CENTER")
    label:SetText("...")
    local away = 0
    local function open()
        away = 0
        panel:Show()
    end
    toggle:SetScript("OnEnter", open)
    toggle:SetScript("OnClick", open)
    -- Polled rather than using OnLeave, which also fires when moving onto a button inside the drawer.
    panel:SetScript("OnUpdate", function(self, elapsed)
        if self:IsMouseOver() or toggle:IsMouseOver() or (arranging and (dragging or bar:IsMouseOver())) then
            away = 0
        else
            away = away + elapsed
            if away >= SlateUIDB.drawerDelay then self:Hide() end
        end
    end)

    panel:Hide()
    panel:SetScript("OnHide", function()
        if arranging then setArranging(false) end
    end)
    previousButton = makePageButton("Prev", "BOTTOMLEFT", 8, function()
        page = page - 1
        redraw()
    end)
    nextButton = makePageButton("Next", "BOTTOMRIGHT", -8, function()
        page = page + 1
        redraw()
    end)
    previousButton:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 8, 31)
    nextButton:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -8, 31)
    arrangeButton = makePageButton("Arrange", "BOTTOM", 0, function() setArranging(not arranging) end)
    arrangeButton:SetSize(80, 20)
    pageLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageLabel:SetPoint("BOTTOM", panel, "BOTTOM", 0, 36)
    addon.Paint()
end

local function anchorAll()
    drawer.Anchor()
    if addon.MinimapHeader then addon.MinimapHeader.Anchor() end
end

local function applyEnabled()
    if InCombatLockdown() then
        deferred = true
        print("|cff80c9a0SlateUI:|r Minimap button changes will apply after combat.")
        return
    end
    deferred = false
    if SlateUIDB.collectButtons then
        if not Minimap then
            print("|cffff8080SlateUI:|r Minimap is unavailable; addon buttons cannot be collected.")
            return
        end
        if not panel then createDrawer() end
        bar:Show()
        anchorAll()
        refresh()
        if not ticker then ticker = C_Timer.NewTicker(2, refresh) end
    else
        if ticker then ticker:Cancel(); ticker = nil end
        if panel then
            if arranging then setArranging(false) end
            panel:Hide()
            bar:Hide()
            anchorAll()
        end
        for _, record in ipairs(records) do
            restoreButton(record)
            freeSlots[#freeSlots + 1] = record.slot
        end
        records, byButton = {}, {}
        page = 1
    end
end

function drawer.SetEnabled(value)
    SlateUIDB.collectButtons = value
    applyEnabled()
end

function drawer.RegisterSettings(category)
    local setting = Settings.RegisterProxySetting(category, "SLATEUI_COLLECT_BUTTONS", Settings.VarType.Boolean,
        "Collect minimap buttons", true, function() return SlateUIDB.collectButtons end, drawer.SetEnabled)
    Settings.CreateCheckbox(category, setting,
        "Collect addon launcher buttons in a drawer on the minimap. Disable to return them to their original positions.")

    local delaySetting = Settings.RegisterProxySetting(category, "SLATEUI_DRAWER_DELAY", Settings.VarType.Number,
        "Button drawer close delay", defaultDelay, function() return SlateUIDB.drawerDelay end,
        function(value) SlateUIDB.drawerDelay = value end)
    local options = Settings.CreateSliderOptions(minDelay, maxDelay, 0.5)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%.1f s", value)
    end)
    Settings.CreateSlider(category, delaySetting, options,
        "Seconds the minimap button drawer stays open after the mouse leaves it.")
end

function drawer.Initialize()
    if SlateUIDB.collectButtons == nil then SlateUIDB.collectButtons = true end
    if type(SlateUIDB.favorites) ~= "table" then SlateUIDB.favorites = {} end
    if type(SlateUIDB.iconUsage) ~= "table" then SlateUIDB.iconUsage = {} end
    local delay = SlateUIDB.drawerDelay
    if type(delay) ~= "number" or delay ~= delay then delay = defaultDelay end
    SlateUIDB.drawerDelay = math.max(minDelay, math.min(maxDelay, delay))
    local events = CreateFrame("Frame")
    events:RegisterEvent("ADDON_LOADED")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" and deferred then
            applyEnabled()
        elseif event == "ADDON_LOADED" or event == "PLAYER_ENTERING_WORLD" then
            if SlateUIDB.collectButtons then C_Timer.After(0, refresh) end
        end
    end)
    applyEnabled()
end
