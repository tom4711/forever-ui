local _, ns = ...
local UI, T = ns.UI, ns.Theme

local ROW_HEIGHT = 30

local function comboLabel(combo)
    local L, M = ns.L, ns.HealingModel
    local modifier, button = M.SplitCombo(combo)
    if not modifier then return L.HEAL_COMBO_NONE end
    local prefix = modifier == "shift-" and L.MOD_SHIFT or modifier == "ctrl-" and L.MOD_CTRL
        or modifier == "alt-" and L.MOD_ALT or ""
    return prefix .. L["MOUSE_" .. button]
end
UI.HealComboLabel = comboLabel

local function report(ok, message)
    if not ok and message then ns.Print(message) end
    ns.Options.Refresh()
end

-- Rows for the healing list: action and click per slot. Keys live in the key column.
function UI.BuildHealingOptions(parent, y, refreshers)
    local L, H, M = ns.L, ns.Healing, ns.HealingModel
    if not (H and H.Slots and H.Slots()) then return 0 end
    local hint = UI.Text(parent, 11, T.muted)
    hint:SetPoint("TOPLEFT", 24, y)
    hint:SetWidth(360)
    hint:SetText(L.HEAL_HINT)
    local top = y - 44
    for index = 1, M.SlotCount do
        local rowY = top - (index - 1) * ROW_HEIGHT
        local number = UI.Text(parent, 12, T.muted)
        number:SetPoint("TOPLEFT", 24, rowY - 6)
        number:SetText(tostring(index))

        local action = UI.Button(parent, "", 160)
        action:SetSize(160, 25)
        action:SetPoint("TOPLEFT", 40, rowY)
        action:SetScript("OnClick", function()
            if not MenuUtil or not MenuUtil.CreateContextMenu then ns.Print(L.SET_MENU_UNAVAILABLE); return end
            MenuUtil.CreateContextMenu(action, function(_, root)
                local function radio(value)
                    root:CreateRadio(H.ActionLabel(value), function() return H.Slots()[index].action == value end,
                        function() report(H.SetAction(index, value)) end)
                end
                radio(nil); radio("target"); radio("menu")
                for _, entry in ipairs(H.Catalog()) do radio(entry.key) end
            end)
        end)

        local combo = UI.Button(parent, "", 120)
        combo:SetSize(120, 25)
        combo:SetPoint("TOPLEFT", 206, rowY)
        combo:SetScript("OnClick", function()
            if not MenuUtil or not MenuUtil.CreateContextMenu then ns.Print(L.SET_MENU_UNAVAILABLE); return end
            MenuUtil.CreateContextMenu(combo, function(_, root)
                root:CreateRadio(L.HEAL_COMBO_NONE, function() return H.Slots()[index].combo == nil end,
                    function() report(H.SetCombo(index, nil)) end)
                for _, value in ipairs(M.Combos) do
                    root:CreateRadio(comboLabel(value), function() return H.Slots()[index].combo == value end,
                        function() report(H.SetCombo(index, value)) end)
                end
            end)
        end)

        local status = UI.Text(parent, 10, T.muted)
        status:SetPoint("TOPLEFT", 332, rowY - 7)
        status:SetWidth(64)
        status:SetWordWrap(false)

        refreshers[#refreshers + 1] = function()
            local slot = H.Slots()[index]
            action.label:SetText(H.ActionLabel(slot.action))
            combo.label:SetText(comboLabel(slot.combo))
            status:SetText(H.IsUsable(slot.action) and "" or L.HEAL_NOT_LEARNED)
        end
    end
    return (y - top) + M.SlotCount * ROW_HEIGHT + 6
end
