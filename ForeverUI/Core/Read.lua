local _, ns = ...
ns.Read = {}
local function secret(value)
    return issecretvalue and issecretvalue(value)
end
function ns.Read.Number(value)
    if secret(value) or type(value) ~= "number" then return nil end
    if value ~= value or value == math.huge or value == -math.huge then return nil end
    return value
end
function ns.Read.Boolean(value)
    if secret(value) or type(value) ~= "boolean" then return nil end
    return value
end

function ns.Read.Try(fn,...)
    if type(fn)~="function" then return false,nil end
    local ok,value=pcall(fn,...)
    if not ok or secret(value) then return false,nil end
    if type(value)=="table" and issecrettable and issecrettable(value) then return false,nil end
    return true,value
end
function ns.Read.Call(fn,...)
    local ok,value=ns.Read.Try(fn,...)
    if ok then return value end
end

function ns.Read.SpellKnown(id)
    local R = ns.Read
    return R.Boolean(R.Call(C_SpellBook and C_SpellBook.IsSpellKnown, id)) == true
        or R.Boolean(R.Call(IsPlayerSpell, id)) == true
        or R.Boolean(R.Call(IsSpellKnown, id)) == true
end

-- Pet abilities such as Spell Lock live in the pet spell book.
function ns.Read.PetSpellKnown(id)
    local R = ns.Read
    local book = C_SpellBook and C_SpellBook.IsSpellKnown
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
    if type(book) == "function" and bank ~= nil and R.Boolean(R.Call(book, id, bank)) == true then return true end
    return R.Boolean(R.Call(IsSpellKnown, id, true)) == true
end

local function text(value)
    if secret(value) or type(value) ~= "string" or value == "" then return nil end
    return value
end

function ns.Read.SpellName(id)
    local R = ns.Read
    return text(R.Call(C_Spell and C_Spell.GetSpellName, id))
end

-- {[name] = spellID} of the learned active spells, or nil while the book cannot be read.
function ns.Read.SpellBook()
    local R = ns.Read
    local book = C_SpellBook
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local spellType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
    if not book or bank == nil or spellType == nil then return nil end
    local lines = R.Number(R.Call(book.GetNumSpellBookSkillLines))
    if not lines or lines < 1 then return nil end
    local known = {}
    for index = 1, lines do
        local line = R.Call(book.GetSpellBookSkillLineInfo, index)
        local offset = type(line) == "table" and R.Number(line.itemIndexOffset)
        local count = type(line) == "table" and R.Number(line.numSpellBookItems)
        if not offset or not count then return nil end
        for slot = offset + 1, offset + count do
            local item = R.Call(book.GetSpellBookItemInfo, slot, bank)
            if type(item) == "table" and R.Number(item.itemType) == spellType and R.Boolean(item.isPassive) ~= true
                and R.Boolean(item.isOffSpec) ~= true then
                local id = R.Number(item.spellID)
                local name = id and R.SpellName(id) or text(item.name)
                if name and id then known[name] = id end
            end
        end
    end
    return next(known) and known or nil
end
