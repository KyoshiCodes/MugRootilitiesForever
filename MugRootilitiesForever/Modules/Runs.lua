local _,M=...
M.file("meter",function()
  local db=MRFCharacter.meter
  db.limit=db.limit or 20
  local view,undo,confirm,group,editor,editing
  local query,filter="",1
  local filters={"All runs","Protected","Tagged","With notes"}
  local metric=1
  local metrics={{"XP","xp",1},{"Net gold","net",10000},{"Items","count",1},{"Kills","kills",1},{"Rep","rep",1}}
  local function where(s)
    if s.farm then return "Tag • "..s.farm end
    local zone
    for _,r in pairs(s.mobs) do
      if not r.zone or r.zone=="Unknown area" or (zone and zone~=r.zone) then return end
      zone=r.zone
    end
    if zone then return "Zone • "..zone end
  end
  local function remove(i)
    undo={index=i,run=table.remove(db.saved,i)}
    M.forgetRun(undo.run)
    confirm,group=nil,nil
  end
  function M.archiveRun(s)
    if #db.saved>db.limit then
      M.say("More runs than the current limit. Your session is paused. Review /mrf runs before saving.")
      return false
    end
    if #db.saved==db.limit then
      local i=#db.saved
      while i>0 and db.saved[i].protected do i=i-1 end
      if i==0 then
        M.say("Every saved run is protected. Your run is paused. Raise the limit or unprotect a run in /mrf runs.")
        return false
      end
      remove(i)
      undo.index=i+1
    end
    s.savedAt=M.read(GetServerTime)
    confirm,group=nil,nil
    table.insert(db.saved,1,s)
    M.checkFeats()
    if view and view.frame:IsShown() then view.refresh() end
    return true
  end
  function M.repeatFarms(which)
    local byKey,results={},{}
    local m=metrics[which]
    for _,s in ipairs(db.saved) do
      local k=where(s)
      if k and s.elapsed>=60 and type(s[m[2]])=="number" then
        local g=byKey[k]
        if not g then
          g={title=k,seconds=0,total=0,low=math.huge,high=-math.huge,runs={}}
          byKey[k]=g; results[#results+1]=g
        end
        local n=s[m[2]]/m[3]
        local rate=n*3600/s.elapsed
        g.low=math.min(g.low,rate); g.high=math.max(g.high,rate)
        g.seconds=g.seconds+s.elapsed; g.total=g.total+n
        g.runs[#g.runs+1]={s=s,rate=rate}
      end
    end
    for _,g in ipairs(results) do
      g.rate=g.total*3600/g.seconds
      local n=#g.runs
      g.evidence=n==1 and "Single run" or (n>=3 and g.seconds>=1800 and "3+ runs / 30+ min" or "Small sample")
    end
    table.sort(results,function(a,b)
      if a.rate==b.rate then return a.title<b.title end
      return a.rate>b.rate
    end)
    return results
  end

  -- Keep item receipts separate from attributed drops. Never sum both as loot.
  local function cell(value)
    if type(value)=="number" then return tostring(value) end
    local s=tostring(value or ""):gsub("[%c|]"," "):match("^%s*(.-)%s*$")
    if s:find("^[=+@%-]") then s="'"..s end
    return s
  end
  function M.runExport(s)
    local lines={}
    local function add(...)
      local row={}
      for i=1,select("#",...) do row[i]=cell((select(i,...))) end
      lines[#lines+1]=table.concat(row,"\t")
    end
    if not s then
      add("Run","Farm","SavedEpoch","Seconds","XP","NetCopper","IncomeCopper","Items","GroupKills","Reputation")
      for _,r in ipairs(db.saved) do
        add(r.title,where(r),r.savedAt,r.elapsed,r.xp,r.net,r.income,r.count,r.kills,r.rep)
      end
    else
      add("Run","Type","Zone","NPC","NPC_ID","Item_ID","Quantity","Faction")
      for _,r in pairs(s.items) do add(s.title,"Receipt",r.zone,"","",r.id,r.n,"") end
      for _,r in pairs(s.mobs) do
        add(s.title,"Group kills",r.zone,r.name,r.id,"",r.n,"")
        for id,n in pairs(r.drops) do add(s.title,"Attributed subset",r.zone,r.name,r.id,id,n,"") end
      end
      for faction,n in pairs(s.factions) do add(s.title,"Reputation","","","","",n,faction) end
      local header=table.remove(lines,1)
      table.sort(lines); table.insert(lines,1,header)
    end
    local pages={""}
    for _,line in ipairs(lines) do
      if #pages[#pages]+#line+1>3200 and pages[#pages]~="" then pages[#pages+1]="" end
      pages[#pages]=pages[#pages]..line.."\n"
    end
    return pages
  end
  local export,pages,index
  local function copy(s)
    local function render()
      export.page:SetText(("Part %d / %d    •    Ctrl+C copies the selected rows"):format(index,#pages))
      export.prev:SetEnabled(index>1); export.next:SetEnabled(index<#pages)
      export.box:SetText(pages[index]); export.box:SetFocus(); export.box:HighlightText()
    end
    if not export then
      local f=M.panel("RunExport","MRF   /   Copy tab-separated data",474)
      local scroll=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate")
      scroll:SetPoint("TOPLEFT",22,-96); scroll:SetSize(536,294)
      local box=CreateFrame("EditBox",nil,scroll)
      box:SetMultiLine(true); box:SetAutoFocus(false); box:SetFontObject("GameFontHighlightSmall")
      box:SetWidth(525); box:SetHeight(294); box:SetMaxLetters(0)
      scroll:SetScrollChild(box)
      export={frame=f,box=box,page=M.flat(f,22,66,555)}
      export.prev=M.btn(f,20,417,120,"Previous",function() index=math.max(1,index-1); render() end)
      export.next=M.btn(f,145,417,120,"Next part",function() index=math.min(#pages,index+1); render() end)
      M.btn(f,270,417,145,"Select again",render)
      M.btn(f,420,417,160,"Run library",function() f:Hide(); view.open(3) end)
      box:SetScript("OnEscapePressed",function() f:Hide() end)
      f:SetScript("OnHide",function() box:ClearFocus(); box:SetText(""); pages=nil end)
    end
    pages=M.runExport(s); index=1
    view.frame:Hide(); export.frame:Show(); render()
  end
  local function clean(text,multiline)
    return text:gsub("[%c|]",function(c)
      if multiline and c=="\n" then return c end
      return " "
    end):match("^%s*(.-)%s*$")
  end

  local function matches(run)
    if filter==2 and not run.protected or filter==3 and not run.farm or filter==4 and not run.note then return false end
    if query=="" then return true end
    local function contains(text) return type(text)=="string" and text:lower():find(query,1,true) end
    if contains(run.title) or contains(run.farm) or contains(run.note) or contains(run.recordedZone) then return true end
    for zone in pairs((run.zoneBreakdown and run.zoneBreakdown.areas) or {}) do
      if contains(zone) then return true end
    end
    for _,entry in pairs(run.mobs or {}) do if contains(entry.zone) then return true end end
    for _,entry in pairs(run.items or {}) do if contains(entry.zone) then return true end end
    return false
  end

  local function editRun(run)
    editing=run
    if not editor then
      local f=M.panel("RunNotes","Run journal entry",365)
      editor={frame=f}
      M.flat(f,22,68,560):SetText("Run title")
      editor.title=M.entry(f,22,87,562,40)
      M.flat(f,22,122,560):SetText("Farm tag")
      editor.tag=M.entry(f,22,141,562,40)
      M.flat(f,22,177,560):SetText("Notes")
      local scroll=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate")
      scroll:SetPoint("TOPLEFT",22,-198)
      scroll:SetSize(542,93)
      local fill=scroll:CreateTexture(nil,"BACKGROUND")
      fill:SetAllPoints()
      M.paint(fill,.04,.04,.045,.95)
      local note=CreateFrame("EditBox",nil,scroll)
      note:SetMultiLine(true)
      note:SetAutoFocus(false)
      note:SetSize(537,93)
      note:SetTextInsets(5,5,3,3)
      note:SetFontObject("GameFontHighlightSmall")
      note:SetMaxLetters(350)
      scroll:SetScrollChild(note)
      note:SetScript("OnEscapePressed",note.ClearFocus)
      editor.note=note
      editor.help=M.flat(f,22,303,560,"GameFontHighlightSmall")
      M.btn(f,22,325,120,"Save entry",function()
        local title=clean(editor.title:GetText() or "")
        if title=="" then editor.help:SetText("Enter a run title."); return end
        local tag=clean(editor.tag:GetText() or "")
        local text=clean(editor.note:GetText() or "",true)
        for _,saved in ipairs(db.saved) do
          if saved==editing then
            saved.title,saved.farm,saved.note=title,tag~="" and tag or nil,text~="" and text or nil
            f:Hide(); view.resume()
            return
          end
        end
        editor.help:SetText("This run is no longer in the library.")
      end)
      M.btn(f,150,325,120,"Inspect run",function()
        local run=editing
        f:Hide(); M.inspectRun(run)
      end)
      M.btn(f,443,13,125,"Compare run",function()
        local run=editing
        f:Hide(); M.runCompareOpen(run)
      end)
      editor.repeatRun=M.btn(f,278,325,145,"Start tagged run",function()
        local ok,message=M.startRepeatFarm(editing)
        if ok then f:Hide(); M.action("meter") else editor.help:SetText(message) end
      end)
      M.btn(f,431,325,153,"Back to library",function() f:Hide(); view.resume() end)
      f:SetScript("OnHide",function()
        editor.title:ClearFocus(); editor.tag:ClearFocus(); editor.note:ClearFocus()
      end)
    end
    editor.title:SetText(run.title)
    editor.tag:SetText(run.farm or "")
    editor.note:SetText(run.note or "")
    editor.repeatRun:SetEnabled(not not run.farm)
    editor.help:SetText(run.farm and "Start tagged run uses the saved farm tag." or "Save a farm tag to start another run from this entry.")
    view.frame:Hide()
    editor.frame:Show()
  end

  local function build(v)
    local rows={}
    local top=("%d / %d saved runs"):format(#db.saved,db.limit)
    local foot="Click to inspect. Right-click to protect from automatic removal."
    v.metric:SetShown(v.tab==2); v.tag:SetShown(v.tab==1)
    v.apply:SetShown(v.tab==1); v.restore:SetShown(v.tab==4)
    v.search:SetShown(v.tab==5); v.filter:SetShown(v.tab==5)
    if v.tab~=5 then v.search:ClearFocus() end
    v.filter:SetText(filters[filter])
    v.restore:SetEnabled(undo~=nil and #db.saved<db.limit)
    if v.tab~=1 then v.apply:SetChecked(false); v.tag:ClearFocus() end
    if v.tab~=2 then group=nil end
    if v.tab~=4 or (confirm and confirm.page~=v.page) then confirm=nil end
    local function inspect(s) v.frame:Hide(); M.inspectRun(s) end
    if v.tab==2 then
      local m=metrics[metric]
      top=m[1].." per active hour    •    Runs of at least 60 seconds"
      v.metric:SetText(m[1].."   >")
      if group then
        rows[1]={"< All farms",group.title,function() group=nil; v.page=1 end}
        for _,a in ipairs(group.runs) do
          rows[#rows+1]={a.s.title,("%.1f min    •    %.2f %s/h"):format(a.s.elapsed/60,a.rate,m[1]),function() inspect(a.s) end}
        end
      else
        for _,g in ipairs(M.repeatFarms(metric)) do
          rows[#rows+1]={g.title..("    |cff55daff%.2f/h|r"):format(g.rate),
            ("%d runs    •    %.1f min    •    %.2f to %.2f/h    •    %s"):format(#g.runs,g.seconds/60,g.low,g.high,g.evidence),
            function() group=g; v.page=1 end}
        end
      end
      foot="Totals divided by active time. Range shows individual runs. Label multi-zone runs to include them."
    elseif v.tab==3 then
      rows[1]={"Copy all run totals","Tab-separated data. Includes titles and farm labels. No automatic sending.",function() copy() end}
      for _,s in ipairs(db.saved) do
        rows[#rows+1]={s.title,"Copy items, enemy drops, group kills and reputation.",function() copy(s) end}
      end
      foot="Attributed drops are a subset of receipts. Paste totals into Companion Sessions or a spreadsheet."
    elseif v.tab==4 then
      for _,n in ipairs({10,20,30,50}) do
        rows[#rows+1]={n.." runs"..(db.limit==n and "    •    Current" or ""),n<#db.saved and "Remove runs first. Changing limits never deletes data." or "Click to choose this limit.",function()
          if n>=#db.saved then db.limit=n end
          confirm=nil
        end}
      end
      for i,s in ipairs(db.saved) do
        rows[#rows+1]={s.title,s.protected and "Protected. Unprotect in Library first." or confirm and confirm.run==s and "Click again to remove this run" or "Click twice to remove",function()
          if s.protected then confirm=nil; return end
          if confirm and confirm.run==s and db.saved[i]==s then remove(i) else confirm={run=s,page=v.page} end
        end}
      end
      foot="Oldest unprotected run expires first. Undo restores the last removal before reload if space allows."
    elseif v.tab==5 then
      for _,run in ipairs(db.saved) do
        if matches(run) then
          local label=(run.protected and "|cffffd166* |r" or "")..run.title
          local note=run.note and run.note:gsub("[\r\n]"," ") or "No notes yet"
          rows[#rows+1]={label,(where(run) or run.recordedZone or "Unknown zone").."    •    "..note,function(mouse)
            if mouse=="RightButton" then run.protected=not run.protected or nil else editRun(run) end
          end,run.note}
        end
      end
      top=("%d of %d saved runs"):format(#rows,#db.saved)
      if #rows==0 then rows[1]={"No matching runs","Change the search or choose a different filter."} end
      foot="Search title, tag, notes or zone. Press Enter to search. Click a run to edit."
    else
      for _,s in ipairs(db.saved) do
        rows[#rows+1]={(s.protected and "|cffffd166* |r" or "")..s.title,("%.1f min    •    %s"):format(s.elapsed/60,where(s) or "No single enemy zone"),function(mouse)
          if mouse=="RightButton" then s.protected=not s.protected or nil
          elseif v.apply:GetChecked() then
            local text=v.tag:GetText():gsub("[%c|]",""):match("^%s*(.-)%s*$")
            s.farm=text~="" and text or nil
            v.apply:SetChecked(false); v.tag:ClearFocus()
          elseif M.read(IsShiftKeyDown) then editRun(s)
          else inspect(s) end
        end}
      end
      foot="Use Tag to group runs. Shift-click to edit. Right-click to protect a run."
    end
    if #rows==0 then rows[1]={"No qualifying runs","Save a session in Meter or tag an existing run in Library."} end
    return rows,top,foot
  end
  function M.runsOpen(tab)
    if not view then
      view=M.sheet("Runs","MRF   /   Run library",{"Library","Repeat farms","Export","Retention","Journal"},build)
      view.metric=M.btn(view.frame,280,489,165,"XP",function() metric=metric%#metrics+1; group=nil; view.select(2) end)
      view.tag=M.entry(view.frame,285,489,140,28); view.tag:SetText("")
      view.tag:SetScript("OnEnterPressed",function(self) self:ClearFocus(); view.apply:SetChecked(true) end)
      view.apply=CreateFrame("CheckButton",nil,view.frame,"UICheckButtonTemplate")
      view.apply:SetSize(26,26); view.apply:SetPoint("TOPLEFT",430,-489)
      M.flat(view.apply,26,7,36):SetText("Tag")
      view.restore=M.btn(view.frame,280,489,165,"Undo removal",function()
        if undo and #db.saved<db.limit then
          table.insert(db.saved,math.min(undo.index,#db.saved+1),undo.run); undo=nil; confirm=nil; view.refresh()
        end
      end)
      view.search=M.entry(view.frame,276,489,125,75)
      view.search:SetText("")
      view.search:SetScript("OnEnterPressed",function(self)
        query=clean(self:GetText() or ""):lower()
        self:ClearFocus()
        view.page=1
        view.refresh()
      end)
      view.filter=M.btn(view.frame,411,489,83,"All runs",function()
        filter=filter%#filters+1
        view.page=1
        view.refresh()
      end)
      M.btn(view.frame,500,489,94,"Meter",function() view.frame:Hide(); M.action("meter") end)
    end
    group,confirm=nil,nil; view.apply:SetChecked(false); view.open(tab or 1)
  end
end)
