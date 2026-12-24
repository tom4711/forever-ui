local ns = {}
loadAddon("Modules/Rested/Model.lua", ns)

test("rested estimate grows 5 percent per 8 hours while resting and caps at 150 percent", function()
    local M = ns.RestedModel
    local e = {name="Thyra", maximum=1000, rested=0, resting=true, at=0}
    local r = M.Estimate(e, 8*3600)
    assert(math.abs(r.rested-50)<0.01 and math.abs(r.percent-5)<0.01 and not r.full)
    assert(math.abs(r.fullIn-232*3600)<1)
    r = M.Estimate(e, 250*3600)
    assert(r.full and r.rested==1500 and math.abs(r.fullSince-10*3600)<1)
end)

test("outside a rested area the bonus grows at a quarter of the rate", function()
    local r = ns.RestedModel.Estimate({name="A", maximum=1000, rested=0, resting=false, at=0}, 8*3600)
    assert(math.abs(r.rested-12.5)<0.01)
end)

test("legacy rank raises rate and cap by 4 percent per rank", function()
    local M = ns.RestedModel
    assert(M.Factor(nil)==1 and math.abs(M.Factor(5)-1.2)<1e-9)
    local r = M.Estimate({name="A", maximum=1000, rested=0, resting=true, at=0, manualRank=5}, 1000*3600)
    assert(r.full and math.abs(r.rested-1800)<0.01 and math.abs(r.cap-1800)<0.01)
end)

test("manual rank wins over learned rank", function()
    local M = ns.RestedModel
    assert(select(2, M.Rank({manualRank=2, learnedRank=4}))=="manual" and M.Rank({manualRank=2, learnedRank=4})==2)
    assert(M.Rank({learnedRank=4})==4 and select(2, M.Rank({learnedRank=4}))=="learned")
    assert(M.Rank({})==nil and select(2, M.Rank({}))=="unknown")
end)

test("rank is learned from the real value at login", function()
    local M = ns.RestedModel
    local saved = {name="A", maximum=1000, rested=0, resting=true, at=0}
    -- rank 3: 50*1.12 per 8 h, 24 h => 168
    assert(M.LearnRank(saved, {rested=168, maximum=1000}, 24*3600)==3)
    -- capped at rank 5: 1800
    assert(M.LearnRank(saved, {rested=1800, maximum=1000}, 2000*3600)==5)
end)

test("rank is not learned when the data cannot tell ranks apart", function()
    local M = ns.RestedModel
    local saved = {name="A", maximum=1000, rested=0, resting=true, at=0}
    assert(M.LearnRank(saved, {rested=10, maximum=1000}, 2*3600)==nil, "less than 8 hours")
    assert(M.LearnRank(saved, {rested=168, maximum=1100}, 24*3600)==nil, "leveled since")
    assert(M.LearnRank(saved, {rested=400, maximum=1000}, 24*3600)==nil, "matches no rank")
    assert(M.LearnRank({name="A", maximum=1000, rested=1800, resting=true, at=0},
        {rested=1800, maximum=1000}, 24*3600)==5, "a value above the lower caps still tells")
    assert(M.LearnRank({name="A", maximum=1000, rested=1500, resting=true, at=0},
        {rested=1500, maximum=1000}, 24*3600)==0, "unchanged at the base cap means rank 0")
    assert(M.LearnRank(nil, {rested=1, maximum=1000}, 24*3600)==nil)
    assert(M.LearnRank(saved, {rested=56, maximum=1000}, 8*3600)==nil, "ranks only 2 XP apart: too close to tell")
    assert(M.LearnRank(saved, {rested=166, maximum=1000}, 24*3600)==nil, "off by a third of the gap: not confident")
end)

test("clock going backwards does not produce negative times", function()
    local r = ns.RestedModel.Estimate({name="A", maximum=1000, rested=100, resting=true, at=500}, 100)
    assert(r.rested==100 and r.fullIn>0)
end)

test("broken saved data is dropped instead of crashing", function()
    local db = ns.RestedModel.Load({version=1, characters={
        ok={name="A", level=10, maximum=1000, rested=5, resting=true, at=1, manualRank=9, learnedRank=2},
        bad={name="B", maximum="x", rested=-1, at=1}, worse=42}})
    local ok = db.characters.ok
    assert(ok and ok.manualRank==nil and ok.learnedRank==2 and not db.characters.bad and not db.characters.worse)
    assert(next(ns.RestedModel.Load(nil).characters)==nil)
    assert(next(ns.RestedModel.Load({version=99, characters={ok={}}}).characters)==nil)
end)

test("full characters come first, longest full on top, then soonest full", function()
    local rows = {{name="C", estimate={full=false, fullIn=50}}, {name="A", estimate={full=true, fullSince=10}},
        {name="B", estimate={full=true, fullSince=99}}, {name="D", estimate={full=false, fullIn=5}},
        {name="E"}}
    ns.RestedModel.Sort(rows)
    assert(rows[1].name=="B" and rows[2].name=="A" and rows[3].name=="D" and rows[4].name=="C" and rows[5].name=="E")
end)

test("an unknown resting state stays unknown after loading", function()
    local M = ns.RestedModel
    local saved = M.Load({version = 1, characters = {
        A = {name = "A", maximum = 1000, rested = 10, at = 0},
        B = {name = "B", maximum = 1000, rested = 10, at = 0, resting = false, atCap = false},
    }})
    local a, b = saved.characters.A, saved.characters.B
    assert(a.resting == nil and a.atCap == nil and M.Estimate(a, 8 * 3600) == nil)
    assert(b.resting == false and b.atCap == false and M.Estimate(b, 8 * 3600))
end)

test("no rank is learned from an unknown resting state", function()
    local M = ns.RestedModel
    local saved = {name = "A", maximum = 1000, rested = 0, at = 0}
    local elapsed = 160 * 3600
    local live = {maximum = 1000, rested = 0.05 * 1000 * 20 * 0.25 * 1.12}
    saved.resting = false
    assert(M.LearnRank(saved, live, elapsed) == 3)
    saved.resting = nil
    assert(M.LearnRank(saved, live, elapsed) == nil)
end)
