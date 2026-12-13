-- Native display pattern and Forever aura IDs adapted from Arcanum (MIT, Alfonso).
local defs={{'Fingers of Frost',400670,2},{'Clearcasting',12536},{'Missile Barrage',400589},{'Ice Barrier',11426},{'Heating Up',400625,3},{'Arcane Blast',400573,4,'player'},{'Missing Armor',168},{'Missing Intellect',1459}}
local ranks={[11426]=true,[13031]=true,[13032]=true,[13033]=true}
local frame,db,preview,combat,untilTime,known=nil,nil,false,false,nil,false
local cards,native,status,snapshots={},{},{},{}
local previous={}
local moveDeadline
local function enabled(i) return db.enabled[i]~=false end
local function read(v) if issecretvalue and issecretvalue(v) then return nil end return v end
local function locked() return combat or InCombatLockdown() end
local function texture(id) local s=C_Spell.GetSpellInfo(id); return s and s.iconID or 134400 end
local function lookup(unit,id)
 local fn=C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID
 if not fn then return nil,false end
 local ok,a=pcall(fn,unit,id); if not ok or (issecretvalue and issecretvalue(a)) then return nil,false end
 return type(a)=='table' and a or nil,true
end
local function barrierSync()
 if locked() then return end
 -- Only enumerate outside combat; errors or secret fields leave the cache unchanged.
 local fn=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
 if not fn then return end
 for i=1,255 do
  local ok,a=pcall(fn,'player',i,'HELPFUL')
  if not ok or (issecretvalue and issecretvalue(a)) then return end
  if not a then untilTime=0; return end
  local id,name=read(a.spellId),read(a.name)
  if not id and not name then return end
  if ranks[id] or name=='Ice Barrier' then
   local t=read(a.expirationTime)
   untilTime=type(t)=='number' and t>0 and t or GetTime()+60
   return
  end
 end
end
-- Maintenance checks are deliberately restricted to readable out-of-combat data.
local armorNames={['Frost Armor']=true,['Ice Armor']=true,['Mage Armor']=true}
local intellectNames={['Arcane Intellect']=true,['Arcane Brilliance']=true}
local maintenance={}
local function maintenanceSync()
 maintenance={}
 if locked() then return end
 local ok,armorKnown,intellectKnown,armorActive,intellectActive=pcall(function()
  local ak,ik,aa,ia=false,false,false,false
  for i=1,C_SpellBook.GetNumSpellBookSkillLines() do
   local line=C_SpellBook.GetSpellBookSkillLineInfo(i)
   if not line then return end
   for j=1,line.numSpellBookItems do
    local a=C_SpellBook.GetSpellBookItemInfo(line.itemIndexOffset+j,Enum.SpellBookSpellBank.Player)
    if not a or not read(a.name) then return end
    if armorNames[a.name] then ak=true end
    if intellectNames[a.name] then ik=true end
   end
  end
  for i=1,255 do
   local a=C_UnitAuras.GetAuraDataByIndex('player',i,'HELPFUL')
   if issecretvalue and issecretvalue(a) then return end
   if not a then return ak,ik,aa,ia end
   local name=read(a.name); if not name then return end
   if armorNames[name] then aa=true end
   if intellectNames[name] then ia=true end
  end
 end)
 if ok and armorKnown~=nil then
  maintenance[7]=armorKnown and not armorActive
  maintenance[8]=intellectKnown and not intellectActive
 end
end
local function regions(b)
 local icon=b:CreateTexture(nil,'ARTWORK'); icon:SetAllPoints(); icon:SetTexCoord(.08,.92,.08,.92)
 local count=b:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); count:SetPoint('TOPRIGHT',-2,-2); count:SetFont(STANDARD_TEXT_FONT,18,'THICKOUTLINE'); count:SetTextColor(1,1,1); count:SetShadowColor(0,0,0,1); count:SetShadowOffset(1,-1)
 local timer=b:CreateFontString(nil,'OVERLAY','GameFontNormal'); timer:SetPoint('BOTTOM',0,2); timer:SetFont(STANDARD_TEXT_FONT,17,'THICKOUTLINE'); timer:SetTextColor(1,1,1); timer:SetShadowColor(0,0,0,1); timer:SetShadowOffset(1,-1)
 return icon,count,timer
