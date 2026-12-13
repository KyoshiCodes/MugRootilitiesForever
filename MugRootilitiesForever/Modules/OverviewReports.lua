local _,M=...
local R=M.read
M.file("home",function()
  local char=MRFCharacter
  local account=MRFAccount
  account.wealth=account.wealth or {}
  local view,zone,fight,clearWealth
  local function go(fn,...)
    local args={...}
    return function() view.frame:Hide(); fn(unpack(args)) end
  end
  local function gold(n) return ("%.2fg"):format(n/10000) end
  function M.noteWealth()
    local day=R(date,"%Y-%m-%d")
    if not day then return end
    local goldTotal,count=0,0
    for _,snapshot in pairs(account.roster) do
      goldTotal=goldTotal+snapshot.money
      count=count+1
    end
    local points=account.wealth
    if not points[1] or points[1].day~=day then table.insert(points,1,{day=day}) end
    points[1].gold,points[1].count=goldTotal,count
    if #points>30 then table.remove(points) end
  end
  local function wealth()
    local rows,peak={},0
    for _,point in ipairs(account.wealth) do peak=math.max(peak,point.gold) end
    for i,point in ipairs(account.wealth) do
      local prior=account.wealth[i+1]
      local change=prior and prior.count==point.count and ("    •    %+.2fg"):format((point.gold-prior.gold)/10000) or ""
      rows[i]={point.day.."    •    "..gold(point.gold),point.count.." saved characters"..change,
        nil,nil,progress=peak>0 and point.gold/peak}
    end
    if #rows==0 then rows[1]={"Save a character snapshot","Begin recording from the Adventure Hub.",go(M.hubOpen,1)} end
    if #account.wealth>0 then
      table.insert(rows,1,{"Clear wealth history",clearWealth and "Right-click again to clear all dates." or "Right-click twice to clear these account totals.",function(mouse)
        if mouse~="RightButton" then return end
        if clearWealth then
          account.wealth={}
          clearWealth=false
        else clearWealth=true end
      end})
    end
    return rows,"Last 30 snapshot dates","Each point sums the last known gold for saved characters. Roster changes can affect totals."
  end

  function M.accountForecast(base)
    local _,short,_,_,unknown,skipped=M.deskStock(base)
    local plans=M.transferPlan(short)
    local needed={}
    for _,plan in ipairs(plans) do if plan.left>0 then needed[plan.id]=plan.left end end
    return plans,M.materialRates(needed),unknown,skipped
  end
  local function forecast()
    local plans,rates,unknown,skipped=M.accountForecast(false)
    local rows={{"Crafting materials","Review recipe chains, margins and Auctionator history.",go(M.workshopOpen)}}
    for _,plan in ipairs(plans) do
      local id=plan.id
      local title=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id
      local estimate=rates[id]
      local note=plan.left==0 and "Covered by saved same-realm stock" or estimate and ("~%d min    •    %s"):format(estimate.minutes,estimate.group.name) or "No observed circuit rate"
      local price=plan.left>0 and M.marketPrice(id)
      if price then note=note.."    •    Buy "..gold(price*plan.left) end
      rows[#rows+1]={title.."    •    Need "..plan.want.."    •    After transfers "..plan.left,note,
        estimate and go(M.inspectRun,estimate.group.latest) or go(M.centerOpen,4),
        table.concat(plan.lines,"\n").."\n"..note,progress=1-plan.left/plan.want}
    end
    return rows,"Direct shortages    •    "..unknown.." missing counts or quotes    •    "..skipped.." skipped plans",
      "Verify stock and cached prices. Each farming estimate uses whole tagged sessions and is independent."
  end

  function M.matchSummary(matches)
    local byZone={}
    for _,match in ipairs(matches) do
      local area=match.area or "Unknown"
      local s=byZone[area] or {games=0,wins=0,duration=0,blows=0,deathTime=0,deaths=0}
      byZone[area]=s
      s.games=s.games+1
      if match.won then s.wins=s.wins+1 end
      if match.duration and match.duration>0 then
        if match.blows then s.duration=s.duration+match.duration; s.blows=s.blows+match.blows end
        if match.deaths then s.deathTime=s.deathTime+match.duration; s.deaths=s.deaths+match.deaths end
      end
    end
    return byZone
  end
  local function battlegrounds(v)
    local matches=char.pvp.matches
    local rows={}
    if zone then
      rows[1]={"All battlegrounds","Return to map totals.",function() zone=nil; v.page=1 end}
      for _,match in ipairs(matches) do
        if match.area==zone then
          rows[#rows+1]={match.when.."    •    "..(match.won and "Win" or "Loss"),
            (match.blows or "?").." final blows    •    "..(match.deaths or "?").." deaths",
            go(M.battleOpen),("Damage %s    •    Healing %s    •    %s"):format(match.damage or "?",match.healing or "?",match.duration and math.floor(match.duration).."s" or "Unknown length")}
        end
      end
    else
      for area,s in pairs(M.matchSummary(matches)) do
        local kb=s.duration>0 and ("%.1f final blows/10m"):format(s.blows*600/s.duration) or "No timed final blows"
        local deaths=s.deathTime>0 and ("%.1f deaths/10m"):format(s.deaths*600/s.deathTime) or "No timed deaths"
        rows[#rows+1]={area.."    •    "..s.wins.." / "..s.games.." wins",kb.."    •    "..deaths,
          function() zone=area; v.page=1 end,nil,s.games,progress=s.wins/s.games}
      end
      table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    end
    if #rows==0 then rows[1]={"No scored matches","Complete a battleground to begin collecting results."} end
    return rows,zone or "Scored battlegrounds by map","Rates use combined timed minutes. The bar shows win share."
  end
  local function combat(v)
    local rows={}
    if fight then
      rows[1]={"All recorded fights","Select a fight to display when events occurred.",function() fight=nil; v.page=1 end}
      rows[2]={"Review full encounter",fight.area.."    •    "..fight.ending,go(M.commandOpen,fight)}
      local events=fight.lines or {}
      for _,line in ipairs(events) do
        local seconds=tonumber(line:match("^%+(%d+)s"))
        rows[#rows+1]={line,seconds and ("%.0fs / %.0fs"):format(seconds,fight.duration) or "Time unavailable",
          nil,nil,progress=seconds and fight.duration>0 and seconds/fight.duration or nil}
      end
    else
      for _,record in ipairs(char.pvp.history) do
        rows[#rows+1]={record.when.."    •    "..record.area,record.ending.."    •    "..record.duration.."s",function()
          fight=record; v.page=1
        end}
      end
    end
    if #rows==0 then rows[1]={"No recorded fights","Enable PvP alerts for detailed observations."} end
    return rows,"Combat timeline","Bars position recorded events within a fight. Sampling depends on visibility."
  end
  local function performance()
    local rows={}
    for _,module in ipairs(M.list) do
      local ms=M.loadTimes[module.id]
      local status=M.active[module.id] and "Active" or M.blocked[module.id] or "Disabled"
      rows[#rows+1]={module.title,ms and ("%s    •    %.2f ms startup"):format(status,ms) or status,nil,nil,ms or -1}
    end
    table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    return rows,"Module initialization on this load","Times cover MRF module setup when the client provides a profiling clock."
  end
  local builds={wealth,forecast,battlegrounds,combat,performance}
  local requires={[2]="meter",[3]="pvp",[4]="pvp"}
  local function build(v)
    local module=requires[v.tab]
    if module and not M.active[module] then
      return {{"Enable "..M.byID[module].title,"Open Modules.",go(M.toggle)}},"Optional module"
    end
    return builds[v.tab](v)
  end
  function M.reviewOpen(tab)
    if not view then
      local labels={"Wealth","Forecast","Battlegrounds","Combat","Performance"}
      view=M.sheet("Review","MRF   /   Reports",labels,build)
      M.btn(view.frame,276,489,101,"Operations",go(M.centerOpen))
      M.btn(view.frame,383,489,101,"HUD presets",function() if M.active.editor then go(M.editorOpen,5)() else go(M.toggle)() end end)
      M.btn(view.frame,490,489,101,"Refresh",view.refresh)
    end
    zone,fight,clearWealth=nil,nil,false
    view.open(tab or 1)
  end
end)
