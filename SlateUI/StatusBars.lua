local _, addon = ...

local StatusBars = {}
addon.StatusBars = StatusBars

local flat = "Interface\\Buttons\\WHITE8X8"
local petLineHeight = 3
local renownColor = { 0.31, 0.55, 0.85 }
local questColor = { 1, 0.82, 0.3, 0.6 }
local separator = "  |cff808080\194\183|r  "
local containers, bars, petLines, questRegions, experienceBars = {}, {}, {}, {}, {}
local events

local function fillColor(bar)
    if bar.slateReaction then
        if bar.slateRenown then return unpack(renownColor) end
        local color = FACTION_BAR_COLORS and FACTION_BAR_COLORS[bar.slateReaction]
        if color then return color.r, color.g, color.b end
    end
    return addon.GetPaletteColor("accent")
end

local function paintBar(bar)
    local statusBar = bar.StatusBar
    statusBar:SetStatusBarTexture(flat)
    statusBar:SetStatusBarColor(fillColor(bar))
    local rested = bar.ExhaustionLevelFillBar
    if rested then
        local r, g, b = addon.GetPaletteColor("accent")
        rested:SetColorTexture(r, g, b, 0.35)
        rested:SetHeight(statusBar:GetHeight())
    end
end

local function paintDividers(container)
    local pool = container.HorizontalDividersPool
    if not pool then return end
    local r, g, b = addon.GetPaletteColor("border")
    for divider in pool:EnumerateActive() do
        local texture = divider.BarDividerTexture
        texture:SetColorTexture(r, g, b, 0.6)
        texture:ClearAllPoints()
        texture:SetPoint("TOP", divider, "TOP")
        texture:SetPoint("BOTTOM", divider, "BOTTOM")
        texture:SetWidth(1)
    end
end

local function paintPetLine(line)
    local r, g, b = addon.GetPaletteColor("accent")
    -- Lightened so the line stands out against the experience fill it overlaps.
    line:SetStatusBarColor((r + 1) / 2, (g + 1) / 2, (b + 1) / 2)
    line.track:SetColorTexture(addon.GetPaletteColor("background"))
end

local function petExperience()
    if not UnitExists("pet") then return end
    local current, maximum = GetPetExperience()
    if maximum and maximum > 0 then return current, maximum end
end

local function updatePetLines()
    if #petLines == 0 then return end
    local current, maximum = petExperience()
    for _, line in ipairs(petLines) do
        if current then
            line:SetMinMaxValues(0, maximum)
            line:SetValue(current)
            line:Show()
        else
            line:Hide()
        end
    end
end

-- Experience waiting in completed quests that have not been turned in yet.
local function completedQuestXP()
    local total = 0
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and not info.isHeader and info.questID and C_QuestLog.IsComplete(info.questID) then
            total = total + (GetQuestLogRewardXP(info.questID) or 0)
        end
    end
    return total
end

local function updateQuestRegions()
    if #questRegions == 0 then return end
    local current, maximum = UnitXP("player"), UnitXPMax("player")
    local reward = maximum > 0 and completedQuestXP() or 0
    for _, region in ipairs(questRegions) do
        local width = region:GetParent():GetWidth()
        local startX = math.min(current / maximum, 1) * width
        local endX = math.min((current + reward) / maximum, 1) * width
        if reward > 0 and endX > startX then
            region:ClearAllPoints()
            region:SetPoint("TOPLEFT", region:GetParent(), "TOPLEFT", startX, 0)
            region:SetPoint("BOTTOMLEFT", region:GetParent(), "BOTTOMLEFT", startX, 0)
            region:SetWidth(endX - startX)
            region:Show()
        else
            region:Hide()
        end
    end
end

local function number(value)
    return BreakUpLargeNumbers and BreakUpLargeNumbers(value) or tostring(value)
end

local function percent(value, maximum)
    return ("%d%%"):format(math.floor(value / maximum * 100 + 0.5))
end

