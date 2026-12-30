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
local tabs = {}       -- tab button -> { surface, highlight }
local closeButtons = {}
local iconButtons = {}
local scrollBoxes = {}

-- First matching pattern wins. Atlas names are compared in lower case.
-- hide: drop the art. fill: flat palette color. ring: rounded palette outline.
-- hline/vline: drop the art and draw a thin palette line through its middle.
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
    { "^common%-sidetab%-hover", "fill", "accent", 0.18 },
    { "^common%-sidetab$", "fill", "background", 0.97 },
    { "^common%-button%-tertiary%-pressed", "fill", "accent", 0.4 },
    { "^common%-button%-tertiary%-hover", "fill", "accent", 0.25 },
    { "^common%-button%-tertiary%-disabled", "fill", "background", 0.5 },
    { "^common%-button%-tertiary", "fill", "border", 0.3 },
    { "^common%-insideframe", "ring", "border" },
    { "^common%-framedivider", "vline", "border" },
    { "^_?ui%-frame%-innertoptile", "hline", "border" },
    { "^_?ui%-frame%-", "hide" },
    { "^_?uiframe", "hide" },
    { "^minimal%-scrollbar%-.*thumb", "fill", "border", 0.9 },
    { "^!?minimal%-scrollbar%-track", "fill", "background", 0.6 },
}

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
    local r, g, b = addon.GetPaletteColor(rule[3])
    if isLine(rule) then
        if lines[texture] then lines[texture]:SetColorTexture(r, g, b, 0.65) end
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

local function lineFor(texture, vertical)
    local line = lines[texture]
    if not line then
        local parent = texture:GetParent()
        line = parent:CreateTexture(nil, "OVERLAY", nil, 6)
        lines[texture] = line
        -- The line follows the original's visibility; the original itself stays transparent.
        if hooksecurefunc then
            hooksecurefunc(texture, "Show", function() line:Show() end)
            hooksecurefunc(texture, "Hide", function() line:Hide() end)
            hooksecurefunc(texture, "SetShown", function(_, shown) line:SetShown(shown) end)
        end
        if texture.IsShown then line:SetShown(texture:IsShown()) end
    end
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
    if isLine(rule) then
        texture:SetAlpha(0)
        lineFor(texture, rule[2] == "vline"):SetAlpha(1)
        paintTexture(texture, rule)
    elseif rule[2] == "hide" then
        texture:SetAlpha(0)
    elseif rule[2] == "ring" then
        texture:SetTexture(addon.Media .. "ring")
        if texture.SetTextureSliceMargins then texture:SetTextureSliceMargins(8, 8, 8, 8) end
        paintTexture(texture, rule)
    else
        paintTexture(texture, rule)
    end
end

local function styleTexture(texture)
    local rule = classify(texture.GetAtlas and texture:GetAtlas())
    if not rule then return end
    apply(texture, rule)
    -- Blizzard swaps atlases for states (selected tabs, hover); restyle each time.
    if not hooked[texture] and hooksecurefunc and texture.SetAtlas then
        hooked[texture] = true
        hooksecurefunc(texture, "SetAtlas", function(self, atlas)
            local next = classify(atlas)
            if next then
                apply(self, next)
            elseif styled[self] then
                styled[self] = nil
                if lines[self] then lines[self]:SetAlpha(0) end
                self:SetAlpha(1)
                self:SetVertexColor(1, 1, 1, 1)
            end
        end)
    end
end

-- Bottom and top window tabs: Blizzard toggles overlapping active and inactive art pieces,
-- so the pieces are hidden (by the uiframe rule) and each tab gets one rounded shape instead.
local function paintTab(tab)
    local skin = tabs[tab]
    local selected = tab.LeftActive:IsShown()
    local surface = skin.surface
    surface.borderColor = selected and "accent" or nil
    surface.opacity = selected and 0.97 or 0.75
    local r, g, b = addon.GetPaletteColor("background")
    if surface.background then surface.background:SetVertexColor(r, g, b, surface.opacity) end
    r, g, b = addon.GetPaletteColor(surface.borderColor or "border")
    surface.ring:SetVertexColor(r, g, b, 1)
    r, g, b = addon.GetPaletteColor("accent")
    skin.highlight:SetVertexColor(r, g, b, 0.15)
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
    highlight:SetTexture(addon.Media .. "fill-" .. shape)
    if highlight.SetTextureSliceMargins then highlight:SetTextureSliceMargins(8, 8, 8, 8) end
    tabs[tab] = { surface = addon.Surface(tab, 0.75, nil, shape), highlight = highlight }
    paintTab(tab)
end

if hooksecurefunc then
    for _, name in ipairs({ "PanelTemplates_SelectTab", "PanelTemplates_DeselectTab", "PanelTemplates_SetDisabledTabState" }) do
        if _G[name] then hooksecurefunc(name, onTabState) end
    end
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
    for texture, rule in pairs(styled) do
        if rule[2] ~= "hide" then paintTexture(texture, rule) end
    end
end

Windows.Classify = classify
