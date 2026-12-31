local _, ns = ...

-- "Where was I?": which quests moved last, the player's note and when the short card
-- appears. Pure logic, no WoW API.
local M = {}
ns.JourneyModel = M

local VERSION = 1
local LIST_LIMIT, NOTE_LIMIT = 3, 200

local function text(value)
    return type(value) == "string" and value ~= "" and value or nil
end

local function finite(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge and value or nil
end

-- Plain text only: item links become their name, other escape codes would break the card.
function M.CleanNote(note)
    if type(note) ~= "string" then return nil end
    note = note:gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|T.-|t", ""):gsub("|r", ""):gsub("|", "")
    note = note:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    local letters = 0
    for position = 1, #note do
        local byte = note:byte(position)
        if byte < 128 or byte >= 192 then
            letters = letters + 1
            if letters > NOTE_LIMIT then
                note = note:sub(1, position - 1)
                break
            end
        end
    end
    return text(note)
end

local function loadQuests(saved)
    local quests = {}
    for id, quest in pairs(type(saved) == "table" and saved or {}) do
        if type(id) == "number" and type(quest) == "table" and text(quest.title) then
            quests[id] = {title = quest.title, complete = quest.complete == true, at = finite(quest.at)}
        end
    end
    return quests
end

function M.Load(saved)
    local db = {version = VERSION, characters = {}}
    if type(saved) ~= "table" or saved.version ~= VERSION or type(saved.characters) ~= "table" then return db end
    for key, entry in pairs(saved.characters) do
        if type(key) == "string" and type(entry) == "table" then
            db.characters[key] = {note = M.CleanNote(entry.note), zone = text(entry.zone), subzone = text(entry.subzone),
                quests = loadQuests(entry.quests)}
        end
    end
    return db
end

local function mark(quest)
    local finished, count, loaded = 0, 0, true
    for _, objective in ipairs(quest.objectives) do
        if objective.finished then finished = finished + 1 end
        count = count + (objective.count or 0)
        -- Before the quest data arrives the text is missing or lacks its name (" : 0/10").
        if not objective.text or objective.text:find("^%s*:") then loaded = false end
    end
    return {finished = finished, count = count, total = #quest.objectives, loaded = loaded}
end

local function progressed(before, current)
    if not before.loaded or not current.loaded or before.total ~= current.total then return false end
    return current.finished > before.finished or current.count > before.count
end

-- Stores a complete quest log and stamps the quests that moved since `previous`, the
-- result of the last call. Without it the log is only the baseline of this session.
function M.Observe(entry, previous, quests, now)
    local stored, known, marks = {}, entry.quests or {}, {}
    for _, quest in ipairs(quests) do
        local current, before = mark(quest), previous and previous[quest.id]
        local moved = previous ~= nil and (not before or progressed(before, current))
        stored[quest.id] = {title = quest.title, complete = quest.complete == true,
            at = moved and now or known[quest.id] and known[quest.id].at or nil}
        marks[quest.id] = current
    end
    entry.quests = stored
    return marks
end

-- quests is the live log, or nil while it cannot be read.
function M.Summary(entry, quests)
    entry = entry or {}
    local summary = {note = entry.note, zone = entry.zone, subzone = entry.subzone, readable = quests ~= nil,
        recent = {}, ready = {}, moreReady = 0, open = 0, finished = 0}
    local moved = {}
    for order, quest in ipairs(quests or {}) do
        if quest.complete then
            summary.finished = summary.finished + 1
            if #summary.ready < LIST_LIMIT then summary.ready[#summary.ready + 1] = {title = quest.title}
            else summary.moreReady = summary.moreReady + 1 end
        else
            summary.open = summary.open + 1
            local at = entry.quests and entry.quests[quest.id] and entry.quests[quest.id].at
            if at and not quest.failed then moved[#moved + 1] = {quest = quest, at = at, order = order} end
        end
    end
    table.sort(moved, function(a, b)
        if a.at ~= b.at then return a.at > b.at end
        return a.order < b.order
    end)
    for index = 1, math.min(#moved, LIST_LIMIT) do
        local quest, objectives = moved[index].quest, {}
        for _, objective in ipairs(quest.objectives) do
            if not objective.finished and objective.text then objectives[#objectives + 1] = objective.text end
        end
        summary.recent[index] = {title = quest.title, objectives = objectives}
    end
    return summary
end

-- The last known state of a character that is not logged in, or nil when nothing is known.
function M.Stored(entry)
    if not entry then return nil end
    local open, ready = {}, {}
    for _, quest in pairs(entry.quests or {}) do
        local list = quest.complete and ready or open
        list[#list + 1] = quest
    end
    if not entry.note and not entry.zone and #open + #ready == 0 then return nil end
    local function byTitle(a, b) return a.title < b.title end
    table.sort(ready, byTitle)
    table.sort(open, function(a, b)
        if a.at ~= b.at then return (a.at or 0) > (b.at or 0) end
        return byTitle(a, b)
    end)
    local stored = {note = entry.note, zone = entry.zone, subzone = entry.subzone, open = #open, finished = #ready,
        recent = {}, ready = {}, moreReady = math.max(#ready - LIST_LIMIT, 0)}
    for index = 1, LIST_LIMIT do
        if open[index] and open[index].at then stored.recent[index] = {title = open[index].title} end
        if ready[index] then stored.ready[index] = {title = ready[index].title} end
    end
    return stored
end

function M.Due(settings, lastPlayed, now, note)
    if not settings.enabled then return false end
    if note then return true end
    return lastPlayed ~= nil and now ~= nil and now - lastPlayed >= settings.hours * 3600
end
