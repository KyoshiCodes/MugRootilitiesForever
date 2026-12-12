local _,M=...
M.file("music",function()
  local db=MRFCharacter
  db.music=db.music or {}
  local list=db.music
  local panel,url,title,status,counter,prev,nextB
  local page,rows=1,{}
  function M.youtubeLink(raw)
    local host,path=raw:match("^%s*https://([%w%.]+)/([^%s]+)%s*$")
    if not host then return end
    host=host:lower():gsub("^www%.","")
    local route=path:match("^[^?#]*")
    local query="&"..(path:match("^[^?#]*%?([^#]*)") or "").."&"
    local id,playlist
    if host=="youtu.be" then id=route
    elseif host=="youtube.com" or host=="music.youtube.com" or host=="m.youtube.com" then
      if route=="watch" then id=query:match("&v=([^&]+)&")
      elseif route=="playlist" then playlist=query:match("&list=([^&]+)&")
      else id=route:match("^shorts/(.+)$") end
    end
    if id and #id==11 and id:match("^[%w_%-]+$") then return "https://www.youtube.com/watch?v="..id,id end
    if playlist and #playlist>=2 and #playlist<=100 and playlist:match("^[%w_%-]+$") then
      return "https://www.youtube.com/playlist?list="..playlist,"Playlist "..playlist:sub(1,18)
    end
  end
  local function draw()
    local pages=math.max(1,math.ceil(#list/5))
    page=math.min(page,pages)
    counter:SetText(page.." / "..pages.."    •    "..#list.." of 30 saved")
    prev:SetEnabled(page>1); nextB:SetEnabled(page<pages)
    for i,b in ipairs(rows) do
      local item=list[5*(page-1)+i]
      b:SetShown(item~=nil)
      if item then b:SetText(item.title) end
    end
  end
  local function selectLink(item)
    title:SetText(item.title); url:SetText(item.url); url:SetFocus(); url:HighlightText()
    status:SetText("Press Ctrl+C, then paste into MRF Music or your browser.")
  end
  M.actions.music=function()
    if not panel then
      panel=M.panel("Music","MRF   /   Music library",484)
      M.label(panel,20,55,565,"Paste a YouTube video or playlist link. Playback is in the separate MRF Music browser player.","GameFontHighlightSmall")
      url=M.entry(panel,24,88,561,512)
      title=M.entry(panel,24,127,364,34)
      M.btn(panel,405,126,182,"Save / rename",function()
        local link,id=M.youtubeLink(url:GetText())
        if not link then status:SetText("Use an HTTPS YouTube watch, Shorts, youtu.be or playlist link."); return end
        local name=title:GetText():gsub("[|%c]",""):match("^%s*(.-)%s*$")
        local old
        for i,item in ipairs(list) do if item.url==link then old=table.remove(list,i); break end end
        if #list>=30 then status:SetText("Library full. Remove a bookmark first."); return end
        table.insert(list,1,{url=link,title=name~="" and name or old and old.title or id})
        page=1; draw(); title:SetText(""); url:SetText(""); url:ClearFocus(); title:ClearFocus()
        status:SetText("Saved. Click a bookmark to select its link.")
      end)
      status=M.flat(panel,20,171,570,"GameFontHighlightSmall")
      status:SetText("Enter an optional title in the second field. Click a saved title to copy its link.")
      for i=1,5 do
        local y=200+(i-1)*41
        local b=M.btn(panel,20,y,570,"",function(_,mouse)
          local index=5*(page-1)+i
          local item=list[index]
          if not item then return end
          selectLink(item)
          if mouse=="RightButton" then
            table.remove(list,index); draw()
            status:SetText("Removed. Click Save to restore the selected bookmark.")
          end
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        rows[i]=b
      end
      prev=M.btn(panel,20,411,86,"Back",function() page=math.max(1,page-1); draw() end)
      counter=M.flat(panel,120,419,180)
      nextB=M.btn(panel,305,411,86,"Next",function() page=page+1; draw() end)
      M.btn(panel,405,411,182,"Clear fields",function() title:SetText(""); url:SetText(""); url:SetFocus() end)
      M.label(panel,20,454,565,"Right-click a title to remove it. Bookmarks are saved on this character.","GameFontHighlightSmall")
    end
    draw(); panel:Show()
  end
end)
