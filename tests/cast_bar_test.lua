function hooksecurefunc(object, name, callback)
    local original = object[name]
    object[name] = function(...)
        original(...)
        callback(...)
    end
end

local function texture()
    local object = { alpha = 1, texture = "atlas" }
    function object:SetAlpha(alpha) self.alpha = alpha end
    function object:SetTexture(path) self.texture = path end
    function object:SetAtlas(atlas) self.texture = atlas end
    function object:SetColorTexture(...) self.texture, self.color = "color", { ... } end
    function object:SetSize(width, height) self.width, self.height = width, height end
    function object:ClearAllPoints() self.points = {} end
    function object:SetPoint(point, _, _, x, y) self.points[point] = { x, y } end
    return object
end

local bar = { barType = "standard", look = "CLASSIC" }
for _, key in ipairs({ "Border", "TextBorder", "Background", "DropShadow", "BorderShield", "Flakes01",
    "StandardGlow", "Spark", "Flash" }) do bar[key] = texture() end
function bar:GetHeight() return 11 end
function bar:SetStatusBarTexture(path) self.fill = path end
function bar:SetStatusBarColor(...) self.color = { ... } end
function bar:UpdateBarFillTexture()
    self:SetStatusBarTexture("ui-castingbar-filling-" .. self.barType)
    self:SetStatusBarColor(1, 1, 1)
end
function bar:SetLook(look) self.look = look end
function bar:ShowSpark() self.Spark:SetAtlas("ui-castingbar-pip") end
PlayerCastingBarFrame = bar

local palette = { accent = { 0.4, 0.8, 0.6 }, border = { 0.2, 0.3, 0.25 } }
local surface = { background = texture(), ring = texture() }
local addon = {
    Surface = function(parent) surface.parent = parent return surface end,
    GetPaletteColor = function(key) return unpack(palette[key]) end,
}
assert(loadfile("SlateUI/CastBar.lua"))("SlateUI", addon)
addon.CastBar.Skin()
addon.CastBar.Skin()

assert(surface.parent == bar and bar.Border.alpha == 0 and bar.TextBorder.alpha == 0 and bar.Background.alpha == 0)
assert(bar.Flakes01.texture == nil and bar.StandardGlow.texture == nil, "glow effects are removed")
assert(bar.fill:find("WHITE8X8") and bar.color[1] == 0.4, "a cast in progress is repainted right away")
assert(surface.ring.points.BOTTOMRIGHT[2] == -15, "the panel holds the spell name under the bar")

bar.barType = "channel"
bar:UpdateBarFillTexture()
assert(bar.fill:find("WHITE8X8") and bar.color[2] == 0.8, "Blizzard's atlas fill is replaced with the theme accent")
bar.barType = "uninterruptable"
bar:UpdateBarFillTexture()
assert(bar.color[1] == 0.2, "uninterruptible casts use the border color")
bar.barType = "interrupted"
bar:UpdateBarFillTexture()
assert(bar.color[1] == 0.85, "interrupted casts are red")
bar.barType = "empowered"
bar:UpdateBarFillTexture()
assert(bar.fill == "ui-castingbar-filling-empowered", "empowered stages keep Blizzard's art")

bar.barType = "standard"
bar:UpdateBarFillTexture()
palette.accent = { 0.1, 0.2, 0.9 }
addon.CastBar.Paint()
assert(bar.color[3] == 0.9, "changing the theme repaints the bar")

bar:SetLook("UNITFRAME")
assert(surface.ring.points.BOTTOMRIGHT[2] == -3 and surface.background.points.TOPLEFT[1] == -3)
bar:ShowSpark()
assert(bar.Spark.texture == "color" and bar.Spark.width == 2 and bar.Spark.height == 11, "the spark is a thin line")
bar.Flash:SetAtlas("ui-castingbar-full-glow-standard")
assert(bar.Flash.texture == "color", "the finish flash is flat")
print("Cast bar checks passed")
