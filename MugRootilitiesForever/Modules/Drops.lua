-- Optional reverse lookup. Never persist provider data or scan during combat.
local _,M=...
M.file("meter",function()
  local R=M.read
  local index,ids,nextIndex,ticker,view,focus,matchName
  local function state()
    if ticker then return ("Indexing   %d%%"):format(math.floor((nextIndex-1)*100/#ids)) end
    return index and "QuestieDB ready" or "Local history"
  end
  local function stop()
    if ticker then ticker:Cancel(); ticker=nil end
    ids=nil
  end
  local function start()
    if ticker or index then stop(); index=nil; view.refresh(); return end
    local item=LibQuestieDB and LibQuestieDB.Item
    if not item or not item.npcDrops or R(InCombatLockdown) then
      M.say("Build outside combat with QuestieDB loaded."); return
    end
    ids=R(item.GetAllIds)
    if type(ids)~="table" or #ids==0 then M.say("QuestieDB item list unavailable."); return end
    nextIndex,index=1,{}
    ticker=C_Timer.NewTicker(.05,function()
      if not ids or R(InCombatLockdown) then return end
      local limit=math.min(nextIndex+99,#ids)
      local startMs=R(debugprofilestop)
      while nextIndex<=limit do
        local id=ids[nextIndex]
        for _,mob in ipairs(R(item.npcDrops,id) or {}) do
          if type(mob)=="number" then
            index[mob]=index[mob] or {}
            index[mob][id]=true
          end
        end
        nextIndex=nextIndex+1
        if startMs and debugprofilestop()-startMs>1.5 then break end
      end
      if nextIndex>#ids then stop() end
      if view.frame:IsShown() and (not ticker or nextIndex%500<100) then view.refresh() end
    end)
    view.refresh()
  end
  local function itemLabel(id)
    local name,_,_,_,_,_,_,_,_,tex,price=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    name=name or R(LibQuestieDB and LibQuestieDB.Item and LibQuestieDB.Item.name,id)
    return M.icon(tex)..(name or "Item #"..id),price
  end
  local function track(id)
    local F=M.goals
    if not M.active.goals or not F.db then M.say("Enable Fieldbook to track drops."); return end
    if not F.db.goals[id] then F.db.goals[id]=1; F.refresh() end
    M.say("Fieldbook goal   •   "..itemLabel(id))
  end
  local function build(v)
    local mobs={}
    local function scan(s)
      if not s then return end
      for _,r in pairs(s.mobs) do
        local row=mobs[r.id] or {name=r.name,id=r.id,kills=0,drops={},zones={}}
        mobs[r.id]=row
        row.kills=row.kills+r.n
        row.zones[r.zone]=true
        if not r.name:match("^NPC #") then row.name=r.name end
        for id,n in pairs(r.drops) do row.drops[id]=(row.drops[id] or 0)+n end
      end
    end
    local db=MRFCharacter.meter
    if db then
      scan(db.pending)
      for _,s in ipairs(db.saved) do scan(s) end
    end
    local list={}
    local top=state()
    v.index:SetText(ticker and "Cancel scan" or index and "Free index" or "Build index")
    if v.tab==1 then
      for _,mob in pairs(mobs) do
        local zones={}
        for area in pairs(mob.zones) do zones[#zones+1]=area end
        table.sort(zones)
        list[#list+1]={M.icon(132155)..mob.name.."   •   "..mob.kills.." group kills",table.concat(zones,", "),
          function() focus,matchName=mob.id,mob.name; v.select(2) end,nil,mob.kills}
      end
      top=top.."    •    "..#list.." creatures in current and saved runs"
    elseif focus then
      local mob=mobs[focus] or {kills=0,drops={}}
      local possible=index and index[focus] or {}
      top=top.."   •   "..(matchName or "NPC #"..focus).."   •   "..mob.kills.." group kills"
      local function row(id,n)
        local label,price=itemLabel(id)
        local evidence=n and ("Observed ×"..n) or "QuestieDB only"
        if n and possible[id] then evidence=evidence.."   •   QuestieDB" end
        local vendor=price and price>0 and ("   •   "..price.." copper each") or ""
        if n and mob.kills>0 then evidence=evidence..("   •   %.2f units/kill"):format(n/mob.kills) end
        local goal=M.active.goals and M.goals.db and M.goals.db.goals[id]
        list[#list+1]={label..(goal and "   |cff9bdb73Tracked|r" or ""),evidence..vendor,
          function() track(id) end,nil,n or 0}
      end
      if v.tab~=3 then for id,n in pairs(mob.drops) do row(id,n) end end
      if v.tab~=4 then
        for id in pairs(possible) do if v.tab==3 or not mob.drops[id] then row(id,mob.drops[id]) end end
      end
    else top=top.."    •    Target a creature or choose one in History." end
    table.sort(list,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    if #list==0 then list[1]={"No matching records",v.tab==1 and "Start the meter to collect local history." or "Build the optional QuestieDB index to look up possible drops."} end
    return list,top,"Click an item to track it. Quantities are receipts, not drop chances. Index lasts until reload."
  end
  local function selectTarget()
    local guid=R(UnitGUID,"target")
    local id=type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    if not id then M.say("Select a creature with a visible ID."); return end
    focus,matchName=id,R(UnitName,"target")
    view.select(2)
  end
  function M.dropOpen(id,name)
    if not view then
      view=M.sheet("Drops","MRF   /   Drop explorer",{"History","All drops","QuestieDB","Observed"},build)
      view.index=M.btn(view.frame,275,489,112,"Build index",start)
      M.btn(view.frame,392,489,93,"Target",selectTarget)
      M.btn(view.frame,490,489,102,"Meter",function() view.frame:Hide(); M.action("meter") end)
    end
    focus,matchName=id,name
    view.open(id and 2 or 1)
    if not id and R(UnitExists,"target") and not R(UnitIsPlayer,"target") then selectTarget() end
  end
end)
