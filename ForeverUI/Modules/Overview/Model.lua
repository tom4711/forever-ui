local _, ns = ...

-- Which character is worth logging in: one row per character, merged from the
-- crafting store and the rested store. Pure logic, no WoW API.
local M = {}
ns.OverviewModel = M

local DAY = 86400
local MAIL_DAYS = 7
local LINE_MAIL_DAYS = 3
local LINE_FACTS = 2

local function number(value)
    return type(value) == "number" and value == value and value or nil
end

local function text(value)
    return type(value) == "string" and value or nil
end

-- The crafting store names characters by their key, "Name-Realm".
local function shortName(name)
    return name:match("^([^%-]+)") or name
end

-- Seconds until captured mail is lost, only when that is soon and still ahead.
local function mailLeft(character, now)
    local expires = number(character.mailExpires)
    if not expires or not now then return nil end
    local left = expires - now
    return left > 0 and left <= MAIL_DAYS * DAY and left or nil
end

local function certain(status)
    for _, part in ipairs(status.parts or {}) do
        if part.unknown then return false end
    end
    return status.state == 1 or status.state == 2
end

-- What each character holds for somebody else's craft. The same craft wanted by two
-- recipients needs its material once, so the larger amount counts, not the sum.
local function givesByCharacter(lists)
    local found = {}
    for _, list in pairs(lists or {}) do
        for _, entry in ipairs(list.upgrades or {}) do
            if certain(entry.status) then
                for _, share in ipairs(ns.CraftMaterials.Shares(entry.status, entry.crafter)) do
                    if share.char ~= share.to then
                        local own = found[share.char] or {}
                        found[share.char] = own
                        local id = share.item .. "\0" .. share.to
                        local give = own[id] or {item = share.item, to = share.to, count = 0}
                        own[id] = give
                        give.count = math.max(give.count, share.count)
                    end
                end
            end
        end
    end
    for key, own in pairs(found) do
        local gives = {}
        for _, give in pairs(own) do gives[#gives + 1] = give end
        table.sort(gives, function(a, b)
            if a.count ~= b.count then return a.count > b.count end
            if a.item ~= b.item then return a.item < b.item end
            return a.to < b.to
        end)
        found[key] = gives
    end
    return found
end

local function before(a, b)
    if a.current ~= b.current then return b.current end
    local ra, rb = a.rested, b.rested
    local fa, fb = ra ~= nil and ra.full == true, rb ~= nil and rb.full == true
    if fa ~= fb then return fa end
    if fa and ra.fullSince ~= rb.fullSince then return (ra.fullSince or 0) > (rb.fullSince or 0) end
    if a.upgrades ~= b.upgrades then return a.upgrades > b.upgrades end
    local pa, pb = ra and ra.percent or -1, rb and rb.percent or -1
    if pa ~= pb then return pa > pb end
    if a.name ~= b.name then return a.name < b.name end
    return a.key < b.key
end

-- input: characters (crafting store), rested ({[key] = {name, level, estimate}}), lists
-- ({[key] = CraftList result}), journeys ({[key] = JourneyModel.Stored result}), coverage (CraftCoverage rows), current (key), now.
function M.Rows(input)
    local now = number(input.now)
    local characters, rested, lists = input.characters or {}, input.rested or {}, input.lists or {}
    local journeys = input.journeys or {}
    local rows, byKey = {}, {}
    local function add(key)
        if byKey[key] then return end
        local character = type(characters[key]) == "table" and characters[key] or {}
        local rest = rested[key] or {}
        local row = {key = key, name = shortName(text(character.name) or text(rest.name) or key),
            level = number(character.level) or number(rest.level), class = text(character.class),
            current = key == input.current, rested = rest.estimate, journey = journeys[key], mail = mailLeft(character, now),
            upgrades = 0, upgradeNames = {}, gives = {}, stale = {}, gaps = {}}
        for _, entry in ipairs(lists[key] and lists[key].upgrades or {}) do
            if entry.status.state == 1 then
                row.upgrades = row.upgrades + 1
                row.upgradeNames[row.upgrades] = {name = entry.item.name, id = entry.item.id, crafter = entry.crafter}
            end
        end
        byKey[key] = row
        rows[#rows + 1] = row
    end
    for key in pairs(characters) do add(key) end
    for key in pairs(rested) do add(key) end
    for key in pairs(journeys) do add(key) end
    for key, gives in pairs(givesByCharacter(lists)) do
        if byKey[key] then byKey[key].gives = gives end
    end
    for _, coverage in ipairs(input.coverage or {}) do
        local row = byKey[coverage.key]
        for _, cell in ipairs(row and coverage.cells or {}) do
            if cell.state ~= "ok" then row.gaps[#row.gaps + 1] = cell end
            if cell.state == "stale" then
                row.stale[#row.stale + 1] = {area = cell.area, age = now and number(cell.at) and now - cell.at or nil}
            end
        end
    end
    table.sort(rows, before)
    return rows
end

-- The few things worth a chat line: mail about to be lost, then rested, then upgrades.
-- The current character only counts for its mail; the rest is about switching.
function M.Facts(rows)
    local facts, mails = {}, {}
    for _, row in ipairs(rows) do
        if row.mail and row.mail <= LINE_MAIL_DAYS * DAY then mails[#mails + 1] = row end
    end
    table.sort(mails, function(a, b)
        if a.mail ~= b.mail then return a.mail < b.mail end
        return a.key < b.key
    end)
    local function add(kind, row)
        if #facts < LINE_FACTS then facts[#facts + 1] = {kind = kind, row = row} end
    end
    for _, row in ipairs(mails) do add("mail", row) end
    for _, row in ipairs(rows) do
        if not row.current and row.rested and row.rested.full then add("rested", row) end
    end
    for _, row in ipairs(rows) do
        if not row.current and row.upgrades > 0 and not (row.rested and row.rested.full) then add("upgrades", row) end
    end
    return facts
end
