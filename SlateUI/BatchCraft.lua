local _, addon = ...

local batch, indicator, text

local function stop()
    batch = nil
    if indicator then indicator:Hide() end
end

local function formatTime(seconds)
    local rounded = math.ceil(seconds)
    return string.format("%d:%02d", math.floor(rounded / 60), rounded % 60)
end

local function update()
    local now = GetTime()
    local remaining = (batch.count - batch.completed) * batch.duration
    if batch.ends then
        remaining = remaining - batch.duration + math.max(0, batch.ends - now)
    end
    text:SetFormattedText("Crafting %d/%d   %s left / ~%s total", batch.completed + 1, batch.count,
        formatTime(remaining), formatTime(now - batch.started + remaining))
end

local function show()
    if not indicator then
        indicator = CreateFrame("Frame", nil, UIParent)
        indicator:SetSize(250, 24)
        indicator:SetFrameStrata("MEDIUM")
        addon.Surface(indicator, 0.97)
        text = indicator:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("CENTER")
        indicator:SetScript("OnUpdate", update)
        addon.Paint()
    end
    local header = addon.IsLayoutEnabled() and SlateUIMinimapHeader
    indicator:ClearAllPoints()
    if header then
        indicator:SetPoint("BOTTOM", header, "TOP", 0, 10)
    else
        indicator:SetPoint("CENTER", UIParent, "CENTER", 0, -160)
    end
    update()
    indicator:Show()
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
