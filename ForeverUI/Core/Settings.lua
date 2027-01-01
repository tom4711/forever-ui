local _, ns = ...
ns.Settings = {}
local anchors = {TOPLEFT=true,TOP=true,TOPRIGHT=true,LEFT=true,CENTER=true,RIGHT=true,BOTTOMLEFT=true,BOTTOM=true,BOTTOMRIGHT=true}
local function tableOrEmpty(value)
    return type(value) == "table" and value or {}
end
local function finite(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end
local function boolean(value, default)
    if type(value) == "boolean" then return value end
    return default
end
local function position(value, y, default)
    value = tableOrEmpty(value)
    if not anchors[value.point] or not anchors[value.relativePoint] or not finite(value.x) or not finite(value.y)
        or value.x < -2000 or value.x > 2000 or value.y < -2000 or value.y > 2000 then
        default=default or {point="CENTER",relativePoint="CENTER",x=0,y=y}
        return {point=default.point,relativePoint=default.relativePoint,x=default.x,y=default.y}
    end
    return {point=value.point,relativePoint=value.relativePoint,x=value.x,y=value.y}
end
local function module(value, y, defaultPosition)
    value = tableOrEmpty(value)
    local scale = value.scale
    if not finite(scale) or scale < 0.5 or scale > 2 then scale = 1 end
    return {enabled=boolean(value.enabled,true),scale=scale,position=position(value.position,y,defaultPosition)}
end
local function appearance(value, defaultOpacity)
    value = tableOrEmpty(value)
    local opacity = value.opacity
    if not finite(opacity) or opacity < 0 or opacity > 1 then opacity = defaultOpacity end
    return {enabled = boolean(value.enabled, false), opacity = opacity}
end

local function actionGroup(value, x, y)
    value=tableOrEmpty(value)
    local saved=tableOrEmpty(value.position)
    local offsetX,offsetY=saved.x,saved.y
    if not finite(offsetX) or offsetX < -2000 or offsetX > 2000 then offsetX=x end
    if not finite(offsetY) or offsetY < -2000 or offsetY > 2000 then offsetY=y end
    return {enabled=boolean(value.enabled,true),position={x=offsetX,y=offsetY}}
end
local function flightSettings(value)
    value=tableOrEmpty(value)
    local scale=value.secondsPerUnit
    if not finite(scale)or scale<100 or scale>4000 then scale=650 end
    local source=tableOrEmpty(value.routes)
    local keys={}
    for route,seconds in pairs(source)do
        local split=type(route)=="string"and route:find(" -> ",1,true)
        if split and #route>=5 and #route<=150 and split>1 and split+4<=#route and not route:find("[|;\r\n\t]")
            and finite(seconds)and seconds>=5 and seconds<=3600 then keys[#keys+1]=route end
    end
    table.sort(keys)
    local routes={}
    for i=1,math.min(500,#keys)do local route=keys[i];routes[route]=source[route]end
    return {routes=routes,secondsPerUnit=scale,importedForeverXPBar=value.importedForeverXPBar==true}
end
function ns.Settings.LoadPriorityAuras(value)
    value = tableOrEmpty(value)
    local selected, seen = {}, {}
    for index = 1, 8 do
        local spell = value[index]
        if finite(spell) and spell > 0 and spell <= 2147483647 and spell == math.floor(spell) and not seen[spell] then
            selected[#selected + 1], seen[spell] = spell, true
        end
    end
    return selected
end

-- Each step upgrades data saved by the version before it. Add a new step and bump
-- SCHEMA_VERSION instead of keying migrations on the presence of other fields.
ns.Settings.SCHEMA_VERSION = 2
local migrations = {
    -- 1 -> 2: compact hunter toolbar and the priest macro row. Version 1 data marked
    -- itself with hunter.compactLayout / priest.macroGroup once migrated.
    [2] = function(result, saved)
        if not tableOrEmpty(saved.hunter).compactLayout then
            local aspects, pet = result.hunter.aspectGroup.position, result.hunter.petGroup.position
            if aspects.x == 16 and aspects.y == -108 then aspects.y = -72 end
            if pet.x == 280 and pet.y == -108 then pet.y = -72 end
        end
        if not tableOrEmpty(saved.priest).macroGroup then
            local buffPosition = result.priest.buffGroup.position
            local supportPosition = result.priest.supportGroup.position
            if buffPosition.x == 14 and buffPosition.y == -108 then buffPosition.y = -34 end
            if supportPosition.x == 250 and supportPosition.y == -108 then supportPosition.x, supportPosition.y = 210, -34 end
        end
    end,
}

function ns.Settings.Load(saved)
    saved = tableOrEmpty(saved)
    local hunter, xp = tableOrEmpty(saved.hunter), tableOrEmpty(saved.xp)
    local paladin, warlock = tableOrEmpty(saved.paladin), tableOrEmpty(saved.warlock)
    local priest=tableOrEmpty(saved.priest)
    local player=tableOrEmpty(saved.player)
    local result = {schemaVersion=ns.Settings.SCHEMA_VERSION,locked=boolean(saved.locked,true),player=module(player,-70,{point="TOPLEFT",relativePoint="TOPLEFT",x=28,y=-28}),hunter=module(hunter,-70),xp=module(xp,-255),
        paladin=module(paladin,-400),warlock=module(warlock,-540),priest=module(priest,-400)}
    result.player.hideBlizzardAuras = boolean(player.hideBlizzardAuras, false)
    result.player.clickTarget = boolean(player.clickTarget, true)
    result.player.priorityAuras = ns.Settings.LoadPriorityAuras(player.priorityAuras)
    local layout = tableOrEmpty(saved.layout)
    result.layout = {grid = boolean(layout.grid, true), snap = boolean(layout.snap, true),
        attachClass = boolean(layout.attachClass, false)}
    local mage, shaman, druid = tableOrEmpty(saved.mage), tableOrEmpty(saved.shaman), tableOrEmpty(saved.druid)
    result.mage = module(mage, -70)
    result.mage.buffGroup = actionGroup(mage.buffGroup, 14, -39)
    result.mage.utilityGroup = actionGroup(mage.utilityGroup, 166, -39)
    result.mage.interruptGroup = actionGroup(mage.interruptGroup, 14, -107)
    result.shaman = module(shaman, -70)
    result.shaman.totemGroup = actionGroup(shaman.totemGroup, 14, -39)
    result.shaman.buffGroup = actionGroup(shaman.buffGroup, 256, -39)
    result.shaman.utilityGroup = actionGroup(shaman.utilityGroup, 256, -107)
    result.shaman.interruptGroup = actionGroup(shaman.interruptGroup, 14, -149)
    result.druid = module(druid, -70)
    result.druid.buffGroup = actionGroup(druid.buffGroup, 14, -39)
    result.druid.supportGroup = actionGroup(druid.supportGroup, 166, -39)
    result.druid.formGroup = actionGroup(druid.formGroup, 14, -107)
    result.shaman.showTotemStatus = boolean(shaman.showTotemStatus, true)
    result.shaman.totemStatus = {position = actionGroup(shaman.totemStatus, 14, 72).position}
    local rogue, warrior = tableOrEmpty(saved.rogue), tableOrEmpty(saved.warrior)
    result.rogue = module(rogue, -70)
    result.rogue.interruptGroup = actionGroup(rogue.interruptGroup, 14, -39)
    result.rogue.stealthGroup = actionGroup(rogue.stealthGroup, 90, -39)
    result.rogue.poisonGroup = actionGroup(rogue.poisonGroup, 14, -107)
    result.warrior = module(warrior, -70)
    result.warrior.stanceGroup = actionGroup(warrior.stanceGroup, 14, -39)
    result.warrior.interruptGroup = actionGroup(warrior.interruptGroup, 180, -39)
    result.warrior.shoutGroup = actionGroup(warrior.shoutGroup, 14, -107)
    local target = tableOrEmpty(saved.target)
    result.target = module(target, -70, {point="TOPLEFT",relativePoint="TOPLEFT",x=434,y=-28})
    result.target.enabled = boolean(target.enabled, false)
    result.target.showOwnAuraTimers = boolean(target.showOwnAuraTimers, true)
    result.target.showThreat = boolean(target.showThreat, true)
    local party = tableOrEmpty(saved.party)
    result.party = module(party, -360, {point="TOPLEFT",relativePoint="TOPLEFT",x=28,y=-362})
    result.party.enabled = boolean(party.enabled, false)
    result.party.replaceBlizzard = boolean(party.replaceBlizzard, false)
    result.party.compact = boolean(party.compact, false)
    result.party.showPortrait = boolean(party.showPortrait, true)
    result.party.showMissingBuff = boolean(party.showMissingBuff, false)
    result.party.showCasts = boolean(party.showCasts, true)
    result.party.showThreat = boolean(party.showThreat, true)
    result.party.showPets = boolean(party.showPets, true)
    -- Raid tiles follow the party cards until they have settings of their own.
    local raid = tableOrEmpty(saved.raid)
    result.raid = module(raid, -360, {point="TOPLEFT",relativePoint="TOPLEFT",x=290,y=-362})
    result.raid.enabled = boolean(raid.enabled, result.party.enabled)
    result.raid.replaceBlizzard = boolean(raid.replaceBlizzard, result.party.replaceBlizzard)
    result.raid.showMissingBuff = boolean(raid.showMissingBuff, true)
    result.raid.showThreat = boolean(raid.showThreat, true)
    result.companion = module(saved.companion, -284, {point="TOPLEFT",relativePoint="TOPLEFT",x=28,y=-284})
    result.castBar = module(saved.castBar, 72)
    result.classAccent = boolean(saved.classAccent, false)
    result.raidFrameStyle = boolean(saved.raidFrameStyle, false)
    result.enemyFrameStyle = boolean(saved.enemyFrameStyle, false)
    result.actionBars = appearance(saved.actionBars, 0.25)
    result.actionBars.hideEmpty = boolean(tableOrEmpty(saved.actionBars).hideEmpty, false)
    result.inventory = appearance(saved.inventory, 0.92)
    -- opacity is the map's visibility while the mouse is elsewhere.
    local minimap = tableOrEmpty(saved.minimap)
    result.minimap = appearance(minimap, 1)
    result.minimap.enabled = boolean(minimap.enabled, true)
    result.minimap.hideButtons = boolean(minimap.hideButtons, true)
    local comfort = tableOrEmpty(saved.comfort)
    result.comfort = {
        autoRepair = boolean(comfort.autoRepair, false),
        sellJunk = boolean(comfort.sellJunk, false),
        tooltipItemLevel = boolean(comfort.tooltipItemLevel, false),
        crafting = boolean(comfort.crafting, true),
        overviewLine = boolean(comfort.overviewLine, true),
        mailHelper = boolean(comfort.mailHelper, true),
        mailDisenchant = boolean(comfort.mailDisenchant, true),
        tooltipCraftedBy = boolean(comfort.tooltipCraftedBy, true),
        tooltipOwned = boolean(comfort.tooltipOwned, true),
    }
    local durability = tableOrEmpty(saved.durability)
    local durabilityThreshold = durability.threshold
    if not finite(durabilityThreshold) or durabilityThreshold < 5 or durabilityThreshold > 90 then durabilityThreshold = 20 end
    result.durability = {warn = boolean(durability.warn, true), threshold = math.floor(durabilityThreshold)}
    local cheatSheet = tableOrEmpty(saved.cheatSheet)
    local days = cheatSheet.days
    if not finite(days) or days < 1 or days > 60 then days = 2 end
    result.cheatSheet = {enabled = boolean(cheatSheet.enabled, true), days = math.floor(days),
        lastPlayed = finite(cheatSheet.lastPlayed) and cheatSheet.lastPlayed > 0 and cheatSheet.lastPlayed or nil}
    if type(cheatSheet.seen) == "table" then
        result.cheatSheet.seen = {}
        for name, value in pairs(cheatSheet.seen) do
            if type(name) == "string" and value == true then result.cheatSheet.seen[name] = true end
        end
    end
    local journey = tableOrEmpty(saved.journey)
    local hours = journey.hours
    if not finite(hours) or hours < 1 or hours > 99 then hours = 8 end
    result.journey = {enabled = boolean(journey.enabled, true), hours = math.floor(hours)}
    result.cheatBar = module(saved.cheatBar, -190)
    result.cheatBar.enabled = boolean(tableOrEmpty(saved.cheatBar).enabled, false)
    local reagents = tableOrEmpty(saved.reagents)
    local reagentThreshold = reagents.threshold
    if not finite(reagentThreshold) or reagentThreshold < 0 or reagentThreshold > 50 then reagentThreshold = 5 end
    result.reagents = {enabled = boolean(reagents.enabled, true), threshold = math.floor(reagentThreshold)}
    result.bindings = ns.Bindings and ns.Bindings.Load(saved.bindings) or {}
    result.healing = ns.HealingModel and ns.HealingModel.Load(saved.healing) or {enabled = true}
    local minimapButton=tableOrEmpty(saved.minimapButton)
    local angle=minimapButton.angle
    if not finite(angle) or angle < 0 or angle >= 360 then angle=225 end
    result.minimapButton={angle=angle,collect=boolean(minimapButton.collect,false)}
    local sets=tableOrEmpty(paladin.weaponSets)
    local function equipmentSetId(value)
        return finite(value) and value>=0 and value==math.floor(value) and value or nil
    end
    result.paladin.weaponSets={shield=equipmentSetId(sets.shield),twoHand=equipmentSetId(sets.twoHand)}
    result.paladin.judgementSeal = equipmentSetId(paladin.judgementSeal)
    result.hunter.aspectGroup=actionGroup(hunter.aspectGroup,16,-72)
    result.hunter.petGroup=actionGroup(hunter.petGroup,280,-72)
    -- Older builds read this marker to skip the compact hunter migration.
    result.hunter.compactLayout = true
    result.paladin.auraGroup = actionGroup(paladin.auraGroup, 14, -39)
    result.paladin.blessingGroup = actionGroup(paladin.blessingGroup, 256, -39)
    result.paladin.weaponGroup = actionGroup(paladin.weaponGroup, 14, -149)
    result.paladin.macroGroup = actionGroup(paladin.macroGroup, 256, -149)
    result.paladin.friendlyGroup = actionGroup(paladin.friendlyGroup, 14, -217)
    result.warlock.summonGroup = actionGroup(warlock.summonGroup, 14, -66)
    result.warlock.macroGroup = actionGroup(warlock.macroGroup, 256, -66)
    result.warlock.friendlyGroup = actionGroup(warlock.friendlyGroup, 14, -176)
    result.priest.buffGroup=actionGroup(priest.buffGroup,14,-34)
    result.priest.supportGroup=actionGroup(priest.supportGroup,210,-34)
    result.priest.macroGroup=actionGroup(priest.macroGroup,14,-102)
    local warning = hunter.ammoWarning
    if not finite(warning) or warning < 0 or warning > 100000 then warning = 200 end
    if finite(hunter.food) and hunter.food >= 1 and hunter.food == math.floor(hunter.food) then result.hunter.food = hunter.food end
    result.hunter.ammoWarning = math.floor(warning)
    local width=xp.width
    result.xp.width=finite(width) and width>=620 and width<=1600 and math.floor(width)or 620
    result.xp.showAtCap = boolean(xp.showAtCap,true)
    result.xp.showOthers = boolean(xp.showOthers,true)
    result.xp.questDisplay=xp.questDisplay=="percent" and "percent" or "xp"
    result.xp.restedDisplay=xp.restedDisplay=="percent" and "percent" or "xp"
    result.xp.flight=flightSettings(xp.flight)
    result.goldStats = ns.GoldStats and ns.GoldStats.Load(saved.goldStats)
    result.levelStats = ns.LevelStats and ns.LevelStats.Load(saved.levelStats)
    local session=saved.xpSession
    if type(session)=="table"then
        local copy={}
        for _,key in ipairs({"version","startedAt","earned"})do if finite(session[key])then copy[key]=session[key]end end
        copy.reliable=session.reliable==true;copy.measurementReset=session.measurementReset==true
        if type(session.last)=="table"then
            copy.last={atCap=session.last.atCap==true}
            for _,key in ipairs({"level","current","maximum","rested","at"})do
                if finite(session.last[key])then copy.last[key]=session.last[key]end
            end
        end
        copy.recent = ns.XPModel and ns.XPModel.LoadRecent and ns.XPModel.LoadRecent(session.recent)
        result.xpSession=copy
    end
    local version = saved.schemaVersion
    if not finite(version) or version < 1 then version = 1 end
    for target = math.floor(version) + 1, ns.Settings.SCHEMA_VERSION do
        if migrations[target] then migrations[target](result, saved) end
    end
    for _, key in ipairs({"hunter", "paladin", "warlock", "priest", "mage", "shaman", "druid", "rogue", "warrior"}) do
        local dock = tableOrEmpty(tableOrEmpty(saved[key]).dockPosition)
        local dockX = finite(dock.x) and dock.x >= -2000 and dock.x <= 2000 and dock.x or 18
        local dockY = finite(dock.y) and dock.y >= -2000 and dock.y <= 2000 and dock.y or 0
        result[key].dockPosition = {x = dockX, y = dockY}
    end
    return result
end
