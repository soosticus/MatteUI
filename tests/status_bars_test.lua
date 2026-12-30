function hooksecurefunc(object, name, callback)
    local original = object[name]
    object[name] = function(...)
        original(...)
        callback(...)
    end
end

local function region()
    local object = { alpha = 1, texture = "atlas" }
    function object:SetAlpha(alpha) self.alpha = alpha end
    function object:SetTexture(path) self.texture = path end
    function object:SetAtlas(atlas) self.texture = atlas end
    function object:SetColorTexture(...) self.texture, self.color = "color", { ... } end
    function object:SetSize(width, height) self.width, self.height = width, height end
    function object:SetWidth(width) self.width = width end
    function object:SetHeight(height) self.height = height end
    function object:Show() self.shown = true end
    function object:Hide() self.shown = false end
    function object:GetParent() return self.parent end
    function object:SetAllPoints() end
    function object:ClearAllPoints() end
    function object:SetPoint(point, _, _, x) if point == "TOPLEFT" then self.left = x end end
    return object
end

local tooltipShown = false
GameTooltip = { Hide = function() tooltipShown = false end }
local rested = 300
function GetXPExhaustion() return rested end
function GetRestState() return 1, "Rested", 2 end
local pet, petXP, petMax = true, 300, 1200
function UnitExists(unit) return unit == "pet" and pet end
function GetPetExperience() return petXP, petMax end
local xp, xpMax = 400, 1000
function UnitXP() return xp end
function UnitXPMax() return xpMax end
local quests = {
    { questID = 1, complete = true, xp = 250 }, { isHeader = true }, { questID = 2, complete = false, xp = 900 },
    { questID = 3, complete = true, xp = 100 },
}
C_QuestLog = {
    GetNumQuestLogEntries = function() return #quests end,
    GetInfo = function(index) return quests[index] end,
    IsComplete = function(id) for _, q in ipairs(quests) do if q.questID == id then return q.complete end end end,
}
function GetQuestLogRewardXP(id) for _, q in ipairs(quests) do if q.questID == id then return q.xp end end end
FACTION_BAR_COLORS = { [4] = { r = 0.9, g = 0.7, b = 0 } }
StatusTrackingBarInfo = { BarsEnum = { Reputation = 1, Experience = 4 } }

local events
function CreateFrame(kind)
    local frame = region()
    function frame:CreateTexture()
        local texture = region()
        texture.parent = self
        return texture
    end
    function frame:SetFrameLevel() end
    function frame:SetFrameStrata(strata) self.strata = strata end
    function frame:HookScript(event, handler) self[event] = handler end
    function frame:SetStatusBarTexture(path) self.fill = path end
    function frame:SetStatusBarColor(...) self.color = { ... } end
    function frame:SetMinMaxValues(_, max) self.max = max end
    function frame:SetValue(value) self.value = value end
    function frame:RegisterEvent() end
    function frame:RegisterUnitEvent() end
    function frame:SetScript(_, handler) self.handler = handler end
    if kind == "Frame" then events = frame end
    return frame
end

local function statusBar()
    local bar = CreateFrame("StatusBar")
    for _, key in ipairs({ "Background", "Underlay", "Overlay", "GainFlareAnimationTexture", "LevelUpTexture" }) do
        bar[key] = region()
    end
    function bar:GetHeight() return 14 end
    function bar:GetWidth() return 500 end
    function bar:GetFrameLevel() return 3 end
    function bar:SetBarTexture(atlas) self:SetStatusBarTexture(atlas) end
    function bar:SetAnimationTextures(flare, levelUp)
        self.GainFlareAnimationTexture:SetAtlas(flare)
        self.LevelUpTexture:SetAtlas(levelUp)
    end
    return bar
end

local function trackingBar()
    local bar = { StatusBar = statusBar(), scripts = {} }
    function bar:HookScript(event, handler) self.scripts[event] = handler end
    return bar
end

local experience = trackingBar()
function experience:SetBarText(text) self.text = text end
function experience:UpdateCurrentText() self:SetBarText(UnitXP() .. " / " .. UnitXPMax()) end
function experience:OnEnter()
    self.textLocked = true
    self:UpdateCurrentText()
    tooltipShown = true
    self.scripts.OnEnter()
end
function experience:OnLeave()
    self.textLocked = false
    self.scripts.OnLeave()
end
experience.ExhaustionLevelFillBar = region()
experience.ExhaustionTick = { Normal = region(), Highlight = region() }
local reputation = trackingBar()
function reputation:UpdateBarTextures(reaction)
    self.StatusBar:SetBarTexture("UI-HUD-ExperienceBar-Fill-Reputation-Faction-" .. reaction)