-- Everything the experience tooltip offers, condensed into the bar's hover text.
local function experienceSummary()
    local current, maximum = UnitXP("player"), UnitXPMax("player")
    if maximum <= 0 then return "" end
    local parts = { ("%s / %s XP (%s)"):format(number(current), number(maximum), percent(current, maximum)) }
    local rested = GetXPExhaustion()
    if rested and rested > 0 then
        local _, _, multiplier = GetRestState()
        parts[#parts + 1] = ("Rested %s (%s)"):format(number(rested), percent(rested, maximum))
        if multiplier and multiplier ~= 1 then parts[#parts] = parts[#parts] .. (" x%g"):format(multiplier) end
    end
    local reward = completedQuestXP()
    if reward > 0 then
        local r, g, b = unpack(questColor)
        parts[#parts + 1] = ("|cff%02x%02x%02xQuests %s (%s)|r"):format(r * 255, g * 255, b * 255,
            number(reward), percent(reward, maximum))
    end
    local petCurrent, petMaximum = petExperience()
    if petCurrent then
        parts[#parts + 1] = ("Pet %s / %s (%s)"):format(number(petCurrent), number(petMaximum),
            percent(petCurrent, petMaximum))
    end
    return table.concat(parts, separator)
end

local function updateExperienceExtras()
    updatePetLines()
    updateQuestRegions()
    for _, bar in ipairs(experienceBars) do
        if bar.textLocked then bar:UpdateCurrentText() end
    end
end

local function registerEvents()
    if events then return end
    events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_XP_UPDATE")
    events:RegisterEvent("PLAYER_LEVEL_UP")
    events:RegisterEvent("QUEST_LOG_UPDATE")
    events:RegisterUnitEvent("UNIT_PET", "player")
    events:RegisterUnitEvent("UNIT_PET_EXPERIENCE", "pet")
    events:SetScript("OnEvent", updateExperienceExtras)
end

local function addQuestRegion(bar)
    local statusBar = bar.StatusBar
    -- Drawn on the status bar above its fill; it begins where the fill ends, so the two never overlap.
    local region = statusBar:CreateTexture(nil, "ARTWORK", nil, 1)
    region:SetColorTexture(unpack(questColor))
    region:Hide()
    bar.SlateQuestRegion = region
    questRegions[#questRegions + 1] = region
    statusBar:HookScript("OnSizeChanged", updateQuestRegions)
end

local function addPetLine(bar)
    local line = CreateFrame("StatusBar", nil, bar)
    line:SetPoint("BOTTOMLEFT", bar.StatusBar, "BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT", bar.StatusBar, "BOTTOMRIGHT")
    line:SetHeight(petLineHeight)
    line:SetFrameLevel(bar.StatusBar:GetFrameLevel() + 1)
    line:SetStatusBarTexture(flat)
    line.track = line:CreateTexture(nil, "BACKGROUND")
    line.track:SetAllPoints(line)
    line:Hide()
    bar.SlatePetLine = line
    petLines[#petLines + 1] = line
    paintPetLine(line)
end

local function addExperienceExtras(bar)
    addQuestRegion(bar)
    addPetLine(bar)
    experienceBars[#experienceBars + 1] = bar
    hooksecurefunc(bar, "UpdateCurrentText", function()
        if bar.textLocked then bar:SetBarText(experienceSummary()) end
    end)
    -- The hover text replaces Blizzard's tooltip; the rested marker keeps its own.
    bar:HookScript("OnEnter", function() GameTooltip:Hide() end)
    bar:HookScript("OnLeave", function() bar:UpdateCurrentText() end)
    registerEvents()
end

local function skinBar(bar, barIndex)
    if bars[bar] or not bar.StatusBar then return end
    bars[bar] = true
    local statusBar = bar.StatusBar
    for _, region in ipairs({ statusBar.Background, statusBar.Underlay, statusBar.Overlay }) do
        if region then region:SetAlpha(0) end
    end
    -- Gain flares and level-up sweeps are atlas flipbooks; blanking them keeps the fill flat.
    local function clearAnimations()
        statusBar.GainFlareAnimationTexture:SetTexture(nil)
        statusBar.LevelUpTexture:SetTexture(nil)
    end
    clearAnimations()
    hooksecurefunc(statusBar, "SetAnimationTextures", clearAnimations)
    hooksecurefunc(statusBar, "SetBarTexture", function() paintBar(bar) end)
    if bar.UpdateBarTextures then
        hooksecurefunc(bar, "UpdateBarTextures", function(_, reaction, renown)
            bar.slateReaction, bar.slateRenown = reaction, renown
            paintBar(bar)
        end)
    end
    local tick = bar.ExhaustionTick
    if tick then
        for _, texture in ipairs({ tick.Normal, tick.Highlight }) do
            texture:ClearAllPoints()
            texture:SetPoint("CENTER", tick, "CENTER")
            texture:SetSize(2, statusBar:GetHeight())
            texture:SetColorTexture(1, 1, 1, texture == tick.Normal and 0.6 or 0.9)
        end
    end
    if barIndex == StatusTrackingBarInfo.BarsEnum.Experience then addExperienceExtras(bar) end
    paintBar(bar)
end

local function skinContainer(container)
    if not container then return end
    if not containers[container] then
        containers[container] = true
        -- Blizzard's bars use the fixed LOW strata, so a panel on the MEDIUM container would cover their fill.
        local panel = CreateFrame("Frame", nil, container)
        panel:SetAllPoints(container)
        panel:SetFrameStrata("BACKGROUND")
        addon.Surface(panel, 0.92)
        container.BarFrameTexture:SetAlpha(0)
        hooksecurefunc(container, "UpdateDividers", paintDividers)
        paintDividers(container)
    end
    for barIndex, bar in pairs(container.bars or {}) do skinBar(bar, barIndex) end
end

function StatusBars.Skin()
    skinContainer(MainStatusTrackingBarContainer)
    skinContainer(SecondaryStatusTrackingBarContainer)
    updateExperienceExtras()
end

function StatusBars.Paint()
    for bar in pairs(bars) do paintBar(bar) end
    for container in pairs(containers) do paintDividers(container) end
    for _, line in ipairs(petLines) do paintPetLine(line) end
end
