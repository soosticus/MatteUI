local _, addon = ...

local StatusBars = {}
addon.StatusBars = StatusBars

local flat = "Interface\\Buttons\\WHITE8X8"
local petLineHeight = 3
local renownColor = { 0.31, 0.55, 0.85 }
local containers, bars, petLines = {}, {}, {}
local petEvents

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
    bar:HookScript("OnEnter", function()
        local current, maximum = petExperience()
        if current and GameTooltip:IsShown() then
            GameTooltip:AddLine(("Pet experience: %d / %d"):format(current, maximum), 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    if not petEvents then
        petEvents = CreateFrame("Frame")
        petEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
        petEvents:RegisterUnitEvent("UNIT_PET", "player")
        petEvents:RegisterUnitEvent("UNIT_PET_EXPERIENCE", "pet")
        petEvents:SetScript("OnEvent", updatePetLines)
    end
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
    if barIndex == StatusTrackingBarInfo.BarsEnum.Experience then addPetLine(bar) end
    paintBar(bar)
end

local function skinContainer(container)
    if not container then return end
    if not containers[container] then
        containers[container] = true
        addon.Surface(container, 0.92)
        container.BarFrameTexture:SetAlpha(0)
        hooksecurefunc(container, "UpdateDividers", paintDividers)
        paintDividers(container)
    end
    for barIndex, bar in pairs(container.bars or {}) do skinBar(bar, barIndex) end
end

function StatusBars.Skin()
    skinContainer(MainStatusTrackingBarContainer)
    skinContainer(SecondaryStatusTrackingBarContainer)
    updatePetLines()
end

function StatusBars.Paint()
    for bar in pairs(bars) do paintBar(bar) end
    for container in pairs(containers) do paintDividers(container) end
    for _, line in ipairs(petLines) do paintPetLine(line) end
end
