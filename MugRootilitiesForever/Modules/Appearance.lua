local _,M=...
M.file("style",function()
  local prefs=MRFCharacter.appearance or {theme="auto",size=100}
  MRFCharacter.appearance=prefs
  local panel,info,box
  local function media()
    if prefs.theme=="classic" then return end
    local e=type(ElvUI)=="table" and ElvUI[1]
    return e and e.media
  end
  local function accent()
    local m=media()
    if prefs.hex then
      local h=prefs.hex
      return tonumber(h:sub(1,2),16)/255,tonumber(h:sub(3,4),16)/255,tonumber(h:sub(5,6),16)/255
    end
    if m and m.rgbvaluecolor then return unpack(m.rgbvaluecolor) end
    if prefs.theme=="auto" then return .69,.87,.33 end
    return .99,.78,.45
  end
  function M.tint(t,r,g,b,a)
    local m=media()
    if r>.70 then
      local x,y,z=accent()
      t:SetColorTexture(x,y,z,a)
    elseif prefs.theme=="classic" then
      if r>.11 then t:SetColorTexture(.31,.065,.052,a) else t:SetColorTexture(.092,.066,.035,a) end
    elseif m and m.backdropfadecolor then
      local c=m.backdropfadecolor
      local shade=r>.11 and .06 or 0
      t:SetColorTexture(math.min(1,c[1]+shade),math.min(1,c[2]+shade),math.min(1,c[3]+shade),a)
    else t:SetColorTexture(r,g,b,a) end
  end
  function M.font(f,style)
    local m=media()
    if m and m.normFont then
      local size=style:find("Large") and 16 or style:find("Small") and 11 or 12
      f:SetFont(m.normFont,size,"")
    else f:SetFontObject(style) end
    if style:find("Normal") then
      local r,g,b=accent()
      f:SetTextColor(r,g,b)
    end
  end
  local patterns={}
  function M.scale(f)
    -- Use the installed plugin's texture only while following its theme.
    local pattern=patterns[f]
    if media() and M.loaded("ElvUI_MerathilisUI") then
      if not pattern then
        pattern=f:CreateTexture(nil,"BORDER")
        pattern:SetAllPoints()
        pattern:SetTexture([[Interface\AddOns\ElvUI_MerathilisUI\Media\Textures\stripes]],true,true)
        pattern:SetHorizTile(true)
        pattern:SetVertTile(true)
        pattern:SetBlendMode("ADD")
        pattern:SetAlpha(.38)
        patterns[f]=pattern
      end
      pattern:Show()
    elseif pattern then pattern:Hide() end
    local s=prefs.size/100
    if UIParent.GetHeight then
      local h,w=UIParent:GetHeight(),UIParent:GetWidth()
      if h and w and h>0 and w>0 then s=math.min(s,(h-12)/612,(w-12)/680) end
    end
    f:SetScale(s)
  end
  local function refresh()
    M.restyle()
    local source=media() and (M.loaded("ElvUI_MerathilisUI") and "ElvUI + MerathilisUI" or "ElvUI") or (prefs.theme=="auto" and "MRF dark" or "MRF classic")
    info:SetText(source.."   •   "..prefs.size.."%   •   "..(prefs.hex and "#"..prefs.hex or "Profile accent"))
  end
  M.actions.style=function()
    if not panel then
      panel=M.panel("Style","MRF   /   Appearance",265)
      info=M.label(panel,20,58,565,"")
      M.btn(panel,18,88,172,"Use ElvUI theme",function() prefs.theme="auto"; prefs.hex=nil; box:SetText(""); refresh() end)
      M.btn(panel,198,88,126,"MRF classic",function() prefs.theme="classic"; prefs.hex=nil; box:SetText(""); refresh() end)
      for i,n in ipairs({85,100,115,130}) do
        M.btn(panel,328+(i-1)*66,88,64,n.."%",function() prefs.size=n; refresh() end)
      end
      M.label(panel,20,145,163,"Accent • hex color")
      box=M.entry(panel,192,138,118,7)
      M.btn(panel,328,138,148,"Set accent",function()
        local h=box:GetText():gsub("^#","")
        if #h~=6 or not h:match("^%x+$") then M.say("Enter six hex digits, for example E4A667."); return end
        prefs.hex=h; box:ClearFocus(); refresh()
      end)
      M.label(panel,20,194,562,"MRF panels, meters and alerts share this style. Class colors and warning colors stay distinct. Reopen after changing ElvUI profiles.")
    end
    box:SetText(prefs.hex or "")
    panel:Show(); refresh()
  end
end)
