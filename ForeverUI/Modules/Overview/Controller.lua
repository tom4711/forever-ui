local _, ns = ...
local R = ns.Read

-- Collects what the overview needs from the crafting and rested stores, opens it and
-- prints the one login line.
local Overview = {}
ns.Overview = Overview

local LINK = "addon:ForeverUI:overview"
-- Item data of other characters is requested first and arrives over the next seconds.
local LOGIN_DELAY = 10
local events

local function craftingOn()
    return ns.db and ns.db.comfort and ns.db.comfort.crafting == true
end

local function characters()
    local db = ForeverUIAltsDB
    return type(db) == "table" and type(db.characters) == "table" and db.characters or {}
end

-- Returns the rows and how many items are still loading.
function Overview.Rows()
    local stored, now, loading = characters(), R.Number(R.Call(time)), 0
    local rested, lists = {}, {}
    for _, row in ipairs(ns.Rested and ns.Rested.Others and ns.Rested.Others() or {}) do rested[row.key] = row end
    if craftingOn() and now then
        for key in pairs(stored) do
            lists[key] = ns.CraftList.Build(stored, key, ns.CraftItems.Info, now)
            loading = math.max(loading, lists[key].loading or 0)
        end
    end
    return ns.OverviewModel.Rows({characters = stored, rested = rested, journeys = ns.Journey and ns.Journey.All(), lists = lists, now = now,
        current = ns.Crafting and ns.Crafting.CurrentKey(),
        coverage = now and ns.CraftCoverage.Rows(stored, now) or nil}), loading
end

function Overview.Toggle()
    if ns.CraftingView then ns.CraftingView.ToggleOverview() end
end

-- The chat line, or nil when there is nothing worth saying.
function Overview.Line()
    local facts = ns.OverviewModel.Facts((Overview.Rows()))
    if #facts == 0 then return nil end
    local texts = {}
    for _, fact in ipairs(facts) do
        texts[#texts + 1] = fact.row.name .. ": " .. ns.OverviewView.Fact(fact.kind, fact.row)
    end
    return "|cffffd16b|H" .. LINK .. "|h[" .. table.concat(texts, " · ") .. "]|h|r"
end

local function announce()
    if not (ns.db and ns.db.comfort and ns.db.comfort.overviewLine) then return end
    local line = Overview.Line()
    if line then ns.Print(line) end
end

function Overview.OnLink(link)
    if link == LINK and ns.CraftingView then ns.CraftingView.Open("overview") end
end

function Overview.Init()
    if events then return end
    events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:SetScript("OnEvent", function(_, _, initial)
        events:UnregisterEvent("PLAYER_ENTERING_WORLD")
        if not initial then return end
        if C_Timer and type(C_Timer.After) == "function" then
            ns.Modules.Call("overview:prepare", Overview.Rows)
            C_Timer.After(LOGIN_DELAY, function() ns.Modules.Call("overview:line", announce) end)
        else
            ns.Modules.Call("overview:line", announce)
        end
    end)
    if type(hooksecurefunc) == "function" and type(SetItemRef) == "function" then
        hooksecurefunc("SetItemRef", function(link) ns.Modules.Call("overview:link", Overview.OnLink, link) end)
    end
end
