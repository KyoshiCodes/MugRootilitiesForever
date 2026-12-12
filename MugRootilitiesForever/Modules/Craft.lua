local _,M=...
M.file("meter",function()
  local db=MRFCharacter.meter
  db.watches=db.watches or {}
  local watches=db.watches
  local view,selected,fee,byOutput=nil,nil,5,nil
  local function name(id)
    return M.read(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id
  end
  local function money(n)
    if not n then return "No price" end
    local c=math.floor(math.abs(n)+.5)
    return (n<0 and "-" or "")..(M.read(GetCoinTextureString,c) or c.."c")
  end
  local function plan()
    return M.active.recipes and M.goals.db and M.goals.db.plan or {}
  end
  function M.addWatchItems(add)
    for id in pairs(watches) do add(id) end
    for spell in pairs(plan()) do
      local recipe=M.goals.recipes[spell]
      add(M.outputs[spell])
      if recipe then for j=3,#recipe,2 do add(recipe[j]) end end
    end
  end
  function M.checkWatches(values)
    for id,w in pairs(watches) do
      local p=values[id]
      if p then
        local hit=w.high and p>=w.limit or not w.high and p<=w.limit
        if hit and not w.hit then M.say("Price watch    •    "..name(id).."    "..money(p)) end
        w.hit=hit
      end
    end
  end
  local function cost(recipe,n)
    local subtotal,unknown=0,0
    for j=3,#recipe,2 do
      local price=M.marketPrice(recipe[j])
      if price then subtotal=subtotal+price*recipe[j+1]*n else unknown=unknown+1 end
    end
    if unknown==0 and #recipe>2 then return subtotal end
  end
  function M.craftQuote(spell,n,cut)
    local r=M.goals.recipes[spell]
    if not r then return end
    local id=M.outputs and M.outputs[spell]
    local price=id and M.marketPrice(id)
    local materials=cost(r,n)
    local units=n*r[2]
    local proceeds=price and price*units*(100-cut)/100
    return {id=id,units=units,cost=materials,proceeds=proceeds,profit=materials and proceeds and proceeds-materials}
  end
  local function make(id,n)
    if not byOutput then
      byOutput={}
      for spell,item in pairs(M.outputs or {}) do
        byOutput[item]=byOutput[item] or {}
        table.insert(byOutput[item],spell)
      end
    end
    local best,which
    for _,spell in ipairs(byOutput[id] or {}) do
      local r=M.goals.recipes[spell]
      local c=r and cost(r,math.ceil(n/r[2]))
      if c and (not best or best>c) then best,which=c,r[1] end
    end
    return best,which
  end
  local function build(v)
    local rows={}
    local title="Auctionator cache    •    "..fee.."% sale fee"
    local foot="All inputs valued at market prices, including owned stock. Check skill, binding and demand."
    v.fee:SetShown(v.tab==1)
    v.fee:SetText("Fee "..fee.."%   >")
    v.catalog:SetShown(v.tab~=1)
    local function watch(id,high)
      local p=M.marketPrice(id)
      if not p then M.say("Refresh Auctionator before setting a target."); return end
      local count=0
      for _ in pairs(watches) do count=count+1 end
      if count>=40 and not watches[id] then M.say("Remove a watch first. The limit is 40."); return end
      watches[id]={high=high,limit=high and math.ceil(p*110/100) or math.max(1,math.floor(p*90/100))}
      v.select(3)
    end
    if v.tab==1 then
      for spell,n in pairs(plan()) do
        local q=M.craftQuote(spell,n,fee)
        if q then
          local r=M.goals.recipes[spell]
          rows[#rows+1]={r[1].." ×"..q.units.."    •    "..(q.profit and money(q.profit).." margin" or "Incomplete prices"),
            "Inputs "..money(q.cost).."    •    Sale after fee "..money(q.proceeds),function(mouse)
              if mouse=="RightButton" and q.id then watch(q.id,true) else selected=spell; v.select(2) end
            end,"Click to inspect materials. Right-click to watch a 10% output price rise. "..foot,q.profit or -math.huge}
        end
      end
      table.sort(rows,function(a,b) return a[5]>b[5] end)
      if #rows>0 then
        foot="Click for inputs. Right-click to watch a 10% price rise. Hover for cost assumptions."
      end
      if #rows==0 then rows[1]={"Plan a recipe in Fieldbook","Enable Recipe Planner and add a craft. Click here to open the catalog.",function()
        if M.active.recipes then v.frame:Hide(); M.action("recipes") end
      end} end
    elseif v.tab==2 then
      local totals={}
      if selected and not plan()[selected] then selected=nil end
      for spell,n in pairs(plan()) do
        local r=M.goals.recipes[spell]
        if r and (not selected or selected==spell) then
          for j=3,#r,2 do totals[r[j]]=(totals[r[j]] or 0)+n*r[j+1] end
        end
      end
      title=selected and M.goals.recipes[selected][1] or "All planned materials"
      foot="Bag shortages only. Click to watch a 10% drop. Make uses full batches and one crafting step."
      for id,n in pairs(totals) do
        local have=M.read(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
        local need=have and math.max(0,n-have)
        local price=M.marketPrice(id)
        local buy=price and need and price*need
        local craft,recipe
        if need and need>0 then craft,recipe=make(id,need) end
        local verdict=craft and buy and (craft<buy and "Make" or "Buy") or "Compare"
        local info=not need and "Bag count unknown" or need==0 and "In bags" or
          verdict.."    •    Buy "..money(buy).."    •    "..(craft and "Make "..money(craft) or "No priced recipe")
        rows[#rows+1]={name(id).."    •    Need "..(need or "?").." of "..n,info,function() watch(id,false) end,
          (recipe and "Craft via "..recipe..". " or "")..foot}
      end
      if selected then table.insert(rows,1,{"All materials","Click to clear the recipe filter.",function() selected=nil; v.page=1 end}) end
      if #rows==0 then rows[1]={"No planned materials","Select a recipe in Fieldbook first."} end
    else
      title="Price watches    •    Alerts on manual capture"
      foot="Click to adjust the target by another 5%. Right-click to remove. Capture after a market scan."
      for id,w in pairs(watches) do
        rows[#rows+1]={name(id).."    •    "..(w.high and "At least " or "At most ")..money(w.limit),
          "Current "..money(M.marketPrice(id))..(w.hit and "    •    Met at last capture" or ""),
          function(mouse)
            if mouse=="RightButton" then watches[id]=nil
            else
              w.limit=w.high and math.ceil(w.limit*105/100) or math.max(1,math.floor(w.limit*95/100))
              w.hit=nil
            end
          end}
      end
      if #rows==0 then rows[1]={"No watches","Right-click a planned output or click a material to set a price watch."} end
    end
    return rows,title,foot
  end
  function M.craftOpen()
    if not view then
      view=M.sheet("Craft","MRF   /   Crafting desk",{"Planned","Materials","Watches"},build)
      view.fee=M.btn(view.frame,275,489,125,"",function() fee=fee==5 and 15 or fee==15 and 0 or 5; view.refresh() end)
      view.catalog=M.btn(view.frame,275,489,125,"Fieldbook",function() if M.active.recipes then view.frame:Hide(); M.action("recipes") end end)
      M.btn(view.frame,409,489,181,"Capture prices",function() M.capturePrices(); view.refresh() end)
    end
    selected=nil; view.open(1)
  end
end)
