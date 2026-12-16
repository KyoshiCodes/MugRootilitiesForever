local _,M=...
M.file("meter",function()
  local db=MRFCharacter.meter
  local view,chosen,fee,recipes=nil,nil,5,nil
  local recipeScan,scanMessage,recipeDetail,resultPage
  local R=M.read
  local function plan() return M.active.recipes and M.goals.db.plan or {} end
  local function price(n)
    if n==nil then return "Unknown" end
    return ("%.4fg"):format(n/10000)
  end
  local function name(id)
    return M.read(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id
  end
  local function options(id)
    if not recipes then
      recipes={}
      for spell,item in pairs(M.outputs or {}) do
        recipes[item]=recipes[item] or {}
        table.insert(recipes[item],spell)
      end
      for _,list in pairs(recipes) do table.sort(list) end
    end
    return recipes[id] or {}
  end
  -- Snapshot complete direct inputs before deeper alternatives consume the quote budget.
  function M.chainInputs(plans,add)
    local seen={}
    local function visit(spell,depth)
      local r=M.goals.recipes[spell]
      if not r or (seen[spell] and seen[spell]<=depth) then return end
      seen[spell]=depth
      add(M.outputs[spell])
      for j=3,#r,2 do
        add(r[j])
        if depth<4 then
          for _,sub in ipairs(options(r[j])) do visit(sub,depth+1) end
        end
      end
    end
    for depth=4,0,-1 do for spell in pairs(plans) do visit(spell,depth) end end
  end
  function M.chain(spell,n,quotes,cut)
    local active,cache={},{}
    local function quote(id)
      if not id then return end
      if quotes then return quotes[id] end
      if cache[id]==nil then cache[id]=M.marketPrice(id) or false end
      return cache[id] or nil
    end
    local function expand(s,count,depth)
      local r=M.goals.recipes[s]
      if active[s] or not r or #r<4 or depth>4 then return end
      active[s]=true
      local sum,steps,base=0,{},{}
      for j=3,#r,2 do
        local id,qty=r[j],count*r[j+1]
        local p=quote(id)
        local best=p and p*qty or nil
        local sub
        if depth<4 then
          for _,alternative in ipairs(options(id)) do
            local recipe=M.goals.recipes[alternative]
            if recipe then
              local child=expand(alternative,math.ceil(qty/recipe[2]),depth+1)
              if child and (not best or child.cost<best) then best=child.cost; sub=child end
            end
          end
        end
        if not best then active[s]=nil; return end
        sum=sum+best
        steps[#steps+1]={id=id,n=qty,cost=best,depth=depth,via=sub and sub.title}
        if sub then
          for _,line in ipairs(sub.steps) do steps[#steps+1]=line end
          for item,total in pairs(sub.base) do base[item]=(base[item] or 0)+total end
        else base[id]=(base[id] or 0)+qty end
      end
      active[s]=nil
      return {cost=sum,steps=steps,base=base,title=r[1].." ×"..count}
    end
    local result=expand(spell,n,0)
    if result then
      local p=quote(M.outputs and M.outputs[spell])
      if p then result.margin=p*n*M.goals.recipes[spell][2]*(100-cut)/100-result.cost end
    end
    return result
  end
  M.workshopPlans=plan
  M.workshopFee=function() return fee end
  local function recipeNeeds(v,detail)
    local crafts=plan()[detail[5]] or 1
    local bags=C_Item and C_Item.GetItemCount or GetItemCount
    local totals,complete,needed,project={0,0},{true,true},{},{}
    local rows={{"Back to recipe results","Return to the latest profession scan.",function()
      recipeDetail=nil
      v.page=resultPage
    end}}
    for _,material in ipairs(detail.materials) do
      local id=material.id
      local item,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
      local have=R(bags,id,false)
      if type(have)~="number" then have=nil end
      local a,b=material.pinned*crafts,material.live*crafts
      if b>0 then project[id]=b end
      local unit=M.marketPrice(id)
      local missing={}
      for side,want in ipairs({a,b}) do
        local short=want==0 and 0 or have and math.max(0,want-have) or nil
        missing[side]=short
        if short==nil or (short>0 and not unit) then complete[side]=false
        elseif short>0 then totals[side]=totals[side]+short*unit end
      end
      if missing[2] and missing[2]>0 then needed[id]=missing[2] end
      local required=("Required %d → %d    •    Carried %s    •    Short %s → %s"):format(
        a,b,have or "?",missing[1] or "?",missing[2] or "?")
      local tooltip=required.."\nMRF catalog → Profession scan    •    Unit quote "..price(unit)
      local open=M.active.home and function()
        v.frame:Hide()
        M.itemLocationSearch(tostring(id))
      end or nil
      rows[#rows+1]={M.icon(icon)..(item or ("Item #"..id)),required,open,tooltip,link=link}
    end
    local estimate="Estimated to buy    "..price(complete[1] and totals[1] or nil).." → "..price(complete[2] and totals[2] or nil)
    if next(needed) then
      table.insert(rows,2,{"Find farms for scanned shortages",estimate,function()
        v.frame:Hide()
        M.routesOpen(needed)
      end,"Uses confirmed bag shortages from the scanned recipe. Missing counts are omitted."})
    else
      table.insert(rows,2,{"No confirmed scanned shortages",estimate})
    end
    if M.active.home and next(project) then
      local name=M.materialProjectProgress()
      table.insert(rows,3,{"Add scanned materials to project",name.."    •    Uses the full scanned batch quantities.",function()
        if M.importMaterialProject(project) then v.frame:Hide(); M.materialProjectOpen(1) end
      end})
    end
    local quantity=crafts==1 and "1 craft" or (crafts.." crafts")
    return rows,detail[1].."    •    "..quantity,
      "MRF catalog → Profession scan. Counts use carried bags. Costs use cached quotes."
  end
  local function build(v)
    local checking=v.tab==5
    v.fee:SetShown(not checking)
    v.capture:SetText(checking and "Scan recipes" or "Capture")
    if checking then
      if recipeDetail then return recipeNeeds(v,recipeDetail) end
      local foot="Click for batch shortages. Hover for per-craft changes."
      if not recipeScan then
        return {{"Scan your profession",scanMessage or "Open your profession window and click Scan recipes."}},
          "Recipe catalog check",foot
      end
      local rows=recipeScan.rows
      local top=("%s    •    %d checked    •    %d differ    •    %d unreadable"):format(
        recipeScan.profession,recipeScan.checked,#rows,recipeScan.unreadable)
      if #rows==0 then
        return {{recipeScan.checked>0 and "No differences in readable recipes" or "No readable material lists",
          "Show all learned recipes and scan again to check more of the catalog."}},top,foot
      end
      for _,row in ipairs(rows) do
        row[3]=function()
          recipeDetail,resultPage=row,v.page
          v.page=1
        end
      end
      return rows,top,foot
    end
    local rows={}
    local plans=plan()
    local top="Planned crafts    •    "..fee.."% assumed sale fee"
    local foot="Click to inspect sourcing. Assumes usable recipes and full sales. No credit for leftovers."
    v.fee:SetText("Fee "..fee.."%   >")
    if v.tab==1 then
      for s,n in pairs(plans) do
        local r=M.goals.recipes[s]
        if r then
          local q=M.chain(s,n,nil,fee)
          local direct=M.craftQuote(s,n,fee)
          local margin=q and q.margin
          local diff=q and direct.cost and direct.cost-q.cost
          rows[#rows+1]={r[1].." ×"..n.." crafts    •    "..price(margin).." margin",
            "Inputs "..price(q and q.cost).."    •    Savings vs buying inputs "..price(diff),function() chosen=s; v.select(2) end,nil,margin or -math.huge}
        end
      end
      table.sort(rows,function(a,b) return a[5]>b[5] end)
    elseif v.tab==4 then
      top="Market movements    •    Last capture vs earlier median"
      foot="Items at least 10% above or below three or more earlier quotes. Cached prices are not sales."
      local latest=db.quotes[1]
      for id,p in pairs(latest and latest.values or {}) do
        local past={}
        for i=2,#db.quotes do
          local old=db.quotes[i].values[id]
          if old and old>0 then past[#past+1]=old end
        end
        local n=#past
        if n>=3 then
          table.sort(past)
          local mid=(past[math.ceil(n/2)]+past[math.floor(n/2)+1])/2
          local change=100*(p-mid)/mid
          if math.abs(change)>=10 then
            rows[#rows+1]={name(id)..("    •    %+.1f%%"):format(change),price(p).."    •    Prior median "..price(mid).."    •    "..n.." samples",
              function() v.frame:Hide(); M.economyOpen(2) end,nil,math.abs(change)}
          end
        end
      end
      table.sort(rows,function(a,b) return a[5]>b[5] end)
      if #rows==0 then rows[1]={"No qualifying price moves","Capture four or more snapshots after refreshing Auctionator."} end
    else
      if not chosen or not plans[chosen] then chosen=next(plans) end
      local r=chosen and M.goals.recipes[chosen]
      if r then
        top=r[1].."    •    "..plans[chosen].." crafts    •    "..fee.."% fee"
        if v.tab==2 then
          local q=M.chain(chosen,plans[chosen],nil,fee)
          if q then
            for _,line in ipairs(q.steps) do
              rows[#rows+1]={string.rep("    ",line.depth)..(line.via and "Make " or "Buy ")..name(line.id).." ×"..line.n,
                price(line.cost).."    •    "..(line.via or "Market input")}
            end
            local need={}
            for id,total in pairs(q.base) do
              local have=M.read(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
              if have and total>have then need[id]=total-have end
            end
            table.insert(rows,1,{"Find farms for base ingredients","Uses bag shortages for this chain only. Unknown bag counts excluded.",function()
              if next(need) then v.frame:Hide(); M.routesOpen(need) else M.say("No confirmed base shortages.") end
            end})
          else rows[1]={"Incomplete input quotes","Check the direct inputs and subrecipes in Fieldbook."} end
          foot="Up to four layers of subrecipes. Parent totals include children. Check skill, binding and cooldowns."
        else
          for _,snapshot in ipairs(db.quotes) do
            local q=M.chain(chosen,plans[chosen],snapshot.values,fee)
            rows[#rows+1]={snapshot.when.."    •    "..price(q and q.margin).." margin","Input cost "..price(q and q.cost)}
          end
          foot="Reprices the current quantity with only that snapshot. Unknown means a quote is missing."
          if #rows==0 then rows[1]={"No price history","Capture prices after refreshing Auctionator."} end
        end
      end
    end
    if #rows==0 then rows[1]={"Plan a recipe first","Enable Fieldbook and Recipe Planner. Add a craft, then refresh."} end
    return rows,top,foot
  end
  function M.workshopOpen(spell,tab)
    if not view then
      view=M.sheet("Workshop","MRF   /   Workshop",{"Margins","Chain","History","Market moves","Recipe check"},build)
      view.fee=M.btn(view.frame,276,489,99,"",function() fee=fee==5 and 15 or fee==15 and 0 or 5; view.refresh() end)
      view.capture=M.btn(view.frame,380,489,100,"Capture",function()
        if view.tab==5 then
          recipeScan,scanMessage=M.checkRecipeCatalog()
          recipeDetail=nil
          view.page=1
        else M.capturePrices() end
        view.refresh()
      end)
      M.btn(view.frame,485,489,111,"Craft desk",function() view.frame:Hide(); M.craftOpen() end)
      local inventory=CreateFrame("Frame")
      inventory:RegisterEvent("BAG_UPDATE_DELAYED")
      inventory:SetScript("OnEvent",function()
        if recipeDetail and view.tab==5 and view.frame:IsVisible() then view.refresh() end
      end)
    end
    chosen=type(spell)=="number" and spell or nil; view.open(tab or (chosen and 3 or 1))
  end
end)
