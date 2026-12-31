local _, addon = ...

local flight = {}
addon.Flight = flight

local control, indicator, progress, text, timerText
local nodes, origin, trip = {}, nil, nil
local hooksInstalled = false
local tooltipHookInstalled = false
local lastUpdate = 0

local function formatTime(seconds)
    local rounded = math.ceil(math.max(0, seconds))
    return string.format("%d:%02d", math.floor(rounded / 60), rounded % 60)
end

local function estimate(from, destination, faction, fromID, destinationID)
    local routes = MatteUIDB.flightTimes
    local byFaction = type(routes) == "table" and routes[faction]
    local byOrigin = type(byFaction) == "table" and byFaction[from]
    local seconds = type(byOrigin) == "table" and byOrigin[destination]
    if type(seconds) == "number" and seconds > 0 then return seconds end
    local defaults = addon.FlightTimes[faction]
    return defaults and defaults[fromID] and defaults[fromID][destinationID]
end

local function anchorDefault(frame, scale)
    local header = addon.IsLayoutEnabled() and MatteUIMinimapHeader
    if header then
        frame:SetPoint("BOTTOM", header, "TOP", 0, 40 / scale)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, -130 / scale)
    end
end

local function createIndicator()
    indicator = CreateFrame("Frame", nil, UIParent)
    indicator:SetSize(250, 24)
    indicator:SetFrameStrata("MEDIUM")
    addon.Surface(indicator, 0.97)
    progress = CreateFrame("StatusBar", nil, indicator)
    progress:SetPoint("TOPLEFT", indicator, "TOPLEFT", 4, -2)
    progress:SetPoint("BOTTOMRIGHT", indicator, "BOTTOMRIGHT", -4, 2)
    progress:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    progress:SetMinMaxValues(0, 1)
    timerText = progress:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    timerText:SetPoint("RIGHT", progress, "RIGHT", -4, 0)
    text = progress:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", progress, "LEFT", 4, 0)
    text:SetPoint("RIGHT", timerText, "LEFT", -4, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    return indicator
end

local function show()
    control.GetFrame()
    control.Refresh()
    local r, g, b = addon.GetAccentColor()
    progress:SetStatusBarColor(r, g, b, 0.35)
    if trip and trip.started then
        local elapsed = math.max(0, GetTime() - trip.started)
        text:SetFormattedText("Flight: %s", trip.destination)
        if trip.estimate then
            progress:SetValue(math.min(1, elapsed / trip.estimate))
            timerText:SetFormattedText("%s left", formatTime(trip.estimate - elapsed))
        else
            progress:SetValue(0)
            timerText:SetFormattedText("%s elapsed", formatTime(elapsed))
        end
    else
        progress:SetValue(0.5)
        text:SetText("Flight timer (drag to move)")
        timerText:SetText("")
    end
    indicator:Show()
end

local function stop()
    trip = nil
    if addon.EditMode.IsActive() then show() elseif indicator then indicator:Hide() end
end

local function readMap()
    nodes, origin = {}, nil
    for slot = 1, NumTaxiNodes() do
        local name, kind = TaxiNodeName(slot), TaxiNodeGetType(slot)
        if type(name) == "string" and name ~= "" then
            nodes[slot] = { name = name, kind = kind }
            if kind == "CURRENT" then origin = nodes[slot] end
        end
    end
    local mapID = GetTaxiMapID and GetTaxiMapID()
    if not mapID or not C_TaxiMap or not C_TaxiMap.GetAllTaxiNodes then return end
    local byName = {}
    for _, info in ipairs(C_TaxiMap.GetAllTaxiNodes(mapID) or {}) do
        if type(info.name) == "string" and type(info.nodeID) == "number" then
            if byName[info.name] ~= nil then
                byName[info.name] = false
            else
                byName[info.name] = info.nodeID
            end
        end
    end
    for _, node in pairs(nodes) do node.id = byName[node.name] end
end

local function selected(slot)
    if trip and trip.started then stop(); return end
    trip = nil
    local node = nodes[slot]
    local faction = UnitFactionGroup("player")
    if not origin or not node or node.kind ~= "REACHABLE" or not faction then return end
    trip = {
        origin = origin.name, destination = node.name, faction = faction,
        clicked = GetTime(), estimate = estimate(origin.name, node.name, faction, origin.id, node.id),
    }
end

local function tooltip(button)
    local node = nodes[button:GetID()]
    local faction = UnitFactionGroup("player")
    if not origin or not node or node.kind ~= "REACHABLE" or not faction then return end
    if GameTooltip.IsForbidden and GameTooltip:IsForbidden() then return end
    local seconds = estimate(origin.name, node.name, faction, origin.id, node.id)
    GameTooltip:AddLine(seconds and formatTime(seconds) or "Time unknown", 1, 1, 1)
    GameTooltip:Show()
end

local function installHooks()
    if not hooksInstalled and type(TakeTaxiNode) == "function" then
        hooksecurefunc("TakeTaxiNode", selected)
        hooksInstalled = true
    end
    if not tooltipHookInstalled and type(TaxiNodeOnButtonEnter) == "function" then
        hooksecurefunc("TaxiNodeOnButtonEnter", tooltip)
        tooltipHookInstalled = true
    end
end

local function record(seconds)
    if seconds < 5 or seconds > 3600 then return end
    local routes = MatteUIDB.flightTimes
    if type(routes) ~= "table" then routes = {}; MatteUIDB.flightTimes = routes end
    if type(routes[trip.faction]) ~= "table" then routes[trip.faction] = {} end
    local faction = routes[trip.faction]
    if type(faction[trip.origin]) ~= "table" then faction[trip.origin] = {} end
    faction[trip.origin][trip.destination] = math.floor(seconds + 0.5)
end

local function update()
    if not trip then return end
    local now = GetTime()
    if not trip.started then
        if UnitOnTaxi("player") then
            trip.started = now
            show()
        elseif now - trip.clicked > 5 then
            stop()
        end
    elseif UnitOnTaxi("player") then
        trip.landed = nil
        if now - trip.started > 3660 then stop() else show() end
    else
        trip.landed = trip.landed or now
        if now - trip.landed >= 2 then
            record(trip.landed - trip.started)
            stop()
        end
    end
end

function flight.Initialize()
    if control then return end
    control = addon.EditMode.Register({
        id = "flight", title = "MatteUI Flight Timer", create = createIndicator,
        anchorDefault = anchorDefault,
        onEditModeChanged = function(active)
            if active or (trip and trip.started) then show() elseif indicator then indicator:Hide() end
        end,
    })
    local events = CreateFrame("Frame")
    for _, event in ipairs({ "TAXIMAP_OPENED", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
        "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "CONFIRM_SUMMON" }) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event)
        if event == "TAXIMAP_OPENED" then
            readMap()
            installHooks()
        elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_DEAD" or event == "CONFIRM_SUMMON" then
            stop()
        else
            update()
        end
    end)
    events:SetScript("OnUpdate", function(_, elapsed)
        if not trip then return end
        lastUpdate = lastUpdate + elapsed
        if lastUpdate >= 0.25 then
            lastUpdate = 0
            update()
        end
    end)
end
