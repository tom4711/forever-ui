local _, ns = ...
local UI, T = ns.UI, ns.Theme

function UI.BuildBindingOptions(parent, options, refreshers)
    local B, L = ns.Bindings, ns.L
    local Shared = ns.SharedKeys
    local capture = UI.CreatePanel(options)
    capture:SetSize(360, 120)
    capture:SetPoint("CENTER")
    capture:SetFrameLevel(options:GetFrameLevel() + 20)
    capture:EnableMouse(true)
    capture:Hide()
    UI.CloseButton(capture, function() capture:Hide() end)
    local title = UI.Text(capture, 15, T.goldLight)
    title:SetPoint("TOPLEFT", 18, -19)
    title:SetWidth(290)
    local instruction = UI.Text(capture, 12, T.text)
    instruction:SetPoint("TOPLEFT", 18, -50)
    instruction:SetWidth(322)
    instruction:SetText(L.BIND_CAPTURE)
    local notice = UI.Text(capture, 11, {1, 0.53, 0.39, 1})
    notice:SetPoint("BOTTOMLEFT", 18, 17)
    notice:SetWidth(322)

    local active, heldKey, combination
    capture:SetScript("OnHide", function()
        active, heldKey, combination = nil, nil, nil
        capture:EnableKeyboard(false)
        capture:UnregisterEvent("PLAYER_REGEN_DISABLED")
    end)
    capture:SetScript("OnEvent", function() capture:Hide() end)
    capture:SetScript("OnKeyDown", function(_, key)
        local candidate = B.ReadKey(key)
        if candidate and not heldKey then heldKey, combination = key, candidate end
    end)
    capture:SetScript("OnKeyUp", function(_, key)
        if key == "ESCAPE" then capture:Hide(); return end
        if key ~= heldKey or not active then return end
        local success, errorText = active.set(combination)
        heldKey, combination = nil, nil
        if success then
            capture:Hide()
            ns.Options.Refresh()
        else
            notice:SetText(errorText)
        end
    end)
    parent:HookScript("OnHide", function() capture:Hide() end)

    local cursor = -4
    local function heading(text)
        if cursor < -4 then cursor = cursor - 12 end
        local label = UI.Text(parent, 15, T.goldLight)
        label:SetPoint("TOPLEFT", 6, cursor)
        label:SetText(text)
        cursor = cursor - 28
    end

    -- row = {label(), detail() or nil, key(), status(), set(key)}
    local function addRow(row)
        local y = cursor
        cursor = cursor - 31
        local text = UI.Text(parent, 12, T.text)
        text:SetPoint("TOPLEFT", 24, row.detail and y or y - 4)
        text:SetWidth(188)
        local detail
        if row.detail then
            detail = UI.Text(parent, 10, T.muted)
            detail:SetPoint("TOPLEFT", 24, y - 14)
            detail:SetWidth(188)
            detail:SetWordWrap(false)
        end

        local assign = UI.Button(parent, "", 108)
        assign:SetSize(108, 25)
        assign:SetPoint("TOPRIGHT", -46, y)
        assign.label:SetWidth(102)
        assign.label:SetJustifyH("CENTER")
        assign:SetScript("OnClick", function()
            if InCombatLockdown() then ns.Print(L.BIND_COMBAT); return end
            active, heldKey, combination = row, nil, nil
            title:SetText(row.label())
            notice:SetText("")
            capture:SetPropagateKeyboardInput(false)
            capture:EnableKeyboard(true)
            capture:RegisterEvent("PLAYER_REGEN_DISABLED")
            capture:Show()
        end)
        assign:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(row.label())
            if row.detail then GameTooltip:AddLine(row.detail(), 0.79, 0.85, 0.84, true) end
            local status = row.status()
            if status then GameTooltip:AddLine(status, 1, 0.65, 0.49, true) end
            GameTooltip:Show()
        end)
        assign:SetScript("OnLeave", function() GameTooltip:Hide() end)

        local clear = UI.Button(parent, "×", 25)
        clear:SetSize(25, 25)
        clear:SetPoint("TOPRIGHT", -13, y)
        UI.Tooltip(clear, L.BIND_CLEAR)
        clear:SetScript("OnClick", function()
            local success, errorText = row.set(nil)
            if not success then ns.Print(errorText) end
            ns.Options.Refresh()
        end)

        local function refresh()
            text:SetText(row.label())
            if detail then detail:SetText(row.detail()) end
            local key = row.key()
            local display = key and GetBindingText and GetBindingText(key, "KEY_", true)
            assign.label:SetText(display and display ~= "" and display or key or L.BIND_ASSIGN)
            clear:SetShown(key ~= nil)
        end
        refreshers[#refreshers + 1] = refresh
        refresh()
    end

    if Shared then
        heading(L.SHARED_HEADING)
        for _, id in ipairs(Shared.Tasks()) do
            addRow({label = function() return Shared.Label(id) end, detail = function() return Shared.Effect(id) end,
                key = function() return Shared.Key(id) end, status = function() return Shared.Status(id) end,
                set = function(key) return Shared.Set(id, key) end})
        end
    end
    local actions = B.Actions()
    if #actions > 0 then heading(Shared and L.SHARED_CLASS_HEADING or L.BIND_HEADING) end
    for _, entry in ipairs(actions) do
        local id = entry[1]
        addRow({label = function() return B.Label(entry) end, key = function() return ns.db.bindings[id] end,
            status = function() return B.Status(id) end, set = function(key) return B.Set(id, key) end})
    end
    return -cursor + 12
end
