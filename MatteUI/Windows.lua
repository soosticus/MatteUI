local _, addon = ...

-- Deep skin for Blizzard windows: walks every texture of a window and swaps template chrome
-- for flat palette colors, so new windows only need to be listed, not hand-skinned.
local Windows = {}
addon.Windows = Windows

local styled = {}     -- texture -> style, for repainting and re-applying after SetAtlas
local hooked = {}
local walked = {}
local insets = {}
local lines = {}      -- texture -> thin line drawn in its place
local thumbFills = {}  -- scrollbar texture -> flat overlay
local tabs = {}       -- tab button -> { surface, highlight }
local tracks = {}     -- progress bar -> { fill, ring }
local sideTabs = {}   -- side tab -> outline

local fixedColors = { white = { 1, 1, 1 }, green = { 0.3, 0.72, 0.36 }, red = { 0.82, 0.24, 0.22 } }

local function color(key)
    local fixed = fixedColors[key]
    if fixed then return fixed[1], fixed[2], fixed[3] end
    return addon.GetPaletteColor(key)
end
local closeButtons = {}
local iconButtons = {}
local scrollBoxes = {}

-- First matching pattern wins. Atlas names are compared in lower case.
-- hide: drop the art. fill: flat palette color. ring: rounded palette outline.
-- hline/vline: drop the art and draw a thin palette line through its middle.
-- rfill: rounded palette fill (the 5th value is the alpha on the hover layer).
-- tint: keep the art's shape, recolored. bar: flat progress-bar fill.
local rules = {
    { "^redbutton%-highlight", "fill", "accent", 0.25 },
    { "^redbutton%-exit", "hide" },
    { "gearslot%-arrow", "keep" },
    { "^ui%-character%-info%-title", "fill", "accent", 0.22 },
    { "^ui%-character%-info%-itemlevel%-bounce", "fill", "accent", 0.18 },
    { "^ui%-character%-info%-line%-bounce", "fill", "border", 0.12 },
    { "^ui%-character%-info%-stattab%-selected", "ring", "accent" },
    { "^ui%-character%-info%-stattab", "ring", "border" },
    { "^ui%-character%-info%-outfitcard%-selected", "fill", "accent", 0.3 },
    { "^ui%-character%-info%-outfitcard%-hover", "fill", "accent", 0.15 },
    { "^ui%-character%-info%-outfitcard", "fill", "border", 0.12 },
    { "^ui%-character%-info%-.*bg", "hide" },
    { "^ui%-character%-info%-gearslot", "hide" },
    { "^ui%-character%-info%-scrollline", "hline", "border" },
    { "^common%-sidetab%-selected", "ring", "accent" },
    { "^common%-sidetab%-hover", "rfill", "accent", 0.18, 0.18 },
    { "^common%-sidetab$", "rfill", "background", 0.97 },
    { "^common%-button%-tertiary%-pressed", "fill", "accent", 0.4 },
    { "^common%-button%-tertiary%-hover", "fill", "accent", 0.25 },
    { "^common%-button%-tertiary%-disabled", "fill", "background", 0.5 },
    { "^common%-button%-tertiary", "fill", "border", 0.3 },
    { "^common%-button%-list%-collapseexpand", "rfill", "accent", 0.18, 0.12 },
    { "^common%-button%-list%-", "tint", "accent" },
    { "^campaign_headericon_", "tint", "accent" },
    { "^common%-stat%-bar%-bg", "hide" },
    { "^common%-stat%-bar%-blue", "bar", "accent" },
    { "^common%-stat%-bar%-white", "bar", "white" },
    { "^common%-stat%-bar%-green", "bar", "green" },
    { "^common%-stat%-bar%-red", "bar", "red" },
    { "^common%-button%-square%-gray%-down", "rfill", "accent", 0.35 },
    { "^common%-button%-square%-gray", "rfill", "border", 0.35, 0.2 },
    { "^common%-icon%-", "tint", "accent" },
    { "^common%-insideframe", "ring", "border" },
    { "^common%-framedivider", "vline", "border" },
    { "^_?ui%-frame%-innertoptile", "hline", "border" },
    { "^_?ui%-frame%-", "hide" },
    { "^_?uiframe", "hide" },
    { "^minimal%-scrollbar%-.*thumb", "thumb", "border", 0.9 },
    { "^!?minimal%-scrollbar%-track", "fill", "background", 0.6 },
}

-- Textures loaded from files, matched by path when the client reports one.
local fileRules = {
    { "ui%-background%-rock", "hide" },
    { "ui%-background%-marble", "hide" },
    { "ui%-spellbookicon%-.*page%-", "tint", "accent" },
}

