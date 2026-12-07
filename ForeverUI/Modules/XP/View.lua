local _,ns=...
local UI,T=ns.UI,ns.Theme
ns.XPView={}
function ns.XPView.Create(name,preview)
    local L=ns.L
    local frame=UI.CreatePanel(UIParent,name);frame:SetSize(620,132)
    local icon=UI.CreateIconButton(frame);icon:SetPoint("TOPLEFT",18,-14);icon:SetSize(38,38);icon.icon:Hide()
    local xpMark=UI.Text(icon,19,T.goldLight);xpMark:SetPoint("CENTER",0,1);xpMark:SetText("XP")
    local title=UI.Text(frame,21,T.goldLight);title:SetPoint("TOPLEFT",70,-17)
    local percent=UI.Text(frame,16,T.teal);percent:SetPoint("TOPRIGHT",-20,-20)
    local numbers=UI.Text(frame,12,T.text);numbers:SetPoint("TOP",frame,"TOP",0,-23)
    local barWidth=580
    local track=UI.Rect(frame,T.inset,"BACKGROUND");track:SetDrawLayer("BACKGROUND",1)
    track:SetPoint("TOPLEFT",20,-57);track:SetSize(barWidth,23)
    local fill=UI.Rect(frame,T.xp);fill:SetDrawLayer("ARTWORK",1);fill:SetHeight(23)
    local quest=UI.Rect(frame,T.quest);quest:SetDrawLayer("ARTWORK",2);quest:SetHeight(23)
    local rested=UI.Rect(frame,T.rested);rested:SetDrawLayer("ARTWORK",3);rested:SetHeight(23)
    local shine=UI.Rect(frame,{0.6,0.95,0.9,0.45},"OVERLAY");shine:SetPoint("TOPLEFT",fill,"TOPLEFT",0,0);shine:SetPoint("TOPRIGHT",fill,"TOPRIGHT",0,0);shine:SetHeight(2)
    local questEdge=UI.Rect(frame,T.goldLight,"OVERLAY");questEdge:SetSize(1,23)
    local restedEdge=UI.Rect(frame,T.restedText,"OVERLAY");restedEdge:SetSize(1,23)
    local currentLabel=UI.Text(frame,10,T.teal);currentLabel:SetPoint("TOPLEFT",20,-86)
    local questLabel=UI.Text(frame,10,T.goldLight);questLabel:SetPoint("TOP",frame,"TOP",0,-86)
    local rest=UI.Text(frame,10,T.restedText);rest:SetPoint("TOPRIGHT",-20,-86)
    local rate=UI.Text(frame,11,T.muted);rate:SetPoint("TOPLEFT",20,-109)
    local earned=UI.Text(frame,11,T.muted)
    local eta=UI.Text(frame,11,T.muted)
    local elapsed=UI.Text(frame,11,T.muted);elapsed:SetPoint("TOPRIGHT",-20,-109)
    local flightTrack=UI.Rect(frame,T.inset,"BACKGROUND");flightTrack:SetDrawLayer("BACKGROUND",1)
    flightTrack:SetPoint("TOPLEFT",20,-128);flightTrack:SetSize(barWidth,3);flightTrack:Hide()
    local flightFill=UI.Rect(frame,T.teal,"ARTWORK");flightFill:SetPoint("TOPLEFT",flightTrack,"TOPLEFT",0,0);flightFill:SetHeight(3);flightFill:Hide()
    local flightText=UI.Text(frame,10,T.teal);flightText:SetPoint("TOPLEFT",20,-135);flightText:Hide()
    UI.MakeMovable(frame,"xp")
    local summary
    local statsAvailable = not preview and ns.StatsView
    -- Estimated rested state of the other characters, most urgent first.
    local function addOtherCharacters()
        if ns.db.xp.showOthers==false or not (ns.Rested and ns.Rested.Others)then return end
        local rows=ns.Rested.Others()
        if #rows==0 then return end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L.RESTED_OTHERS,1,0.82,0.42)
        for _,row in ipairs(rows)do
            local label=row.level and string.format("%s (%d)",row.name,row.level)or row.name
            local estimate,text=row.estimate,"–"
            if estimate then
                local status=estimate.full and L.RESTED_FULL_SINCE:format(ns.Format.Span(estimate.fullSince))
                    or L.RESTED_FULL_IN_SHORT:format(ns.Format.Span(estimate.fullIn))
                text=string.format("~%d %%  %s",math.floor(estimate.percent+0.5),status)
            end
            if row.rankSource=="unknown"then text=text.."  · "..L.RESTED_RANK_UNKNOWN end
            local r,g,b=0.79,0.85,0.84
            if estimate and estimate.full then r,g,b=1,0.82,0.42 end
            GameTooltip:AddDoubleLine(label,text,r,g,b,r,g,b)
        end
    end
    local function showXPTooltip(self)
        if not summary then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText(L.EXPERIENCE,1,0.82,0.42)
        GameTooltip:AddLine(L.REMAINING..": "..ns.Format.Number(summary.remaining),0.79,0.85,0.84,true)
        GameTooltip:AddLine(L.QUEST_XP..": "..ns.Format.Number(summary.questXP),1,0.82,0.42,true)
        GameTooltip:AddLine(L.RESTED..": "..ns.Format.Number(summary.rested),0.57,0.75,0.96,true)
        if summary.questPotential and summary.questPotential~=summary.questXP then
            GameTooltip:AddLine(L.QUEST_XP_ALL..": "..ns.Format.Number(summary.questPotential),1,0.82,0.42,true)
        end
        local forecast=summary.restedForecast
        if forecast and forecast.full then GameTooltip:AddLine(L.RESTED_FULL,0.57,0.75,0.96,true)
        elseif forecast then GameTooltip:AddLine(L.RESTED_FULL_IN:format(ns.Format.Duration(forecast.seconds)),0.57,0.75,0.96,true)end
        addOtherCharacters()
        if summary.killsToLevel then
            GameTooltip:AddLine(L.KILLS_TO_LEVEL:format(ns.Format.Number(summary.killsToLevel),ns.Format.Number(summary.killXP)),0.79,0.85,0.84,true)
        end
        GameTooltip:AddLine(L.QUEST_PREVIEW_HINT,0.79,0.85,0.84,true)
        if summary.measurementReset then GameTooltip:AddLine(L.RESET_MEASUREMENT,1,0.82,0.42,true)end
        if statsAvailable and self == icon then
            GameTooltip:AddLine(L.STATS_XP_HINT,1,0.82,0.42,true)
        end
        GameTooltip:Show()
    end
    local function hideXPTooltip(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    frame:SetScript("OnEnter", showXPTooltip)
    frame:SetScript("OnLeave", hideXPTooltip)
    if statsAvailable then
        local adjusting
        icon:RegisterForClicks("LeftButtonUp")
        icon:RegisterForDrag("LeftButton")
        icon:SetScript("OnMouseDown", function() adjusting = IsAltKeyDown() end)
        icon:SetScript("OnDragStart", function()
            adjusting = true
            hideXPTooltip(icon)
            frame:GetScript("OnDragStart")(frame)
        end)
        icon:SetScript("OnDragStop", function() frame:GetScript("OnDragStop")(frame) end)
        icon:SetScript("OnClick", function()
            if adjusting or IsAltKeyDown() then return end
            hideXPTooltip(icon)
            ns.StatsView.Toggle()
        end)
        icon:SetScript("OnEnter", showXPTooltip)
        icon:SetScript("OnLeave", hideXPTooltip)
    end
    local view={frame=frame}
    local function displayText(amount,mode,maximum)
        local value=ns.XPModel.DisplayAmount(amount,maximum,mode)
        if value==nil then return "–" end
        if mode=="percent" then
            return ns.Format.Decimal(value,1).." %"
        end
        return "+"..ns.Format.Number(value).." XP"
    end
    local function segment(texture,value)
        texture:ClearAllPoints();texture:SetPoint("TOPLEFT",track,"TOPLEFT",barWidth*value.start,0)
        texture:SetWidth(math.max(0.01,barWidth*value.size));texture:SetShown(value.size>0)
    end
    function view.SetWidth(width)
        frame:SetWidth(width);barWidth=width-40;track:SetWidth(barWidth)
        flightTrack:SetWidth(barWidth)
        earned:ClearAllPoints();earned:SetPoint("TOPLEFT",frame,"TOPLEFT",width*0.27,-109)
        eta:ClearAllPoints();eta:SetPoint("TOPLEFT",frame,"TOPLEFT",width*0.53,-109)
        if summary then view.Render(summary)end
    end
    function view.Render(data)
        summary=data
        local flying=type(data.flight)=="table"and data.flight.active==true
        local rawProgress=flying and data.flight.progress
        local progress=type(rawProgress)=="number"and rawProgress==rawProgress and math.max(0,math.min(1,rawProgress))or nil
        frame:SetHeight(flying and 158 or 132)
        flightText:SetShown(flying)
        flightTrack:SetShown(flying and progress~=nil)
        if flying then
            local flightLabel=L.FLIGHT_TIME..": "..ns.Format.Duration(data.flight.elapsed)
            if data.flight.estimate then
                flightLabel=flightLabel.." / "..(data.flight.estimateIsApproximate and "~"or "")..ns.Format.Duration(data.flight.estimate)
            end
            flightText:SetText(flightLabel)
            if progress~=nil then
                flightFill:ClearAllPoints();flightFill:SetPoint("TOPLEFT",flightTrack,"TOPLEFT",0,0)
                flightFill:SetWidth(math.max(0.01,barWidth*progress));flightFill:SetShown(true)
            else flightFill:Hide()end
        else
            flightText:SetText("");flightFill:Hide()
        end
        title:SetText(data.atCap and L.MAX_LEVEL or L.LEVEL_PREFIX.." "..ns.Format.Number(data.level))
        local p=data.percent
        percent:SetText(ns.Format.Decimal(p,1).." %")
        local segments=ns.XPModel.Segments(data)
        segment(fill,segments.current);segment(quest,segments.quest);segment(rested,segments.rested)
        shine:SetShown(segments.current.size>0)
        questEdge:ClearAllPoints();questEdge:SetPoint("TOPLEFT",track,"TOPLEFT",barWidth*segments.quest.start,0);questEdge:SetShown(segments.quest.size>0)
        restedEdge:ClearAllPoints();restedEdge:SetPoint("TOPLEFT",track,"TOPLEFT",barWidth*segments.rested.start,0);restedEdge:SetShown(segments.rested.size>0)
        numbers:SetText(data.atCap and L.MAX_LEVEL_HINT or ns.Format.Number(data.current).." / "..ns.Format.Number(data.maximum).." XP")
        currentLabel:SetText(preview and L.PREVIEW or L.CURRENT_XP)
        questLabel:SetText(data.atCap and ""or L.QUEST_XP.." "..displayText(data.questXP,ns.db.xp.questDisplay,data.maximum))
        rest:SetText(data.atCap and ""or L.RESTED.." "..displayText(data.rested,ns.db.xp.restedDisplay,data.maximum))
        rate:SetText("XP/h: |cffcbdad6"..ns.Format.Number(data.perHour).."|r")
        earned:SetText((data.measurementReset and L.GAIN_RESET or L.GAIN_SHORT)..": |cffcbdad6"..ns.Format.Number(data.earned).." XP|r")
        eta:SetText(L.NEXT_LEVEL..": |cffcbdad6"..ns.Format.Duration(data.eta).."|r")
        elapsed:SetText(L.SESSION..": |cffcbdad6"..ns.Format.Duration(data.elapsed).."|r")
    end
    view.SetWidth(620)
    frame:Hide();return view
end
