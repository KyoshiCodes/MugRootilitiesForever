-- Read-only talent adapters. A missing rank stays unknown, never a fabricated zero.
local _,M=...
M.file("plan",function()
  local read,ref=M.read,M.talentRef
  local function get(t,k)
    if type(t)~="table" then return nil end
    local x=t[k]
    if not issecretvalue or not issecretvalue(x) then return x end
  end
  local function canonical(name)
    if type(name)~="string" then return end
    local key=name:lower()
    return ref and ref.aliases[key] or key
  end
  local icons={}
  for spell,label in pairs(ref and ref.spells or {}) do
    local k=canonical(label)
    if k then icons[k]=math.min(icons[k] or spell,spell) end
  end
  local index={}
  local counts={}
  for _,row in ipairs(ref and ref.talents or {}) do
    local tab=row[1]
    counts[tab]=(counts[tab] or 0)+1
    index[canonical(row[5])]={tab=tab,i=counts[tab],name=row[5],max=row[4],tier=row[2],col=row[3],need=row[6],spell=icons[canonical(row[5])]}
  end
  local function put(data,t)
    local spell=t.spell
    local oldKey=t.tab and t.i and t.name and t.tab.."-"..t.i.."-"..t.name
    local a=ref and index[canonical(ref.spells[spell])] or nil
    a=a or index[canonical(t.name)]
    if a then
      t.tab,t.i,t.tier,t.need=a.tab,a.i,a.tier,a.need
      t.reference=a.name; t.col=a.col; t.spell=t.spell or a.spell
      t.max=t.max or a.max
      t.name=t.name or a.name
    end
    if not t.tab or not t.i or not t.name or t.name=="" then return end
    if type(t.max)~="number" or t.max<1 then return end
    if type(t.rank)~="number" or t.rank<0 or t.rank>t.max then t.rank=nil end
    t.key=t.tab.."-"..t.i.."-"..(t.reference or t.name)
    t.previous=oldKey
    local old=data.byKey[t.key]
    if not old or (t.rank or -1)>(old.rank or -1) then data.byKey[t.key]=t end
  end
  local function traits(data)
    local api=C_Traits
    local id=read(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    if not (api and id) then return end
    local trees=get(read(api.GetConfigInfo,id),"treeIDs")
    for _,treeID in ipairs(trees or {}) do
      for _,nodeID in ipairs(read(api.GetTreeNodes,treeID) or {}) do
        local node=read(api.GetNodeInfo,id,nodeID)
        if node and get(node,"isVisible")~=false then
          local active=get(node,"activeEntry")
          local eid=get(active,"entryID") or (type(active)=="number" and active) or get(get(node,"entryIDs"),1)
          local defid=eid and get(read(api.GetEntryInfo,id,eid),"definitionID")
          local def=defid and read(api.GetDefinitionInfo,defid)
          local sid=get(def,"spellID") or get(def,"overriddenSpellID")
          local name=get(def,"overrideName")
          if not name or name=="" then name=read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,sid) end
          local icon=get(def,"overrideIcon") or read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,sid)
          put(data,{name=name,icon=icon,spell=sid,rank=get(node,"currentRank") or get(node,"ranksPurchased") or get(node,"activeRank") or get(active,"rank"),
            max=get(node,"maxRanks"),source="traits"})
        end
      end
    end
  end
  local function specs(data)
    local api=C_SpecializationInfo
    if not (api and api.GetTalentInfo) then return end
    for tab=1,3 do
      for i=1,50 do
        local info=read(api.GetTalentInfo,{specializationIndex=tab,talentIndex=i})
        if not info then break end
        put(data,{tab=tab,i=i,name=get(info,"name"),icon=get(info,"icon"),spell=get(info,"spellID"),
          rank=get(info,"rank"),max=get(info,"maxRank") or get(info,"maxRanks"),source="spec"})
      end
    end
  end
  local function classic(data)
    if not GetTalentInfo or not GetNumTalents then return end
    for tab=1,math.max(3,read(GetNumTalentTabs) or 0) do
      for i=1,read(GetNumTalents,tab) or 0 do
        local name,icon,_,_,n,max=read(GetTalentInfo,tab,i)
        put(data,{name=name,icon=icon,tab=tab,i=i,rank=n,max=max,source="legacy"})
      end
    end
  end
  function M.scanTalents()
    local data={byKey={},byName={},rows={},spent={0,0,0},live=0,known=0,providers={},trees=ref and ref.trees or {"Tree 1","Tree 2","Tree 3"}}
    for _,adapter in ipairs({traits,specs,classic}) do
      local ok=pcall(adapter,data)
      if not ok then data.partial=true end
    end
    for _,t in pairs(data.byKey) do
      if t.rank then
        data.live=data.live+1
        data.providers[t.source]=(data.providers[t.source] or 0)+1
        if t.reference then data.known=data.known+1 end
        data.spent[t.tab]=(data.spent[t.tab] or 0)+t.rank
      end
    end
    for _,a in pairs(index) do
      local key=a.tab.."-"..a.i.."-"..a.name
      if not data.byKey[key] then
        data.byKey[key]={key=key,tab=a.tab,i=a.i,tier=a.tier,col=a.col,spell=a.spell,need=a.need,name=a.name,reference=a.name,max=a.max,source="catalog"}
      end
    end
    for _,t in pairs(data.byKey) do
      if not t.icon and t.spell then t.icon=read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,t.spell) end
      data.rows[#data.rows+1]=t; data.byName[t.reference or t.name]=t
    end
    table.sort(data.rows,function(a,b)
      if a.tab~=b.tab then return a.tab<b.tab end
      if (a.rank~=nil)~=(b.rank~=nil) then return a.rank~=nil end
      return a.i<b.i
    end)
    local free=read(GetUnspentTalentPoints) or read(C_SpecializationInfo and C_SpecializationInfo.GetUnspentTalentPoints)
    if type(free)=="number" then data.free=free end
    if not data.free and ref and data.known==#ref.talents and data.live==data.known then
      local points=math.min(51,math.max(0,UnitLevel("player")-9))
      data.free=math.max(0,points-data.spent[1]-data.spent[2]-data.spent[3])
      data.estimate=true
    end
    return data
  end
  function M.talentCheck()
    local d=M.scanTalents()
    M.say(("Talent ranks   •   traits %d   •   spec %d   •   legacy %d   •   catalog only %d"):format(
      d.providers.traits or 0,d.providers.spec or 0,d.providers.legacy or 0,#d.rows-d.live))
    if d.partial then M.say("A talent reader returned incomplete data.") end
    M.say(("Visible points   •   %d / %d / %d   •   unspent %s"):format(d.spent[1],d.spent[2],d.spent[3],
      (d.estimate and "~" or "")..(d.free or "unknown")))
  end
end)
