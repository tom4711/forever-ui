local _, ns = ...
local R = ns.Read
local Raid = {}
ns.Raid = Raid

local live, demo, events, stock
local preview, listening = false, false
local threatPending = false

local UNIT_EVENTS = {"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_CONNECTION", "UNIT_FLAGS", "UNIT_AURA",
    "UNIT_PHASE", "UNIT_IN_RANGE_UPDATE", "UNIT_THREAT_SITUATION_UPDATE"}
local ALL_EVENTS = {"PLAYER_TARGET_CHANGED", "UNIT_THREAT_LIST_UPDATE", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED"}

-- Group of every member: a number, false when unreadable, nil without a member.
local function groups()
    local result = {}
    for index = 1, ns.RaidModel.Size do
        if R.Boolean(R.Call(UnitExists, "raid" .. index)) == true then
            local group = R.Number(R.Call(function() return (select(3, GetRaidRosterInfo(index))) end))
            result[index] = group or false
        end
    end
    return result
end

local function listen(wanted)
    if wanted == listening then return end
    listening = wanted
    for _, list in ipairs({UNIT_EVENTS, ALL_EVENTS}) do
        for _, event in ipairs(list) do
            if wanted then pcall(events.RegisterEvent, events, event) else pcall(events.UnregisterEvent, events, event) end
        end
    end
end

local function layout()
    local config = ns.db.raid
    local enabled = config.enabled == true and not preview
    local inRaid = R.Boolean(R.Call(IsInRaid)) == true
    -- The forty secure buttons are only made once they are needed.
    if enabled and inRaid and not live then live = ns.RaidView.Create(false) end
    if live then
        live.ApplySettings(config)
        live.SetLive(enabled)
        if enabled and inRaid then live.Layout(groups()) end
        if not live.frame.dragging then ns.UI.Place(live.frame, "raid") end
    end
    if preview and config.enabled then
        if not demo then demo = ns.RaidView.Create(true) end
        if not demo.frame.dragging then ns.UI.Place(demo.frame, "raid") end
        demo.ShowPreview()
    elseif demo then
        demo.frame:Hide()
    end
    listen(enabled and inRaid)
    stock(enabled and inRaid and config.replaceBlizzard == true)
    if live then live.Render() end
end

function Raid.Refresh()
    if not events then return end
    ns.CombatQueue.Request("raid", layout)
    if InCombatLockdown() and live then live.Render() end
end

function Raid.SetPreview(enabled) preview = enabled == true end

-- Threat lists change many times a second in a raid fight.
local function threatLater()
    if threatPending then return end
    if not C_Timer or type(C_Timer.After) ~= "function" then live.Render("UNIT_THREAT_SITUATION_UPDATE"); return end
    threatPending = true
    C_Timer.After(0.3, function()
        threatPending = false
        ns.Modules.Call("raid:threat", live.Render, "UNIT_THREAT_SITUATION_UPDATE")
    end)
end

local function onEvent(_, event, unit)
    if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED"
        or (event == "ADDON_LOADED" and unit == "Blizzard_CompactRaidFrames") then
        Raid.Refresh()
    elseif not live or event == "ADDON_LOADED" then
        return
    elseif event == "UNIT_THREAT_LIST_UPDATE" then
        threatLater()
    elseif event == "PLAYER_TARGET_CHANGED" then
        live.Render(event)
    elseif event == "PLAYER_REGEN_ENABLED" then
        live.Render()
    elseif type(unit) == "string" and not (issecretvalue and issecretvalue(unit)) and unit:find("^raid%d+$") then
        live.Render(event, unit)
    end
end

function Raid.Init()
    if events then return end
    stock = ns.StockFrames.New({"CompactRaidFrameContainer"})
    events = CreateFrame("Frame")
    for _, event in ipairs({"GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "ADDON_LOADED"}) do events:RegisterEvent(event) end
    events:SetScript("OnEvent", function(...) ns.Modules.Call("raid:event", onEvent, ...) end)
    Raid.Refresh()
end
