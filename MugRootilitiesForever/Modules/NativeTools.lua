local _,M=...
local R=M.read

M.file("travel",function()
  local db=MRFCharacter.localNavigation or {}
  MRFCharacter.localNavigation=db
  local view,strip,caption,timer
  local directions={"E","SE","S","SW","W","NW","N","NE"}
  local function mapName(map)
    local info=R(C_Map and C_Map.GetMapInfo,map)
    return info and info.name or "Map "..map
  end
  local function heading(dx,dy)
    local angle=math.atan2(dy,dx)
    return directions[math.floor(angle*4/math.pi+.5)%8+1]
  end
  local function status()
    local d=db.target
    if not d then return "Choose a destination from World Atlas or enter coordinates." end
    local map=R(C_Map and C_Map.GetBestMapForUnit,"player")
    if map~=d.map then return "Enter "..mapName(d.map)..("    %.1f, %.1f"):format(d.x*100,d.y*100) end
    local pos=R(C_Map and C_Map.GetPlayerMapPosition,map,"player")
    local x,y
    if pos then x,y=R(pos.GetXY,pos) end
    if type(x)~="number" or type(y)~="number" or x==0 and y==0 then return "Position unavailable" end
    local dx,dy=d.x-x,d.y-y
    local offset=math.sqrt(dx*dx+dy*dy)
    if offset<=.003 then return "Near destination" end
    return ("%s   •   %.1f%% map offset"):format(heading(dx,dy),100*offset)
  end
  local function update()
    if caption then
      if db.target then caption:SetText(db.target.title.."   •   "..status()) end
      M.hudShow(strip,not not (db.target and db.show and not R(InCombatLockdown)))
    end
  end
  local function sync()
    if db.target and db.show then
      if not strip then
        strip=M.strip("MRFNativeWaypoint",db,358,31,0,180)
        caption=M.flat(strip,10,9,338)
      end
      if not timer and C_Timer and C_Timer.NewTicker then timer=C_Timer.NewTicker(.5,update) end
    elseif timer then timer:Cancel();timer=nil end
    update()
  end
  function M.nativeWaypointSet(map,x,y,title)
    if R(InCombatLockdown) or type(map)~="number" or map<=0 or map%1~=0
        or type(x)~="number" or x~=x or x<0 or x>1
        or type(y)~="number" or y~=y or y<0 or y>1 then return false end
    local label=type(title)=="string" and title:gsub("[|%c]",""):sub(1,72) or ""
    db.target={map=map,x=x,y=y,title=label~="" and label or mapName(map)}
    sync()
    return true
  end
  function M.clearNativeWaypoint()
    if R(InCombatLockdown) or not db.target then return false end
    db.target=nil;sync();return true
  end
  function M.useNativeNavigation() return db.prefer==true end
  function M.nativeNavigationOpen()
    if not view then
      view=M.sheet("NativeNavigation","MRF   /   Navigation",{"Waypoint"},function()
        local d=db.target
        return {
          {d and d.title or "No waypoint",status()},
          {db.prefer and "Preferred provider: MRF" or "Preferred provider: External","Route buttons can send destinations directly to MRF.",function() db.prefer=not db.prefer end},
          {db.show and "Waypoint HUD on" or "Waypoint HUD off","Display the zone-relative heading or the destination map.",function() db.show=not db.show;sync() end},
          {"Clear MRF waypoint","Dismiss the saved destination.",M.clearNativeWaypoint},
        },d and mapName(d.map) or "Enter Map ID and coordinates below",
          "Enter MapID X Y, with X and Y from 0 to 100. The heading follows the map's axes."
      end)
      view.input=M.entry(view.frame,278,489,199,60)
      local function submit()
        local map,x,y=(view.input:GetText() or ""):match("^%s*(%d+)%s+([%d.]+)%s+([%d.]+)%s*$")
        map,x,y=tonumber(map),tonumber(x),tonumber(y)
        if map and x and y and M.nativeWaypointSet(map,x/100,y/100) then
          view.input:ClearFocus();view.refresh()
        else M.say("Enter a map ID and two coordinates from 0 to 100.") end
      end
      view.input:SetScript("OnEnterPressed",submit)
      M.btn(view.frame,485,489,108,"Set waypoint",submit)
    end
    local current=R(C_Map and C_Map.GetBestMapForUnit,"player")
    view.input:SetText(current and (current.." ") or "")
    view.open(1)
  end
  sync()
end)

