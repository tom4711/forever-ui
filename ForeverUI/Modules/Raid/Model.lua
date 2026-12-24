local _, ns = ...

-- Places raid tiles: one column per group that has members. Pure logic.
local M = {}
ns.RaidModel = M

M.Size, M.GroupSize = 40, 5
M.TileWidth, M.TileHeight, M.Gap, M.Header = 74, 38, 3, 20

-- groups[index] is the group (1 to 8) of raid member index, false when unreadable, nil
-- when there is no such member. Returns {[index] = {x, y}}, width and height.
function M.Layout(groups)
    local members, order = {}, {}
    for index = 1, M.Size do
        local group = groups[index]
        if group ~= nil then
            if type(group) ~= "number" or group < 1 or group > 8 then group = math.ceil(index / M.GroupSize) end
            if not members[group] then members[group] = {}; order[#order + 1] = group end
            table.insert(members[group], index)
        end
    end
    table.sort(order)
    local positions, rows = {}, 0
    for column, group in ipairs(order) do
        for row, index in ipairs(members[group]) do
            positions[index] = {x = (column - 1) * (M.TileWidth + M.Gap), y = M.Header + M.Gap + (row - 1) * (M.TileHeight + M.Gap)}
            rows = math.max(rows, row)
        end
    end
    local width = math.max(#order, 2) * (M.TileWidth + M.Gap) - M.Gap
    return positions, width, M.Header + rows * (M.TileHeight + M.Gap)
end
