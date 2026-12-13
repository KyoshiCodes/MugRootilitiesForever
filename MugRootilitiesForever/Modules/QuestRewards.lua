local _,M=...
local R=M.read
M.file("plan",function()
  local view,pvp
  local char=MRFCharacter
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

  local function build()
    local rewards,id,title,turn=M.visibleQuestRewards()
    local rows={}
    local priority=char.gearPriority
    if char.gearAuto then priority=M.talentPriority(M.scanTalents()) end
    for _,entry in ipairs(rewards) do
      local a,b
      if entry.id and entry.usable~=false and entry.usable~=0 then a,b=M.wishScores(entry.id,priority) end
      entry.a,entry.b=a,b
    end
    table.sort(rewards,function(a,b)
      if a.kind~=b.kind then return a.kind=="choice" end
      local x,y=pvp and a.b or a.a,pvp and b.b or b.a
      if x~=y then return (x or -math.huge)>(y or -math.huge) end
      return a.index<b.index
    end)
    for _,entry in ipairs(rewards) do
      local note=entry.a and ("Leveling %+.1f    •    PvP %+.1f"):format(entry.a,entry.b)
        or (entry.usable==false or entry.usable==0) and "Reported unusable" or "No supported, cached comparison"
      local source=entry.kind=="choice" and "Choose one" or "Guaranteed"
      rows[#rows+1]={M.icon(entry.icon)..entry.name.." ×"..entry.qty.."    •    "..source,note,
        function(mouse)
          if mouse=="RightButton" and entry.id and M.addWish then
            M.addWish(entry.id,source.." quest reward    •    "..title)
            if char.hub and char.hub.wishes[entry.id] then M.say("Saved "..entry.name.." to Wishlist.") end
          end
        end,note.."\nRight-click to save a target when Dashboard is enabled.",link=entry.link}
    end
    if #rows==0 then rows[1]={"No item rewards visible","Select a quest in the quest log or open its turn-in window, then refresh."} end
    view.sort:SetText(pvp and "PvP ranking" or "Leveling ranking")
    return rows,(title or "Quest rewards").."    •    "..(turn and "Turn-in" or priority),
      "Choices rank separately from guaranteed rewards. Inspect effects, restrictions and set bonuses before choosing."
  end
  function M.rewardOpen()
    if not view then
      view=M.sheet("QuestRewards","MRF   /   Quest Rewards",{"Compare"},build)
      view.sort=M.btn(view.frame,276,489,103,"Leveling ranking",function() pvp=not pvp; view.refresh() end)
      M.btn(view.frame,382,489,102,"Wishlist",function() if M.hubOpen then view.frame:Hide(); M.hubOpen(5) end end)
      M.btn(view.frame,488,489,103,"Refresh",view.refresh)
    end
    view.open(1)
  end
end)