local function classifyFile(path)
    if type(path) ~= "string" then return nil end
    path = path:lower()
    for _, rule in ipairs(fileRules) do
        if path:find(rule[1]) then return rule end
    end
end

-- Keyed pieces whose art is a file texture the path match may not see.
local keyedRules = {
    TopBackgroundStrip = { "TopBackgroundStrip", "fill", "accent", 0.12 },
}
local keyedTints = { "RightPaneToggleButton" }
local tintRule = { "keyed", "tint", "accent" }

local function classify(atlas)
    if not atlas then return nil end
    atlas = atlas:lower()
    for _, rule in ipairs(rules) do
        if atlas:find(rule[1]) then
            if rule[2] == "keep" then return nil end
            return rule
        end
    end
end

local function isLine(rule) return rule[2] == "hline" or rule[2] == "vline" end

local function paintTexture(texture, rule)
    local r, g, b = color(rule[3])
    if isLine(rule) then
        if lines[texture] then lines[texture]:SetColorTexture(r, g, b, 0.65) end
    elseif rule[2] == "thumb" then
        thumbFills[texture]:SetColorTexture(r, g, b, rule[4])
    elseif rule[2] == "rfill" then
        local hover = texture.GetDrawLayer and texture:GetDrawLayer() == "HIGHLIGHT"
        texture:SetVertexColor(r, g, b, hover and rule[5] or rule[4])
    elseif rule[2] == "bar" then
        -- Blizzard tints the fill with SetVertexColor (standing colors), which multiplies this.
        texture:SetColorTexture(r, g, b, 1)
    elseif rule[2] == "fill" then
        texture:SetColorTexture(r, g, b, rule[4])
    else
        texture:SetVertexColor(r, g, b, 1)
    end
end

local function setThickness(line, vertical)
    local setter = vertical and "SetWidth" or "SetHeight"
    if PixelUtil and PixelUtil[setter] then PixelUtil[setter](line, 1) else line[setter](line, 1) end
end

local function replacementFor(texture, replacements)
    local replacement = replacements[texture]
    if not replacement then
        local parent = texture:GetParent()
        replacement = parent:CreateTexture(nil, "OVERLAY", nil, 6)
        replacements[texture] = replacement
        if hooksecurefunc then
            hooksecurefunc(texture, "Show", function() replacement:Show() end)
            hooksecurefunc(texture, "Hide", function() replacement:Hide() end)
            hooksecurefunc(texture, "SetShown", function(_, shown) replacement:SetShown(shown) end)
        end
        if texture.IsShown then replacement:SetShown(texture:IsShown()) end
    end
    return replacement
end

local function lineFor(texture, vertical)
    local line = replacementFor(texture, lines)
    line:ClearAllPoints()
    if vertical then
        line:SetPoint("TOP", texture, "TOP")
        line:SetPoint("BOTTOM", texture, "BOTTOM")
    else
        line:SetPoint("LEFT", texture, "LEFT")
        line:SetPoint("RIGHT", texture, "RIGHT")
    end
    setThickness(line, vertical)
    return line
end

local function apply(texture, rule)
    styled[texture] = rule
    if lines[texture] and not isLine(rule) then lines[texture]:SetAlpha(0) end
    if thumbFills[texture] and rule[2] ~= "thumb" then
        thumbFills[texture]:SetAlpha(0)
        texture:SetAlpha(1)
    end
    if isLine(rule) then
        texture:SetAlpha(0)
        lineFor(texture, rule[2] == "vline"):SetAlpha(1)
        paintTexture(texture, rule)
    elseif rule[2] == "hide" then
        texture:SetAlpha(0)
    elseif rule[2] == "thumb" then
        -- Blizzard reads the middle texture's atlas when resizing the thumb.
        texture:SetAlpha(0)
        local fill = replacementFor(texture, thumbFills)
        fill:SetAllPoints(texture)
        fill:SetAlpha(1)
        paintTexture(texture, rule)
    elseif rule[2] == "ring" or rule[2] == "rfill" then
        addon.SetRoundedTexture(texture, rule[2] == "ring" and "ring" or "fill")
        paintTexture(texture, rule)
    elseif rule[2] == "tint" then
        if texture.SetDesaturated then texture:SetDesaturated(true) end
        paintTexture(texture, rule)
    elseif rule[2] == "bar" then
        texture:SetHeight(12)
        paintTexture(texture, rule)
    else
        paintTexture(texture, rule)
    end
end