M.file("meter",function()
  local db=MRFCharacter.meter or {saved={}}
  MRFCharacter.meter=db
  db.manualPrices=db.manualPrices or {}
  local prices,view,selected=db.manualPrices
  function M.manualMarketPrice(id)
    local row=prices[id]
    return row and row.copper
  end
  local function save(id,copper)
    if R(InCombatLockdown) or not id or id<1 or id>999999999 or not copper or copper<1 or copper>999999999 then return false end
    local n=0
    for _ in pairs(prices) do n=n+1 end
    if n>=250 and not prices[id] then M.say("Remove an old estimate before adding a new item.");return false end
    prices[id]={copper=copper,when=R(date,"%Y-%m-%d %H:%M") or ""}
    selected=id
    return true
  end
  function M.priceDeskOpen()
    if not view then
      view=M.sheet("PriceDesk","MRF   /   Price Desk",{"Manual estimates","Saved prices"},function(v)
        v.item:SetShown(v.tab==1);v.copper:SetShown(v.tab==1);v.save:SetShown(v.tab==1)
        v.capture:SetShown(v.tab==2)
        if v.tab==2 then
          local rows,seen={},{}
          for _,snapshot in ipairs(db.quotes or {}) do
            for id,copper in pairs(snapshot.values) do
              if not seen[id] then
                seen[id]=true
                local name=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id
                rows[#rows+1]={name,(R(GetCoinTextureString,copper) or copper.." copper").." each   •   "..snapshot.when}
              end
            end
          end
          table.sort(rows,function(a,b) return a[1]<b[1] end)
          local count=#rows
          if count==0 then rows[1]={"No saved prices","Capture current provider or manual prices for tracked items."} end
          return rows,count.." retained item prices","Stored estimates are available when the provider is disabled."
        end
        local ids={}
        for id in pairs(prices) do ids[#ids+1]=id end
        table.sort(ids)
        local rows={}
        for _,id in ipairs(ids) do
          local value=prices[id]
          local name=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id
          rows[#rows+1]={name,(R(GetCoinTextureString,value.copper) or value.copper.." copper").." each   •   "..value.when,function(mouse)
            if R(InCombatLockdown) then return end
            if mouse=="RightButton" then prices[id]=nil; if selected==id then selected=nil;v.item:SetText("");v.copper:SetText("") end
            else selected=id;v.item:SetText(tostring(id));v.copper:SetText(tostring(value.copper)) end
          end,"Click to edit. Right-click to remove this estimate."}
        end
        if #rows==0 then rows[1]={"No manual estimates","Enter an item ID or link and the estimated copper per unit."} end
        return rows,#ids.." saved unit prices    •    Manual estimates",
          "Existing market views use your estimates when their provider has no price."
      end)
      view.item=M.entry(view.frame,278,489,106,150)
      view.copper=M.entry(view.frame,390,489,89,9)
      local function submit()
        local id=M.itemInputID(view.item:GetText() or "")
        local text=view.copper:GetText() or ""
        local copper=text:match("^%d+$") and tonumber(text)
        if save(id,copper) then view.item:ClearFocus();view.copper:ClearFocus();view.refresh()
        else M.say("Enter an item ID or link and a positive whole copper price.") end
      end
      view.item:SetScript("OnEnterPressed",function() view.copper:SetFocus() end)
      view.copper:SetScript("OnEnterPressed",submit)
      view.save=M.btn(view.frame,487,489,105,"Save price",submit)
      view.capture=M.btn(view.frame,423,489,168,"Capture tracked prices",function() M.capturePrices();view.refresh() end)
    end
    view.item:SetText(selected and tostring(selected) or "")
    view.copper:SetText(selected and tostring(prices[selected].copper) or "")
    view.open(1)
  end
end)