end
local function makeNative(i,d)
 local holder=CreateFrame('Frame',nil,frame); holder:SetSize(48,48); holder:SetPoint('LEFT',frame,'LEFT',(i-1)*52,0)
 local ok,err=pcall(function()
  local c=CreateFrame('AuraContainer',nil,holder,'CustomAuraContainerTemplate'); c:SetAllPoints(); c:EnableMouse(false)
  c:AddAuraSlot('SCAVSPELLS_PROC_'..i,'HELPFUL',{sortMethod=0,sortDirection=0,candidateFilters={includeSpellIDs={[d[2]]=true}},initializeFrame=function(display)
   display:SetSize(48,48); display:SetPoint('TOPLEFT',holder,'TOPLEFT'); display:EnableMouse(false)
   local icon,count,timer=regions(display); display:SetIcon(icon); display:SetDurationText(timer); if d[3] then display:SetApplicationCount(count) end
  end}); c:SetUnit('player'); c:SetEnabled(true); c:Show()
 end)
 if ok then native[i]=holder; status[i]='native initialized' else holder:Hide(); status[i]=tostring(err) end
end
local function show(i,icon,count,timer)
 local b=cards[i]; b.icon:SetTexture(icon or texture(defs[i][2])); b.count:SetText(count or ''); b.timer:SetText(timer or ''); b:Show()
end
local playSelectedSound
local function render()
 if not frame then return end
 local active=locked() or db.outside
 for i,d in ipairs(defs) do
  local b=cards[i]; b:Hide()
  if native[i] then native[i]:SetShown((active or i==1) and not preview and enabled(i)) end
  if not enabled(i) then
  elseif preview then show(i,nil,d[3] and tostring(d[3]) or '', (i==4 or i>=7) and 'Missing' or '12.0')
  elseif i>=7 then
   if not locked() and maintenance[i] then show(i,nil,'','Missing') end
  elseif active and i==4 and known then
   if locked() and (not untilTime or untilTime<=GetTime()) then show(i,nil,'','Missing') end
  elseif (active or i==1) and not native[i] and i~=4 then
   -- Only spell-specific supported queries; never enumerate restricted auras.
   local a=snapshots[i]
   if a and (not a.expiry or a.expiry>GetTime()) then show(i,a.icon,a.count,a.expiry and string.format('%.1f',math.max(0,a.expiry-GetTime())) or '') end
  end
 end
 for i=1,#defs do
  if not native[i] then
   local visible=not preview and cards[i]:IsShown()
   if visible and not previous[i] and db.sounds[i] then playSelectedSound(i) end
   previous[i]=visible
  end
 end
 frame.handle:SetShown(preview)
end
-- Native sound registration adapted from Arcanum (MIT, Alfonso).
local nativeSounds, soundStatus, registeredChoice = {}, {}, {}
local function soundChoice(i)
 local v=db.soundChoices[i]
 if v=='Bell' or v=='Ping' or v=='Double tone' or v=='Chime' then return v end
 return 'Default'
end
local function soundPath(i)
 local choice=soundChoice(i)
 local file=({Bell='Bell.wav',Ping='Ping.wav',['Double tone']='DoubleTone.wav',Chime='ProcChime.wav'})[choice] or 'ProcChime.wav'
 return 'Interface\\AddOns\\ScavSpells\\Media\\'..file
end
playSelectedSound=function(i)
 if soundChoice(i)=='Default' then PlaySound(8959) else PlaySoundFile(soundPath(i),'Master') end
end
local function soundSupported(i)
 if not native[i] then return true end
 return C_UnitAuras and type(C_UnitAuras.AddAuraSound)=='function' and type(C_UnitAuras.RemoveAuraSound)=='function' and true or false
end
local function syncNativeSounds()
 if locked() then return end
 for i,d in ipairs(defs) do
  if native[i] then
   local want=enabled(i) and db.sounds[i]==true and soundSupported(i)
   local old=nativeSounds[i]
   if old and (not want or registeredChoice[i]~=soundChoice(i)) then
    local ok,result=pcall(C_UnitAuras.RemoveAuraSound,old)
    if ok and read(result)~=false then nativeSounds[i]=nil; registeredChoice[i]=nil; soundStatus[i]='off' else soundStatus[i]='removal failed' end
   end
   old=nativeSounds[i]
   if want and not old then
    local trigger=Enum and Enum.UnitAuraSoundTrigger and Enum.UnitAuraSoundTrigger.Added or 0
    local ok,id=pcall(C_UnitAuras.AddAuraSound,trigger,{unitToken='player',spellID=d[2],soundFileName=soundPath(i),outputChannel='Master',throttleSeconds=1.5})
    id=ok and read(id) or nil
    if type(id)=='number' then nativeSounds[i]=id; registeredChoice[i]=soundChoice(i); soundStatus[i]='registered' else soundStatus[i]='registration failed' end
   elseif old then if want and registeredChoice[i]==soundChoice(i) then soundStatus[i]='registered' end
   else soundStatus[i]=soundSupported(i) and 'off' or 'API unavailable' end
  end
 end
