local _,M=...
local R=M.read

M.file("travel",function()
  local db=MRFCharacter.localNavigation or {}
  MRFCharacter.localNavigation=db
  db.bookmarks=db.bookmarks or {}
  local view,strip,caption,timer
  local bookmarks=db.bookmarks
  local limit=250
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
  local function destination(map,x,y,title)
    if type(map)~="number" or map<=0 or map%1~=0
        or type(x)~="number" or x~=x or x<0 or x>1
        or type(y)~="number" or y~=y or y<0 or y>1 then return end
    local label=type(title)=="string" and title:gsub("[|%c]",""):match("^%s*(.-)%s*$") or ""
    return {map=map,x=x,y=y,title=label~="" and label:sub(1,72) or mapName(map)}
  end
  function M.nativeWaypointSet(map,x,y,title)
    if R(InCombatLockdown) then return false end
    local point=destination(map,x,y,title)
    if not point then return false end
    db.target=point
    sync()
    return true
  end
  local function bookmarkKey(point)
    return ("%d:%d:%d:%s"):format(point.map,math.floor(point.x*10000+.5),math.floor(point.y*10000+.5),point.title:lower())
  end
  local function saveWaypoint()
    if R(InCombatLockdown) or not db.target then return end
    local key=bookmarkKey(db.target)
    for _,point in ipairs(bookmarks) do if bookmarkKey(point)==key then M.say("Waypoint already saved.");return end end
    if #bookmarks>=limit then M.say("Remove a bookmark before saving another.");return end
    local d=db.target
    bookmarks[#bookmarks+1]=destination(d.map,d.x,d.y,d.title)
    M.say("Saved waypoint "..d.title)
  end
  local function importWaypoints()
    if R(InCombatLockdown) then return end
    local profile=M.loaded("TomTom") and TomTom and TomTom.waypointprofile
    if type(profile)~="table" then M.say("Load TomTom to read its current waypoint profile.");return end
    local seen,candidates={},{}
    for _,point in ipairs(bookmarks) do seen[bookmarkKey(point)]=true end
    for map,points in pairs(profile) do
      if type(map)=="number" and type(points)=="table" then
        for _,waypoint in pairs(points) do
          if type(waypoint)=="table" and waypoint[1]==map then
            local point=destination(map,waypoint[2],waypoint[3],waypoint.title)
            if point then
              local key=bookmarkKey(point)
              if not seen[key] then
                seen[key]=true
                point.source="TomTom"
                candidates[#candidates+1]=point
              end
            end
          end
        end
      end
    end
    table.sort(candidates,function(a,b) return bookmarkKey(a)<bookmarkKey(b) end)
    local count=math.min(#candidates,math.max(0,limit-#bookmarks))
    for i=1,count do bookmarks[#bookmarks+1]=candidates[i] end
    M.say(("Imported %d waypoint(s). %d new waypoint(s) beyond the bookmark limit."):format(count,#candidates-count))
  end
  local function mapPin()
    local d=db.target
    if not d or R(InCombatLockdown) then return end
    local allowed=C_Map and C_Map.SetUserWaypoint and R(C_Map.CanSetUserWaypointOnMap,d.map)
    local point=allowed and R(UiMapPoint and UiMapPoint.CreateFromCoordinates,d.map,d.x,d.y)
    if not point or not pcall(C_Map.SetUserWaypoint,point) then M.say("The client cannot place a map waypoint here.") end
  end
  local function useMapPin()
    local point=R(C_Map and C_Map.GetUserWaypoint)
    local xy=point and point.position
    local x,y
    if xy then x,y=R(xy.GetXY,xy) end
    if not (point and M.nativeWaypointSet(point.uiMapID,x,y)) then M.say("No supported client map pin is available.") end
  end
  function M.clearNativeWaypoint()
    if R(InCombatLockdown) or not db.target then return false end
    db.target=nil;sync();return true
  end
  function M.useNativeNavigation() return db.prefer==true end
  function M.nativeNavigationOpen(tab)
    if not view then
      view=M.sheet("NativeNavigation","MRF   /   Navigation",{"Waypoint","Bookmarks"},function(v)
        v.input:SetShown(v.tab==1);v.submit:SetShown(v.tab==1)
        if v.tab==2 then
          local rows={
            {"Import TomTom bookmarks","Copy saved waypoints from the active TomTom profile.",importWaypoints},
            {"Bookmark current waypoint",db.target and db.target.title or "Set a waypoint first.",saveWaypoint},
          }
          for i,point in ipairs(bookmarks) do
            local index=i
            rows[#rows+1]={point.title,
              ("%s   •   %.2f, %.2f%s"):format(mapName(point.map),point.x*100,point.y*100,point.source and "   •   "..point.source or ""),
              function(mouse)
                if R(InCombatLockdown) then return end
                if mouse=="RightButton" then table.remove(bookmarks,index)
                else M.nativeWaypointSet(point.map,point.x,point.y,point.title) end
              end}
          end
          return rows,("%d / %d bookmarks"):format(#bookmarks,limit),"Click to set the waypoint. Right-click to remove the bookmark."
        end
        local d=db.target
        return {
          {d and d.title or "No waypoint",status()},
          {db.prefer and "Preferred provider: MRF" or "Preferred provider: External","Route buttons can send destinations directly to MRF.",function() db.prefer=not db.prefer end},
          {db.show and "Waypoint HUD on" or "Waypoint HUD off","Display the zone-relative heading or the destination map.",function() db.show=not db.show;sync() end},
          {"Use current client map pin","Read the game's active waypoint into MRF guidance.",useMapPin},
          {"Place a client map pin","Replace the current client map pin with this destination.",mapPin},
          {"Clear MRF waypoint","Dismiss the saved destination.",M.clearNativeWaypoint},
        },d and mapName(d.map) or "Enter Map ID and coordinates below",
          "Enter MapID X Y and an optional label. Coordinates range from 0 to 100."
      end)
      view.input=M.entry(view.frame,278,489,199,60)
      local function submit()
        local map,x,y,label=(view.input:GetText() or ""):match("^%s*(%d+)%s+([%d.]+)%s+([%d.]+)%s*(.-)%s*$")
        map,x,y=tonumber(map),tonumber(x),tonumber(y)
        if map and x and y and M.nativeWaypointSet(map,x/100,y/100,label) then
          view.input:ClearFocus();view.refresh()
        else M.say("Enter a map ID and two coordinates from 0 to 100.") end
      end
      view.input:SetScript("OnEnterPressed",submit)
      view.submit=M.btn(view.frame,485,489,108,"Set waypoint",submit)
    end
    local current=R(C_Map and C_Map.GetBestMapForUnit,"player")
    view.input:SetText(current and (current.." ") or "")
    view.open(tab or 1)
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
