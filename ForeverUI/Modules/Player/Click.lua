local _, ns = ...
local R = ns.Read

-- A secure button over the status part of the player frame: left click targets the
-- player, right click opens the menu, heal slots apply. It hangs on UIParent alone;
-- a frame that holds or anchors a secure button could no longer change in combat.
local Click = {}
ns.PlayerClick = Click

local PORTRAIT_WIDTH = 84
local button, applied

local function openMenu(frame)
    if type(UnitPopup_OpenMenu) == "function" then
        UnitPopup_OpenMenu("SELF", {unit = "player", fromPlayerFrame = true, ownerFrame = frame})
    end
end

local function create(root)
    button = CreateFrame("Button", nil, UIParent, "SecureUnitButtonTemplate")
    button:SetFrameStrata("BACKGROUND")
    SecureUnitButton_OnLoad(button, "player", openMenu)
    button.unit = "player"
    button:EnableMouse(true)
    -- Alt-drag keeps moving the frame underneath.
    button:RegisterForDrag("LeftButton")
    for _, name in ipairs({"OnDragStart", "OnDragStop"}) do
        button:SetScript(name, function()
            local handler = root:GetScript(name)
            if handler then handler(root) end
            if name == "OnDragStop" and ns.Player then ns.Player.Refresh() end
        end)
    end
    if ns.Healing then ns.Healing.Register(button) end
end

-- Puts the button over the top `height` of root, or hides it. Out of combat only.
function Click.Sync(root, height, enabled)
    if InCombatLockdown() then return end
    local left, bottom, width, total, scale
    if enabled then
        local ok, a, b, c, d = pcall(root.GetRect, root)
        if ok then left, bottom, width, total = R.Number(a), R.Number(b), R.Number(c), R.Number(d) end
        scale = R.Number(R.Call(root.GetScale, root))
    end
    if not (left and bottom and width and total and scale) then
        if button then button:Hide() end
        applied = nil
        return
    end
    local key = table.concat({left, bottom, width, total, scale, height}, " ")
    if key == applied then return end
    if not button then create(root) end
    button:SetScale(scale)
    button:SetFrameLevel((R.Number(R.Call(root.GetFrameLevel, root)) or 0) + 3)
    button:ClearAllPoints()
    button:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left + PORTRAIT_WIDTH, bottom + total - height)
    button:SetSize(width - PORTRAIT_WIDTH, height)
    button:Show()
    applied = key
end
