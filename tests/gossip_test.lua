local onEvent, setting
local shift, forced, available, active = false, false, 0, 0
local options, selected = {}, {}

function CreateFrame()
    return {
        RegisterEvent = function() end,
        SetScript = function(_, _, callback) onEvent = callback end,
    }
end
function IsShiftKeyDown() return shift end
C_GossipInfo = {
    GetNumAvailableQuests = function() return available end,
    GetNumActiveQuests = function() return active end,
    GetOptions = function() return options end,
    ForceGossip = function() return forced end,
    SelectOption = function(id) selected[#selected + 1] = id end,
    SelectOptionByIndex = function(index) selected[#selected + 1] = "index" .. index end,
}
Settings = {
    VarType = { Boolean = "boolean" },
    RegisterProxySetting = function(_, _, _, _, _, getter, setter) return { getter = getter, setter = setter } end,
    CreateCheckbox = function(_, created) setting = created end,
}

SlateUIDB = {}
local addon = {}
assert(loadfile("SlateUI/Gossip.lua"))("SlateUI", addon)
addon.Gossip.Initialize()
addon.Gossip.RegisterSettings({})
assert(SlateUIDB.autoGossip and setting.getter())

local function talk(option)
    onEvent(nil, "GOSSIP_CLOSED", false)
    options = option and { option } or {}
    local before = #selected
    onEvent(nil, "GOSSIP_SHOW")
    return selected[before + 1]
end

local banker = { gossipOptionID = 11, status = 0, orderIndex = 0 }
assert(talk(banker) == 11)
assert(talk(banker) == 11, "talking again after closing selects again")
onEvent(nil, "GOSSIP_CLOSED", true)
onEvent(nil, "GOSSIP_SHOW")
assert(#selected == 2, "a dialog leading back to the same option must not loop")
assert(talk({ name = "Browse", status = 0, orderIndex = 3 }) == "index3")
assert(not talk(nil))

shift = true
assert(not talk(banker), "Shift keeps the dialog open")
shift = false
available = 1
assert(not talk(banker), "available quests are not skipped")
available, active = 0, 1
assert(not talk(banker), "active quests are not skipped")
active = 0
assert(not talk({ gossipOptionID = 12, status = 2 }), "locked options are not selected")
for _, binder in ipairs({
    { gossipOptionID = 13, status = 0, icon = 132052, name = "Faites de cette auberge votre foyer." },
    { gossipOptionID = 14, status = 0, overrideIconID = 132052, name = "Stay" },
    { gossipOptionID = 15, status = 0, icon = 132053, name = "Make this inn your home." },
}) do
    assert(not talk(binder), "the hearthstone is never set automatically")
end
banker.selectOptionWhenOnlyOption = true
assert(not talk(banker), "Blizzard already selects this one")
forced = true
assert(talk(banker) == 11)
options = { banker, banker }
local count = #selected
onEvent(nil, "GOSSIP_SHOW")
assert(#selected == count, "multiple options are left to the player")
setting.setter(false)
assert(not talk(banker))
print("Gossip automation checks passed")
