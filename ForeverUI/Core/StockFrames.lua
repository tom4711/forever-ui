local _, ns = ...

-- Hides stock frames by moving them under a hidden parent and gives them back later.
-- Blizzard keeps updating them meanwhile. Call the returned function out of combat only.
local StockFrames = {}
ns.StockFrames = StockFrames

local hiddenParent

function StockFrames.New(names)
    local hidden = {}
    return function(hide)
        if hide then
            for _, name in ipairs(names) do
                local frame = _G[name]
                if frame and not hidden[frame] then
                    if not hiddenParent then
                        hiddenParent = CreateFrame("Frame", nil, UIParent)
                        hiddenParent:Hide()
                    end
                    local parent = frame:GetParent()
                    pcall(frame.SetParent, frame, hiddenParent)
                    if frame:GetParent() == hiddenParent then hidden[frame] = parent end
                end
            end
        else
            for frame, parent in pairs(hidden) do
                if frame:GetParent() == hiddenParent then pcall(frame.SetParent, frame, parent) end
                if frame:GetParent() ~= hiddenParent then hidden[frame] = nil end
            end
        end
    end
end