end

local divider = { BarDividerTexture = region() }
MainStatusTrackingBarContainer = {
    BarFrameTexture = region(),
    bars = { [1] = reputation, [4] = experience },
    HorizontalDividersPool = { EnumerateActive = function() return pairs({ [divider] = true }) end },
    UpdateDividers = function() end,
}

local palette = { accent = { 0.4, 0.8, 0.6 }, border = { 0.2, 0.3, 0.25 }, background = { 0.05, 0.1, 0.08 } }
local surfaces = {}
local addon = {
    Surface = function(parent) surfaces[#surfaces + 1] = parent end,
    GetPaletteColor = function(key) return unpack(palette[key]) end,
}
assert(loadfile("SlateUI/StatusBars.lua"))("SlateUI", addon)
addon.StatusBars.Skin()
addon.StatusBars.Skin()

local container = MainStatusTrackingBarContainer
assert(#surfaces == 1 and surfaces[1].strata == "BACKGROUND" and container.BarFrameTexture.alpha == 0,
    "the panel sits below Blizzard's LOW-strata bars so their fill shows")
assert(experience.StatusBar.Background.alpha == 0 and experience.StatusBar.GainFlareAnimationTexture.texture == nil)
assert(experience.StatusBar.fill:find("WHITE8X8") and experience.StatusBar.color[1] == 0.4, "experience uses the accent")
assert(experience.ExhaustionLevelFillBar.color[4] == 0.35 and experience.ExhaustionLevelFillBar.height == 14,
    "rested experience is a faded accent filling the bar's height")
local quest = experience.SlateQuestRegion
assert(quest.shown and quest.left == 200 and quest.width == 175, "completed quests extend past the current fill")
xp = 900
events.handler()
assert(quest.left == 450 and quest.width == 50, "quest experience past the next level stops at the bar's end")
quests[1].complete, quests[4].complete = false, false
events.handler()
assert(not quest.shown, "no completed quests, no region")
quests[1].complete = true
xp = 400
events.handler()
assert(experience.ExhaustionTick.Normal.width == 2 and experience.ExhaustionTick.Normal.height == 14)
assert(divider.BarDividerTexture.width == 1 and divider.BarDividerTexture.color[1] == 0.2, "segments are thin lines")

experience.StatusBar:SetBarTexture("UI-HUD-ExperienceBar-Fill-Rested")
experience.StatusBar:SetAnimationTextures("flare", "levelup")
assert(experience.StatusBar.fill:find("WHITE8X8") and experience.StatusBar.LevelUpTexture.texture == nil,
    "Blizzard's later texture changes stay flat")

reputation:UpdateBarTextures(4)
assert(reputation.StatusBar.fill:find("WHITE8X8") and reputation.StatusBar.color[1] == 0.9, "reputation uses its standing color")
reputation:UpdateBarTextures(5, true)
assert(reputation.StatusBar.color[1] == 0.31, "renown factions are blue")

local petLine = assert(experience.SlatePetLine, "the pet line is created")
assert(petLine.shown and petLine.max == 1200 and petLine.value == 300 and petLine.height == 3)
assert(math.abs(petLine.color[1] - 0.7) < 1e-9, "the pet line is a lighter accent")
experience:OnEnter()
local function plain(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local middot = "  \194\183  "
assert(plain(experience.text) == "400 / 1000 XP (40%)" .. middot .. "Rested 300 (30%) x2" .. middot
    .. "Quests 250 (25%)" .. middot .. "Pet 300 / 1200 (25%)", plain(experience.text))
assert(not tooltipShown, "the hover line replaces the tooltip")
rested, quests[1].complete = nil, false
events.handler()
assert(plain(experience.text) == "400 / 1000 XP (40%)" .. middot .. "Pet 300 / 1200 (25%)",
    "the line refreshes while hovering and drops empty parts")
quests[1].complete = true
experience:OnLeave()
assert(experience.text == "400 / 1000", "leaving restores Blizzard's text")
petXP = 900
events.handler()
assert(petLine.value == 900)
pet = false
events.handler()
assert(not petLine.shown, "the line hides without a pet")
pet, petMax = true, 0
events.handler()
assert(not petLine.shown, "pets that do not level have no line")

palette.accent = { 0.1, 0.2, 0.9 }
palette.border = { 0.5, 0.5, 0.5 }
addon.StatusBars.Paint()
assert(experience.StatusBar.color[3] == 0.9 and divider.BarDividerTexture.color[1] == 0.5, "theme changes repaint")
print("Status bar checks passed")