local function styleTexture(texture)
    local rule = classify(texture.GetAtlas and texture:GetAtlas())
    if not rule and not styled[texture] and texture.GetTextureFilePath then
        local fileRule = classifyFile(texture:GetTextureFilePath())
        if fileRule then apply(texture, fileRule) end
        return
    end
    if not rule then return end
    apply(texture, rule)
    -- Blizzard swaps atlases for states (selected tabs, hover); restyle each time.
    if not hooked[texture] and hooksecurefunc and texture.SetAtlas then
        hooked[texture] = true
        hooksecurefunc(texture, "SetAtlas", function(self, atlas)
            local newRule = classify(atlas)
            if newRule then
                apply(self, newRule)
            elseif styled[self] then
                styled[self] = nil
                if lines[self] then lines[self]:SetAlpha(0) end
                if thumbFills[self] then thumbFills[self]:SetAlpha(0) end
                if self.SetDesaturated then self:SetDesaturated(false) end
                self:SetAlpha(1)
                self:SetVertexColor(1, 1, 1, 1)
            end
        end)
    end
end

local function tint(texture, key, alpha)
    local r, g, b = addon.GetPaletteColor(key)
    texture:SetVertexColor(r, g, b, alpha)
end

-- Bottom and top window tabs: Blizzard toggles overlapping active and inactive art pieces,
-- so the pieces are hidden (by the uiframe rule) and each tab gets one rounded shape instead.
local function paintTab(tab)
    local skin = tabs[tab]
    local selected = tab.LeftActive:IsShown()
    local surface = skin.surface
    surface.borderColor = selected and "accent" or nil
    surface.opacity = selected and 0.97 or 0.75
    if surface.background then tint(surface.background, "background", surface.opacity) end
    tint(surface.ring, surface.borderColor or "border", 1)
    tint(skin.highlight, "accent", 0.15)
end

local function onTabState(tab)
    if tabs[tab] then paintTab(tab) end
end

local function skinTab(tab)
    if tabs[tab] or not (tab.LeftActive and tab.MiddleActive and tab.Left and tab.CreateTexture) then return end
    -- Bottom tabs hang under the window, so their top stays open; top tabs are the reverse.
    local shape = tab.isTopTab and "top" or "bottom"
    local highlight = tab:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(tab)
    addon.SetRoundedTexture(highlight, "fill-" .. shape)
    tabs[tab] = { surface = addon.Surface(tab, 0.75, nil, shape), highlight = highlight }
    paintTab(tab)
end

if hooksecurefunc then
    for _, name in ipairs({ "PanelTemplates_SelectTab", "PanelTemplates_DeselectTab", "PanelTemplates_SetDisabledTabState" }) do
        if _G[name] then hooksecurefunc(name, onTabState) end
    end
end

-- Side tabs are stacked flush, but their art is taller than the button, so fit it to the button.
local function fitToTab(texture, tab)
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, -1)
    texture:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 0, 1)
end

local function paintSideTab(ring)
    tint(ring, "border", 1)
end

local function skinSideTab(tab)
    if sideTabs[tab] or not (tab.Background and tab.SelectedTexture and tab.TabGlow and tab.CreateTexture) then return end
    -- The attention glow pulses the selected ring; as a flat outline it reads as a second selection.
    styled[tab.TabGlow] = nil
    tab.TabGlow:SetTexture(nil)
    local ring = addon.SetRoundedTexture(tab:CreateTexture(nil, "BORDER"), "ring")
    for _, texture in ipairs({ tab.Background, tab.SelectedTexture, tab.HighlightTexture, ring }) do
        if texture then fitToTab(texture, tab) end
    end
    sideTabs[tab] = ring
    paintSideTab(ring)
end

-- Colored progress bars (reputation, skills): a matte rounded track around the fill area.
local function paintTrack(skin)
    tint(skin.fill, "background", 0.9)
    tint(skin.ring, "border", 1)
end

local function skinProgressBar(bar)
    if tracks[bar] or not (bar.FillArea and bar.Fill and bar.SetFillPercent and bar.CreateTexture) then return end
    -- The stock mask rounds the fill to Blizzard's track shape.
    if bar.Mask and bar.Fill.RemoveMaskTexture then bar.Fill:RemoveMaskTexture(bar.Mask) end
    local skin = {}
    for _, part in ipairs({ { "fill", "BACKGROUND" }, { "ring", "OVERLAY" } }) do
        local key, layer = part[1], part[2]
        local texture = bar:CreateTexture(nil, layer)
        texture:SetPoint("TOPLEFT", bar.FillArea, "LEFT", -2, 8)
        texture:SetPoint("BOTTOMRIGHT", bar.FillArea, "RIGHT", 2, -8)
        skin[key] = addon.SetRoundedTexture(texture, key)
    end
    tracks[bar] = skin
    paintTrack(skin)