end
local function layout()
 if locked() then return end
 local scale=db.size/48; local step=db.size+db.spacing
 local vertical=db.layout~='horizontal'; local card=db.layout=='cards'
 local n=0
 for i,d in ipairs(defs) do
  local b=cards[i]; local h=native[i]
  for _,v in ipairs(h and {b,h} or {b}) do
   v:SetScale(scale); v:ClearAllPoints()
   v:SetPoint('TOPLEFT',frame,'TOPLEFT',vertical and 0 or n*step/scale,vertical and -n*step/scale or 0)
  end
  if not b.label then b.label=b:CreateFontString(nil,'OVERLAY','GameFontNormal'); b.label:SetPoint('LEFT',b,'RIGHT',8,0); b.label:SetText(d[1]) end
  b.label:SetShown(card)
  if h then
   if not h.label then h.label=h:CreateFontString(nil,'OVERLAY','GameFontNormal'); h.label:SetPoint('LEFT',h,'RIGHT',8,0); h.label:SetText(d[1]) end
   -- Native visibility cannot be inspected; labels only in preview via fallback cards.
   h.label:Hide()
  end
  if enabled(i) then n=n+1 end
 end
 syncNativeSounds()
 frame:SetSize(vertical and (card and db.size+190 or db.size) or math.max(db.size,n*step-db.spacing),vertical and math.max(db.size,n*step-db.spacing) or db.size)
 render()
end
local function updateSnapshots()
 for i,d in ipairs(defs) do
  snapshots[i]=nil
  if i<7 and i~=4 and not native[i] and (locked() or db.outside or i==1) then
   local a,ok=lookup(d[4] or 'player',d[2]); status[i]=ok and 'lookup readable response' or 'lookup unavailable'
   if a then
    local id,name=read(a.spellId),read(a.name); local info=C_Spell.GetSpellInfo(d[2]); local matches=id==d[2] or (name and info and name==info.name)
    if matches and (d[4]~='target' or read(a.sourceUnit)=='player') then
     local n,t=read(a.applications),read(a.expirationTime)
     snapshots[i]={icon=read(a.icon),count=type(n)=='number' and n>1 and tostring(n) or '',expiry=type(t)=='number' and t>0 and t or nil}
    end
   end
  end
 end
end
local function savePosition() frame:StopMovingOrSizing(); local p,_,r,x,y=frame:GetPoint(); db.point,db.relative,db.x,db.y=p,r,x,y end
local function learn()
 if locked() then return end
 known=false
 for id in pairs(ranks) do
  local fn=C_SpellBook and C_SpellBook.IsSpellKnown or IsSpellKnown or IsPlayerSpell
  if fn then local ok,v=pcall(fn,id); if ok and read(v)==true then known=true end end
 end
 -- Spellbook metadata is the validated Forever discovery path.
 if not known then for i=1,C_SpellBook.GetNumSpellBookSkillLines() do
  local line=C_SpellBook.GetSpellBookSkillLineInfo(i)
  if line then for j=1,line.numSpellBookItems do local a=C_SpellBook.GetSpellBookItemInfo(line.itemIndexOffset+j,Enum.SpellBookSpellBank.Player); if a and ranks[a.spellID] then known=true end end end
 end end
