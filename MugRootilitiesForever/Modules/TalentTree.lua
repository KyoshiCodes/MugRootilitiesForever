local _,M=...
M.file("plan",function()
  function M.targetRanks(data,plan)
    local ranks,extra,total,unknown={},0,0,0
    for _,t in ipairs(data.rows) do
      local n=math.min(t.max,math.max(t.rank or 0,plan[t.key] or plan[t.previous] or 0))
      ranks[t.reference or t.name]=n
      total=total+n
      if t.rank then extra=extra+n-t.rank else unknown=unknown+n end
    end
    return ranks,extra,total,unknown
  end
  function M.requirements(data,ranks,t)
    local missing=((t.tier or 1)-1)*5
    for _,r in ipairs(data.rows) do
      if r.tab==t.tab and r.tier and r.tier<(t.tier or 1) then missing=missing-ranks[r.reference or r.name] end
    end
    local parts={}
    local need=data.byName[t.need]
    if t.need and (not need or (ranks[t.need] or 0)<need.max) then parts[1]="Needs "..t.need end
    if missing>0 then parts[#parts+1]=missing.." earlier points needed" end
    if #parts>0 then return table.concat(parts,"   •   ") end
  end
  local f,tab,mode,notify,data,selected,summary,detail,queue,cycle,undo
  local modes={"Solo","Group","PvP","Guide"}
  local buttons,cells,history={},{},{}
  -- Native WoW texture stems, including the original names of renamed trees.
  local className,class=UnitClass("player")
  local stems={PALADIN={"Holy","Protection","Combat"},WARLOCK={"Curses","Summoning","Destruction"},
    SHAMAN={"ElementalCombat","Enhancement","Restoration"}}
  local pieces,shownArt={},nil
  local function backdrop()
    if shownArt==tab then return end
    shownArt=tab
    local tree=stems[class] and stems[class][tab] or data.trees[tab]:gsub(" ","")
    local file="Interface\\TalentFrame\\"..class:sub(1,1)..class:sub(2):lower()..tree.."-"
    local ok=true
    for i,part in ipairs({"TopLeft","TopRight","BottomLeft","BottomRight"}) do
      local right,bottom=i%2==0,i>2
      local tex=pieces[i]
      if not tex then
        tex=f:CreateTexture(nil,"BACKGROUND",nil,4)
        tex:SetPoint("TOPLEFT",right and 309 or 19,bottom and -449 or -115)
        tex:SetSize(right and 50 or 290,bottom and 98 or 334)
        tex:SetTexCoord(0,right and 44/64 or 1,0,bottom and 75/128 or 1)
        tex:SetAlpha(.46)
        pieces[i]=tex
      end
      if tex:SetTexture(file..part)==false then ok=false end
    end
    for _,tex in ipairs(pieces) do tex:SetShown(ok) end
  end
  local function position(t) return 42+(t.col-1)*82,123+(t.tier-1)*63 end
  local function draw()
    backdrop()
    local plan=MRFCharacter.plans[modes[mode]]
    local ranks,_,total=M.targetRanks(data,plan)
    local totals={0,0,0}
    local pending,blocked={},0
    for _,t in ipairs(data.rows) do
      local goal=ranks[t.reference or t.name]
      totals[t.tab]=(totals[t.tab] or 0)+goal
      if goal>(t.rank or 0) then
        if M.requirements(data,ranks,t) then blocked=blocked+1 end
        pending[#pending+1]=t.name.."   "..(t.rank or "?").." > "..goal
      end
    end
    cycle:SetText(modes[mode])
    undo:SetEnabled(#history>0)
    for i,b in ipairs(buttons) do
      b:SetText(data.trees[i].."   "..totals[i]); b:SetEnabled(i~=tab)
    end
    summary:SetText(("Targets    %d / 51     •     %d ranks visible     •     %d plans need prerequisites"):format(total,data.live,blocked))
    for _,cell in ipairs(cells) do
      local t=data.byName[cell.name]
      local show=t and t.tab==tab
      cell.b:SetShown(not not show)
      if cell.line then cell.line:SetShown(not not show) end
      if show then
        local goal=ranks[cell.name]
        local hint=M.requirements(data,ranks,t)
        local planned=goal>(t.rank or 0)
        local color=planned and (hint and "ffb257" or "44dbff") or goal>0 and "9ad873" or "a5aaaf"
        cell.icon:SetTexture(t.icon or 134939)
        cell.icon:SetDesaturated(goal==0)
        cell.text:SetText("|cff"..color..(t.rank or "?")..(planned and ">"..goal or "").."/"..t.max.."|r")
        cell.edge:SetColorTexture(tonumber(color:sub(1,2),16)/255,tonumber(color:sub(3,4),16)/255,tonumber(color:sub(5),16)/255,selected==cell.name and 1 or .55)
        if cell.line then cell.line:SetColorTexture(.8,.65,.36,.7) end
        cell.tip=t.name.."\n"..(hint or "No unmet reference prerequisite").."\n"..(t.rank and "Learned "..t.rank or "Live rank unknown").."   •   Target "..goal
      end
    end
    local t=data.byName[selected]
    if t and t.tab==tab then
      local description=M.read(C_Spell and C_Spell.GetSpellDescription or GetSpellDescription,t.spell)
      detail:SetText(M.icon(t.icon,22).."|cff9cde76"..t.name.."|r\n\nLearned "..(t.rank or "?").."    Target "..ranks[selected].." / "..t.max.."\n\n"..(M.requirements(data,ranks,t) or "Reference requirements met").."\n\n"..(description or ""))
    else detail:SetText("Hover a talent to inspect it.\n\nLeft-click adds a rank.\nRight-click removes a target rank.\n\nYour live talents stay unchanged.") end
    queue:SetText("|cff44dbffPlanned   •   "..#pending.."|r\n\n"..(#pending>0 and table.concat(pending,"\n",1,math.min(6,#pending)) or "No new ranks selected."))
    notify(tab,mode,false)
  end
  local function refresh()
    data=M.scanTalents()
    draw()
  end
  local function node(t)
    local x,y=position(t)
    local b=CreateFrame("Button",nil,f)
    b:SetPoint("TOPLEFT",x,-y); b:SetSize(52,54)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    local cell={name=t.reference,b=b}
    cells[#cells+1]=cell
    cell.edge=b:CreateTexture(nil,"BACKGROUND"); cell.edge:SetPoint("TOP",0,0); cell.edge:SetSize(40,40)
    cell.icon=b:CreateTexture(nil,"ARTWORK"); cell.icon:SetPoint("TOP",0,-2); cell.icon:SetSize(36,36)
    cell.icon:SetTexCoord(.07,.93,.07,.93)
    local plate=b:CreateTexture(nil,"BACKGROUND")
    plate:SetPoint("BOTTOM",0,-1); plate:SetSize(52,15); plate:SetColorTexture(.02,.02,.02,.89)
    cell.text=M.flat(b,0,41,52,"GameFontHighlightSmall"); cell.text:SetJustifyH("CENTER")
    local parent=data.byName[t.need]
    if parent and parent.col and parent.tab==t.tab and f.CreateLine then
      local px,py=position(parent)
      local line=f:CreateLine(nil,"BORDER")
      if line then
        line:SetThickness(2)
        line:SetStartPoint("TOPLEFT",f,px+26,-py-20)
        line:SetEndPoint("TOPLEFT",f,x+26,-y-20)
        cell.line=line
      end
    end
    b:SetScript("OnEnter",function()
      selected=cell.name; draw()
      GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
      GameTooltip:SetText(cell.tip); GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    b:SetScript("OnClick",function(_,mouse)
      local row=data.byName[cell.name]
      local plan=MRFCharacter.plans[modes[mode]]
      local targets,_,total=M.targetRanks(data,plan)
      local n=targets[cell.name]
      local goal=math.max(row.rank or 0,math.min(row.max,n+(mouse=="RightButton" and -1 or 1)))
      if goal==n then return end
      if goal>n and total>=51 then M.say("The plan already uses 51 points."); return end
      history[#history+1]={plan=plan,key=row.key,old=plan[row.key],tab=tab,mode=mode}
      if #history>60 then table.remove(history,1) end
      plan[row.key]=goal; selected=cell.name; draw()
    end)
  end
  function M.treeOpen(which,preset,callback)
    tab,mode,notify=which<=3 and which or 1,preset,callback
    selected=nil; history={}
    data=M.scanTalents()
    if not f then
      f=M.panel("Tree","MRF   /   "..M.classBadge(class,className).."   /   Talents",610)
      for i=1,3 do
        buttons[i]=M.btn(f,15+(i-1)*154,52,151,"",function() tab=i; selected=nil; draw() end)
      end
      cycle=M.btn(f,478,52,116,"",function() mode=mode%#modes+1; draw() end)
      summary=M.flat(f,19,92,570,"GameFontNormal")
      for i=1,7 do M.flat(f,14,137+(i-1)*63,24,"GameFontHighlightSmall"):SetText((i-1)*5) end
      for _,t in ipairs(data.rows) do if t.col and t.tier then node(t) end end
      detail=M.label(f,369,128,218,""); detail:SetHeight(217); detail:SetJustifyV("TOP")
      queue=M.label(f,369,365,218,""); queue:SetHeight(157); queue:SetJustifyV("TOP")
      undo=M.btn(f,18,558,72,"Undo",function()
        local h=table.remove(history)
        if h then h.plan[h.key]=h.old; tab,mode=h.tab,h.mode; selected=nil; draw() end
      end)
      M.btn(f,94,558,80,"Refresh",refresh)
      M.btn(f,178,558,85,"List view",function() f:Hide(); notify(tab,mode,true) end)
      if M.levelPath then M.btn(f,267,558,88,"Builds",function() f:Hide(); M.buildOpen() end) end
      M.label(f,368,550,220,"Orange needs earlier ranks. Cyan shows targets. ? means unknown.","GameFontHighlightSmall")
      for _,ev in ipairs({"PLAYER_TALENT_UPDATE","TRAIT_CONFIG_UPDATED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_LEVEL_UP"}) do pcall(f.RegisterEvent,f,ev) end
      f:SetScript("OnEvent",function() if f:IsShown() then C_Timer.After(.3,refresh) end end)
    end
    f:Show(); draw()
  end
end)
