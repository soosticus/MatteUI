local _, addon = ...

local width, padding = 250, 4
local batch, indicator, progress, text
local ticks, tickCount = {}, nil
local editing, dragging = false, false

local function formatTime(seconds)
    local rounded = math.ceil(seconds)
    return string.format("%d:%02d", math.floor(rounded / 60), rounded % 60)
end

local function update()
    if not batch or not batch.started then return end
    local now = GetTime()
    local remaining = (batch.count - batch.completed) * batch.duration
    local fraction = 0
    if batch.ends then
        local castRemaining = math.max(0, batch.ends - now)
        remaining = remaining - batch.duration + castRemaining
        fraction = math.max(0, 1 - castRemaining / batch.duration)
    end
    progress:SetValue(batch.completed + fraction)
    local r, g, b = addon.GetAccentColor()
    progress:SetStatusBarColor(r, g, b, 0.35)
    text:SetFormattedText("Crafting %d/%d   %s left / ~%s total", batch.completed + 1, batch.count,
        formatTime(remaining), formatTime(now - batch.started + remaining))
end

local function setMilestones(count)
    if tickCount == count then return end
    tickCount = count
    progress:SetMinMaxValues(0, count)
    local index = 0
    -- Thin out the marks on large batches so adjacent marks remain distinct.
    for completed = math.ceil(count / 40), count - 1, math.ceil(count / 40) do
        index = index + 1
        local tick = ticks[index]
        if not tick then
            tick = progress:CreateTexture(nil, "OVERLAY")
            tick:SetColorTexture(1, 1, 1, 0.55)
            tick:SetSize(1, 3)
            ticks[index] = tick
        end
        tick:ClearAllPoints()
        tick:SetPoint("BOTTOM", progress, "BOTTOMLEFT", (width - 2 * padding) * completed / count, 0)
        tick:Show()
    end
    for i = index + 1, #ticks do ticks[i]:Hide() end
end

function addon.RefreshBatchCraftPosition()
    if not indicator or dragging then return end
    local x, y = addon.GetBatchCraftPosition()
    local scale = addon.GetBatchCraftScale()
    local header = addon.IsLayoutEnabled() and SlateUIMinimapHeader
    indicator:ClearAllPoints()
    indicator:SetScale(scale)
    -- Saved offsets are in UIParent units; anchors use the indicator's scaled units.
    if x then
        indicator:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
    elseif header then
        indicator:SetPoint("BOTTOM", header, "TOP", 0, 10 / scale)
    else
        indicator:SetPoint("CENTER", UIParent, "CENTER", 0, -160 / scale)
    end
end

local function currentOffsets()
    local x, y = indicator:GetCenter()
    local parentX, parentY = UIParent:GetCenter()
    local scale = indicator:GetScale()
    return x * scale - parentX, y * scale - parentY
end

local function finishDrag()
    if not dragging then return end
    dragging = false
    indicator:StopMovingOrSizing()
    addon.SetBatchCraftPosition(currentOffsets())
    addon.RefreshBatchCraftPosition()
end

local function openEditMenu()
    local function setPosition(x, y)
        if not editing or dragging then return end
        addon.SetBatchCraftPosition(x, y)
        addon.RefreshBatchCraftPosition()
    end
    MenuUtil.CreateContextMenu(indicator, function(_, root)
        root:CreateTitle("SlateUI Batch Crafting")
        local scaleMenu = root:CreateButton("Scale")
        for _, percent in ipairs({ 75, 85, 100, 115, 125, 150 }) do
            scaleMenu:CreateRadio(percent .. "%", function(scale)
                return addon.GetBatchCraftScale() == scale
            end, function(scale)
                if not editing or dragging then return end
                addon.SetBatchCraftScale(scale)
                addon.RefreshBatchCraftPosition()
            end, percent / 100)
        end
        root:CreateButton("Center horizontally", function()
            local _, y = currentOffsets()
            setPosition(0, y)
        end)
        root:CreateButton("Center vertically", function()
            local x = currentOffsets()
            setPosition(x, 0)
        end)
        root:CreateButton("Center on screen", function() setPosition(0, 0) end)
        root:CreateButton("Reset position", function() setPosition(nil, nil) end)
    end)
end

