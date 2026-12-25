local _, ns = ...

local Store = {}
ns.CraftStore = Store

local VERSION = 1

local function table_(value)
    if type(value) == "table" then return value end
    return {}
end

-- Fills in missing fields and replaces fields of the wrong type.
local function normalize(character, key)
    character.items = table_(character.items)
    character.items.bags = table_(character.items.bags)
    character.items.bank = table_(character.items.bank)
    character.items.mail = table_(character.items.mail)
    character.recipes = table_(character.recipes)
    character.professions = table_(character.professions)
    character.equipped = table_(character.equipped)
    character.bags = table_(character.bags)
    character.scanned = table_(character.scanned)
    if type(character.name) ~= "string" then character.name = key end
    return character
end

function Store.Load(saved)
    if type(saved) ~= "table" or saved.version ~= nil and saved.version ~= VERSION then
        return {version = VERSION, characters = {}, mail = {never = {}, always = {}}}
    end
    saved.version = VERSION
    saved.characters = table_(saved.characters)
    for key, character in pairs(saved.characters) do
        saved.characters[key] = normalize(table_(character), key)
    end
    -- Rules of the mail helper: item ids never sent, item ids with a fixed recipient, bank character.
    local mail = table_(saved.mail)
    saved.mail = {never = table_(mail.never), always = table_(mail.always),
        bank = type(mail.bank) == "string" and mail.bank or nil}
    return saved
end

-- The Forever client has no realms and names none; the bare name is the key there.
function Store.Key(name, realm)
    if type(realm) == "string" and realm ~= "" then return name .. "-" .. realm end
    return name
end

function Store.Character(db, key)
    local character = db.characters[key]
    if type(character) ~= "table" then
        character = {}
        db.characters[key] = character
    end
    return normalize(character, key)
end

function Store.Delete(db, key, currentKey)
    if key == currentKey or db.characters[key] == nil then return false end
    db.characters[key] = nil
    return true
end

function Store.List(db)
    local keys = {}
    for key in pairs(db.characters) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b)
        local nameA = db.characters[a].name or a
        local nameB = db.characters[b].name or b
        if nameA ~= nameB then return nameA < nameB end
        return a < b
    end)
    return keys
end
