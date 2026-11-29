local _, ns = ...
local Modules = {}
ns.Modules = Modules

-- Runs one module step in isolation. A failing module is reported once per step
-- and does not stop the modules after it from loading or refreshing.
local reported = {}

local function report(key, message)
    local text = ("Forever UI [%s]: %s"):format(tostring(key), tostring(message))
    local handler = geterrorhandler and geterrorhandler()
    if handler then pcall(handler, text) elseif ns.Print then ns.Print(text) end
end

function Modules.SetReporter(fn)
    report = fn
    reported = {}
end

function Modules.Call(key, fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, message = pcall(fn, ...)
    if not ok and not reported[key] then
        reported[key] = true
        pcall(report, key, message)
    end
    return ok
end

-- steps = {{"name", function() ... end}, ...}; returns how many steps failed.
function Modules.Run(phase, steps)
    local failed = 0
    for _, step in ipairs(steps) do
        if not Modules.Call(phase .. ":" .. step[1], step[2]) then failed = failed + 1 end
    end
    return failed
end
