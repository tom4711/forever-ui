local _,ns=...
ns.Format={}
local function german()
    return type(GetLocale)=="function" and GetLocale()=="deDE"
end
-- The client provides both separators for its locale; fall back to the old rule.
local function thousands()
    if type(LARGE_NUMBER_SEPARATOR)=="string" and LARGE_NUMBER_SEPARATOR~="" then return LARGE_NUMBER_SEPARATOR end
    return german() and "." or ","
end
local function decimal()
    if type(DECIMAL_SEPARATOR)=="string" and DECIMAL_SEPARATOR~="" then return DECIMAL_SEPARATOR end
    return german() and "," or "."
end
function ns.Format.Decimal(value,digits)
    if value==nil then return "–"end
    local text=string.format("%."..(digits or 1).."f",value)
    local point=text:find(".",1,true)
    if not point then return text end
    return text:sub(1,point-1)..decimal()..text:sub(point+1)
end
function ns.Format.Number(value)
    if value==nil then return "–"end
    local text=string.format("%.0f",value)
    local sign,digits=text:match("^(-?)(%d+)$")
    if not digits then return text end
    -- Group forward so multi-byte separators stay intact.
    local head=#digits%3
    if head==0 then head=3 end
    local parts={digits:sub(1,head)}
    for index=head+1,#digits,3 do parts[#parts+1]=digits:sub(index,index+2)end
    return sign..table.concat(parts,thousands())
end
function ns.Format.Duration(value)
    if value==nil then return "–"end
    value=math.max(0,math.floor(value))
    local h=math.floor(value/3600);local m=math.floor(value/60)%60
    return string.format("%d:%02d:%02d",h,m,value%60)
end

-- Coarse span for overviews: "<1 h", "9 h", "2 d".
function ns.Format.Span(value)
    if type(value)~="number" or value~=value then return "–"end
    local L=ns.L or {}
    value=math.max(0,value)
    if value<3600 then return L.SPAN_LESS_HOUR or "<1 h"end
    if value<86400 then return (L.SPAN_HOURS or "%d h"):format(math.floor(value/3600))end
    return (L.SPAN_DAYS or "%d d"):format(math.floor(value/86400))
end

-- An amount in copper with the coin icons of the client.
function ns.Format.Coins(copper)
    local text = ns.Read.Call(C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString, copper, 11)
    if type(text) ~= "string" or text == "" then
        text = string.format("%s|TInterface\\MoneyFrame\\UI-GoldIcon:11|t %d|TInterface\\MoneyFrame\\UI-SilverIcon:11|t %d|TInterface\\MoneyFrame\\UI-CopperIcon:11|t",
            ns.Format.Number(math.floor(copper / 10000)), math.floor(copper / 100) % 100, copper % 100)
    end
    return text
end
