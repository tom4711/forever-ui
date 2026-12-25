local _, ns = ...

-- Auction prices the player already has from Mastercraft. Its saved table is no official
-- interface: it is only read, every field is checked, and whatever does not fit is unknown.
local Prices = {}
ns.MailPrices = Prices

local MAX_AGE = 3 * 86400

local function number(value)
    if issecretvalue and issecretvalue(value) or type(value) ~= "number" or value ~= value then return nil end
    return value
end

local function table_(value)
    if type(value) == "table" and not (issecrettable and issecrettable(value)) then return value end
end

local function unknown() end

-- The price book of the own faction; with more than one it is not clear which realm counts.
local function findBook(db, faction)
    local books = table_(db) and table_(db.prices)
    if not books or type(faction) ~= "string" then return nil end
    local found
    for key, book in pairs(books) do
        if type(key) == "string" and key:sub(-#faction - 1) == "-" .. faction then
            if found then return nil end
            found = book
        end
    end
    return table_(found) and table_(found.items)
end

-- Returns price(itemID) -> lowest buyout in copper and how many are listed, or nil.
function Prices.Reader(db, faction, now)
    local items = findBook(db, faction)
    now = number(now)
    if not items or not now then return unknown end
    return function(id)
        local entry = table_(items[id])
        if not entry or entry.gone or entry.nt then return nil end
        local price, at, count = number(entry.p), number(entry.t), number(entry.n)
        if not price or price <= 0 or not at or now - at > MAX_AGE or not count then return nil end
        return price, count
    end
end
