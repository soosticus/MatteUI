local _, addon = ...

local junk = {}
addon.Junk = junk

local function sellJunk()
    if not SlateUIDB.autoSellJunk or IsShiftKeyDown() then return end
    local merchant = C_MerchantFrame
    if merchant.IsSellAllJunkEnabled and not merchant.IsSellAllJunkEnabled() then return end
    local count = merchant.GetNumJunkItems()
    if count == 0 then return end
    merchant.SellAllJunkItems()
    print(("|cff80c9a0SlateUI:|r Sold %d junk item%s."):format(count, count == 1 and "" or "s"))
end

function junk.RegisterSettings(category)
    addon.CreateCheckbox(category, "SLATEUI_AUTO_SELL_JUNK", "autoSellJunk", "Sell junk automatically",
        "Sell all junk when you open a vendor. Hold Shift while opening the vendor to keep it.")
end

function junk.Initialize()
    if SlateUIDB.autoSellJunk == nil then SlateUIDB.autoSellJunk = true end
    if not (C_MerchantFrame and C_MerchantFrame.SellAllJunkItems) then return end
    local events = CreateFrame("Frame")
    events:RegisterEvent("MERCHANT_SHOW")
    events:SetScript("OnEvent", sellJunk)
end
