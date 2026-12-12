local _,M=...
local R=M.read
M.file("home",function()
  local view
  local name,class=UnitClass("player")
  local sections={"Progress","Equipment","Talents","Professions","Statistics","World"}
  local db=MRFCharacter
  db.characterCards=db.characterCards or {order={1,2,3,4,5,6},hidden={}}
  local cards=db.characterCards
  local function skills()
    local list,seen={},{}
    local function add(title,icon,rank,cap)
      if not title or seen[title] or type(rank)~="number" or type(cap)~="number" or cap<=0 then return end
      seen[title]=true
      list[#list+1]={M.icon(icon)..title.."    •    "..rank.." / "..cap,
        rank>=cap and "At current skill cap" or (cap-rank).." points to current cap",skill=title,rank=rank,cap=cap}
    end
    for _,id in pairs({R(GetProfessions)}) do
      if type(id)=="number" then add(R(GetProfessionInfo,id)) end
    end
    if #list==0 then
      local category=false
      for i=1,R(GetNumSkillLines) or 0 do
        local n,h,_,rank,_,_,cap=R(GetSkillLineInfo,i)
        if h then category=n=="Professions" or n=="Secondary Skills" or n==TRADE_SKILLS or n==SECONDARY_SKILLS
        elseif category then add(n,nil,rank,cap) end
      end
    end
    table.sort(list,function(a,b) return a[1]<b[1] end)
    return list
  end
  M.professionRows=skills
  local function build(v)
    local rows={}
    local level=R(UnitLevel,"player") or "?"
    local top=M.classBadge(class,(R(UnitName,"player") or name).."    •    Level "..level).."    •    "..(R(GetZoneText) or "")
    local foot="Click a row to inspect it. Customize changes the order and visibility of overview rows."
    local function jump(fn,...)
      local args={...}
      return function() v.frame:Hide(); fn(unpack(args)) end
    end
    local function section(i) return function() v.select(i+1) end end
    local function xp()
      local now,cap=R(UnitXP,"player"),R(UnitXPMax,"player")
      return now and cap and cap>0 and ("%d / %d XP    •    %d to next level"):format(now,cap,math.max(0,cap-now)) or "No active XP bar"
    end
    local function stats()
      local p=M.active.pvp and db.pvp.stats.all
      return (p and ((p.k or 0).." kills / "..(p.d or 0).." deaths") or "PvP off").."    •    "..(M.active.meter and #db.meter.saved.." saved runs" or "Meter off")
    end
    if v.tab==1 then
      local _,low=R(M.supplies)
      local parts={xp(),low and "Lowest durability "..low.."%" or "Inspect equipped items",
        M.active.plan and M.levelPath and M.levelPath.title or "Review class plan",#skills().." visible skills",stats(),"Quest, farm, vendor and transport pins"}
      local icons={134939,132624,136243,134708,132090,134269}
      for _,i in ipairs(cards.order) do
        if not cards.hidden[i] then rows[#rows+1]={M.icon(icons[i])..sections[i],parts[i],i==6 and jump(M.worldOpen) or section(i)} end
      end
    elseif v.tab==2 then
      rows[1]={"Level "..level,xp()}
      if M.active.quests then rows[#rows+1]={"Quest Desk",R(M.questStats) or "Review your current quests.",jump(M.action,"quests")} end
      rows[#rows+1]={"Personal milestones","View progress across activities.",jump(M.intelOpen,5)}
      if M.active.plan then rows[#rows+1]={"Progression roadmap","Upcoming talents, training and equipment.",jump(M.roadmapOpen)} end
    elseif v.tab==3 and M.active.plan then
      rows[1]={"Bag upgrades","Compare your gear with items in your bags.",jump(M.gearOpen,1)}
      M.equipmentRows(rows)
    elseif v.tab==4 and M.active.plan then
      local data=M.scanTalents()
      for i,t in ipairs(data.trees) do
        rows[#rows+1]={t.."    •    "..(data.spent[i] or "?").." observed points","Open the talent tree.",jump(M.showTree,i)}
      end
      rows[#rows+1]={"Selected build",M.levelPath and M.levelPath.title or "Manual",jump(M.buildOpen,1)}
      foot="Only visible ranks count. Verify partial data against your talent book."
    elseif v.tab==5 then
      rows=skills()
      if #rows==0 then rows[1]={"No profession ranks visible","Open the skills window and refresh. The legacy fallback reads visible profession sections."} end
      if M.active.meter then rows[#rows+1]={"Workshop","Review production costs and market opportunities.",jump(M.workshopOpen)} end
    elseif v.tab==6 then
      rows[1]={"This character",stats()}
      if M.active.pvp then
        rows[#rows+1]={"PvP records","Opponent history and matchups.",jump(M.statsOpen)}
        rows[#rows+1]={"Battle reports","Team performance and observed casts.",jump(M.battleOpen)}
      end
      if M.active.meter then rows[#rows+1]={"Run library","Compare or export saved runs.",jump(M.runsOpen)} end
      for _,e in ipairs({{"Strength",1},{"Agility",2},{"Stamina",3},{"Intellect",4},{"Spirit",5}}) do
        local base,value=R(UnitStat,"player",e[2])
        if value then rows[#rows+1]={e[1].."    •    "..value,"Base "..(base or "?")} end
      end
    elseif v.tab==7 then
      for pos,i in ipairs(cards.order) do
        rows[pos]={sections[i].."    •    "..(cards.hidden[i] and "Hidden" or "Visible"),"Click to move up. Right-click to toggle.",function(mouse)
          if mouse=="RightButton" then cards.hidden[i]=not cards.hidden[i] or nil
          else table.insert(cards.order,pos==1 and #sections or pos-1,table.remove(cards.order,pos)) end
        end}
      end
      foot="Moving the first row sends it to the end. Settings are saved on this character."
    end
    if #rows==0 then rows[1]={v.tab==1 and "Restore rows under Customize" or "Enable Class Planner","Use Modules to manage optional features."} end
    return rows,top,foot
  end
  function M.characterOpen(section)
    if not view then
      view=M.sheet("Character","MRF   /   Character",{"Overview","Progress","Gear","Talents","Skills","Stats","Customize"},build)
      M.btn(view.frame,277,489,100,"World",function() view.frame:Hide(); M.worldOpen() end)
      M.btn(view.frame,384,489,101,"Today",function() view.frame:Hide(); M.deskOpen(1) end)
      M.btn(view.frame,492,489,100,"Refresh",view.refresh)
    end
    view.open(type(section)=="number" and section or 1)
  end
end)
