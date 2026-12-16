local _,M=...
local R=M.read
M.file("receipt",function()
  local char=MRFCharacter
  char.receipt=char.receipt or {hud=false,goalsOnly=true,seconds=6}
  local db=char.receipt
  local history,pending,display,lines,queue={},{},{},{},{}
  local view,strip,header,controls,visible,serial,scheduled=nil,nil,nil,{},false,0,false
  local limit=40

  local function goals()
    if M.active.pack and M.packTargets then return R(M.packTargets) or {} end
    return {}
  end

  local function progress(id,want)
    if not want then return "Untracked" end
    local n=R(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
    if type(n)~="number" then return "? / "..want end
    if n>=want then return n.." / "..want.."    •    Ready",1 end
    return n.." / "..want.."    •    Short "..(want-n),n/want
  end

  local function label(id)
    local name,_,quality,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    if not icon then
      local _,_,_,_,fallback=R(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,id)
      icon=fallback
    end
    local color=quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    local hex=color and color.hex
    if hex and hex:sub(1,2)~="|c" then hex="|c"..hex end
    return M.icon(icon,16)..(hex or "")..(name or "Item #"..id)..(hex and "|r" or "")
  end

  local function jumpPack(tab,id)
    if M.active.pack and M.packOpen then
      if view then view.frame:Hide() end
      M.packOpen(tab,id and tostring(id))
    else M.say("Enable Bag Desk to open this item.") end
  end

  local function dungeonTarget(id)
    local target=M.dungeonTarget and M.dungeonTarget(id)
    if target and not target.done then return target end
  end

  local function openPickup(entry)
    if dungeonTarget(entry.id) and M.dungeonLootOpen then
      if view then view.frame:Hide() end
      M.dungeonLootOpen(entry.id)
    elseif entry.project and M.active.home then
      if view then view.frame:Hide() end
      M.materialProjectOpen(1,entry.project.slot)
    else jumpPack(1,entry.id) end
  end

  local function projectNote(entry)
    local project=entry.project
    local amount,fraction=progress(entry.id,project.want)
    return project.title.."    •    "..amount,fraction
  end

  local function eligible(entries,targets)
    local priority,pinned,projects,other={},{},{},{}
    for _,entry in ipairs(entries) do
      if entry.priority then priority[#priority+1]=entry
      elseif dungeonTarget(entry.id) then pinned[#pinned+1]=entry
      elseif entry.project then projects[#projects+1]=entry
      elseif not db.goalsOnly or targets[entry.id] then other[#other+1]=entry end
    end
    for _,entry in ipairs(pinned) do priority[#priority+1]=entry end
    for _,entry in ipairs(projects) do priority[#priority+1]=entry end
    for _,entry in ipairs(other) do priority[#priority+1]=entry end
    return priority
  end

  local function paintReceipt(targets)
    if not strip then return end
    local entries=eligible(display,targets)
    header.text:SetText(M.icon(M.logo,18).."Loot receipt    •    "..#entries.." item types "..(db.fold and "+" or "−"))
    local count=db.fold and 0 or math.min(#entries,#controls)
    strip:SetHeight(29+count*34)
    for i,row in ipairs(controls) do
      local entry=entries[i]
      row.button:SetShown(i<=count)
      row.entry=entry
      if entry then
        local mark=entry.priority and "|cffffd477★|r  " or ""
        row.title:SetText(mark..label(entry.id).."    +"..entry.n)
        local target=targets[entry.id]
        local note,fraction=entry.zone,nil
        if target then note,fraction=progress(entry.id,target.want) end
        local wish=dungeonTarget(entry.id)
        if wish then note="Dungeon target    •    "..(target and note or wish.zone)
        elseif entry.project then note,fraction=projectNote(entry) end
        if entry.priority then note="Priority pickup    •    "..note end
        row.note:SetText(note)
        row.fill:SetShown(fraction and fraction>0 or false)
        if fraction and fraction>0 then row.fill:SetWidth(294*fraction) end
      end
    end
    M.hudShow(strip,db.hud and visible and #entries>0)
  end

  local function expire()
    serial=serial+1
    local token=serial
    if C_Timer and C_Timer.After then
      C_Timer.After(db.seconds,function()
        if token~=serial then return end
        visible=false
        M.hudShow(strip,false)
      end)
    end
  end

  local function openReceipt()
    M.receiptOpen(1)
  end

  local function makeStrip()
    if strip then return end
    strip=M.strip("MRFLootReceipt",db,304,131,320,-125,function()
      db.fold=not db.fold
      paintReceipt(goals())
    end)
    header=M.control(strip)
    header:SetSize(300,26)
    header:SetPoint("TOPLEFT",2,-2)
    header.text=M.flat(header,6,5,288,"GameFontHighlightSmall")
    header:RegisterForClicks("LeftButtonUp","RightButtonUp")
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart",function() if R(IsShiftKeyDown) then strip:StartMoving() end end)
    header:SetScript("OnDragStop",function()
      if strip:GetScript("OnDragStop") then strip:GetScript("OnDragStop")(strip) end
    end)
    header:SetScript("OnClick",function(_,mouse)
      if mouse=="RightButton" then openReceipt()
      else db.fold=not db.fold; paintReceipt(goals()) end
    end)
    for i=1,3 do
      local button=M.control(strip)
      button:SetSize(296,32)
      button:SetPoint("TOPLEFT",4,-29-(i-1)*34)
      local row={button=button,title=M.flat(button,6,3,284),note=M.flat(button,6,18,284,"GameFontHighlightSmall")}
      local fill=button:CreateTexture(nil,"ARTWORK")
      fill:SetPoint("BOTTOMLEFT",1,1); fill:SetHeight(2)
      M.paint(fill,.84,.69,.32,.9)
      row.fill=fill
      controls[i]=row
      button:SetScript("OnClick",function() if row.entry then openPickup(row.entry) end end)
      button:SetScript("OnEnter",function()
        if not row.entry then return end
        GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(row.entry.link)
        GameTooltip:Show()
      end)
      button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
  end

  local function flush()
    scheduled=false
    local recent=pending
    pending={}
    if #recent==0 then return end
    for _,entry in ipairs(recent) do
      table.insert(history,1,entry)
      if #history>limit then table.remove(history) end
    end
    if db.hud then
      local targets=goals()
      if #eligible(recent,targets)>0 then
        display=recent
        visible=true
        paintReceipt(targets)
        expire()
      end
    end
    if view and view.frame:IsVisible() then view.refresh() end
  end

  local function rememberLine(line)
    if type(line)~="number" or issecretvalue and issecretvalue(line) or line<=0 then return true end
    if lines[line] then return false end
    lines[line]=true
    queue[#queue+1]=line
    if #queue>limit then lines[table.remove(queue,1)]=nil end
    return true
  end

  local function receive(text,line)
    local id,n,link=M.personalLoot(text)
    if not id or not rememberLine(line) then return end
    local zone=R(GetRealZoneText or GetZoneText) or "Unknown zone"
    local wish=dungeonTarget(id)
    local priority=wish and wish.dungeonPriority
    local tracked=M.recordDungeonPickup and M.recordDungeonPickup(id,n,zone,link)
    local project=M.materialProjectPickup and M.materialProjectPickup(id)
    local slot=project and project.slot
    for _,entry in ipairs(pending) do
      if entry.id==id and entry.link==link and (entry.project and entry.project.slot)==slot then
        entry.n=entry.n+n
        entry.tracked=entry.tracked or tracked
        entry.priority=entry.priority or priority
        return
      end
    end
    if #pending>=limit then table.remove(pending,1) end
    pending[#pending+1]={id=id,n=n,link=link,zone=zone,tracked=tracked,priority=priority,project=project,
      when=R(date,"%H:%M") or "Recent"}
    if scheduled then return end
    scheduled=true
    if C_Timer and C_Timer.After then
      C_Timer.After(.2,function() if scheduled then flush() end end)
    else flush() end
  end

  local function build(v)
    local rows={}
    local targets=goals()
    if v.tab==1 then
      for _,entry in ipairs(history) do
        local target=targets[entry.id]
        local wish=dungeonTarget(entry.id)
        local note=target and progress(entry.id,target.want) or "No Bag Desk target"
        if wish then note="Dungeon target    •    "..(target and note or wish.zone)
        elseif entry.project then note=projectNote(entry) end
        if entry.priority then note="Priority pickup    •    "..note end
        local mark=entry.priority and "|cffffd477★|r  " or ""
        rows[#rows+1]={mark..label(entry.id).."    +"..entry.n,entry.when.."    •    "..entry.zone.."    •    "..note,
          function(mouse)
            if mouse=="RightButton" and entry.tracked then
              v.frame:Hide(); M.dungeonTargetsOpen(4,entry.id)
            else openPickup(entry) end
          end,entry.tracked and ((wish and wish.detail or "Saved dungeon pickup").."\nRight-click for pickup history."),link=entry.link}
      end
      if #rows==0 then rows[1]={"No personal loot received","Pick up an item to start the recent history."} end
      return rows,"Recent personal loot    •    "..#history.." / "..limit,"Right-click dungeon targets for saved pickups. This list clears on reload."
    elseif v.tab==2 then
      for id,target in pairs(targets) do
        local note,fraction=progress(id,target.want)
        rows[#rows+1]={label(id),note.."    •    "..target.note,function() jumpPack(2,id) end,nil,fraction or -1,
          progress=fraction}
      end
      table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]<b[5] end)
      if #rows==0 then rows[1]={"No visible Bag Desk targets","Use Supplies to set an item target.",function() jumpPack(4) end} end
      return rows,"Live goal progress","Click for the matching item in Bag Desk Materials."
    end
    rows[1]={"HUD    •    "..(db.hud and "On" or "Off"),"Click to toggle the compact overlay.",function()
      db.hud=not db.hud
      if not db.hud then visible=false; M.hudShow(strip,false) end
    end}
    rows[2]={"Display    •    "..(db.goalsOnly and "Tracked pickups" or "All personal loot"),
      "Tracked pickups include Bag Desk goals, the active material project, and saved dungeon loot targets.",function() db.goalsOnly=not db.goalsOnly; paintReceipt(targets) end}
    rows[3]={"Display time    •    "..db.seconds.." sec","Click to cycle 4, 6 and 10 seconds.",function()
      db.seconds=db.seconds==4 and 6 or db.seconds==6 and 10 or 4
    end}
    rows[4]={"Folded    •    "..(db.fold and "Yes" or "No"),"Click to change. The header also folds or expands.",function()
      db.fold=not db.fold; paintReceipt(targets)
    end}
    return rows,"Loot receipt settings","Use the HUD editor or shift-drag the header. Right-click the header for recent loot."
  end

  function M.receiptOpen(tab)
    if not view then
      view=M.sheet("Receipt","MRF   /   Loot Receipt",{"Recent","Goals","Settings"},build)
      M.btn(view.frame,278,489,150,"Bag Desk",function() jumpPack(1) end)
      M.btn(view.frame,436,489,156,"Refresh",view.refresh)
    end
    view.open(tab or 1)
  end
  M.actions.receipt=M.receiptOpen
  makeStrip()
  local events=CreateFrame("Frame")
  events:RegisterEvent("CHAT_MSG_LOOT")
  events:RegisterEvent("BAG_UPDATE_DELAYED")
  events:SetScript("OnEvent",function(_,event,...)
    if event=="CHAT_MSG_LOOT" then receive((...),select(11,...))
    elseif not scheduled then
      if visible then paintReceipt(goals()) end
      if view and view.frame:IsVisible() and view.tab~=3 then view.refresh() end
    end
  end)
end)
