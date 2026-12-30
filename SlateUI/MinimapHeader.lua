local _, addon = ...

local header = {}
addon.MinimapHeader = header

local height = 26
local clockScale, mailIconScale = 1.20, 0.70
local bar, mailHooked, resizedMailIcon
local hooked = false

local function place(frame, point, relative, relativePoint, x, y)
    frame:ClearAllPoints()
    frame:SetPoint(point, relative, relativePoint, x, y)
end

local function raise(frame)
    frame:SetFrameLevel(bar:GetFrameLevel() + 2)
end

-- Blizzard re-anchors these pieces from several places, so this must be safe to run repeatedly.
local function arrange()
    local cluster = MinimapCluster
    local calendar, clock = GameTimeFrame, TimeManagerClockButton
    local right = 3

    if calendar then
        place(calendar, "RIGHT", bar, "RIGHT", -right, 0)
        raise(calendar)
        right = right + 23
    end
    -- The clock is load-on-demand, so it can appear after the first pass.
    if clock then
        clock:SetScale(clockScale)
        place(clock, "RIGHT", bar, "RIGHT", -right / clockScale, 0)
        raise(clock)
        right = right + clock:GetWidth() * clockScale
    end

    local indicators = cluster.IndicatorFrame
    local mail = indicators and indicators.MailFrame
    if indicators then
        place(indicators, "CENTER", bar, "RIGHT", -(right + 11), 0)
        raise(indicators)
    end
    if mail then
        local icon = mail.MailIcon
        if icon then
            if icon ~= resizedMailIcon then
                icon:SetSize(icon:GetWidth() * mailIconScale, icon:GetHeight() * mailIconScale)
                resizedMailIcon = icon
            end
            place(icon, "CENTER", mail, "CENTER", 0, 0)
        end
        if mail:IsShown() then right = right + 22 end
        if not mailHooked then
            mailHooked = true
            mail:HookScript("OnShow", header.Refresh)
            mail:HookScript("OnHide", header.Refresh)
        end
    end
    local left = 3
    local tracking = cluster.Tracking
    if tracking then
        place(tracking, "LEFT", bar, "LEFT", left, 0)
        tracking:SetSize(20, 20)
        if tracking.Background then tracking.Background:SetAlpha(0) end
        raise(tracking)
        left = left + 20
    end
    left = left + addon.LayerSwap.Arrange(bar, left)

    local zone = cluster.ZoneTextButton
    if zone then
        zone:ClearAllPoints()
        zone:SetPoint("LEFT", bar, "LEFT", left, 0)
        zone:SetPoint("RIGHT", bar, "RIGHT", -right, 0)
        zone:SetHeight(height - 2)
        raise(zone)
        if zone.StateTexture then zone.StateTexture:SetAlpha(0) end
        if zone.AddTexture then zone.AddTexture:SetTexture(nil) end
        if MinimapZoneText then
            MinimapZoneText:ClearAllPoints()
            MinimapZoneText:SetPoint("LEFT", zone, "LEFT", 2, 0)
            MinimapZoneText:SetPoint("RIGHT", zone, "RIGHT", -2, 0)
            MinimapZoneText:SetJustifyH("LEFT")
            MinimapZoneText:SetWordWrap(false)
        end
    end

    -- These hang off the pieces moved above and would otherwise follow them over the map's edge.
    if AddonCompartmentFrame then place(AddonCompartmentFrame, "BOTTOMLEFT", Minimap, "BOTTOMLEFT", 4, 4) end
    if cluster.InstanceDifficulty then place(cluster.InstanceDifficulty, "TOPLEFT", Minimap, "TOPLEFT", 0, 0) end
    if cluster.DielFrame then cluster.DielFrame:Hide() end
end

function header.Refresh()
    if not bar or not addon.IsLayoutEnabled() or InCombatLockdown() then return end
    arrange()
end

function header.Anchor()
    if not bar then return end
    local below = addon.ButtonDrawer.GetBar() or Minimap
    bar:ClearAllPoints()
    bar:SetPoint("BOTTOMLEFT", below, "TOPLEFT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", below, "TOPRIGHT", 0, 0)
    -- The panel behind the map grows to include the title and icon bars.
    if addon.UpdatePanel then addon.UpdatePanel() end
end

function header.Apply()
    if not bar then
        bar = CreateFrame("Frame", "SlateUIMinimapHeader", MinimapCluster)
        -- Keeps the bar out of the cluster's automatic resize bounds.
        bar.ignoreInLayout = true
        bar:SetHeight(height)
        bar:SetFrameLevel(MinimapCluster:GetFrameLevel() + 1)
        addon.CreateBottomDivider(bar)
    end
    if not hooked and hooksecurefunc then
        hooked = true
        if MinimapCluster.SetHeaderUnderneath then
            hooksecurefunc(MinimapCluster, "SetHeaderUnderneath", header.Refresh)
        end
        if MiniMapIndicatorFrame_UpdatePosition then
            hooksecurefunc("MiniMapIndicatorFrame_UpdatePosition", header.Refresh)
        end
    end
    addon.ButtonDrawer.Anchor()
    header.Anchor()
    arrange()
end
