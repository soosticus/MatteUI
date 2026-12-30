local _, addon = ...

-- Deep skin for Blizzard windows: walks every texture of a window and swaps template chrome
-- for flat palette colors, so new windows only need to be listed, not hand-skinned.
local Windows = {}
addon.Windows = Windows

local styled = {}     -- texture -> style, for repainting and re-applying after SetAtlas
local hooked = {}
local walked = {}
local insets = {}
local closeButtons = {}
local iconButtons = {}
local scrollBoxes = {}

-- First matching pattern wins. Atlas names are compared in lower case.
-- hide: drop the art. fill: flat palette color. ring: rounded palette outline.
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
    { "^ui%-character%-info%-scrollline", "hide" },
    { "^common%-sidetab%-selected", "ring", "accent" },
    { "^common%-sidetab%-hover", "fill", "accent", 0.18 },
    { "^common%-sidetab$", "fill", "background", 0.97 },
    { "^_?uiframe%-activetab", "fill", "accent", 0.35 },
    { "^_?uiframe%-tab", "fill", "background", 0.92 },
    { "^common%-button%-tertiary%-pressed", "fill", "accent", 0.4 },
    { "^common%-button%-tertiary%-hover", "fill", "accent", 0.25 },
    { "^common%-button%-tertiary%-disabled", "fill", "background", 0.5 },
    { "^common%-button%-tertiary", "fill", "border", 0.3 },
    { "^common%-insideframe", "hide" },
    { "^common%-framedivider", "hide" },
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

local function paintTexture(texture, rule)
    local r, g, b = addon.GetPaletteColor(rule[3])
    if rule[2] == "fill" then
        texture:SetColorTexture(r, g, b, rule[4])
    else
        texture:SetVertexColor(r, g, b, 1)
    end
end

local function apply(texture, rule)
    styled[texture] = rule
    if rule[2] == "hide" then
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
                self:SetAlpha(1)
                self:SetVertexColor(1, 1, 1, 1)
            end
        end)
    end
end

-- Race backdrops behind character models; Blizzard only retextures and re-alphas these, never shows them.
local modelBackdrops = { "BackgroundTopLeft", "BackgroundTopRight", "BackgroundBotLeft", "BackgroundBotRight", "BackgroundOverlay" }

local function hideKeyed(frame)
    if frame.BackgroundTopLeft and frame.BackgroundBotRight then
        for _, key in ipairs(modelBackdrops) do
            local texture = frame[key]
            if texture and texture.Hide then texture:Hide() end
        end
    end
    if frame.NineSlice and frame.NineSlice.SetAlpha then frame.NineSlice:SetAlpha(0) end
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
    local inset = frame.Inset
    if inset and inset.CreateTexture and not insets[inset] then
        insets[inset] = true
        addon.Border(inset)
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
    hideKeyed(frame)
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
    for texture, rule in pairs(styled) do
        if rule[2] ~= "hide" then paintTexture(texture, rule) end
    end
end

Windows.Classify = classify
