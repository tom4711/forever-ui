local _, ns = ...

-- Reads quest log and place of the current character for "Where was I?" and keeps the notes.
local R, Model = ns.Read, ns.JourneyModel
local Journey = {}
ns.Journey = Journey

local QUEST_DELAY = 0.5
-- After a hearthstone the zone changes before the client reports the inn.
local PLACE_DELAY = 2
local MAX_ENTRIES = 1000
local PLACE_EVENTS = {ZONE_CHANGED = true, ZONE_CHANGED_NEW_AREA = true, ZONE_CHANGED_INDOORS = true,
    PLAYER_UPDATE_RESTING = true, PLAYER_CONTROL_GAINED = true}
local events, marks
local login = false
local pending = {}

local function text(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return type(value) == "string" and value ~= "" and value or nil
end

local function now()
    return R.Number(R.Call(time))
end

-- The stored entry of a character, the current one without a key; nil without a database or name.
local function entryOf(key)
    key = key or ns.Crafting and ns.Crafting.CurrentKey()
    if type(ForeverUIJourneyDB) ~= "table" or not key then return nil end
    local entry = ForeverUIJourneyDB.characters[key]
    if not entry then
        entry = {quests = {}}
        ForeverUIJourneyDB.characters[key] = entry
    end
    return entry
end

local function current() return entryOf() end

local function objectives(id)
    local list = {}
    local found = R.Call(C_QuestLog.GetQuestObjectives, id)
    for _, objective in ipairs(type(found) == "table" and found or {}) do
        if type(objective) == "table" then
            list[#list + 1] = {text = text(objective.text), finished = R.Boolean(objective.finished) == true,
                count = R.Number(objective.numFulfilled)}
        end
    end
    return list
end

-- The whole quest log in its order, or nil while any part of it is missing.
local function readLog()
    if not C_QuestLog or type(C_QuestLog.GetNumQuestLogEntries) ~= "function" then return nil end
    local ok, count, expected = pcall(C_QuestLog.GetNumQuestLogEntries)
    count, expected = ok and R.Number(count), ok and R.Number(expected)
    if not count or not expected or count > MAX_ENTRIES then return nil end
    local quests, found = {}, 0
    for index = 1, count do
        local info = R.Call(C_QuestLog.GetInfo, index)
        if type(info) ~= "table" then return nil end
        if R.Boolean(info.isHeader) ~= true then
            local id, title = R.Number(info.questID), text(info.title)
            local complete = id and R.Boolean(R.Call(C_QuestLog.IsComplete, id))
            if not id or not title or complete == nil then return nil end
            found = found + 1
            if R.Boolean(info.isHidden) ~= true then
                quests[#quests + 1] = {id = id, title = title, complete = complete,
                    failed = R.Boolean(R.Call(C_QuestLog.IsFailed, id)) == true, objectives = objectives(id)}
            end
        end
    end
    return found == expected and quests or nil
end

local function changed()
    if ns.CheatSheet and ns.CheatSheet.JourneyChanged then ns.CheatSheet.JourneyChanged() end
end

local function captureQuests()
    local entry, quests = current(), readLog()
    if not entry or not quests then return end
    marks = Model.Observe(entry, marks, quests, now())
    changed()
end

local function capturePlace()
    local entry = current()
    if not entry or R.Boolean(R.Call(IsResting)) ~= false or R.Boolean(R.Call(UnitOnTaxi, "player")) ~= false then return end
    local zone = text(R.Call(GetRealZoneText))
    if not zone then return end
    local subzone = text(R.Call(GetSubZoneText))
    if subzone == zone then subzone = nil end
    entry.zone, entry.subzone = zone, subzone
end

local function schedule(name, delay, fn)
    if pending[name] then return end
    pending[name] = true
    C_Timer.After(delay, function()
        pending[name] = nil
        ns.Modules.Call("journey:" .. name, fn)
    end)
end

-- What the card shows, or nil while the section is switched off.
function Journey.Summary()
    if not ns.db.journey.enabled then return nil end
    return Model.Summary(current(), readLog())
end

function Journey.Due(stamp)
    local entry = current()
    return login and Model.Due(ns.db.journey, ns.db.cheatSheet.lastPlayed, stamp, entry and entry.note)
end

-- {[key] = stored state} of every character, empty while the section is switched off.
function Journey.All()
    local all = {}
    if not ns.db.journey.enabled or type(ForeverUIJourneyDB) ~= "table" then return all end
    for key, entry in pairs(ForeverUIJourneyDB.characters) do all[key] = Model.Stored(entry) end
    return all
end

-- Without a key the note belongs to the current character.
function Journey.SetNote(note, key)
    local entry = entryOf(key)
    if not entry then return false end
    entry.note = Model.CleanNote(note)
    changed()
    return true
end

-- "/fui note <Text>" stores a note, "/fui note" opens the card.
function Journey.Command(note)
    if not Model.CleanNote(note) then
        if ns.CheatSheet then ns.CheatSheet.ShowJourney() end
    elseif Journey.SetNote(note) then
        ns.Print(ns.L.JN_SAVED:format(current().note))
    end
end

function Journey.Forget(key)
    if type(ForeverUIJourneyDB) ~= "table" or key == (ns.Crafting and ns.Crafting.CurrentKey()) then return end
    ForeverUIJourneyDB.characters[key] = nil
end

function Journey.Init()
    if events or not (C_Timer and C_Timer.After) then return end
    events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED"}) do
        pcall(events.RegisterEvent, events, event)
    end
    for event in pairs(PLACE_EVENTS) do pcall(events.RegisterEvent, events, event) end
    events:SetScript("OnEvent", function(_, event, initial)
        if event == "PLAYER_ENTERING_WORLD" and initial == true then login = true end
        if event == "PLAYER_ENTERING_WORLD" or PLACE_EVENTS[event] then schedule("place", PLACE_DELAY, capturePlace) end
        if not PLACE_EVENTS[event] then schedule("quests", QUEST_DELAY, captureQuests) end
    end)
end
