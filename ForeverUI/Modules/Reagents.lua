local _, ns = ...
local R = ns.Read
local Reagents = {}
ns.Reagents = Reagents

-- Each group lists spell ranks from highest to lowest with the reagent each rank uses.
-- Only the highest known rank counts, so a level 60 druid is not warned about Maple Seeds.
-- Spell IDs follow the classic client and still need a check on Forever.
Reagents.Groups = {
    WARLOCK = {
        {key = "SOUL_SHARD", ranks = {{spells = {697, 693, 6201, 5784}, item = 6265}}},
    },
    MAGE = {
        {key = "RUNE_TELEPORT", ranks = {{spells = {3561, 3562, 3565, 3567, 3563, 3566}, item = 17031}}},
        {key = "RUNE_PORTAL", ranks = {{spells = {10059, 11416, 11419, 11417, 11418, 11420}, item = 17032}}},
        {key = "ARCANE_POWDER", ranks = {{spells = {23028}, item = 17020}}},
    },
    PRIEST = {
        {key = "CANDLE", ranks = {{spells = {21564}, item = 17029}, {spells = {21562}, item = 17028}}},
    },
    PALADIN = {
        {key = "SYMBOL_KINGS", ranks = {{spells = {25782, 25894, 25898, 25890, 25895, 25899}, item = 21177}}},
        {key = "SYMBOL_DIVINITY", ranks = {{spells = {19752}, item = 17033}}},
    },
    DRUID = {
        {key = "REBIRTH", ranks = {
            {spells = {20748}, item = 17038}, {spells = {20747}, item = 17037}, {spells = {20742}, item = 17036},
            {spells = {20739}, item = 17035}, {spells = {20484}, item = 17034},
        }},
        {key = "GIFT", ranks = {{spells = {21850}, item = 17026}, {spells = {21849}, item = 17021}}},
    },
    SHAMAN = {
        {key = "ANKH", ranks = {{spells = {20608}, item = 17030}}},
    },
    ROGUE = {
        {key = "FLASH_POWDER", ranks = {{spells = {1856, 1857}, item = 5140}}},
        {key = "BLINDING_POWDER", ranks = {{spells = {2094}, item = 5530}}},
    },
}

-- Returns {key, item} for every group whose spell the player knows.
function Reagents.Needed(groups, known)
    local needed = {}
    for _, group in ipairs(groups or {}) do
        for _, rank in ipairs(group.ranks) do
            local found
            for _, spell in ipairs(rank.spells) do
                if known(spell) then found = true; break end
            end
            if found then
                needed[#needed + 1] = {key = group.key, item = rank.item}
                break
            end
        end
    end
    return needed
end

-- Same rule as the hunter ammo warning: warn once when the count drops below the threshold.
function Reagents.Transition(previousLow, count, threshold)
    if not threshold or threshold <= 0 then return false, false end
    if type(count) ~= "number" or count < 0 then return previousLow == true, false end
    local low = count < threshold
    return low, low and not previousLow
end

local events, groups
local lowState = {}

local function itemCount(item)
    return R.Number(R.Call(C_Item and C_Item.GetItemCount or GetItemCount, item, false, false, false, false))
end

local function itemName(item, key)
    local name = R.Call(C_Item and C_Item.GetItemNameByID, item)
    if type(name) == "string" and name ~= "" then return name end
    if C_Item and C_Item.RequestLoadItemDataByID then R.Call(C_Item.RequestLoadItemDataByID, item) end
    return ns.L["REAGENT_" .. key] or tostring(item)
end

function Reagents.Check()
    if not groups or not ns.db.reagents.enabled then return end
    local threshold = ns.db.reagents.threshold
    for _, entry in ipairs(Reagents.Needed(groups, R.SpellKnown)) do
        local count = itemCount(entry.item)
        local low, warn = Reagents.Transition(lowState[entry.item], count, threshold)
        lowState[entry.item] = low
        if warn then
            local message = ns.L.REAGENT_LOW:format(itemName(entry.item, entry.key), ns.Format.Number(count))
            ns.Print(message)
            if UIErrorsFrame then UIErrorsFrame:AddMessage(message, 1, 0.3, 0.2, 1) end
        end
    end
end

function Reagents.Refresh()
    if not groups then return end
    if not ns.db.reagents.enabled then lowState = {} end
    Reagents.Check()
end

function Reagents.Init()
    if events then return end
    local _, class = UnitClass("player")
    groups = Reagents.Groups[class]
    if not groups then return end
    events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "SPELLS_CHANGED"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", Reagents.Check)
end
