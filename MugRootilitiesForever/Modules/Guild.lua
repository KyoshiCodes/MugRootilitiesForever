local _,M=...
M.file("guild",function()
  local panel,url,note,label,voice
  local db=MRFCharacter
  local function valid(v)
    return v=="" or v:match("^https://discord%.com/channels/%d+/%d+/%d+$") or v:match("^https://discord%.gg/[%w_%-]+$") or
      v:match("^https://discord%.com/invite/[%w_%-]+$") or
      v:match("^https://discord%.com/events/%d+/%d+$") or
      v:match("^https://discord%.com/channels/%d+/?%d*$")
  end
  M.validDiscord=valid
  M.actions.guild=function()
    if not panel then
      panel=M.panel("Discord","MRF   /   Guild Discord",394)
      label=M.label(panel,20,58,565,"","GameFontNormal")
      M.label(panel,20,98,560,"Discord invite, channel, message or event link")
      url=M.entry(panel,25,120,553,180)
      M.label(panel,20,165,560,"Reminder, bookmark title or short Discord draft")
      note=M.entry(panel,25,188,553,140)
      M.btn(panel,18,234,136,"Save locally",function()
        local link=url:GetText()
        if not valid(link) then M.say("Use a Discord invite, channel or event link. No webhook URLs."); return end
        db.guildURL=link
        db.guildNote=note:GetText():gsub("|","")
        url:ClearFocus(); note:ClearFocus()
        M.say("Link and note saved for this character.")
      end)
      M.btn(panel,159,234,165,"Select link",function() url:SetFocus(); url:HighlightText() end)
      M.btn(panel,330,234,210,"Voice snapshot",function()
        if not voice then
          voice=M.sheet("Voice","MRF   /   Voice snapshot",{"Public channels"},function()
            local rows={}
            local s=M.snapshot
            for _,ch in ipairs(s and s.channels or {}) do
              rows[#rows+1]={ch.name.."    •    "..ch.online.." visible","Click to select the channel link in Guild Discord.",function()
                voice.frame:Hide(); panel:Show()
                url:SetText("https://discord.com/channels/"..s.id.."/"..ch.id)
                url:SetFocus(); url:HighlightText()
              end}
            end
            if #rows==0 then rows[1]={"No channels available","Update the optional public widget snapshot while the game is closed."} end
            return rows,s and "Snapshot   •   "..s.utc.." UTC" or "Offline","Counts reflect visible members only. Copy a link to open it in Discord."
          end)
        end
        panel:Hide(); voice.open()
      end)
      local links
      db.discordLinks=db.discordLinks or {}
      M.btn(panel,18,330,175,"Bookmark link",function()
        local link=url:GetText()
        if link=="" or not valid(link) then M.say("Paste a Discord channel, invite, message or event URL first."); return end
        local saved=db.discordLinks
        for i,b in ipairs(saved) do if b.url==link then table.remove(saved,i); break end end
        if #saved>=30 then M.say("Remove a bookmark first."); return end
        local text=note:GetText():gsub("[|%c]","")
        table.insert(saved,1,{url=link,title=text~="" and text or link})
        M.say("Bookmark saved for this character.")
      end)
      M.btn(panel,204,330,180,"Directory",function()
        if not links then
          links=M.sheet("Directory","MRF   /   Discord directory",{"Bookmarks","Events","Messages"},function(v)
            local rows={}
            for i,b in ipairs(db.discordLinks) do
              if v.tab==1 or v.tab==2 and b.url:find("/events/") or v.tab==3 and b.url:match("/channels/%d+/%d+/%d+$") then
                rows[#rows+1]={b.title,b.url,function(mouse)
                  if mouse=="RightButton" then table.remove(db.discordLinks,i) end
                  links.frame:Hide(); panel:Show(); note:SetText(b.title); url:SetText(b.url); url:SetFocus(); url:HighlightText()
                end}
              end
            end
            if #rows==0 then rows[1]={"No saved links here","Return to Guild Discord and bookmark a link. The reminder becomes its title."} end
            return rows,#db.discordLinks.." / 30 bookmarks","Click to select. Right-click removes and returns the link to the form."
          end)
          M.btn(links.frame,418,489,170,"Guild Discord",function() links.frame:Hide(); panel:Show() end)
        end
        panel:Hide(); links.open(1)
      end)
      M.btn(panel,395,330,175,"Copy draft",function() note:SetFocus(); note:HighlightText(); M.say("Ctrl+C copies the reminder for Discord Desk.") end)
      M.label(panel,20,278,565,"Use Ctrl+C to copy a selected link. No messages are sent. Online counts are dated snapshots from the optional desktop helper.","GameFontHighlightSmall")
    end
    local s=M.snapshot
    label:SetText(s and ("%d online   •   Snapshot %s UTC"):format(s.online,s.utc) or "No public widget snapshot. Local links work without one.")
    url:SetText(db.guildURL or (s and ("https://discord.com/channels/"..s.id) or ""))
    note:SetText(db.guildNote or "")
    panel:Show()
  end
end)
