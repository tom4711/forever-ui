local _, ns = ...
local R = ns.Read
local Durability = {}
ns.Durability = Durability

-- Equipment slots that can lose durability (head to ranged; shirt, tabard and ammo have none).
Durability.Slots = {1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18}

local function finite(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- entries = {{slot, current, maximum}, ...}; items without durability are skipped.
function Durability.Summarize(entries)
    local count, sum, lowest, lowestSlot, broken = 0, 0, nil, nil, 0
    for _, entry in ipairs(entries or {}) do
        local current, maximum = entry.current, entry.maximum
        if finite(current) and finite(maximum) and maximum > 0 and current >= 0 then
            local percent = math.min(100, current / maximum * 100)
            count, sum = count + 1, sum + percent
            if current == 0 then broken = broken + 1 end
            if not lowest or percent < lowest then lowest, lowestSlot = percent, entry.slot end
        end
    end
    if count == 0 then return nil end
    return {lowest = lowest, lowestSlot = lowestSlot, average = sum / count, broken = broken, items = count}
end

-- "good" above 50 %, "worn" from the threshold to 50 %, "low" below the threshold, "broken" at 0.
function Durability.Level(summary, threshold)
    if not summary then return nil end
    if summary.broken > 0 then return "broken" end
    if summary.lowest < (threshold or 20) then return "low" end
    if summary.lowest <= 50 then return "worn" end
    return "good"
end

-- Warn once when the lowest item drops below the threshold, again only after a repair.
function Durability.Transition(previousLow, summary, threshold)
    if not threshold or threshold <= 0 then return false, false end
    if not summary then return previousLow == true, false end
    local low = summary.lowest < threshold
    return low, low and not previousLow
end

local events, current, previousLow

function Durability.Read()
    local entries = {}
    for _, slot in ipairs(Durability.Slots) do
        if type(GetInventoryItemDurability) == "function" then
            local ok, value, maximum = pcall(GetInventoryItemDurability, slot)
            if ok then entries[#entries + 1] = {slot = slot, current = R.Number(value), maximum = R.Number(maximum)} end
        end
    end
    return Durability.Summarize(entries)
end

function Durability.Get()
    return current
end

local function slotName(slot)
    local link = R.Call(GetInventoryItemLink, "player", slot)
    if type(link) == "string" then
        local name = link:match("%[(.-)%]")
        if name then return name end
    end
    return ns.L.DURABILITY_ITEM
end

function Durability.LowestItemName()
    return current and current.lowestSlot and slotName(current.lowestSlot)
end

function Durability.Update()
    current = Durability.Read()
    local settings = ns.db.durability
    local threshold = settings.warn and settings.threshold or 0
    local low, warn = Durability.Transition(previousLow, current, threshold)
    previousLow = low
    if warn then
        local message = ns.L.DURABILITY_LOW:format(Durability.LowestItemName(), ns.Format.Number(math.floor(current.lowest)))
        ns.Print(message)
        if UIErrorsFrame then UIErrorsFrame:AddMessage(message, 1, 0.3, 0.2, 1) end
    end
    if ns.Player and ns.Player.SetDurability then ns.Player.SetDurability(current) end
end

function Durability.Refresh()
    if events then Durability.Update() end
end

function Durability.Init()
    if events then return end
    events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_ENTERING_WORLD", "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", Durability.Update)
    Durability.Update()
end