local function show()
    if not indicator then
        indicator = CreateFrame("Frame", nil, UIParent)
        indicator:SetSize(width, 24)
        indicator:SetMovable(true)
        indicator:SetClampedToScreen(true)
        indicator:RegisterForDrag("LeftButton")
        indicator:SetScript("OnDragStart", function()
            if not editing then return end
            dragging = true
            indicator:StartMoving()
        end)
        indicator:SetScript("OnDragStop", finishDrag)
        indicator:SetScript("OnMouseUp", function(_, button)
            if editing and not dragging and button == "RightButton" then
                openEditMenu()
            end
        end)
        addon.Surface(indicator, 0.97)
        progress = CreateFrame("StatusBar", nil, indicator)
        progress:SetPoint("TOPLEFT", indicator, "TOPLEFT", padding, -2)
        progress:SetPoint("BOTTOMRIGHT", indicator, "BOTTOMRIGHT", -padding, 2)
        progress:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        text = progress:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("CENTER")
        indicator:SetScript("OnUpdate", update)
        addon.Paint()
    end
    indicator:SetFrameStrata(editing and "HIGH" or "MEDIUM")
    indicator:EnableMouse(editing)
    addon.RefreshBatchCraftPosition()
    if batch and batch.started then
        setMilestones(batch.count)
        update()
    else
        setMilestones(5)
        progress:SetValue(2.5)
        local r, g, b = addon.GetAccentColor()
        progress:SetStatusBarColor(r, g, b, 0.35)
        text:SetText("Batch crafting (drag to move)")
    end
    indicator:Show()
end

local function stop()
    batch = nil
    if editing then show() elseif indicator then indicator:Hide() end
end

local function enterEditMode()
    editing = true
    show()
end

local function exitEditMode()
    if not editing then return end
    editing = false
    finishDrag()
    indicator:SetFrameStrata("MEDIUM")
    indicator:EnableMouse(false)
    if not batch or not batch.started then indicator:Hide() end
end

local function recordCast(guid)
    local _, _, _, startMs, endMs, tradeskill = UnitCastingInfo("player")
    if not tradeskill or (issecretvalue and (issecretvalue(startMs) or issecretvalue(endMs)))
        or not startMs or not endMs or endMs <= startMs then return end
    batch.cast = guid
    batch.started = batch.started or startMs / 1000
    batch.ends = endMs / 1000
    batch.duration = (endMs - startMs) / 1000
    show()
end

local function trackRequest(recipe, count)
    if issecretvalue and (issecretvalue(recipe) or issecretvalue(count)) then return end
    stop()
    if type(count) == "number" and count > 1 then
        batch = { recipe = recipe, count = count, completed = 0, requestExpires = GetTime() + 5 }
    end
end

function addon.InitializeBatchCraft()
    hooksecurefunc(C_TradeSkillUI, "CraftRecipe", trackRequest)
    hooksecurefunc(C_TradeSkillUI, "CraftEnchant", trackRequest)
    EventRegistry:RegisterCallback("EditMode.Enter", enterEditMode)
    EventRegistry:RegisterCallback("EditMode.Exit", exitEditMode)

    local events = CreateFrame("Frame")
    events:RegisterEvent("UPDATE_TRADESKILL_CAST_STOPPED")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_SUCCEEDED",
        "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED" }) do
        events:RegisterUnitEvent(event, "player")
    end
    events:SetScript("OnEvent", function(_, event, unit, guid, spellID)
        if not batch then return end
        if event == "PLAYER_ENTERING_WORLD" or (event == "UPDATE_TRADESKILL_CAST_STOPPED" and not unit) then
            stop()
            return
        end
        if unit ~= "player" or (issecretvalue and (issecretvalue(guid) or issecretvalue(spellID)))
            or spellID ~= batch.recipe then return end
        if event == "UNIT_SPELLCAST_START" then
            if not batch.started and GetTime() >= batch.requestExpires then stop() else recordCast(guid) end
        elseif event == "UNIT_SPELLCAST_DELAYED" then
            if guid == batch.cast then recordCast(guid) end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            if guid ~= batch.cast then return end
            batch.completed = batch.completed + 1
            batch.cast, batch.ends = nil, nil
            if batch.completed == batch.count then stop() else update() end
        elseif not batch.cast or guid == batch.cast then
            stop()
        end
    end)
end
