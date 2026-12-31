local hooks = {}
function hooksecurefunc(object, method, hook)
    if type(object) == "string" then object, method, hook = _G, object, method end
    local original = object[method]
    object[method] = function(...)
        local result = original(...)
        hook(...)
        return result
    end
    hooks[#hooks + 1] = method
end

local function texture(atlas)
    local t = { atlas = atlas, alpha = 1, shown = true }
    function t:GetObjectType() return "Texture" end
    function t:GetAtlas() return self.atlas end
    function t:GetTextureFilePath() return self.path end
    function t:SetAtlas(name) self.atlas, self.color, self.file = name, nil, nil end
    function t:SetAlpha(a) self.alpha = a end
    function t:SetColorTexture(r, g, b, a) self.atlas, self.color = nil, { r, g, b, a } end
    function t:SetVertexColor(r, g, b, a) self.vertex = { r, g, b, a } end
    function t:SetTexture(file) self.atlas, self.file = nil, file end
    function t:SetTextureSliceMargins() end
    function t:Hide() self.shown = false end
    function t:Show() self.shown = true end
    function t:SetShown(shown) self.shown = shown end
    function t:IsShown() return self.shown end
    function t:GetParent() return self.parent end
    function t:ClearAllPoints() self.points = {} end
    function t:SetPoint(point, relative, _, x, y)
        self.points = self.points or {}
        self.points[#self.points + 1] = { point, relative, x, y }
    end
    function t:SetWidth(w) self.width = w end
    function t:SetAllPoints(target) self.allPoints = target end
    function t:SetDesaturated(on) self.desaturated = on end
    function t:GetDrawLayer() return self.layer end
    function t:RemoveMaskTexture(mask) self.removedMask = mask end
    function t:SetHeight(h) self.height = h end
    return t
end

local function frame(regions, children)
    local f = { regions = regions or {}, children = children or {}, scripts = {} }
    function f:GetRegions() return unpack(self.regions) end
    function f:GetChildren() return unpack(self.children) end
    function f:CreateTexture(_, layer)
        local t = texture()
        t.layer = layer
        t.parent = self
        self.created, self.last = (self.created or 0) + 1, t
        return t
    end
    function f:CreateFontString()
        local text = texture()
        function text:SetPoint() end
        function text:SetText(value) self.text = value end
        self.glyph = text
        return text
    end
    function f:HookScript(name, callback) self.scripts[name] = callback end
    function f:SetAlpha(a) self.alpha = a end
    return f
end

local palette = { background = { 0.1, 0.1, 0.1 }, border = { 0.2, 0.2, 0.2 }, accent = { 0.9, 0.5, 0.1 } }
local addon = { Media = "media\\" }
function addon.SetRoundedTexture(t, name)
    t:SetTexture(addon.Media .. name)
    return t
end
function addon.GetPaletteColor(key) return unpack(palette[key]) end
local borders, iconButtons = {}, {}
function addon.Border(target) borders[#borders + 1] = target end
local tabSurfaces = {}
function addon.Surface(target, opacity, colorKey, shape)
    local surface = { background = texture(), ring = texture(), opacity = opacity, shape = shape }
    tabSurfaces[target] = surface
    return surface
end
function PanelTemplates_SelectTab(tab) tab.LeftActive:Show() end
function PanelTemplates_DeselectTab(tab) tab.LeftActive:Hide() end
function addon.SkinIconButton(button, icon) iconButtons[#iconButtons + 1] = { button, icon } end

local acquired
ScrollUtil = { AddAcquiredFrameCallback = function(box, callback) acquired = { box, callback } end }

assert(loadfile("MatteUI/Windows.lua"))("MatteUI", addon)
local W = addon.Windows

assert(W.Classify("UI-Character-Info-General-BG")[2] == "hide")
assert(W.Classify("UI-Character-Info-DRUID-BG")[2] == "hide", "class backgrounds")
assert(W.Classify("UI-Character-Info-GearSlot")[2] == "hide")
assert(W.Classify("UI-Character-Info-GearSlot-Arrow") == nil, "flyout arrows stay")
assert(W.Classify("RedButton-Exit")[2] == "hide")
assert(W.Classify("RedButton-MiniCondense") == nil, "minimize buttons keep their art")
assert(W.Classify("UI-Character-Info-Title")[2] == "fill")
assert(W.Classify("common-sidetab-selected")[2] == "ring")
assert(W.Classify("_uiframe-activetab-center")[2] == "hide")
assert(W.Classify("uiframe-tab-left")[2] == "hide")
assert(W.Classify("!minimal-scrollbar-track-middle")[2] == "fill")
assert(W.Classify("common-icon-zoomin")[2] == "tint", "model control icons")
assert(W.Classify("common-button-square-gray-up")[2] == "rfill", "model control buttons")
assert(W.Classify("Interface-Icon") == nil and W.Classify(nil) == nil)

local bg, title, icon = texture("UI-Character-Info-Stat-BG"), texture("UI-Character-Info-Title"), texture()
local selected = texture("common-sidetab-selected")
local row = frame({ texture("UI-Character-Info-Line-Bounce") })
local scrollBox = frame()
function scrollBox:RegisterCallback() end
function scrollBox:GetDataProvider() end
function scrollBox:ForEachFrame() end
local slot = frame({ icon })
slot.IconBorder, slot.icon = texture(), icon
local model = frame()
model.BackgroundTopLeft, model.BackgroundBotRight, model.BackgroundOverlay = texture(), texture(), texture()
local inset = frame()
inset.NineSlice = frame()
local insideBorder, divider = texture("common-insideframe"), texture("common-framedivider")
local pane = frame({ insideBorder, divider })
divider.parent = pane
local window = frame({ bg, title }, { frame({ selected }), scrollBox, slot, model, inset, pane })
local close = frame()
local closeArt = texture("RedButton-Exit")
function close:GetNormalTexture() return closeArt end
function close:GetPushedTexture() end
function close:GetDisabledTexture() end
function close:GetHighlightTexture() end
local oldClose = frame()
oldClose.GetNormalTexture = function() return texture() end
local dialog = frame()
dialog.CloseButton = oldClose
window.NineSlice, window.Bg, window.CloseButton, window.Inset = frame(), texture(), close, inset
window.children[#window.children + 1] = close
window.PortraitContainer = frame()

local header, headerHover = texture("common-button-list-collapseExpand"), texture("common-button-list-collapseExpand")
headerHover.layer = "HIGHLIGHT"
local stateIcon = texture("common-button-list-minus")
local fill, barBg = texture("common-stat-bar-blue"), texture("common-stat-bar-BG")
local bar = frame({ barBg, fill })
bar.FillArea, bar.Fill, bar.Mask, bar.SetFillPercent = frame(), fill, {}, function() end
local repFill = texture("common-stat-bar-white")
window.children[#window.children + 1] = frame({ header, headerHover, stateIcon }, { bar })
window.regions[#window.regions + 1] = repFill
local sideBg, sideSelected, sideGlow = texture("common-sidetab"), texture("common-sidetab-selected"), texture("common-sidetab-selected")
local sideTab = frame({ sideBg, sideSelected, sideGlow })
sideTab.Background, sideTab.SelectedTexture, sideTab.TabGlow, sideTab.HighlightTexture = sideBg, sideSelected, sideGlow, texture("common-sidetab-hover")
window.children[#window.children + 1] = sideTab
local tabLeft, tabActive = texture("uiframe-tab-left"), texture("uiframe-activetab-left")
local tab = frame({ tabLeft, tabActive })
tab.Left, tab.LeftActive, tab.MiddleActive = tabLeft, tabActive, texture()
tabActive.shown = false
window.children[#window.children + 1] = tab

local strip, rock = texture(), texture()
strip.path, rock.path = "Interface\\FrameGeneral\\UI-Background-Rock", "Interface\\FrameGeneral\\UI-Background-Rock"
local stripHost = frame({ strip })
stripHost.TopBackgroundStrip = strip
local toggleArt, togglePushed = texture(), texture()
local toggle = frame()
function toggle:GetNormalTexture() return toggleArt end
function toggle:GetPushedTexture() return togglePushed end
window.RightPaneToggleButton = toggle
window.children[#window.children + 1] = stripHost
window.children[#window.children + 1] = frame({ rock })
W.Skin(window)
assert(strip.color and strip.color[1] == 0.9 and strip.color[4] == 0.12, "level strip becomes a flat accent band")
assert(rock.alpha == 0, "rock file textures are hidden")
assert(toggleArt.desaturated and toggleArt.vertex[1] == 0.9 and togglePushed.desaturated, "pane toggle is tinted")
assert(bg.alpha == 0, "chrome is hidden")
assert(title.color and title.color[1] == 0.9 and title.color[4] == 0.22, "headers become flat accent")
assert(selected.file == "media\\ring" and selected.vertex[1] == 0.9, "selected tabs become an accent ring")
assert(icon.alpha == 1 and not icon.color, "icons are untouched")
assert(window.NineSlice.alpha == 0 and window.Bg.alpha == 0 and window.PortraitContainer.alpha == 0)
assert(window.CloseButton.glyph.text == "x" and closeArt.alpha == 0, "close button keeps a visible glyph")
W.Skin(dialog)
assert(not oldClose.glyph, "close buttons with other art are left alone")
assert(#borders == 1 and borders[1] == inset, "nested panels get an outline, the window does not")
assert(inset.NineSlice.alpha == 0)
assert(insideBorder.file == "media\\ring" and insideBorder.vertex[1] == 0.2, "inner pane borders become thin outlines")
assert(divider.alpha == 0 and pane.created == 1, "dividers are replaced by a line")
local line = pane.last
assert(line.width == 1 and line.points[1][1] == "TOP" and line.points[2][2] == divider, "a 1px vertical line")
assert(line.color[1] == 0.2 and line.color[4] == 0.65, "lines use the border color")
divider:Hide()
assert(not line.shown, "lines follow the divider's visibility")
divider:Show()
assert(line.shown)
assert(#iconButtons == 1 and iconButtons[1][1] == slot and iconButtons[1][2] == icon, "item slots match action buttons")
assert(not model.BackgroundTopLeft.shown and not model.BackgroundOverlay.shown, "race backdrop hidden")

assert(header.file == "media\\fill" and header.vertex[1] == 0.9 and header.vertex[4] == 0.18, "section headers are rounded accent fills")
assert(headerHover.vertex[4] == 0.12, "header hover is fainter")
assert(stateIcon.desaturated and stateIcon.vertex[1] == 0.9, "expand icons take the accent color")
stateIcon:SetAtlas("common-button-list-plus")
assert(stateIcon.desaturated and stateIcon.vertex[1] == 0.9, "toggling keeps the icon tinted")
assert(barBg.alpha == 0 and fill.removedMask == bar.Mask, "stock track and mask are removed")
assert(fill.color[1] == 0.9 and fill.height == 12, "skill fills are flat accent")
assert(repFill.color[1] == 1, "reputation fills are white so Blizzard's standing tint shows")
assert(bar.created == 2 and bar.last.points[1][2] == bar.FillArea, "bars get a matte track around the fill area")
assert(sideBg.file == "media\\fill" and sideBg.points[1][2] == sideTab and sideBg.points[1][4] == -1, "side tab art is fitted inside the button")
assert(sideSelected.points[2][4] == 1 and sideTab.HighlightTexture.points[1][2] == sideTab)
assert(sideGlow.file == nil and sideGlow.atlas == nil, "the attention glow is dropped")
assert(sideTab.last.file == "media\\ring" and sideTab.last.vertex[1] == 0.2, "unselected side tabs get a border outline")
local tabSurface = tabSurfaces[tab]
assert(tabLeft.alpha == 0 and tabActive.alpha == 0 and not tabLeft.color, "tab art pieces are hidden, not filled")
assert(tabSurface and tabSurface.shape == "bottom", "tabs get one shape, open toward the window")
assert(tabSurface.ring.vertex[1] == 0.2 and tabSurface.background.vertex[4] == 0.75, "unselected tabs are dimmer with a border ring")
PanelTemplates_SelectTab(tab)
assert(tabSurface.ring.vertex[1] == 0.9 and tabSurface.background.vertex[4] == 0.97, "the selected tab gets an accent ring")
PanelTemplates_DeselectTab(tab)
assert(tabSurface.ring.vertex[1] == 0.2)
PanelTemplates_SelectTab(tab)
assert(acquired and acquired[1] == scrollBox, "scroll boxes skin pooled rows")
acquired[2](nil, row)
assert(row.regions[1].color[4] == 0.12, "pooled rows are styled")

-- State swaps re-apply the style; unknown atlases restore the texture.
title:SetAtlas("UI-Character-Info-StatTab-Selected")
assert(title.file == "media\\ring" and title.vertex[1] == 0.9)
title:SetAtlas("SomeIcon")
assert(title.alpha == 1 and title.vertex[1] == 1)
bg:SetAlpha(1)
bg:SetAtlas("UI-Character-Info-General-BG")
assert(bg.alpha == 0)

palette.accent, palette.border = { 0.3, 0.6, 0.9 }, { 0.5, 0.5, 0.5 }
W.Paint()
assert(selected.vertex[1] == 0.3, "theme changes repaint")
assert(tabSurface.ring.vertex[1] == 0.3, "selected tabs repaint")
assert(fill.color[1] == 0.3 and header.vertex[1] == 0.3, "bars and headers repaint")
assert(strip.color[1] == 0.3 and toggleArt.vertex[1] == 0.3, "level strip and toggle repaint")
assert(bar.last.vertex[1] == 0.5, "bar tracks repaint")
assert(line.color[1] == 0.5 and insideBorder.vertex[1] == 0.5, "outlines and lines repaint")
divider:SetAtlas("SomeIcon")
assert(line.alpha == 0 and divider.alpha == 1, "unknown art restores the original and drops the line")

-- Rewalking on show is idempotent and catches new textures.
local late = texture("UI-Character-Info-Stat-StoneBG3")
window.regions[#window.regions + 1] = late
local hookCount = #hooks
window.scripts.OnShow(window)
assert(late.alpha == 0, "textures added later are skinned on show")
assert(#hooks == hookCount + 1, "existing textures are not hooked twice")
assert(#iconButtons == 1 and #borders == 1, "outlines are added once")

local thumbMiddle = texture("minimal-scrollbar-small-thumb-middle")
local thumb = frame({ thumbMiddle })
thumbMiddle.parent = thumb
W.Skin(thumb)
assert(thumbMiddle:GetAtlas() == "minimal-scrollbar-small-thumb-middle",
    "scrollbar resizing must still be able to read the middle atlas")
local thumbFill = thumb.last
assert(thumbFill ~= thumbMiddle and thumbFill.allPoints == thumbMiddle and thumbMiddle.alpha == 0,
    "a flat overlay replaces the visible thumb art without replacing its atlas")
assert(thumbFill.color[1] == 0.5 and thumbFill.color[4] == 0.9)
thumbMiddle:SetAtlas("minimal-scrollbar-small-thumb-middle-over")
assert(thumbMiddle:GetAtlas() == "minimal-scrollbar-small-thumb-middle-over" and thumb.last == thumbFill,
    "hover changes preserve the new atlas and reuse the overlay")
thumbMiddle:Hide()
assert(not thumbFill.shown, "the overlay follows thumb visibility")
thumbMiddle:Show()
assert(thumbFill.shown)
palette.border = { 0.7, 0.6, 0.5 }
W.Paint()
assert(thumbFill.color[1] == 0.7 and thumbMiddle:GetAtlas(), "theme repaint preserves the atlas")
thumbMiddle:SetAtlas("SomeIcon")
assert(thumbMiddle.alpha == 1 and thumbFill.alpha == 0, "unrecognized art restores the original")
thumbMiddle:SetAtlas("minimal-scrollbar-small-thumb-middle-down")
assert(thumbMiddle:GetAtlas() == "minimal-scrollbar-small-thumb-middle-down"
    and thumbMiddle.alpha == 0 and thumbFill.alpha == 1 and thumb.last == thumbFill,
    "returning to a thumb reuses and reveals the overlay")
thumbMiddle:SetAtlas("common-button-tertiary")
assert(thumbMiddle.alpha == 1 and thumbMiddle.color and thumbFill.alpha == 0,
    "changing to another skinned atlas hides the thumb overlay")
io.write("Window skin checks passed\n")
