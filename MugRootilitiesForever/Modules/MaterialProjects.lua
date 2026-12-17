local _,M=...
M.file("home",function()
  local R=M.read
  local char=MRFCharacter
  char.materialProjects=char.materialProjects or {active=1,lists={{items={}},{items={}},{items={}}}}
  local db=char.materialProjects
  local view,transferItem,transferPage
  local projectRun,runPage
  local limit=12

  local function active()
    return db.lists[db.active]
  end

  local function title()
    return active().name or ("Project "..db.active)
  end

  local function valid(id,quantity)
    return type(id)=="number" and id%1==0 and id>0 and id<=99999999
      and type(quantity)=="number" and quantity%1==0 and quantity>0 and quantity<=100000
  end

  local function size(items)
    local count=0
    for _ in pairs(items) do count=count+1 end
    return count
  end

  local function countItem(id)
    local n=R(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
    if type(n)=="number" and n>=0 then return n end
  end

  function M.materialProjectPickup(id)
    local want=active().items[id]
    if want then return {slot=db.active,title=title(),want=want} end
  end

  function M.materialProjectProgress()
    local items=active().items
    local ready,total,unknown=0,0,0
    for id,want in pairs(items) do
      total=total+1
      local carried=countItem(id)
      if not carried then unknown=unknown+1
      elseif carried>=want then ready=ready+1 end
    end
    return title(),ready,total,unknown
  end

  function M.materialProjectShortages()
    local needed,unknown={},0
    for id,want in pairs(active().items) do
      local carried=countItem(id)
      if not carried then unknown=unknown+1
      elseif carried<want then needed[id]=want-carried end
    end
    return needed,unknown
  end

  local function add(id,quantity)
    if not valid(id,quantity) then M.say("Enter an item ID or item link and a target from 1 to 100,000."); return end
    local items=active().items
    if not items[id] and size(items)>=limit then M.say("Project full. Remove a material to make space."); return end
    items[id]=quantity
    R(C_Item and C_Item.RequestLoadItemDataByID,id)
    return true
  end

  function M.importMaterialProject(materials)
    local items=active().items
    local count=size(items)
    for id,quantity in pairs(materials) do
      if not valid(id,quantity) then M.say("This batch has a material quantity outside the project limit."); return false end
      if not items[id] then count=count+1 end
    end
    if count>limit then M.say("This batch needs more space. Choose a different project or remove materials."); return false end
    for id,quantity in pairs(materials) do items[id]=math.max(items[id] or 0,quantity) end
    for id in pairs(materials) do R(C_Item and C_Item.RequestLoadItemDataByID,id) end
    if view and view.frame:IsVisible() then view.refresh() end
    M.say("Scanned material targets added to "..title()..".")
    return true
  end

  local function itemData(id)
    local name,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    return name or ("Item #"..id),link,icon
  end

  local function materials(v)
    local list,rows={},{}
    for id,want in pairs(active().items) do
      local name,link,icon=itemData(id)
      list[#list+1]={id=id,want=want,name=name,link=link,icon=icon}
    end
    table.sort(list,function(a,b)
      if a.name~=b.name then return a.name<b.name end
      return a.id<b.id
    end)
    for _,entry in ipairs(list) do
      local id,want=entry.id,entry.want
      local carried=countItem(id)
      local note=("Carried %s / %d"):format(carried or "?",want)
      if carried and carried>=want then note=note.."    •    Ready" end
      rows[#rows+1]={M.icon(entry.icon)..entry.name,note,function(mouse)
        if mouse=="RightButton" then
          active().items[id]=nil
          if v.input:GetText()==tostring(id) then v.input:SetText(""); v.quantity:SetText("") end
        else
          v.input:SetText(tostring(id))
          v.quantity:SetText(tostring(want))
          v.quantity:SetFocus()
        end
      end,"Click to edit the target. Right-click to remove the material.",link=entry.link,
        progress=carried and math.min(1,carried/want)}
    end
    if #rows==0 then rows[1]={"Add project materials","Enter an item ID or link and the total quantity you want to carry."} end
    return rows,"Enter an item and quantity to save a target. Click a row to edit. Right-click to remove."
  end

  local function sources(v)
    local needs,unknown=M.materialProjectShortages()
    local bank=next(needs) and R(M.liveBankPickStock,needs)
    local rows,residual,order={},{},{}
    local quoted,unpriced,bankUnits=0,0,0
    for id,need in pairs(needs) do
      local fromBank=bank and math.min(need,bank[id] or 0) or 0
      local remaining=need-fromBank
      bankUnits=bankUnits+fromBank
      if remaining>0 then
        residual[id]=remaining
        local unit=M.active.meter and R(M.marketPrice,id)
        if unit then quoted=quoted+unit*remaining else unpriced=unpriced+1 end
      end
      order[#order+1]={id=id,need=need,fromBank=fromBank,remaining=remaining}
    end
    table.sort(order,function(a,b)
      if a.remaining~=b.remaining then return a.remaining>b.remaining end
      return a.id<b.id
    end)
    if next(needs) then
      rows[#rows+1]={"Project bank pick",bank and (bankUnits.." items available in unlocked stacks") or "Open your bank for live slot locations.",function()
        v.frame:Hide(); M.materialProjectBank()
      end}
      rows[#rows+1]={"Review project transfers","Compare live bank stock and same-realm character snapshots.",function()
        transferItem=nil
        v.select(4)
      end}
    end
    if next(residual) then
      local estimate=quoted>0 and ("%.4fg quoted subtotal"):format(quoted/10000) or "No cached auction estimate"
      if unpriced>0 then estimate=estimate.."    •    "..unpriced.." unpriced" end
      rows[#rows+1]={M.active.meter and "Find farms for project" or "Remaining sources",estimate,M.active.meter and function()
        v.frame:Hide(); M.routesOpen(residual)
      end or nil}
    end
    for _,entry in ipairs(order) do
      local id=entry.id
      local name,link,icon=itemData(id)
      local note=("Short %d"):format(entry.need)
      if bank then note=note..("    •    Bank %d    •    Left %d"):format(entry.fromBank,entry.remaining) end
      rows[#rows+1]={M.icon(icon)..name,note,function(mouse)
        if mouse=="RightButton" then
          if M.active.meter then v.frame:Hide(); M.itemDropOpen(id,v.resume) end
        else v.frame:Hide(); M.itemLocationSearch(tostring(id)) end
      end,"Click for Item Locations. Right-click for creature drops when Drop Explorer is enabled.",link=link}
    end
    if #rows==0 then
      rows[1]=unknown>0 and {"No confirmed shortages","Check the items with unreadable carried counts."}
        or {"No project shortages","Add materials or review the carried targets."}
    end
    return rows,unknown.." counts to check. "..(bank and "Estimates use shortages after unlocked bank stock." or "Open your bank to include live stock.")
  end

  local function transfers(v)
    local needed,unknown=M.materialProjectShortages()
    local bank=next(needed) and R(M.liveBankPickStock,needed)
    local me=R(M.altKey)
    local plan=M.transferPlan(needed,bank)
    local rows={}
    local foot=unknown.." counts to check. Verify saved stock and binding before transferring."
    if transferItem then
      local selected
      for _,entry in ipairs(plan) do if entry.id==transferItem then selected=entry; break end end
      rows[1]={"Back to project transfers","Review the other shortages.",function()
        transferItem=nil
        v.page=transferPage or 1
      end}
      local id=transferItem
      local name,link,icon=itemData(id)
      rows[2]={M.icon(icon)..name,selected and ("%d short    •    %d left after these sources"):format(selected.want,selected.left)
        or "No confirmed shortage now.",function() v.frame:Hide(); M.itemLocationSearch(tostring(id)) end,
        "Click for Item Locations.",link=link}
      for _,source in ipairs(selected and selected.sources or {}) do
        local note=(source.owner==me and bank) and "Live unlocked bank" or ("Saved "..source.kind:lower().."    •    "..source.stamp)
        rows[#rows+1]={source.owner.."    •    "..source.qty.." available",note}
      end
      if #rows==2 then rows[3]={"No transfer stock found","Check materials again after updating bank and alt snapshots."} end
      return rows,foot
    end
    for _,entry in ipairs(plan) do
      local id=entry.id
      local name,link,icon=itemData(id)
      local live=bank and math.min(entry.want,bank[id] or 0) or 0
      local saved=entry.want-entry.left-live
      local note=("Short %d    •    Live bank %s    •    Saved %d    •    Left %d"):format(
        entry.want,bank and tostring(live) or "—",saved,entry.left)
      rows[#rows+1]={M.icon(icon)..name,note,function()
        transferItem,transferPage=id,v.page
        v.select(4)
      end,"Click for character, container and snapshot details.",link=link}
    end
    if #rows==0 then
      rows[1]=next(needed) and {"Transfer plan unavailable","Check that the character's realm is readable."}
        or {"No confirmed project shortages","Review the Materials tab for carried quantities."}
    end
    return rows,foot
  end

  local function projectReceipts(run,items)
    local matches,total,kinds={},0,0
    for _,receipt in pairs(run.items or {}) do
      local id,n=receipt.id,receipt.n
      if items[id] and type(n)=="number" and n>0 then
        local match=matches[id]
        if not match then
          match={id=id,n=0,zones={}}
          matches[id]=match
          kinds=kinds+1
        end
        local zone=receipt.zone or "Unknown zone"
        match.n=match.n+n
        match.zones[zone]=(match.zones[zone] or 0)+n
        total=total+n
      end
    end
    return matches,total,kinds
  end

  local function receiptCount(total,kinds)
    return ("%d %s    •    %d %s"):format(total,total==1 and "unit" or "units",kinds,kinds==1 and "material" or "materials")
  end

  local function projectRunRows(v)
    local foot="Recorded pickups for items on this project. Rates use the run's active time."
    if not M.active.meter then return {{"Enable Session Meter","Open Modules to record and save loot runs."}},foot end
    local items=active().items
    if not next(items) then return {{"Add project materials","The run review matches recorded receipts to the active project."}},foot end
    local current,seconds,running=M.meterPendingRun()
    local saved=char.meter.saved
    if projectRun and projectRun~=current then
      local found=false
      for _,run in ipairs(saved) do if run==projectRun then found=true; break end end
      if not found then projectRun=nil end
    end
    local rows={}
    if projectRun then
      rows[1]={"Back to project runs","Return to the run list.",function()
        projectRun=nil
        v.page=runPage or 1
      end}
      local run=projectRun
      local matches,total,kinds=projectReceipts(run,items)
      rows[2]={run.title or "Session Meter run",receiptCount(total,kinds),function()
        v.frame:Hide()
        if run==current then M.action("meter") else M.inspectRun(run) end
      end,"Click to open Session Meter."}
      local order={}
      for id,match in pairs(matches) do
        match.name,match.link,match.icon=itemData(id)
        order[#order+1]=match
      end
      table.sort(order,function(a,b)
        if a.n~=b.n then return a.n>b.n end
        if a.name~=b.name then return a.name<b.name end
        return a.id<b.id
      end)
      for _,match in ipairs(order) do
        local areas={}
        for zone,n in pairs(match.zones) do areas[#areas+1]=("%s ×%d"):format(zone,n) end
        table.sort(areas)
        local id=match.id
        rows[#rows+1]={M.icon(match.icon)..match.name.."    +"..match.n,table.concat(areas,"    •    "),function()
          v.frame:Hide()
          M.itemDropOpen(id,v.resume)
        end,table.concat(areas,"\n").."\nClick for creature drop sources.",link=match.link}
      end
      if #rows==2 then rows[3]={"No matching receipts yet","Pickups recorded for the project's materials will appear here."} end
      return rows,foot
    end

    local function show(run,elapsed,status)
      local _,total,kinds=projectReceipts(run,items)
      if total==0 and not status then return end
      local note=receiptCount(total,kinds)
      if type(elapsed)=="number" and elapsed>=60 then
        note=note..("    •    %.1f units/h    •    %.1f min"):format(total*3600/elapsed,elapsed/60)
      elseif type(elapsed)=="number" and elapsed>0 then note=note.."    •    Under 1 min" end
      local name=(status and status.."    •    " or "")..(run.title or "Session Meter run")
      rows[#rows+1]={name,note,function()
        projectRun,runPage=run,v.page
        v.select(5)
      end}
    end
    if current then show(current,seconds,running and "Recording" or "Paused") end
    for _,run in ipairs(saved) do if run~=current then show(run,run.elapsed) end end
    if #rows==0 then rows[1]={"No matching runs","Record a session while collecting materials for this project.",function()
      v.frame:Hide(); M.action("meter")
    end} end
    return rows,foot
  end

  local function build(v)
    local edit,settings=v.tab==1,v.tab==3
    v.selector:SetText("List "..db.active.."  >")
    v.input:SetShown(edit)
    v.quantity:SetShown(edit)
    v.save:SetShown(edit)
    v.name:SetShown(settings)
    v.rename:SetShown(settings)
    local rows,foot
    if edit then rows,foot=materials(v)
    elseif settings then
      rows={{"Project name","Set a name for the current list. An empty name restores its default."},
        {"Switch projects","Use the list selector to open another character-specific list."}}
    elseif v.tab==4 then rows,foot=transfers(v)
    elseif v.tab==5 then rows,foot=projectRunRows(v)
    else rows,foot=sources(v) end
    local name,ready,total=M.materialProjectProgress()
    return rows,("%s    •    %d / %d materials ready"):format(name,ready,total),foot
  end

  function M.materialProjectOpen(tab,slot)
    if slot and db.lists[slot] then db.active=slot end
    transferItem,projectRun=nil,nil
    if not view then
      view=M.sheet("MaterialProjects","MRF   /   Material projects",{"Materials","Sources","Settings","Transfers","Runs"},build)
      view.selector=M.btn(view.frame,331,13,126,"List",function()
        db.active=db.active%#db.lists+1
        transferItem,projectRun=nil,nil
        view.input:SetText(""); view.quantity:SetText("")
        view.name:SetText(active().name or "")
        view.select(view.tab)
      end)
      view.input=M.entry(view.frame,279,489,116,512)
      view.quantity=M.entry(view.frame,405,489,70,6)
      local function save()
        local id=M.itemInputID(view.input:GetText() or "")
        if add(id,tonumber(view.quantity:GetText())) then
          view.input:SetText(""); view.quantity:SetText("")
          view.input:ClearFocus(); view.quantity:ClearFocus()
          view.refresh()
        end
      end
      view.input:SetScript("OnEnterPressed",function() view.quantity:SetFocus() end)
      view.quantity:SetScript("OnEnterPressed",save)
      view.save=M.btn(view.frame,483,489,108,"Save target",save)
      view.name=M.entry(view.frame,279,489,190,24)
      local function rename()
        local value=(view.name:GetText() or ""):gsub("[%c|]",""):match("^%s*(.-)%s*$")
        active().name=value~="" and value or nil
        view.name:SetText(value)
        view.name:ClearFocus()
        view.refresh()
      end
      view.rename=M.btn(view.frame,483,489,108,"Save name",rename)
      view.name:SetScript("OnEnterPressed",rename)
      local elapsed=0
      view.frame:SetScript("OnUpdate",function(_,dt)
        if view.tab~=5 or not M.active.meter then elapsed=0; return end
        elapsed=elapsed+dt
        if elapsed>=5 then elapsed=0; view.refresh() end
      end)
      local events=CreateFrame("Frame")
      for _,event in ipairs({"BAG_UPDATE_DELAYED","BANKFRAME_OPENED","BANKFRAME_CLOSED","PLAYERBANKSLOTS_CHANGED",
          "PLAYERBANKBAGSLOTS_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","GET_ITEM_INFO_RECEIVED"}) do
        events:RegisterEvent(event)
      end
      events:SetScript("OnEvent",function(_,event,id)
        if view.frame:IsVisible() and (event~="GET_ITEM_INFO_RECEIVED" or active().items[id]) then view.refresh() end
      end)
    end
    view.input:SetText(""); view.quantity:SetText(""); view.name:SetText(active().name or "")
    view.open(tab or 1)
  end
end)
