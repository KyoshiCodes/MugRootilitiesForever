local _,M=...
M.file("travel",function()
  local owner="MugRootilitiesForever"
  local panel,readout
  local function api() return ShortestPathForever and ShortestPathForever.API end
  local function state()
    local a=api()
    if a and a.JourneyState then
      local ok,s=pcall(a.JourneyState)
      if ok and type(s)=="table" then return s end
    end
  end
  function M.route(map,x,y,title)
    if M.useNativeNavigation and M.useNativeNavigation() then
      if M.read(InCombatLockdown) then M.say("Choose a destination after combat."); return true end
      return M.nativeWaypointSet(map,x,y,title)
    end
    local a=api()
    if not (a and a.Navigate) then return false end
    if InCombatLockdown and InCombatLockdown() then M.say("Choose a destination after combat."); return true end
    local s=state()
    if not s or s.blocked or (s.busy and s.owner~=owner) then
      M.say("Shortest Path is busy or unavailable. Your current journey was left alone.")
      return true
    end
    local ok,result=pcall(a.Navigate,owner,map,x,y,title)
    if ok and result then M.say("Routing to "..title); return true end
    M.say("Shortest Path declined this destination. Trying the available waypoint fallback.")
    return false
  end
  function M.cancelRoute()
    if M.clearNativeWaypoint and M.clearNativeWaypoint() then return end
    local a=api()
    if a and a.Cancel then pcall(a.Cancel,owner) end
  end
  local function step()
    if OpenXP and OpenXP.API and OpenXP.API.GetStep then
      local ok,current=pcall(OpenXP.API.GetStep)
      if ok and type(current)=="table" then return current end
    end
  end
  function M.guide()
    local db=OpenXPCharDB
    local k=db and db.currentGuide
    local save=k and db.guides and db.guides[k]
    if save then return "OpenXP  •  "..tostring(k).."  •  Step "..tostring(save.step or "?") end
    return SlashCmdList.OPENXP and "OpenXP  •  Pick a guide" or "OpenXP is not loaded."
  end
  local function refresh()
    local s=state()
    local travel=not api() and "Shortest Path is not loaded." or
      not s and "Waiting for Shortest Path." or
      s.busy and ("Journey  •  "..(s.owner or "Player").."  •  "..(s.pending and "Planning" or "Active")) or "Shortest Path is ready."
    local current=step()
    local target=current and current.map and current.x and current.y and
      ("Map %d  •  %.1f, %.1f"):format(current.map,current.x,current.y) or
      "No live guide coordinates. This OpenXP build may only expose saved progress."
    readout:SetText(M.guide().."\n\n"..target.."\n\n"..travel)
  end
  local function guideRoute()
    local v=step()
    if not (v and type(v.map)=="number" and type(v.x)=="number" and type(v.y)=="number"
      and v.x>=0 and v.x<=100 and v.y>=0 and v.y<=100) then
      M.say("This step exposes no waypoint. Use the OpenXP arrow."); return
    end
    if not M.route(v.map,v.x/100,v.y/100,"OpenXP") then M.say("Use the OpenXP arrow for this step.") end
    refresh()
  end
  M.actions.travel=function()
    if not panel then
      panel=M.panel("Travel","MRF   /   Guide & Travel",321)
      readout=M.label(panel,20,60,565,"")
      M.btn(panel,18,160,144,"Pick guide",function() M.slash("OPENXP","guides","OpenXP") end)
      M.btn(panel,166,160,145,"Guide settings",function() M.slash("OPENXP","settings","OpenXP") end)
      M.btn(panel,315,160,145,"Route step",guideRoute)
      M.btn(panel,464,160,126,"Refresh",refresh)
      M.btn(panel,18,198,185,"Saved sightings",function()
        if M.active.journal then panel:Hide(); M.action("journal") else M.say("Enable Loot Journal in /mrf.") end
      end)
      M.btn(panel,208,198,170,"Stop MRF route",function() M.cancelRoute(); refresh() end)
      if M.active.transit then M.btn(panel,384,198,205,"Transit Board",function() panel:Hide(); M.action("transit") end) end
      M.btn(panel,18,234,185,"Itinerary",function() panel:Hide(); M.itineraryOpen() end)
      M.btn(panel,208,234,170,"MRF Navigation",function() panel:Hide(); M.nativeNavigationOpen() end)
      M.label(panel,20,275,564,"Choose a sighting or hunter vendor to start a route. Existing journeys from other guides stay in place. Refresh after changing your guide.")
    end
    panel:Show(); refresh()
  end
end)
