local _, addon = ...

local gossip = {}
addon.Gossip = gossip

-- Options already chosen in this conversation, so a dialog that leads back to itself cannot loop.
local chosen = {}

-- interface/gossipframe/bindergossipicon, shown on an innkeeper's "make this inn your home" option.
local binderIcon = 132052

local function setsHearthstone(option)
    return option.icon == binderIcon or option.overrideIconID == binderIcon
        or (option.name or ""):lower():find("inn your home", 1, true) ~= nil
end

local function selectOnlyOption()
    if not SlateUIDB.autoGossip or IsShiftKeyDown() then return end
    if C_GossipInfo.GetNumAvailableQuests() > 0 or C_GossipInfo.GetNumActiveQuests() > 0 then return end
    local options = C_GossipInfo.GetOptions()
    if #options ~= 1 then return end
    local option = options[1]
    -- 0 is Enum.GossipOptionStatus.Available.
    if option.status and option.status ~= 0 then return end
    if setsHearthstone(option) then return end
    -- Blizzard's gossip window selects these itself.
    if option.selectOptionWhenOnlyOption and not C_GossipInfo.ForceGossip() then return end

    local key = option.gossipOptionID or option.name
    if chosen[key] then return end
    chosen[key] = true
    if option.gossipOptionID then
        C_GossipInfo.SelectOption(option.gossipOptionID)
    else
        C_GossipInfo.SelectOptionByIndex(option.orderIndex)
    end
end

function gossip.RegisterSettings(category)
    local setting = Settings.RegisterProxySetting(category, "SLATEUI_AUTO_GOSSIP", Settings.VarType.Boolean,
        "Auto-select single dialog option", true, function() return SlateUIDB.autoGossip end,
        function(value) SlateUIDB.autoGossip = value end)
    Settings.CreateCheckbox(category, setting,
        "When an NPC offers one dialog option and no quests, choose it. Never sets your hearthstone. Hold Shift while talking to read the dialog instead.")
end

function gossip.Initialize()
    if SlateUIDB.autoGossip == nil then SlateUIDB.autoGossip = true end
    if not C_GossipInfo then return end
    local events = CreateFrame("Frame")
    events:RegisterEvent("GOSSIP_SHOW")
    events:RegisterEvent("GOSSIP_CLOSED")
    events:SetScript("OnEvent", function(_, event, interactionIsContinuing)
        if event == "GOSSIP_SHOW" then
            selectOnlyOption()
        elseif not interactionIsContinuing then
            chosen = {}
        end
    end)
end
