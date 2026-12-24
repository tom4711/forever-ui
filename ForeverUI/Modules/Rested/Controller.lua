local _, ns = ...
local R, M = ns.Read, ns.RestedModel
local Rested = {}
ns.Rested = Rested

local events, ready, currentKey, announced

local function db() return ForeverUIRestedDB end
local function now() return R.Number(R.Call(GetServerTime)) or R.Number(R.Call(time)) end

local function key()
    local name = R.Call(UnitName, "player")
    if type(name) ~= "string" or name == "" then return end
    local realm = R.Call(GetRealmName)
    if type(realm) == "string" and realm ~= "" then return name .. "-" .. realm, name end
    return nil, name
end

-- Live values, or nil when the client does not deliver usable XP data.
local function snapshot()
    local maximum = R.Number(R.Call(UnitXPMax, "player"))
    if not maximum or maximum <= 0 then return end
    local ok, rested = R.Try(GetXPExhaustion)
    if ok and rested == nil then rested = 0 else rested = R.Number(rested) end
    if not rested or rested < 0 then return end
    local level = R.Number(R.Call(UnitLevel, "player"))
    local cap = R.Number(R.Call(GetMaxPlayerLevel))
    local resting = R.Boolean(R.Call(IsResting))
    local atCap
    if level ~= nil and cap ~= nil then atCap = level >= cap end
    return {level = level, maximum = maximum, rested = rested, resting = resting,
        at = now(), atCap = atCap}
end

local function record()
    local data = db()
    if not ready or type(data) ~= "table" or not currentKey then return end
    local live = snapshot()
    if not live or not live.at then return end
    local _, name = key()
    local entry = data.characters[currentKey] or {}
    entry.name, entry.level, entry.maximum, entry.rested = name or entry.name, live.level, live.maximum, live.rested
    -- Unreadable resting is stored as unknown; an older value would skew the forecast.
    entry.resting, entry.at = live.resting, live.at
    if live.atCap ~= nil then entry.atCap = live.atCap end
    data.characters[currentKey] = entry
end

-- Matches "Name-Realm" exactly, or a bare name when only one character carries it.
local function find(name)
    local data = db()
    if type(name) ~= "string" or type(data) ~= "table" then return end
    local wanted = name:lower()
    local foundKey, foundEntry, count = nil, nil, 0
    for entryKey, entry in pairs(data.characters) do
        if entryKey:lower() == wanted then return entryKey, entry end
        if entry.name:lower() == wanted then foundKey, foundEntry, count = entryKey, entry, count + 1 end
    end
    if count == 1 then return foundKey, foundEntry end
end

function Rested.Others(stamp)
    local rows, data = {}, db()
    if type(data) ~= "table" then return rows end
    stamp = stamp or now()
    for entryKey, entry in pairs(data.characters) do
        if entryKey ~= currentKey and not entry.atCap then
            local _, source = M.Rank(entry)
            rows[#rows + 1] = {key = entryKey, name = entry.name, level = entry.level,
                estimate = M.Estimate(entry, stamp), rankSource = source}
        end
    end
    return M.Sort(rows)
end

function Rested.CurrentFactor()
    local data = db()
    local entry = type(data) == "table" and currentKey and data.characters[currentKey]
    return M.Factor(entry and (M.Rank(entry)) or nil)
end

function Rested.CurrentRank()
    local entry = type(db()) == "table" and currentKey and db().characters[currentKey]
    if entry then return M.Rank(entry) end
end

local function validRank(rank)
    return rank == nil or type(rank) == "number" and rank >= 0 and rank <= 5 and rank == math.floor(rank)
end

function Rested.SetRank(name, rank)
    if not validRank(rank) then return false end
    local _, entry = find(name)
    if not entry then return false end
    entry.manualRank = rank
    return true
end

function Rested.SetCurrentRank(rank)
    local data = db()
    local entry = validRank(rank) and type(data) == "table" and currentKey and data.characters[currentKey]
    if not entry then return false end
    entry.manualRank = rank
    return true
end

function Rested.Forget(name)
    local entryKey = find(name)
    if not entryKey or entryKey == currentKey then return false end
    db().characters[entryKey] = nil
    return true
end

-- "/fui rested rank <Name> <0-5|?>" and "/fui rested forget <Name>".
function Rested.Command(message)
    local L = ns.L
    local name, value = message:match("^%s*rank%s+(%S+)%s+(%S+)%s*$")
    if name then
        local rank = value ~= "?" and tonumber(value) or nil
        if (value == "?" or rank) and Rested.SetRank(name, rank) then
            ns.Print(L.RESTED_RANK_SET:format(name, value))
            return true
        end
        ns.Print(L.RESTED_COMMAND_HELP)
        return false
    end
    name = message:match("^%s*forget%s+(%S+)%s*$")
    if name and Rested.Forget(name) then ns.Print(L.RESTED_FORGOTTEN:format(name)); return true end
    if name then ns.Print(L.RESTED_UNKNOWN_CHARACTER:format(name)); return false end
    ns.Print(L.RESTED_COMMAND_HELP)
    return false
end

local function learn(entry, live)
    if not entry or not live then return end
    local rank = M.LearnRank(entry, live, live.at)
    if rank == nil then return end
    entry.learnedRank = rank
    if entry.manualRank ~= nil and entry.manualRank ~= rank then
        ns.Print(ns.L.RESTED_RANK_MISMATCH:format(entry.name, rank, entry.manualRank))
    end
end

local function announce()
    if announced then return end
    announced = true
    local parts = {}
    for _, row in ipairs(Rested.Others()) do
        if row.estimate and row.estimate.full then
            parts[#parts + 1] = ns.L.RESTED_FULL_ENTRY:format(row.name, ns.Format.Span(row.estimate.fullSince))
        end
    end
    if #parts > 0 then ns.Print(ns.L.RESTED_OTHERS_FULL:format(table.concat(parts, ", "))) end
end

function Rested.Init()
    if events then return end
    events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "PLAYER_UPDATE_RESTING",
        "UPDATE_EXHAUSTION", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP"}) do events:RegisterEvent(event) end
    events:SetScript("OnEvent", function(_, event, initial)
        if event == "PLAYER_ENTERING_WORLD" then
            if not ready then
                currentKey = key()
                local data = db()
                if type(data) == "table" and currentKey then learn(data.characters[currentKey], snapshot()) end
                ready = true
            end
            record()
            if initial then announce() end
        else
            record()
        end
    end)
end
