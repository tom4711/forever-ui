local ns = {}
loadAddon("Modules/Journey/Model.lua", ns)
local M = ns.JourneyModel

local function quest(id, count, options)
    options = options or {}
    return {id = id, title = "Q" .. id, complete = options.complete or false, failed = options.failed or false,
        objectives = {{text = "Wolf: " .. count .. "/10", finished = options.done or false, count = count}}}
end
local function titles(list)
    local found = {}
    for index, item in ipairs(list) do found[index] = item.title end
    return table.concat(found, ",")
end

test("the first quest log is a baseline and later progress orders the quests", function()
    local entry = {}
    local first = {quest(1, 0), quest(2, 3), quest(3, 5), quest(4, 0)}
    local marks = M.Observe(entry, nil, first, 100)
    assert(#M.Summary(entry, first).recent == 0, "nothing was worked on yet")
    local second = {quest(1, 1), quest(2, 3), quest(3, 4), quest(4, 0)}
    marks = M.Observe(entry, marks, second, 200)
    assert(titles(M.Summary(entry, second).recent) == "Q1", "a lower count is no progress")
    local third = {quest(1, 1), quest(2, 3, {done = true}), quest(3, 4), quest(4, 0), quest(5, 0)}
    marks = M.Observe(entry, marks, third, 300)
    assert(titles(M.Summary(entry, third).recent) == "Q2,Q5,Q1", "finished objectives and accepted quests count")
    local fourth = {quest(1, 1), quest(3, 4), quest(4, 1), quest(5, 1)}
    M.Observe(entry, marks, fourth, 400)
    assert(titles(M.Summary(entry, fourth).recent) == "Q4,Q5,Q1" and not entry.quests[2], "removed quests vanish")
    -- A new session starts with a baseline and keeps the order.
    M.Observe(entry, nil, fourth, 900)
    assert(titles(M.Summary(entry, fourth).recent) == "Q4,Q5,Q1")
end)

test("objectives that load late are no progress", function()
    local entry, late = {}, {quest(1, 0), quest(2, 0)}
    late[1].objectives = {}
    late[2].objectives[1].text = " : 0/10"
    local marks = M.Observe(entry, nil, late, 100)
    local loaded = {quest(1, 7), quest(2, 7)}
    marks = M.Observe(entry, marks, loaded, 200)
    assert(#M.Summary(entry, loaded).recent == 0)
    loaded = {quest(1, 8), quest(2, 7)}
    M.Observe(entry, marks, loaded, 300)
    assert(titles(M.Summary(entry, loaded).recent) == "Q1")
end)

test("the summary separates finished quests and shows open objectives only", function()
    local entry = {zone = "Silberwald", subzone = "Das Grabmal", note = "Stoff farmen"}
    local log = {}
    for id = 1, 5 do log[id] = quest(id, 10, {complete = true}) end
    log[6] = quest(6, 7)
    log[6].objectives[2] = {text = "Kiste: 1/1", finished = true, count = 1}
    log[7] = quest(7, 0, {failed = true})
    M.Observe(entry, {}, log, 100)
    local s = M.Summary(entry, log)
    assert(s.readable and s.open == 2 and s.finished == 5 and titles(s.ready) == "Q1,Q2,Q3" and s.moreReady == 2)
    assert(titles(s.recent) == "Q6" and #s.recent[1].objectives == 1 and s.recent[1].objectives[1] == "Wolf: 7/10")
    assert(s.zone == "Silberwald" and s.subzone == "Das Grabmal" and s.note == "Stoff farmen")
end)

test("without a readable log the stored place and note still show", function()
    local s = M.Summary({zone = "Silberwald", note = "x"}, nil)
    assert(not s.readable and s.zone == "Silberwald" and s.note == "x" and #s.recent == 0 and #s.ready == 0)
    assert(M.Summary(nil, nil).readable == false)
end)

test("notes lose links and codes and are cut without splitting a letter", function()
    assert(M.CleanNote("  Stoff\nfür  Nixie ") == "Stoff für Nixie")
    assert(M.CleanNote("5x |cff1eff00|Hitem:2589::|h[Leinenstoff]|h|r holen |T1:0|t") == "5x [Leinenstoff] holen")
    assert(M.CleanNote("a|b") == "ab" and M.CleanNote("  ") == nil and M.CleanNote(nil) == nil)
    assert(M.CleanNote(("ä"):rep(250)) == ("ä"):rep(200))
end)

test("the short card is due after hours or with a note", function()
    local settings = {enabled = true, hours = 8}
    assert(not M.Due(settings, 1000, 1000 + 8 * 3600 - 1, nil) and M.Due(settings, 1000, 1000 + 8 * 3600, nil))
    assert(M.Due(settings, 1000, 1001, "x") and M.Due(settings, nil, nil, "x"))
    assert(not M.Due(settings, nil, 5000, nil) and not M.Due(settings, 1000, nil, nil))
    assert(not M.Due({enabled = false, hours = 8}, 1000, 1000000, "x"))
end)

test("broken saved data is dropped, valid data stays", function()
    assert(next(M.Load("x").characters) == nil and next(M.Load({version = 9, characters = {A = {}}}).characters) == nil)
    local db = M.Load({version = 1, characters = {A = {note = "|cffx", zone = 5, quests = {[1] = {at = "x"}, [2] = {title = "T", at = 5}, k = 1}}, B = 3}})
    assert(db.characters.B == nil and db.characters.A.zone == nil and db.characters.A.quests.k == nil)
    assert(db.characters.A.quests[1] == nil and db.characters.A.quests[2].at == 5)
end)

test("a stored entry lists the last and the finished quests of another character", function()
    assert(M.Stored(nil) == nil and M.Stored({quests = {}}) == nil)
    local s = M.Stored({note = "Leder verkaufen", zone = "Silberwald", subzone = "Das Grabmal", quests = {
        [1] = {title = "A", at = 5}, [2] = {title = "B", at = 9}, [3] = {title = "C", at = 7}, [4] = {title = "D", at = 6}, [5] = {title = "E"},
        [6] = {title = "Z", complete = true}, [7] = {title = "Y", complete = true, at = 1}, [8] = {title = "X", complete = true},
        [9] = {title = "W", complete = true}}})
    assert(titles(s.recent) == "B,C,D" and titles(s.ready) == "W,X,Y" and s.moreReady == 1)
    assert(s.open == 5 and s.finished == 4 and s.note == "Leder verkaufen" and s.subzone == "Das Grabmal")
end)
