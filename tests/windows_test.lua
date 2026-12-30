local hooks = {}
function hooksecurefunc(object, method, hook)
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
    function t:SetAtlas(name) self.atlas, self.color, self.file = name, nil, nil end
    function t:SetAlpha(a) self.alpha = a end
    function t:SetColorTexture(r, g, b, a) self.atlas, self.color = nil, { r, g, b, a } end
    function t:SetVertexColor(r, g, b, a) self.vertex = { r, g, b, a } end
    function t:SetTexture(file) self.atlas, self.file = nil, file end
    function t:SetTextureSliceMargins() end
    function t:Hide() self.shown = false end
    return t
end

local function frame(regions, children)
    local f = { regions = regions or {}, children = children or {}, scripts = {} }
    function f:GetRegions() return unpack(self.regions) end
    function f:GetChildren() return unpack(self.children) end
    function f:CreateTexture() return texture() end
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
function addon.GetPaletteColor(key) return unpack(palette[key]) end
local borders, iconButtons = {}, {}
function addon.Border(target) borders[#borders + 1] = target end
function addon.SkinIconButton(button, icon) iconButtons[#iconButtons + 1] = { button, icon } end

local acquired
ScrollUtil = { AddAcquiredFrameCallback = function(box, callback) acquired = { box, callback } end }

assert(loadfile("SlateUI/Windows.lua"))("SlateUI", addon)
local W = addon.Windows

assert(W.Classify("UI-Character-Info-General-BG")[2] == "hide")
assert(W.Classify("UI-Character-Info-DRUID-BG")[2] == "hide", "class backgrounds")
assert(W.Classify("UI-Character-Info-GearSlot")[2] == "hide")
assert(W.Classify("UI-Character-Info-GearSlot-Arrow") == nil, "flyout arrows stay")
assert(W.Classify("RedButton-Exit")[2] == "hide")
assert(W.Classify("RedButton-MiniCondense") == nil, "minimize buttons keep their art")
assert(W.Classify("UI-Character-Info-Title")[2] == "fill")
assert(W.Classify("common-sidetab-selected")[2] == "ring")
assert(W.Classify("_uiframe-activetab-center")[3] == "accent")
assert(W.Classify("uiframe-tab-left")[3] == "background")
assert(W.Classify("!minimal-scrollbar-track-middle")[2] == "fill")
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
local window = frame({ bg, title }, { frame({ selected }), scrollBox, slot, model, inset })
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

W.Skin(window)
assert(bg.alpha == 0, "chrome is hidden")
assert(title.color and title.color[1] == 0.9 and title.color[4] == 0.22, "headers become flat accent")
assert(selected.file == "media\\ring" and selected.vertex[1] == 0.9, "selected tabs become an accent ring")
assert(icon.alpha == 1 and not icon.color, "icons are untouched")
assert(window.NineSlice.alpha == 0 and window.Bg.alpha == 0 and window.PortraitContainer.alpha == 0)
assert(window.CloseButton.glyph.text == "x" and closeArt.alpha == 0, "close button keeps a visible glyph")
W.Skin(dialog)
assert(not oldClose.glyph, "close buttons with other art are left alone")
assert(#borders == 1 and borders[1] == inset, "insets get an outline")
assert(#iconButtons == 1 and iconButtons[1][1] == slot and iconButtons[1][2] == icon, "item slots match action buttons")
assert(not model.BackgroundTopLeft.shown and not model.BackgroundOverlay.shown, "race backdrop hidden")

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

palette.accent = { 0.3, 0.6, 0.9 }
W.Paint()
assert(selected.vertex[1] == 0.3, "theme changes repaint")

-- Rewalking on show is idempotent and catches new textures.
local late = texture("common-insideframe")
window.regions[#window.regions + 1] = late
local hookCount = #hooks
window.scripts.OnShow(window)
assert(late.alpha == 0, "textures added later are skinned on show")
assert(#hooks == hookCount + 1, "existing textures are not hooked twice")
assert(#iconButtons == 1 and #borders == 1)
io.write("Window skin checks passed\n")
