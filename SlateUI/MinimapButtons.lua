local _, addon = ...

local drawer = {}
addon.ButtonDrawer = drawer

local records = {}
local byButton = {}
local freeSlots = {}
local fadeHooked = {}
local panel, toggle, pageLabel, previousButton, nextButton, ticker
local page = 1
local deferred = false
local perPage = 18
local columns = 6
local unpackValues = unpack or table.unpack
local iconSize = 26
local defaultDelay, minDelay, maxDelay = 2, 0.5, 10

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
    if not name or button == toggle then return false end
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
        slot:SetSize(32, 32)
        slot:SetClipsChildren(true)
        slot:SetFrameLevel(panel:GetFrameLevel() + 1)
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
    button:SetParent(slot)
    button:SetScale(28 / math.max(1, button:GetWidth(), button:GetHeight()))
    button:SetFrameStrata(panel:GetFrameStrata())
    button:SetFrameLevel(panel:GetFrameLevel() + 2)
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

local function redraw()
    table.sort(records, function(a, b) return a.name:lower() < b.name:lower() end)
    local visible = {}
    for _, record in ipairs(records) do
        if record.button:IsShown() then
            visible[#visible + 1] = record
        end
    end
    local pageCount = math.max(1, math.ceil(#visible / perPage))
    page = math.max(1, math.min(page, pageCount))
    local displayed = {}
    for index = (page - 1) * perPage + 1, math.min(page * perPage, #visible) do
        local record = visible[index]
        displayed[record] = true
        local offset = index - (page - 1) * perPage - 1
        local x, y = 8 + (offset % columns) * 34, -8 - math.floor(offset / columns) * 34
        local point, relative, relativePoint, oldX, oldY = record.slot:GetPoint(1)
        if point ~= "TOPLEFT" or relative ~= panel or relativePoint ~= "TOPLEFT" or oldX ~= x or oldY ~= y then
            record.slot:ClearAllPoints()
            record.slot:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
        end
        if not record.slot:IsShown() then record.slot:Show() end
    end
    for _, record in ipairs(records) do
        if not displayed[record] and record.slot:IsShown() then record.slot:Hide() end
    end
    pageLabel:SetText(#visible == 0 and "No addon buttons" or ("Page " .. page .. " of " .. pageCount))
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
    if Minimap then
        for _, child in ipairs({ Minimap:GetChildren() }) do collect(child) end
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

local function createDrawer()
    panel = CreateFrame("Frame", "SlateUIMinimapDrawer", UIParent)
    panel:SetSize(220, 148)
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(50)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    addon.Surface(panel, 0.97)

    toggle = CreateFrame("Button", "SlateUIMinimapDrawerToggle", UIParent)
    toggle:SetSize(24, 22)
    toggle:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", -4, -4)
    toggle:SetFrameStrata("DIALOG")
    toggle:SetFrameLevel(60)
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
        if self:IsMouseOver() or toggle:IsMouseOver() then
            away = 0
        else
            away = away + elapsed
            if away >= SlateUIDB.drawerDelay then self:Hide() end
        end
    end)

    panel:SetPoint("BOTTOMRIGHT", toggle, "TOPRIGHT", 0, 5)
    panel:Hide()
    previousButton = makePageButton("Prev", "BOTTOMLEFT", 8, function()
        page = page - 1
        redraw()
    end)
    nextButton = makePageButton("Next", "BOTTOMRIGHT", -8, function()
        page = page + 1
        redraw()
    end)
    pageLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageLabel:SetPoint("BOTTOM", panel, "BOTTOM", 0, 12)
    addon.Paint()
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
        toggle:Show()
        refresh()
        if not ticker then ticker = C_Timer.NewTicker(2, refresh) end
    else
        if ticker then ticker:Cancel(); ticker = nil end
        if panel then panel:Hide(); toggle:Hide() end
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
