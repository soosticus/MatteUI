local _, addon = ...

local CastBar = {}
addon.CastBar = CastBar

local flat = "Interface\\Buttons\\WHITE8X8"
local interruptedColor = { 0.85, 0.30, 0.30 }
local hiddenArt = { "Border", "TextBorder", "Background", "DropShadow", "BorderShield" }
-- Glow and particle textures; animations only change their alpha, so blanking them is permanent.
local effects = {
    "Flakes01", "Flakes02", "Flakes03", "EnergyGlow", "BaseGlow", "WispGlow", "Sparkles01", "Sparkles02",
    "InterruptGlow", "ChargeGlow", "StandardGlow", "CraftingGlow", "ChannelShadow",
}
local skinned = {}

local function fillColor(bar)
    local barType = bar.barType
    if barType == "interrupted" then return unpack(interruptedColor) end
    if barType == "uninterruptable" then return addon.GetPaletteColor("border") end
    return addon.GetPaletteColor("accent")
end

local function paintFill(bar)
    -- Empowered casts draw their stages with Blizzard's art and have no fill of their own.
    if bar.barType == "empowered" then return end
    bar:SetStatusBarTexture(flat)
    bar:SetStatusBarColor(fillColor(bar))
end

local function fitSurface(bar)
    local surface = skinned[bar]
    -- The classic look writes the spell name under the bar, so the panel grows to hold it.
    local bottom = bar.look == "CLASSIC" and -15 or -3
    for _, texture in ipairs({ surface.background, surface.ring }) do
        texture:ClearAllPoints()
        texture:SetPoint("TOPLEFT", bar, "TOPLEFT", -3, 3)
        texture:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 3, bottom)
    end
end

local function flattenSpark(bar)
    local spark = bar.Spark
    if not spark then return end
    spark:SetColorTexture(1, 1, 1, 0.7)
    spark:SetSize(2, bar:GetHeight())
end

local function skin(bar)
    if not bar or skinned[bar] or not bar.UpdateBarFillTexture then return end
    skinned[bar] = addon.Surface(bar, 0.92)
    for _, key in ipairs(hiddenArt) do
        if bar[key] then bar[key]:SetAlpha(0) end
    end
    for _, key in ipairs(effects) do
        if bar[key] then bar[key]:SetTexture(nil) end
    end
    fitSurface(bar)
    hooksecurefunc(bar, "UpdateBarFillTexture", paintFill)
    hooksecurefunc(bar, "SetLook", fitSurface)
    hooksecurefunc(bar, "ShowSpark", flattenSpark)
    if bar.Flash then
        -- The completion flash becomes a flat fade instead of a glow.
        hooksecurefunc(bar.Flash, "SetAtlas", function(flash) flash:SetColorTexture(1, 1, 1, 0.35) end)
        bar.Flash:SetColorTexture(1, 1, 1, 0.35)
    end
    if bar.barType then paintFill(bar) end
end

function CastBar.Skin()
    skin(PlayerCastingBarFrame)
    skin(OverlayPlayerCastingBarFrame)
end

function CastBar.Paint()
    for bar in pairs(skinned) do
        if bar.barType then paintFill(bar) end
    end
end
