local _, addon = ...

local editMode = {}
addon.EditMode = editMode

local active = false
local controls = {}

function editMode.IsActive() return active end

function editMode.Refresh()
    for _, control in ipairs(controls) do control.Refresh() end
end

local function setActive(value)
    if active == value then return end
    active = value
    for _, control in ipairs(controls) do control.OnEditModeChanged() end
end

-- Frames must be direct children of UIParent. The caller owns their content and visibility.
function editMode.Register(options)
    if #controls == 0 then
        EventRegistry:RegisterCallback("EditMode.Enter", function() setActive(true) end)
        EventRegistry:RegisterCallback("EditMode.Exit", function() setActive(false) end)
    end
    local control = {}
    local frame, normalStrata, normalMouseEnabled, dragging

    local function placement() return addon.GetElementPlacement(options.id) end

    function control.Refresh()
        if not frame or dragging then return end
        local position = placement()
        local scale = position.scale or 1
        frame:ClearAllPoints()
        frame:SetScale(scale)
        -- Offsets are saved in UIParent units; anchors use the frame's scaled units.
        if position.x then
            frame:SetPoint("CENTER", UIParent, "CENTER", position.x / scale, position.y / scale)
        else
            options.anchorDefault(frame, scale)
        end
    end

    local function currentOffsets()
        local x, y = frame:GetCenter()
        local parentX, parentY = UIParent:GetCenter()
        local scale = frame:GetScale()
        return x * scale - parentX, y * scale - parentY
    end

    local function setPosition(x, y)
        local position = placement()
        position.x, position.y = x, y
        control.Refresh()
    end

    local function finishDrag()
        if not dragging then return end
        dragging = false
        frame:StopMovingOrSizing()
        setPosition(currentOffsets())
    end

    local function editAction(action)
        return function(...)
            if active and not dragging then action(...) end
        end
    end

    local function openMenu()
        MenuUtil.CreateContextMenu(frame, function(_, root)
            root:CreateTitle(options.title)
            local scaleMenu = root:CreateButton("Scale")
            for _, percent in ipairs({ 75, 85, 100, 115, 125, 150 }) do
                scaleMenu:CreateRadio(percent .. "%", function(scale)
                    return (placement().scale or 1) == scale
                end, editAction(function(scale)
                    placement().scale = scale
                    control.Refresh()
                end), percent / 100)
            end
            root:CreateButton("Center horizontally", editAction(function()
                local _, y = currentOffsets()
                setPosition(0, y)
            end))
            root:CreateButton("Center vertically", editAction(function()
                local x = currentOffsets()
                setPosition(x, 0)
            end))
            root:CreateButton("Center on screen", editAction(function() setPosition(0, 0) end))
            root:CreateButton("Reset position", editAction(function() setPosition(nil, nil) end))
        end)
    end

    function control.GetFrame()
        if frame then return frame end
        frame = options.create()
        normalStrata, normalMouseEnabled = frame:GetFrameStrata(), frame:IsMouseEnabled()
        frame:SetMovable(true)
        frame:SetClampedToScreen(true)
        frame:RegisterForDrag("LeftButton")
        frame:HookScript("OnDragStart", function()
            if not active then return end
            dragging = true
            frame:StartMoving()
        end)
        frame:HookScript("OnDragStop", finishDrag)
        frame:HookScript("OnMouseUp", function(_, button)
            if active and not dragging and button == "RightButton" then openMenu() end
        end)
        control.Refresh()
        return frame
    end

    function control.OnEditModeChanged()
        if active then
            control.GetFrame()
            frame:SetFrameStrata("HIGH")
            frame:EnableMouse(true)
        elseif frame then
            finishDrag()
            frame:SetFrameStrata(normalStrata)
            frame:EnableMouse(normalMouseEnabled)
        end
        if options.onEditModeChanged then options.onEditModeChanged(active, control) end
    end

    controls[#controls + 1] = control
    if active then control.OnEditModeChanged() end
    return control
end
