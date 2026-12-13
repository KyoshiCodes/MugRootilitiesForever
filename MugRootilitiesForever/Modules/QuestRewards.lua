local _,M=...
local R=M.read
M.file("plan",function()
  local view,pvp,prompt,queued
  local char=MRFCharacter
  char.rewardPlan=char.rewardPlan or {picks={}}
  local settings=char.rewardPlan
  local picks=settings.picks
  local function context()
    if QuestFrameRewardPanel and R(QuestFrameRewardPanel.IsShown,QuestFrameRewardPanel) then
      return R(GetQuestID),R(GetTitleText) or "Current turn-in",true
    end
    local q=C_QuestLog or {}
    local id=R(q.GetSelectedQuest)
    local index=R(GetQuestLogSelection)
    local title,_,_,header,_,_,_,legacy
    if index and index>0 then title,_,_,header,_,_,_,legacy=R(GetQuestLogTitle,index) end
    if header then title,legacy=nil,nil end
    if not id or id<=0 then id=legacy end
    if not id or id<=0 then return end
    return id,R(q.GetTitleForQuestID,id) or title or ("Quest #"..id),false
  end
  local function readRows(out,id,kind,turnedIn)
    local countFn,infoFn,linkFn
    if turnedIn then
      if kind=="choice" then countFn=GetNumQuestChoices else countFn=GetNumQuestRewards end
      infoFn=GetQuestItemInfo
      linkFn=GetQuestItemLink
    else
      if kind=="choice" then countFn,infoFn=GetNumQuestLogChoices,GetQuestLogChoiceInfo
      else countFn,infoFn=GetNumQuestLogRewards,GetQuestLogRewardInfo end
      linkFn=GetQuestLogItemLink
    end
    local count
    if turnedIn then count=R(countFn) else count=R(countFn,id) end
    for i=1,math.min(count or 0,20) do
      local name,icon,qty,quality,usable,itemID
      if turnedIn then name,icon,qty,quality,usable,itemID=R(infoFn,kind,i)
      else name,icon,qty,quality,usable,itemID=R(infoFn,i,id) end
      local link
      if turnedIn then link=R(linkFn,kind,i) else link=R(linkFn,kind,i,id) end
      itemID=itemID or link and tonumber(link:match("item:(%d+)"))
      if itemID or name then
        out[#out+1]={id=itemID,name=name or "Uncached item",icon=icon,qty=qty or 1,
          link=link or itemID and ("item:"..itemID),usable=usable,kind=kind,index=i}
      end
    end
  end
  function M.visibleQuestRewards()
    local id,title,turn=context()
    local rows={}
    if id and id>0 then
      readRows(rows,id,"choice",turn)
      readRows(rows,id,"reward",turn)
    end
    return rows,id,title,turn
  end

  local function storePick(id,title,entry)
    if not id or not entry.id then return end
    if picks[id] and picks[id].item==entry.id and picks[id].kind==entry.kind then
      picks[id]=nil
      return
    end
    local count=0
    for _ in pairs(picks) do count=count+1 end
    if count>=30 and not picks[id] then M.say("Reward plan full. Remove a saved plan first."); return end
    picks[id]={item=entry.id,title=title,itemName=entry.name,kind=entry.kind}
  end

  local function questStates()
    if M.active.quests and M.plannedQuestStops then return M.plannedQuestStops(picks) end
    return {}
  end

  local function planRows()
    local states=questStates()
    local rows={}
    for id,pick in pairs(picks) do
      local completed=R(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted,id)
      local quest=states[id]
      local state=quest and (quest.failed and "Failed" or quest.ready and "Ready to turn in" or "In quest log")
        or completed and "Quest completed" or "Quest status unavailable"
      local count=R(C_Item and C_Item.GetItemCount or GetItemCount,pick.item,false)
      rows[#rows+1]={pick.title,pick.itemName.."    •    "..state.."    •    Carried "..(count or "?"),
        function(mouse)
          if mouse=="RightButton" then picks[id]=nil
          else view.select(1) end
        end,"Quest #"..id.."    •    "..(pick.kind=="choice" and "Choice" or "Guaranteed")..
          "\nSelect this quest in the Quest Log before using Compare.",link="item:"..pick.item}
    end
    table.sort(rows,function(a,b) return a[1]<b[1] end)
    if #rows==0 then rows[1]={"No reward plans","Click a reward in Compare to remember it here."} end
    return rows,"Planned rewards    •    "..#rows.." / 30","Right-click to forget. Quest completion does not confirm which item was chosen."
  end

  local function readyList()
    local list={}
    local nearby=R(C_Map and C_Map.GetBestMapForUnit,"player")
    for id,state in pairs(questStates()) do
      if state.ready then
        list[#list+1]={id=id,pick=picks[id],stop=state.stop,near=state.stop and state.stop.map==nearby or false}
      end
    end
    table.sort(list,function(a,b)
      if a.near~=b.near then return a.near end
      if (a.stop~=nil)~=(b.stop~=nil) then return a.stop~=nil end
      if a.pick.title~=b.pick.title then return a.pick.title<b.pick.title end
      return a.id<b.id
    end)
    return list
  end

  M.readyRewardTurnIns=readyList

  local function turnInRows()
    local rows,points={},{}
    local ready=readyList()
    for _,entry in ipairs(ready) do
      local p=entry.stop
      if p then points[#points+1]=p end
      local hint=p and (p.zone..("    •    %.1f, %.1f"):format(p.x*100,p.y*100)) or "No visible turn-in pin"
      rows[#rows+1]={M.icon(134939)..entry.pick.title,entry.pick.itemName.."    •    "..hint,
        p and function(mouse)
          if R(IsShiftKeyDown) and M.active.travel and M.itinerarySave then M.itinerarySave(p)
          elseif mouse=="RightButton" then
            if M.drawMap({{r=p}}) then view.frame:Hide() end
          else M.navigateStop(p) end
        end,p and "Click for directions. Shift-click to add to Itinerary. Right-click to show the pin." or
          "Use the quest log to locate the turn-in. MRF will leave this quest out of itinerary batches.",
        link="item:"..entry.pick.item}
    end
    if #rows==0 then
      rows[1]={M.active.quests and "No planned quests ready" or "Quest Desk is disabled",
        M.active.quests and "Pick a planned reward and finish its quest objectives." or "Enable Quest Desk in Modules for readiness and pins."}
    end
    view.queue:SetShown(true)
    view.queue:SetEnabled(#points>0 and not not M.active.travel)
    return rows,#ready.." ready    •    "..#points.." with a visible turn-in pin",
      "Queue mapped stops into the current itinerary. This leaves its existing stops in place."
  end

  local function queueTurnIns()
    if not (M.active.travel and M.itinerarySaveMany) then return end
    local points={}
    for _,r in ipairs(readyList()) do if r.stop then points[#points+1]=r.stop end end
    local added,total=M.itinerarySaveMany(points)
    M.say(("Added %d ready turn-ins. The current itinerary has %d / 12 stops."):format(added,total))
    view.refresh()
  end

  local function refreshPrompt()
    if not prompt then return end
    local id,title,turn=context()
    local hasRewards=false
    if settings.prompt and not R(InCombatLockdown) and id and turn then
      hasRewards=(R(GetNumQuestChoices) or 0)+(R(GetNumQuestRewards) or 0)>0
    end
    if hasRewards then prompt.caption:SetText(M.icon(M.logo,16).."Compare rewards    •    "..title) end
    M.hudShow(prompt,not not hasRewards)
  end

  local function optionRows()
    return {{"Turn-in shortcut    •    "..(settings.prompt and "On" or "Off"),
      "Shows a compact MRF shortcut while the quest reward panel is open.",function()
        settings.prompt=not settings.prompt; refreshPrompt()
      end}},"Quest reward settings","Use the HUD editor or shift-drag to move the shortcut."
  end

  local function build(v)
    view.sort:SetShown(v.tab==1)
    view.queue:SetShown(false)
    view.itinerary:SetShown(v.tab==4 and not not M.active.travel)
    view.wishlist:SetShown(v.tab~=4 and not not M.active.home)
    if v.tab==4 then return turnInRows() end
    if v.tab==2 then return planRows() end
    if v.tab==3 then return optionRows() end
    local rewards,id,title,turn=M.visibleQuestRewards()
    local rows={}
    local priority=char.gearPriority
    if char.gearAuto then priority=M.talentPriority(M.scanTalents()) end
    for _,entry in ipairs(rewards) do
      if entry.usable==false or entry.usable==0 then
        entry.reason="Reported unusable"
      elseif entry.id then
        entry.comparison,entry.reason=M.rewardComparison(entry.id,entry.link,priority,pvp and 2 or 1)
      end
    end
    table.sort(rewards,function(a,b)
      if a.kind~=b.kind then return a.kind=="choice" end
      local x=a.comparison and a.comparison.rank or -math.huge
      local y=b.comparison and b.comparison.rank or -math.huge
      if x~=y then return x>y end
      return a.index<b.index
    end)
    for _,entry in ipairs(rewards) do
      local compared=entry.comparison
      local note=compared and ("Leveling %+.1f    •    PvP %+.1f    •    %s"):format(compared.a,compared.b,compared.slot)
        or entry.reason or "No supported, cached comparison"
      local detail=compared and ("Compared with "..compared.replaces.."\n"..(compared.changes~="" and compared.changes or "Equal tracked stats")) or note
      local source=entry.kind=="choice" and "Choose one" or "Guaranteed"
      local planned=picks[id] and picks[id].item==entry.id and picks[id].kind==entry.kind
      rows[#rows+1]={M.icon(entry.icon)..entry.name.." ×"..entry.qty.."    •    "..source..(planned and "    •    Planned" or ""),note,
        function(mouse)
          if mouse=="RightButton" then
            if entry.id and M.addWish then
              M.addWish(entry.id,source.." quest reward    •    "..title)
              if char.hub and char.hub.wishes[entry.id] then M.say("Saved "..entry.name.." to Wishlist.") end
            end
          else storePick(id,title,entry) end
        end,detail.."\nClick to toggle plan. Right-click for Wishlist.",link=entry.link}
    end
    if #rows==0 then rows[1]={"No item rewards visible","Select a quest in the quest log or open its turn-in window, then refresh."} end
    view.sort:SetText(pvp and "PvP ranking" or "Leveling ranking")
    return rows,(title or "Quest rewards").."    •    "..(turn and "Turn-in" or priority),
      "Choices rank separately from guaranteed rewards. Inspect effects, restrictions and set bonuses before choosing."
  end
  function M.rewardOpen(tab)
    if not view then
      view=M.sheet("QuestRewards","MRF   /   Quest Rewards",{"Compare","Planned","Settings","Turn-ins"},build)
      view.sort=M.btn(view.frame,276,489,103,"Leveling ranking",function() pvp=not pvp; view.refresh() end)
      view.queue=M.btn(view.frame,276,489,103,"Queue mapped",queueTurnIns)
      view.wishlist=M.btn(view.frame,382,489,102,"Wishlist",function() view.frame:Hide(); M.hubOpen(5) end)
      view.itinerary=M.btn(view.frame,382,489,102,"Itinerary",function() view.frame:Hide(); M.itineraryOpen() end)
      M.btn(view.frame,488,489,103,"Refresh",view.refresh)
    end
    view.open(tab or 1)
  end

  prompt=M.strip("MRFRewardPrompt",settings,315,29,310,148)
  local button=M.control(prompt)
  button:SetSize(311,25)
  button:SetPoint("TOPLEFT",2,-2)
  prompt.caption=M.flat(button,6,4,301,"GameFontHighlightSmall")
  button:SetScript("OnClick",function() M.rewardOpen() end)
  button:RegisterForDrag("LeftButton")
  button:SetScript("OnDragStart",function() if R(IsShiftKeyDown) then prompt:StartMoving() end end)
  button:SetScript("OnDragStop",function()
    local stop=prompt:GetScript("OnDragStop")
    if stop then stop(prompt) end
  end)
  local watch=CreateFrame("Frame")
  for _,event in ipairs({"QUEST_COMPLETE","QUEST_FINISHED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do
    watch:RegisterEvent(event)
  end
  watch:SetScript("OnEvent",function(_,event)
    if event=="QUEST_FINISHED" or event=="PLAYER_REGEN_DISABLED" then M.hudShow(prompt,false); return end
    if not settings.prompt or queued then return end
    if C_Timer and C_Timer.After then
      queued=true
      C_Timer.After(.1,function() queued=false; refreshPrompt() end)
    else refreshPrompt() end
  end)
end)
