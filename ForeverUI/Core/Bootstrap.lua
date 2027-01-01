local addon, ns = ...
function ns.Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cffd4a447Forever UI|r: "..message)
end

-- Calls ns[name][method] when that module exists in this build.
local function step(name, method, key)
    return {key or name, function()
        local module = ns[name]
        if module and module[method] then module[method]() end
    end}
end

local refreshSteps = {
    step("Layout", "Refresh"), step("MinimapSkin", "Refresh"), step("MinimapMenu", "Refresh"), step("Preview", "Refresh"),
    step("Hunter", "Refresh"), step("Paladin", "Refresh"), step("Warlock", "Refresh"), step("Priest", "Refresh"),
    step("Healing", "Refresh"), step("SharedKeys", "Refresh"),
    step("ClassSupport", "Refresh"), step("Reagents", "Refresh"), step("Player", "Refresh"), step("Durability", "Refresh"), step("Target", "Refresh"),
    step("Party", "Refresh"), step("ActionBars", "Refresh"), step("Inventory", "Refresh"),
    step("UnitFrameAppearance", "Refresh"), step("Companion", "Refresh"), step("CastBar", "Refresh"),
    step("XP", "Refresh"), step("CheatSheet", "Refresh"),
    {"HunterPreview", function()
        if ns.HunterActions and ns.Preview.IsEnabled then ns.HunterActions.SetPreview(ns.Preview.IsEnabled()) end
    end},
}

local initSteps = {
    step("GoldStats", "Init"), step("LevelStats", "Init"), step("Bindings", "Init"), step("Healing", "Init"), step("SharedKeys", "Init"),
    step("Hunter", "Init"), step("Paladin", "Init"), step("Warlock", "Init"), step("Priest", "Init"),
    step("ClassSupport", "Init"), step("Reagents", "Init"), step("Player", "Init"), step("Durability", "Init"), step("Target", "Init"),
    step("Party", "Init"), step("Raid", "Init"), step("Talents", "Init"), step("ActionBars", "Init"), step("Inventory", "Init"), step("Merchant", "Init"),
    step("ItemTooltips", "Init"), step("UnitFrameAppearance", "Init"), step("Companion", "Init"),
    step("CastBar", "Init"), step("Rested", "Init"), step("XP", "Init"), step("MinimapButton", "Init"), step("MinimapSkin", "Init"),
    step("Crafting", "Init"), step("CraftTooltip", "Init"), step("Journey", "Init"), step("CheatSheet", "Init"), step("Overview", "Init"), step("Mail", "Init"),
}

function ns.Refresh()
    if InCombatLockdown() then ns.CombatQueue.Request("layout",ns.Refresh);return end
    ns.Modules.Run("refresh", refreshSteps)
end

local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent",function(_,event,name)
    if event=="PLAYER_REGEN_ENABLED"then
        local moved=ns.UI.FlushDeferredMoves()
        ns.CombatQueue.Flush()
        if moved then ns.Refresh()end
    elseif event=="PLAYER_REGEN_DISABLED"then
        local hunterFrame=ns.Hunter and ns.Hunter.GetFrame()
        if hunterFrame and hunterFrame.dragging then hunterFrame:GetScript("OnDragStop")(hunterFrame)end
    elseif event=="ADDON_LOADED" and name==addon then
        ns.db=ns.Settings.Load(ForeverUICharDB)
        ForeverUICharDB=ns.db
        ForeverUIProfilesDB=ns.Profiles.Init(ForeverUIProfilesDB)
        ForeverUIAltsDB=ns.CraftStore.Load(ForeverUIAltsDB)
        if ns.SharedKeys then ForeverUISharedKeysDB=ns.SharedKeys.Load(ForeverUISharedKeysDB) end
        if ns.JourneyModel then ForeverUIJourneyDB=ns.JourneyModel.Load(ForeverUIJourneyDB) end
        if ns.RestedModel then ForeverUIRestedDB=ns.RestedModel.Load(ForeverUIRestedDB) end
    elseif event=="PLAYER_LOGIN" then
        ns.Theme.SetClassAccent(ns.db.classAccent)
        SLASH_FOREVERUI1="/fui"
        SlashCmdList.FOREVERUI=function(message)
            if message:match("^%s*preview%s*$") then ns.Preview.SetEnabled(not ns.Preview.IsEnabled())
            elseif message:match("^%s*layout%s*$") then ns.Layout.SetEditing(not ns.Layout.IsEditing())
            elseif message:match("^%s*stats%s*$") then ns.StatsView.Toggle()
            elseif message:match("^%s*craft%s*$") then ns.CraftingView.Toggle()
            elseif message:match("^%s*chars%s*$") and ns.Overview then ns.Overview.Toggle()
            elseif message:match("^%s*help%s*$") and ns.CheatSheet then ns.CheatSheet.Toggle()
            elseif (message:match("^%s*note%s") or message:match("^%s*note$")) and ns.Journey then ns.Journey.Command((message:gsub("^%s*note", "", 1)))
            elseif (message:match("^%s*rested%s") or message:match("^%s*rested$")) and ns.Rested then ns.Rested.Command((message:gsub("^%s*rested", "", 1)))
            else ns.Options.Toggle() end
        end
        ns.Modules.Run("init", initSteps)
        ns.Print(ns.L.READY)
    end
end)
