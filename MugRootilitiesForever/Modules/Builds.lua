local _,M=...
M.file("plan",function()
  local name,class=UnitClass("player")
  -- Ordered purchases. A repeated name adds to its earlier ranks.
  local path=({
    HUNTER={title="Beast Mastery + Marksmanship",tip="Keep your pet trained and fed. Use Intimidation to interrupt dangerous casts.",
      {"Endurance Training",5},{"Focused Fire",2},{"Improved Revive Pet",2},{"Deadly Aspects",1},
      {"Bestial Swiftness",1},{"Unleashed Fury",4},{"Ferocity",5},{"Intimidation",1},{"Unleashed Fury",1},
      {"Spirit Bond",2},{"Bestial Discipline",1},{"Frenzy",5},{"Bestial Wrath",1},
      {"Lethal Attacks",5},{"Careful Aim",5},{"Efficiency",5},{"Mortal Shots",5}},
    WARLOCK={title="Affliction + Demonology",tip="Use Corruption on longer pulls. Balance Life Tap with drains and keep a shard for a summon.",
      {"Improved Corruption",5},{"Improved Life Tap",2},{"Improved Drains",3},{"Fel Concentration",3},
      {"Improved Bane of Agony",2},{"Nightfall",2},{"Malevolence",3},{"Siphon Life",1},{"Soul Siphon",3},
      {"Malevolence",1},{"Shadow Mastery",5},{"Wrack",1},{"Demonic Embrace",5},{"Improved Voidwalker",3},
      {"Demonic Aegis",2},{"Master Summoner",2},{"Fel Vitality",3},{"Fel Domination",1},{"Unholy Power",4}},
    PALADIN={title="Retribution + Protection",tip="Keep a two-hander ready for solo pulls. Save Repentance for a spare target away from damage.",
      {"Benediction",5},{"Improved Judgement",2},{"Conviction",3},{"Seal of Command",1},{"Pursuit of Justice",2},
      {"Vindication",2},{"Two-Handed Weapon Specialization",3},{"Sacred Arbiter",1},{"Vindication",1},
      {"Repentance",1},{"Vengeance",3},{"Sanctified Judgement",1},{"Champion of the Light",5},{"Unsealed Wrath",1},
      {"Divine Intellect",5},{"Precision",3},{"Guardian's Favor",2},{"Templar's Bulwark",1},
      {"Improved Hammer of Justice",3},{"Toughness",1},{"Swift Judgement",1},{"Toughness",4}}
  })[class]
  M.levelPath=path
  local view,confirm
  function M.levelSteps(data)
    local ranks=M.targetRanks(data,{})
    for k in pairs(ranks) do ranks[k]=0 end
    local steps,targets={},{}
    for _,part in ipairs(path or {}) do
      local k=part[1]
      local t=data.byName[k]
      if not t or ranks[k]+part[2]>t.max or M.requirements(data,ranks,t) then return nil,k end
      for n=1,part[2] do
        ranks[k]=ranks[k]+1
        targets[t.key]=ranks[k]
        steps[#steps+1]={talent=t,rank=ranks[k]}
      end
    end
    return steps,targets
  end
  local function build(v)
    local rows={}
    local data=M.scanTalents()
    local steps,targets=M.levelSteps(data)
    local level=M.read(UnitLevel,"player") or 0
    local top=M.classBadge(class,name).."    •    Level "..level
    if not path or not steps or #steps~=51 then
      return {{"No matching preset",path and ("Check catalog entry "..tostring(targets)) or "Presets cover Hunter, Warlock and Paladin. Click for manual planning.",function() v.frame:Hide(); M.showTree() end}},top
    end
    local due,unknown=0,0
    for i,s in ipairs(steps) do
      local t=s.talent
      local learned=t.rank and t.rank>=s.rank
      if i+9<=level then
        if not t.rank then unknown=unknown+1 elseif not learned then due=due+1 end
      end
      if v.tab==2 or (v.tab==3 and not learned) then
        local state=not t.rank and "Rank unknown" or learned and "|cff9ad873Learned|r" or i+9<=level and "Review now" or "Later"
        rows[#rows+1]={M.icon(t.icon).."Level "..(i+9).."    "..t.name.."    "..s.rank.."/"..t.max,
          data.trees[t.tab].."    •    "..state.."    •    Live "..(t.rank or "?"),function() v.frame:Hide(); M.showTree(t.tab) end}
      end
    end
    if v.tab==1 then
      rows[1]={path.title,path.tip,nil,path.tip}
      rows[2]={"Through your level    •    "..due.." missing    •    "..unknown.." unknown","Click for outstanding and unread ranks. Earlier choices can change the order.",function() v.select(3) end}
      for _,i in ipairs({11,21,31,51}) do
        local s=steps[i]
        rows[#rows+1]={M.icon(s.talent.icon).."Level "..(i+9).."    •    "..s.talent.name,data.trees[s.talent.tab].."    •    Jump to this milestone",function()
          v.tab=2; v.page=math.ceil(i/7)
        end}
      end
      local _,_,used=M.targetRanks(data,targets)
      if used>51 then
        rows[7]={"Different live allocation","Your existing ranks plus this preset exceed 51. Review the sequence manually."}
      else
        rows[7]={confirm and "Confirm replacement of Guide" or "Copy all 51 targets to Guide","Replaces Guide only. Solo, Group and PvP stay intact. No points are spent.",function()
          if not confirm then confirm=true; return end
          MRFCharacter.plans.Guide=targets; confirm=nil; v.frame:Hide(); M.showTree(steps[1].talent.tab,4)
        end}
      end
    else
      confirm=nil
      if #rows==0 then rows[1]={"All ranks learned","No outstanding targets."} end
    end
    return rows,top.."    •    "..path.title,"Suggested solo order. Check live prerequisites. Click a rank to inspect its tree."
  end
  function M.buildOpen()
    confirm=nil
    view=view or M.sheet("Builds","MRF   /   Leveling builds",{"Overview","Levels 10–60","Outstanding"},build)
    view.open(1)
  end
end)
