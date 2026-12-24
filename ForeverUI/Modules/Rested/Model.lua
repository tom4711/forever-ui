local _, ns = ...
local M = {}
ns.RestedModel = M

-- Forever rested rules (third-party guides, Dec 2026): 5 % of a level per 8 hours in
-- a rested area, a quarter of that when logged out elsewhere, capped at 150 % of a level.
-- The Legacy talent "Well Rested" adds 4 % per rank to both rate and cap.
local PER_SECOND = 0.05 / (8 * 3600)
local OUTSIDE = 0.25
local CAP = 1.5
local RANK_STEP = 0.04
local MAX_RANK = 5
local MIN_LEARN_SECONDS = 8 * 3600
-- Neighbouring ranks must predict values at least 0.5 % of a level apart, and the real
-- value must lie within a quarter of that gap, so rounding never picks a wrong rank.
local MIN_GAP = 0.005
local MAX_ERROR = 0.25
local VERSION = 1

local function finite(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function rank(value)
    if finite(value) and value >= 0 and value <= MAX_RANK and value == math.floor(value) then return value end
end

function M.Factor(value)
    return 1 + RANK_STEP * (rank(value) or 0)
end

function M.Rank(entry)
    if rank(entry.manualRank) then return entry.manualRank, "manual" end
    if rank(entry.learnedRank) then return entry.learnedRank, "learned" end
    return nil, "unknown"
end

-- Anything but a stored true or false stays unknown.
local function flag(value)
    if type(value) == "boolean" then return value end
end

local function loadEntry(value)
    if type(value) ~= "table" or type(value.name) ~= "string" or value.name == "" then return end
    if not finite(value.maximum) or value.maximum <= 0 or not finite(value.rested) or value.rested < 0
        or not finite(value.at) then return end
    return {name = value.name, level = finite(value.level) and value.level or nil, maximum = value.maximum,
        rested = value.rested, resting = flag(value.resting), at = value.at, atCap = flag(value.atCap),
        manualRank = rank(value.manualRank), learnedRank = rank(value.learnedRank)}
end

function M.Load(saved)
    local result = {version = VERSION, characters = {}}
    if type(saved) ~= "table" or saved.version ~= VERSION or type(saved.characters) ~= "table" then return result end
    for key, value in pairs(saved.characters) do
        if type(key) == "string" then result.characters[key] = loadEntry(value) end
    end
    return result
end

local function ratePerSecond(maximum, resting, factor)
    return maximum * PER_SECOND * factor * (resting and 1 or OUTSIDE)
end

function M.Estimate(entry, now)
    if type(entry) ~= "table" or not finite(entry.maximum) or entry.maximum <= 0 or not finite(entry.rested) then return end
    if entry.resting ~= true and entry.resting ~= false then return end
    local factor = M.Factor((M.Rank(entry)))
    local cap = entry.maximum * CAP * factor
    local rate = ratePerSecond(entry.maximum, entry.resting == true, factor)
    local elapsed = finite(now) and finite(entry.at) and math.max(0, now - entry.at) or 0
    local start = math.max(0, entry.rested)
    local result = {cap = cap}
    if start >= cap then
        -- Already full when saved: full for at least the time since then.
        result.rested, result.full, result.fullSince = cap, true, elapsed
    else
        local toFull = (cap - start) / rate
        if elapsed >= toFull then
            result.rested, result.full, result.fullSince = cap, true, elapsed - toFull
        else
            result.rested, result.full, result.fullIn = start + rate * elapsed, false, toFull - elapsed
        end
    end
    result.percent = result.rested / entry.maximum * 100
    return result
end

function M.LearnRank(saved, live, now)
    if type(saved) ~= "table" or type(live) ~= "table" or not finite(live.rested) or not finite(now)
        or not finite(saved.at) or not finite(saved.rested) or live.maximum ~= saved.maximum
        or not finite(saved.maximum) or saved.maximum <= 0 or type(saved.resting) ~= "boolean" then return end
    local elapsed = now - saved.at
    if elapsed < MIN_LEARN_SECONDS then return end
    local predicted = {}
    for k = 0, MAX_RANK do
        local factor = M.Factor(k)
        predicted[k] = math.min(saved.maximum * CAP * factor,
            saved.rested + ratePerSecond(saved.maximum, saved.resting == true, factor) * elapsed)
    end
    local best
    for k = 0, MAX_RANK do
        if not best or math.abs(predicted[k] - live.rested) < math.abs(predicted[best] - live.rested) then best = k end
    end
    local gap
    for k = 0, MAX_RANK do
        if k ~= best then
            local distance = math.abs(predicted[k] - predicted[best])
            if not gap or distance < gap then gap = distance end
        end
    end
    if not gap or gap < saved.maximum * MIN_GAP or math.abs(predicted[best] - live.rested) > gap * MAX_ERROR then return end
    return best
end

local function before(a, b)
    local ea, eb = a.estimate, b.estimate
    if ea and not eb then return true end
    if eb and not ea then return false end
    if ea and eb then
        if ea.full ~= eb.full then return ea.full == true end
        if ea.full and ea.fullSince ~= eb.fullSince then return (ea.fullSince or 0) > (eb.fullSince or 0) end
        if not ea.full and ea.fullIn ~= eb.fullIn then return (ea.fullIn or 0) < (eb.fullIn or 0) end
    end
    return (a.name or "") < (b.name or "")
end

function M.Sort(rows)
    table.sort(rows, before)
    return rows
end
