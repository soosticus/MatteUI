local handler, sold, shift, printed = nil, 0, false, nil
local junkCount, enabled = 3, true
function CreateFrame()
    return { RegisterEvent = function() end, SetScript = function(_, _, callback) handler = callback end }
end
function IsShiftKeyDown() return shift end
C_MerchantFrame = {
    IsSellAllJunkEnabled = function() return enabled end,
    GetNumJunkItems = function() return junkCount end,
    SellAllJunkItems = function() sold = sold + 1 end,
}

MatteUIDB = {}
local addon = { Print = function(message) printed = message end }
assert(loadfile("MatteUI/Junk.lua"))("MatteUI", addon)
addon.Junk.Initialize()
assert(MatteUIDB.autoSellJunk == true, "selling junk is on by default")

handler()
assert(sold == 1 and printed:find("Sold 3 junk items%."), "opening a vendor sells junk")
junkCount = 1
handler()
assert(sold == 2 and printed:find("Sold 1 junk item%."))
junkCount = 0
handler()
assert(sold == 2, "nothing is sold without junk")
junkCount, shift = 2, true
handler()
assert(sold == 2, "Shift keeps the junk")
shift, enabled = false, false
handler()
assert(sold == 2, "vendors that cannot buy junk are left alone")
enabled, MatteUIDB.autoSellJunk = true, false
handler()
assert(sold == 2, "the setting turns it off")
io.write("Junk selling checks passed\n")