end
local e=CreateFrame('Frame')
for _,v in ipairs({'PLAYER_LOGIN','PLAYER_REGEN_DISABLED','PLAYER_REGEN_ENABLED','UNIT_AURA','UNIT_SPELLCAST_SUCCEEDED','SPELLS_CHANGED'}) do e:RegisterEvent(v) end
e:SetScript('OnEvent',function(_,event,unit,castGUID,spellID)
 if event=='PLAYER_LOGIN' then
  if select(2,UnitClass('player'))~='MAGE' then return end
  ScavSpellsDB=ScavSpellsDB or {}; ScavSpellsDB.alerts=ScavSpellsDB.alerts or {}; db=ScavSpellsDB.alerts; db.mode=nil; if not db.persistentProcsMigrated then db.outside=true; db.persistentProcsMigrated=true end; if db.outside==nil then db.outside=true end; db.enabled=db.enabled or {}; db.sounds=db.sounds or {}; db.soundChoices=db.soundChoices or {}; db.size=db.size or 48; db.spacing=db.spacing or 4; db.layout=db.layout or "horizontal"
  frame=CreateFrame('Frame',nil,UIParent); frame:SetSize(412,48); frame:SetPoint(db.point or 'CENTER',UIParent,db.relative or 'CENTER',db.x or 0,db.y or 100); frame:SetMovable(true); frame:SetClampedToScreen(true)
  frame.handle=CreateFrame('Button',nil,frame,'UIPanelButtonTemplate'); frame.handle:SetSize(180,24); frame.handle:SetPoint('BOTTOM',frame,'TOP',0,5); frame.handle:SetText('Drag ScavSpells alerts'); frame.handle:RegisterForDrag('LeftButton'); frame.handle:SetScript('OnDragStart',function() if preview and not locked() then frame:StartMoving() end end); frame.handle:SetScript('OnDragStop',savePosition)
  if C_AddOns and C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn,'Blizzard_AuraContainer') end
  for i,d in ipairs(defs) do
   if i==1 or i==2 or i==3 or i==5 then makeNative(i,d) end
   local b=CreateFrame('Frame',nil,frame); b:SetSize(48,48); b:SetPoint('LEFT',frame,'LEFT',(i-1)*52,0); b.icon,b.count,b.timer=regions(b); cards[i]=b; b:Hide()
  end
  layout(); learn(); barrierSync()
  local elapsed=0; frame:SetScript('OnUpdate',function(_,dt) elapsed=elapsed+dt; if elapsed>=.2 then elapsed=0; if preview and moveDeadline and not locked() then local left=math.ceil(moveDeadline-GetTime()); if left<=0 then savePosition(); preview=false; moveDeadline=nil else frame.handle:SetText('Drag alerts ('..left..'s)') end end; render() end end)
  ScavSpellsAlertSettings={defs=defs,db=db,apply=layout,native=native,soundSupported=soundSupported,soundChoice=soundChoice,previewSound=function(i) if native[i] then PlaySoundFile(soundPath(i),'Master') else playSelectedSound(i) end end}
  SLASH_SCAVSPELLSALERTS1='/ssalerts'; SlashCmdList.SCAVSPELLSALERTS=function(arg)
   if arg=='debug' then for i,d in ipairs(defs) do print(d[1],status[i] or (i>=7 and 'out-of-combat maintenance' or i==4 and 'cast timer' or 'spell-specific lookup')) end; for i,d in ipairs(defs) do if native[i] then print(d[1]..' sound:',soundStatus[i] or 'off') end end; print('Ice Barrier known:',known,'mode: missing only','cached expiry:',untilTime); return end
   if locked() then return end
   if arg=='reset' then if preview then savePosition() end; preview=false; moveDeadline=nil; frame:ClearAllPoints(); frame:SetPoint('CENTER',UIParent,'CENTER',0,100); savePosition()
   elseif arg=='outside' then db.outside=not db.outside; print('ScavSpells outside:',db.outside)
   elseif arg=='missing' or arg=='active' then print('ScavSpells Ice Barrier: missing only')
   else if preview then savePosition(); preview=false; moveDeadline=nil else preview=true; moveDeadline=GetTime()+30; frame.handle:SetText('Drag alerts (30s)') end end; updateSnapshots(); render()
  end
 elseif not frame then return
 elseif event=='PLAYER_REGEN_DISABLED' then combat=true; if preview then savePosition() end; preview=false; moveDeadline=nil
 elseif event=='PLAYER_REGEN_ENABLED' then combat=false; learn(); barrierSync(); syncNativeSounds()
 elseif event=='SPELLS_CHANGED' then learn(); barrierSync()
 elseif event=='UNIT_SPELLCAST_SUCCEEDED' and read(unit)=='player' then local id=read(spellID); if id and ranks[id] then known=true; untilTime=GetTime()+60 end
 elseif event=='UNIT_AURA' and read(unit)=='player' then barrierSync() end
 maintenanceSync(); updateSnapshots(); render()
end)