end

-- Race backdrops behind character models; Blizzard only retextures and re-alphas these, never shows them.
local modelBackdrops = { "BackgroundTopLeft", "BackgroundTopRight", "BackgroundBotLeft", "BackgroundBotRight", "BackgroundOverlay" }

local function hideKeyed(frame, depth)
    if frame.BackgroundTopLeft and frame.BackgroundBotRight then
        for _, key in ipairs(modelBackdrops) do
            local texture = frame[key]
            if texture and texture.Hide then texture:Hide() end
        end
    end
    if frame.NineSlice and frame.NineSlice.SetAlpha then
        frame.NineSlice:SetAlpha(0)
        -- Nested panels (insets, list panes) get a thin outline where their border was;
        -- the window itself already has one.
        if depth > 0 and frame.CreateTexture and not insets[frame] then
            insets[frame] = true
            addon.Border(frame)
        end
    end
    for key, rule in pairs(keyedRules) do
        local texture = frame[key]
        if texture and texture.SetColorTexture and styled[texture] ~= rule then apply(texture, rule) end
    end
    for _, key in ipairs(keyedTints) do
        local button = frame[key]
        if button and button.GetNormalTexture then
            for _, texture in pairs({ button:GetNormalTexture(), button:GetPushedTexture() }) do
                if styled[texture] ~= tintRule then apply(texture, tintRule) end
            end
        end
    end
    if frame.Bg and frame.Bg.SetAlpha then frame.Bg:SetAlpha(0) end
    if frame.TopTileStreaks then frame.TopTileStreaks:SetAlpha(0) end
    if frame.PortraitContainer then frame.PortraitContainer:SetAlpha(0) end
    if frame.portrait and frame.portrait.SetAlpha then frame.portrait:SetAlpha(0) end
    local close = frame.CloseButton
    local closeArt = close and close.GetNormalTexture and close:GetNormalTexture()
    local closeRule = closeArt and closeArt.GetAtlas and classify(closeArt:GetAtlas())
    if closeRule and closeRule[2] == "hide" and close.CreateFontString and not closeButtons[close] then
        closeButtons[close] = true
        local glyph = close:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        glyph:SetPoint("CENTER", 0, 1)
        glyph:SetText("x")
    end
end

local walk

local function watchScrollBox(frame)
    if scrollBoxes[frame] or not (ScrollUtil and ScrollUtil.AddAcquiredFrameCallback) then return end
    -- Only list scroll boxes pool rows and fire the acquired-frame event.
    if not (frame.RegisterCallback and frame.GetDataProvider and frame.ForEachFrame) then return end
    scrollBoxes[frame] = true
    pcall(ScrollUtil.AddAcquiredFrameCallback, frame, function(_, row) walk(row, 0) end, Windows, true)
end

walk = function(frame, depth)
    if depth > 12 or (frame.IsForbidden and frame:IsForbidden()) then return end
    hideKeyed(frame, depth)
    skinTab(frame)
    skinSideTab(frame)
    skinProgressBar(frame)
    -- Item slots (equipment, bags) match the action buttons.
    if frame.IconBorder and (frame.icon or frame.Icon) and not iconButtons[frame] then
        iconButtons[frame] = true
        addon.SkinIconButton(frame, frame.icon or frame.Icon)
    end
    if frame.GetRegions then
        for _, region in ipairs({ frame:GetRegions() }) do
            if region.GetObjectType and region:GetObjectType() == "Texture" then styleTexture(region) end
        end
    end
    -- Button state textures are not always reported by GetRegions.
    if frame.GetNormalTexture then
        for _, getter in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
            local texture = frame[getter](frame)
            if texture then styleTexture(texture) end
        end
    end
    watchScrollBox(frame)
    if frame.GetChildren then
        for _, child in ipairs({ frame:GetChildren() }) do walk(child, depth + 1) end
    end
end

-- Safe to call repeatedly: textures are restyled in place and hooks are installed once.
function Windows.Skin(frame)
    if not frame or not frame.GetRegions then return end
    walk(frame, 0)
    if not walked[frame] and frame.HookScript then
        walked[frame] = true
        -- Pooled rows and lazily built panes appear after the first skin.
        frame:HookScript("OnShow", function(self) walk(self, 0) end)
    end
end

function Windows.Paint()
    for tab in pairs(tabs) do paintTab(tab) end
    for _, skin in pairs(tracks) do paintTrack(skin) end
    for _, ring in pairs(sideTabs) do paintSideTab(ring) end
    for texture, rule in pairs(styled) do
        if rule[2] ~= "hide" then paintTexture(texture, rule) end
    end
end

Windows.Classify = classify
