local ns = {}
loadAddon("Core/Modules.lua", ns)

test("a failing module does not stop the modules after it", function()
    local errors, ran = {}, {}
    ns.Modules.SetReporter(function(key, message) errors[#errors + 1] = key end)
    local failed = ns.Modules.Run("init", {
        {"first", function() ran[#ran + 1] = "first" end},
        {"broken", function() error("boom") end},
        {"last", function() ran[#ran + 1] = "last" end},
    })
    assert(failed == 1, "one step should fail")
    assert(ran[1] == "first" and ran[2] == "last", "both healthy steps should run")
    assert(#errors == 1 and errors[1] == "init:broken", "the failure should name its step")
end)

test("a repeating failure is reported only once", function()
    local errors = 0
    ns.Modules.SetReporter(function() errors = errors + 1 end)
    local steps = {{"broken", function() error("boom") end}}
    ns.Modules.Run("refresh", steps)
    ns.Modules.Run("refresh", steps)
    assert(errors == 1, "refresh errors should not flood chat")
end)
