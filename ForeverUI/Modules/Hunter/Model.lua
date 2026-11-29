local _,ns=...
ns.HunterModel={}
function ns.HunterModel.ResolveZone(validTarget,shot,melee,near)
    if validTarget==false then return "none" end
    if validTarget~=true then return "unknown" end
    if shot==true then return "ranged" end
    if melee==true then return "melee" end
    if shot==false and melee==false then
        if near==true then return "deadzone" end
        if near==false then return "far" end
    end
    return "unknown"
end
function ns.HunterModel.AmmoTransition(previousLow,count,threshold)
    if threshold==0 then return false,false end
    if type(count)~="number" or count<0 then return previousLow==true,false end
    local low=count<threshold
    return low,low and not previousLow
end
function ns.HunterModel.ResolvePet(exists,dead,happiness)
    if exists==false then return "missing" end
    if exists~=true then return "unknown" end
    if dead==true then return "dead" end
    if dead~=false then return "unknown" end
    return ({[1]="unhappy",[2]="content",[3]="happy"})[happiness] or "unknown"
end

local function finite(value)return type(value)=="number" and value==value and value~=math.huge and value~=-math.huge end
-- Pet XP and loyalty as the client reports them; anything unreadable stays nil.
function ns.HunterModel.PetProgress(level,xp,nextXP,loyalty,loyaltyRate)
    local result={}
    if finite(level) and level>0 then result.level=level end
    if finite(xp) and finite(nextXP) and nextXP>0 and xp>=0 then
        result.xp,result.nextXP=xp,nextXP
        result.fraction=math.min(1,xp/nextXP)
    end
    if type(loyalty)=="string" and loyalty~="" then result.loyalty=loyalty end
    if finite(loyaltyRate) then
        result.trend=loyaltyRate>0 and "rising" or loyaltyRate<0 and "falling" or "steady"
    end
    if next(result)==nil then return nil end
    return result
end
