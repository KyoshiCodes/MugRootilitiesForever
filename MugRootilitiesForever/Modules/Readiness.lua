local _,M=...
M.file("home",function()
  local R=M.read
  local db=MRFCharacter
  local queue=db.actionQueue or {}
  db.actionQueue=queue
  local completed=db.actionQueueDone or {}
  db.actionQueueDone=completed
  local view,arranging
  local titles={"Adventure","Dungeons","PvP","Farming","My queue"}

  local function manual(fn,tab)
    return function() M[fn](tab) end
  end

  local function watched()
    local rows=M.questWatchSnapshot()
    local ready=0
    for _,quest in ipairs(rows) do if quest.ready and not quest.failed then ready=ready+1 end end
    return ("%d readable watched    •    %d ready to turn in"):format(#rows,ready)
  end

  local function supplies()
    local missing,unknown=M.packShortages()
    local total,priority=0,0
    for id in pairs(missing) do
      total=total+1
      if M.shoppingPriority(id) then priority=priority+1 end
    end
    return ("%d goals short    •    %d priority short    •    %d to check"):format(total,priority,unknown)
  end

  local function condition()
    local slots,durability=R(M.supplies)
    local warning=R(M.supplyWarnings)
    if warning and warning~="" then return warning end
    return ("%s free general slots    •    %s lowest durability"):format(slots or "?",durability and durability.."%" or "?")
  end

  local function classKit()
    local status=M.classKitReadiness()
    if not M.active.pack then return ("%d personal supply items"):format(status.total) end
    return ("%d short    •    %d ready    •    %d to check"):format(status.short,status.ready,status.unknown+status.untracked)
  end

  local function trip()
    local _,counts,name=M.tripTaskSnapshot()
    return ("%s    •    %d open    •    %d to check"):format(name or "Active itinerary",counts.open,counts.check)
  end

  local function dungeon()
    local current,needed,unknown,owned,done=M.dungeonReadiness()
    return ("%s    •    %d needed    •    %d to check    •    %d owned    •    %d done"):format(
      current or "All saved dungeons",needed,unknown,owned,done)
  end

  local function dungeonPriority()
    local current,_,_,_,_,pending=M.dungeonReadiness()
    return ("%s    •    %d priority needed or to check"):format(current or "All saved dungeons",pending)
  end

  local function match()
    local _,kind=R(IsInInstance)
    if kind=="pvp" or kind=="arena" then
      local s=M.currentMatchScore()
      if s then return ("%s final blows    •    %s deaths    •    %s HK"):format(s.blows or "?",s.deaths or "?",s.hk or "?") end
      return "Waiting for a readable personal scoreboard"
    end
    local last=db.pvp.matches[1]
    if not last then return "No retained battleground result" end
    return (last.area or "Last match").."    •    "..(last.won and "Win" or "Loss")
  end

  local function rivals()
    local marked,pending=0,0
    for _,opponent in pairs(db.pvp.rivals) do
      if opponent.star then marked=marked+1 end
      if opponent.duel and (opponent.duel.pending or 0)>0 then pending=pending+1 end
    end
    return ("%d marked    •    %d with unanswered deaths"):format(marked,pending)
  end

  local function session()
    local run,seconds,running=M.meterPendingRun()
    if not run then return ("No current run    •    %d saved"):format(#db.meter.saved) end
    return ("%s    •    %s    •    %dm %02ds    •    %d items"):format(
      run.title or "Current run",running and "Recording" or "Paused",math.floor(seconds/60),math.floor(seconds)%60,run.count or 0)
  end

  local function crafts()
    local total,n=0,0
    for _,qty in pairs(M.workshopPlans()) do total=total+qty; n=n+1 end
    return ("%d recipes    •    %d planned crafts"):format(n,total)
  end

  local function entry(id,title,module,status,open,needs)
    return {id=id,title=title,module=module,status=status,open=open,needs=needs}
  end

  local sections={
    {
      entry("watched","Watched quests","quests",watched,function() M.actions.quests("Watched") end),
      entry("errands","Ready turn-in errands","quests",function()
        local ready,mapped=0,0
        for _,q in ipairs(M.readyQuestTurnIns()) do
          if q.watched then ready=ready+1; if q.stop then mapped=mapped+1 end end
        end
        return ("%d watched ready    •    %d can be staged"):format(ready,mapped)
      end,function() M.errandsOpen(2,nil,true) end),
      entry("supplies","Bag Desk supplies","pack",supplies,manual("packOpen",7)),
      entry("classkit","Class supply kit","plan",classKit,manual("fieldGuide",6)),
      entry("classrestock","Restock class kit","plan",classKit,manual("fieldGuide",7),"pack"),
      entry("itinerary","Active trip tasks","travel",trip,manual("tripTasksOpen")),
      entry("training","Ability training","plan",function()
        return M.levelPath and M.levelPath.title or "Review class training recommendations"
      end,manual("buildOpen",4))
    },
    {
      entry("dungeonloot","Dungeon loot targets","plan",dungeon,manual("dungeonTargetsOpen")),
      entry("dungeonpriority","Priority dungeon targets","plan",dungeonPriority,manual("dungeonTargetsOpen",7)),
      entry("dungeonprep","Dungeon preparation","plan",condition,manual("fieldGuide",3)),
      entry("dungeonkit","Restock for dungeons","pack",supplies,manual("packOpen",7)),
      entry("dungeongear","Equipment comparison","plan",nil,manual("gearOpen"))
    },
    {
      entry("pvpstats","Battleground performance","pvp",match,manual("lastMatchOpen")),
      entry("pvpreview","PvP period review","pvp",nil,manual("pvpReviewOpen")),
      entry("radar","Threat radar","pvp",function()
        return db.pvp.alerts and "PvP Watch on    •    Inspect visible attackers" or "PvP Watch off    •    Open radar or review alerts"
      end,manual("radarOpen")),
      entry("rivals","Nemesis profiles","pvp",rivals,manual("intelOpen",2)),
      entry("command","PvP Command Center","pvp",nil,manual("commandOpen")),
      entry("pvpgear","PvP gear comparisons","plan",nil,manual("gearOpen",2))
    },
    {
      entry("meter","Current farm session","meter",session,function() M.action("meter") end),
      entry("runcompare","Saved run comparison","meter",function() return #db.meter.saved.." saved runs" end,manual("runCompareOpen")),
      entry("farmroutes","Farm route suggestions","meter",nil,manual("routesOpen")),
      entry("farmcraft","Recipe and restock check","meter",crafts,function() M.workshopOpen(nil,5) end,"recipes"),
      entry("farmsupplies","Farming supplies","pack",supplies,manual("packOpen",7)),
      entry("materialproject","Material project","home",function()
        local name,ready,total=M.materialProjectProgress()
        return ("%s    •    %d / %d materials ready"):format(name,ready,total)
      end,manual("materialProjectOpen",2))
    }
  }
  local entries={}
  for _,section in ipairs(sections) do
    for _,item in ipairs(section) do entries[item.id]=item end
  end

  local function context()
    local _,kind=R(IsInInstance)
    if kind=="pvp" or kind=="arena" then return 3 end
    if kind=="party" or kind=="raid" then return 2 end
    if M.active.meter and R(M.dockRun) then return 4 end
    return 1
  end

  function M.readinessQueueCount() return #queue end

  local function queued(id)
    for i,key in ipairs(queue) do if key==id then return i end end
  end

  local function available(item)
    return item and M.active[item.module] and (not item.needs or M.active[item.needs])
  end

  function M.readinessQueuePreview(limit)
    local rows={}
    if limit<=0 then return rows end
    for _,key in ipairs(queue) do
      local item=entries[key]
      if not completed[key] and available(item) then
        rows[#rows+1]={id=key,title=item.title,icon=M.byID[item.module].icon}
        if #rows>=limit then break end
      end
    end
    return rows
  end

  function M.toggleQueuedCompletion(key)
    if not queued(key) then return false end
    completed[key]=not completed[key] or nil
    return true
  end

  function M.openQueuedAction(key)
    local item=entries[key]
    if R(InCombatLockdown) or not queued(key) or completed[key] or not available(item) then return false end
    if view and view.frame:IsShown() then view.frame:Hide() end
    item.open()
    return true
  end

  function M.nextQueuedAction()
    if R(InCombatLockdown) then M.say("Open the next action after combat."); return end
    local nextAction=M.readinessQueuePreview(1)[1]
    if nextAction then M.openQueuedAction(nextAction.id) else M.readinessOpen(5) end
  end

  local function build(v)
    local rows,statuses={},{}
    local _,class=R(UnitClass,"player")
    local queueTab=v.tab==5
    v.queue:SetShown(not queueTab)
    v.queue:SetText("My queue ("..#queue..")")
    v.arrange:SetShown(queueTab)
    v.arrange:SetText(arranging and "Done ordering" or "Reorder")
    v.filter:SetShown(queueTab and not arranging)
    v.filter:SetText(db.hideDoneActions and "Show all" or "Hide done")
    local function add(item,key)
      local ready=available(item)
      if not ready and not queueTab then return end
      local title=item and item.title or "Unavailable action"
      local module=item and M.byID[item.module]
      local pos=queued(key)
      local status
      if ready and item.status then
        if statuses[item.status]==nil then statuses[item.status]=R(item.status) or false end
        status=statuses[item.status]
      end
      local note=ready and (status or module.title) or "Enable its module to open this action."
      local mark=completed[key] and "|cff9ad873Done|r  " or pos and "|cffefd27a◆|r  " or ""
      local help=queueTab and (arranging and "Click to move up. Right-click to move down."
        or "Shift-click to mark done or reopen. Right-click to remove.") or
        ("Right-click to "..(pos and "remove from" or "add to").." My queue.")
      rows[#rows+1]={M.icon(module and module.icon or M.logo)..mark..title,
        note,function(mouse)
          local i=queued(key)
          if queueTab and arranging and i then
            local to=i+(mouse=="RightButton" and 1 or -1)
            if to>=1 and to<=#queue then
              queue[i],queue[to]=queue[to],queue[i]
              v.page=math.ceil(to/7)
            end
          elseif mouse=="RightButton" then
            if i then table.remove(queue,i); completed[key]=nil
            elseif #queue<12 then queue[#queue+1]=key
            else M.say("Queue full. Remove an action first.") end
          elseif queueTab and R(IsShiftKeyDown) then M.toggleQueuedCompletion(key)
          elseif ready then
            v.frame:Hide()
            item.open()
          end
        end,note.."\n"..help}
    end
    if queueTab then
      for _,key in ipairs(queue) do
        if arranging or not db.hideDoneActions or not completed[key] then add(entries[key],key) end
      end
    else
      for _,item in ipairs(sections[v.tab]) do add(item,item.id) end
    end
    if #rows==0 then
      rows[1]=queueTab and (#queue>0 and {"No open actions shown","Choose Show all to review completed actions."}
        or {"No queued actions","Right-click an action on any activity tab to add it."})
        or {"No active tools here","Enable tools in Modules to populate this view."}
    end
    local title=titles[v.tab]
    local foot="Click to open a tool. Right-click to add or remove a queued action."
    if queueTab then
      local done=0
      for _,key in ipairs(queue) do if completed[key] then done=done+1 end end
      title=title..("    •    %d / 12 actions    •    %d done"):format(#queue,done)
      foot=arranging and "Click to move up. Right-click to move down."
        or "Click to open. Shift-click to mark done or reopen. Right-click to remove."
    end
    return rows,M.classBadge(class,title),foot
  end

  function M.readinessOpen(tab)
    if not view then
      view=M.sheet("Readiness","MRF   /   Readiness",titles,build)
      M.btn(view.frame,331,13,126,"Dashboard",function() view.frame:Hide(); M.action("home") end)
      view.queue=M.btn(view.frame,276,489,143,"My queue",function() view.select(5) end)
      view.arrange=M.btn(view.frame,276,489,89,"Reorder",function()
        arranging=not arranging
        view.select(5)
      end)
      view.filter=M.btn(view.frame,372,489,90,"Hide done",function()
        db.hideDoneActions=not db.hideDoneActions or nil
        view.select(5)
      end)
      M.btn(view.frame,469,489,122,"Refresh",view.refresh)
      local elapsed=0
      view.frame:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=3 then elapsed=0; if view.frame:IsVisible() then view.refresh() end end
      end)
    end
    arranging=nil
    view.open(tab or context())
  end
end)
