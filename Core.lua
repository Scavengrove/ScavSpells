local events = CreateFrame('Frame')
local bar, db
local buttons = {}
local active
local replenish, options, updateStock, known
local gemButton
local gemPriority={8008,8007,5513,5514}
local waterItems={ [5504]=5350,[5505]=2288,[5506]=2136,[6127]=3772,[10138]=8077,[10139]=8078,[10140]=8079,[37420]=22018,[27090]=22018 }
local foodItems={ [587]=5349,[597]=1113,[990]=1114,[6129]=1487,[10144]=8075,[10145]=8076,[28612]=22895,[33717]=22019 }
local gemItems={ [759]=5514,[3552]=5513,[10053]=8007,[10054]=8008 }
local gemOrder={ [759]=1,[3552]=2,[10053]=3,[10054]=4 }
local size, gap = 36, 3
local groups = {
 {name='Conjure Water', ranked=true}, {name='Conjure Food', ranked=true},
 {name='Teleport', cities={'Orgrimmar','Undercity','Thunder Bluff'}},
 {name='Portal', cities={'Orgrimmar','Undercity','Thunder Bluff'}},
}
local portalAnnouncements = {}
local function announcePortal(unit, spellID)
 if unit~='player' or not known or InCombatLockdown() then return end
 local city
 for i, destination in ipairs(groups[4].cities) do
  local spell=known[4][i]
  if spell and spell.id==spellID then city=destination; break end
 end
 if not city then return end
 local channel=IsInRaid() and 'RAID' or (IsInGroup() and 'PARTY' or nil)
 if not channel then return end
 local now=GetTime()
 if portalAnnouncements[city] and now-portalAnnouncements[city]<10 then return end
 local ok=pcall(SendChatMessage,'Opening a portal to '..city,channel)
 if ok then portalAnnouncements[city]=now end
end
local function locked() return InCombatLockdown() end
local function msg(s) print('|cff80cfffScavSpells:|r '..s) end
local function discover()
 local out = {{},{},{},{},{} }
 local bank = Enum.SpellBookSpellBank.Player
 for i=1,C_SpellBook.GetNumSpellBookSkillLines() do
  local line=C_SpellBook.GetSpellBookSkillLineInfo(i)
  if line then
   for slot=line.itemIndexOffset+1,line.itemIndexOffset+line.numSpellBookItems do
    local info=C_SpellBook.GetSpellBookItemInfo(slot,bank)
    if info and info.spellID and not info.isPassive and not info.isOffSpec and info.itemType==Enum.SpellBookItemType.Spell then
     local name=info.name or C_Spell.GetSpellName(info.spellID)
     local sub=info.subName or ''
     if name then
      if gemItems[info.spellID] then
       out[5][#out[5]+1]={id=info.spellID,name=name,sub=sub,icon=info.iconID,rank=gemOrder[info.spellID] or tonumber(sub:match("%d+")) or 0}
      end
      for j,g in ipairs(groups) do
       if g.ranked and name==g.name then
        local rank=tonumber(sub:match('%d+')) or 0
        out[j][#out[j]+1]={id=info.spellID,rank=rank,name=name,sub=sub,icon=info.iconID}
       elseif g.cities then
        for k,city in ipairs(g.cities) do
         if name==g.name..': '..city or (name==g.name and sub==city) then
          out[j][k]={id=info.spellID,name=g.name..': '..city,sub=sub,icon=info.iconID}
         end
        end
       end
      end
     end
    end
   end
  end
 end
 for j=1,2 do
  local seen, unique={},{}
  for _,s in ipairs(out[j]) do if not seen[s.id] then seen[s.id]=true; unique[#unique+1]=s end end
  table.sort(unique,function(a,b) return a.rank>b.rank end)
  out[j]=unique
 end
 table.sort(out[5],function(a,b) return a.rank>b.rank end)
 return out
end
local function close()
 if locked() then return end
 if active then for _,b in ipairs(active.fly) do b:Hide() end end
 active=nil
end
local function open(b)
 if locked() or db.unlocked then return end
 if active~=b then close(); active=b end
 for _,f in ipairs(b.fly) do if f.spell then f:Show() end end
end
local function tooltip(b)
 GameTooltip:SetOwner(b,'ANCHOR_RIGHT')
 if b.spell then GameTooltip:SetSpellByID(b.spell.id) else GameTooltip:SetText(b.label or 'Not learned') end
 GameTooltip:Show()
end
local function make(parent,label)
 local b=CreateFrame('Button',nil,parent,'SecureActionButtonTemplate')
 b:SetSize(size,size); b:RegisterForClicks('AnyUp','AnyDown')
 b.label=label
 b.icon=b:CreateTexture(nil,'ARTWORK'); b.icon:SetAllPoints(); b.icon:SetTexture(134400)
 b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square','ADD')
 b:SetScript('OnEnter',function(self) tooltip(self); if self.fly then open(self) end end)
 b:SetScript('OnLeave',function() GameTooltip:Hide() end)
 return b
end
local function assign(b,s)
 b.spell=s
 b:SetAttribute('type',s and 'spell' or nil)
 b:SetAttribute('spell',s and s.id or nil)
 b.icon:SetTexture(s and (s.icon or C_Spell.GetSpellTexture(s.id)) or 134400)
 b.icon:SetDesaturated(not s)
end
local function refresh()
 if locked() then return end
 close()
 local spells=discover(); known=spells
 local up=(bar:GetCenter() and select(2,bar:GetCenter()) or 0)<UIParent:GetHeight()/2
 for j,b in ipairs(buttons) do
  assign(b,spells[j][1])
  local n=0
  local limit=groups[j].ranked and #spells[j] or 3
  for k=2,limit do
   local s=spells[j][k]
   if s then
    n=n+1
    local f=b.fly[n] or make(b,groups[j].name); b.fly[n]=f
    f:SetFrameLevel(b:GetFrameLevel()+10); f:ClearAllPoints(); f:SetPoint(up and 'BOTTOM' or 'TOP',b,up and 'TOP' or 'BOTTOM',0,(up and 1 or -1)*(gap+(n-1)*(size+gap)))
    assign(f,s); f:Hide()
   end
  end
  for k=n+1,#b.fly do assign(b.fly[k],nil); b.fly[k]:Hide() end
 end
 if updateStock then updateStock() end
end
local function save()
 local p,_,rp,x,y=bar:GetPoint(); db.point=p; db.relativePoint=rp; db.x=x; db.y=y
end
local function count(id)
 local total=0
 for bag=0,4 do
  for slot=1,C_Container.GetContainerNumSlots(bag) do
   local item=C_Container.GetContainerItemInfo(bag,slot)
   if item and item.itemID==id then total=total+(item.stackCount or 1) end
  end
 end
 return total
end
-- The macro tries strongest first; the shared mana gem cooldown prevents further use.
local gemMacroName='ScavSpellsGems'
local gemMacroBody='/use item:8008\n/use item:8007\n/use item:5513\n/use item:5514'
local function updateGems()
 if not gemButton then return end
 local total, strongest=0,nil
 for _,id in ipairs(gemPriority) do
  local n=count(id); total=total+n
  if n>0 and not strongest then strongest=id end
 end
 gemButton.counter:SetText(tostring(total))
 -- Texture-only updates are safe during combat; never change secure attributes here.
 local displayItem=strongest
 if locked() and gemButton.fallback then displayItem=gemButton.assignedGem end
 local itemTexture=displayItem and ((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(displayItem)) or (GetItemIcon and GetItemIcon(displayItem)))
 gemButton.icon:SetTexture(itemTexture or 134128)
 gemButton.icon:SetDesaturated(total==0 or not displayItem)
 if locked() then return end
 local index=GetMacroIndexByName(gemMacroName)
 if index==0 and CreateMacro then
  local ok,result=pcall(CreateMacro,gemMacroName,134400,gemMacroBody,true)
  if ok then index=result or 0 end
 end
 local body=index and index>0 and GetMacroBody(index)
 -- Migrate only the exact macro generated by v0.5.6, never a customized macro.
 local oldBody='/use item:33312\n/use item:22044\n'..gemMacroBody
 if body==oldBody and EditMacro then
  local ok=pcall(EditMacro,index,gemMacroName,nil,gemMacroBody)
  if ok then body=GetMacroBody(index) end
 end
 if body==gemMacroBody then
  gemButton:SetAttribute('type','macro'); gemButton:SetAttribute('macro',gemMacroName)
  gemButton.fallback=false; gemButton.assignedGem=nil
 else
  gemButton:SetAttribute('type',strongest and 'item' or nil)
  gemButton:SetAttribute('item',strongest and ('item:'..strongest) or nil)
  gemButton.fallback=true; gemButton.assignedGem=strongest
 end
end
updateStock=function()
 updateGems()
 if not replenish or not known or locked() then return end
 local spell, text, detail
 for _,g in ipairs(known[5]) do
  local id=gemItems[g.id]
  if not id then text='Unknown Gem'; detail=g.name..' ID '..g.id; break end
  if count(id)==0 then spell=g; text='Missing Gem'; detail=g.name; break end
 end
 if not text then
  for i,map in ipairs({waterItems,foodItems}) do
   local s=known[i][1]; local threshold=i==1 and db.water or db.food
   local label=i==1 and 'Water' or 'Food'
   if s and threshold>0 then
    local id=map[s.id]
    if not id then text='Unknown '..label; detail=s.name..' ID '..s.id; break end
    local n=count(id)
    if n<threshold then spell=s; text='Missing '..label; detail=n..' / '..threshold; break end
   end
  end
 end
 replenish:SetAttribute('type',spell and 'spell' or nil)
 replenish:SetAttribute('spell',spell and spell.id or nil)
 replenish:SetText(text or '')
 local visibility=text and '[combat] hide; show' or 'hide'
 if replenish.visibilityRule~=visibility then
  RegisterStateDriver(replenish,'visibility',visibility)
  replenish.visibilityRule=visibility
 end
 if text then replenish:Show() else replenish:Hide() end
 replenish.detail=detail or 'All tracked consumables stocked.'
 replenish.spell=spell
end
local function createOptions()
 options=CreateFrame('Frame','ScavSpellsOptions',UIParent,'BackdropTemplate')
 options:SetSize(540,390); options:SetPoint('CENTER'); options:SetFrameStrata('DIALOG'); options:EnableMouse(true)
 options:SetMovable(true); options:SetClampedToScreen(true)
 options:RegisterForDrag('LeftButton'); options:SetScript('OnDragStart',function(self) self:StartMoving() end); options:SetScript('OnDragStop',function(self) self:StopMovingOrSizing() end); options:SetScript('OnHide',function(self) self:StopMovingOrSizing() end)
 options:SetBackdrop({bgFile='Interface\\DialogFrame\\UI-DialogBox-Background',edgeFile='Interface\\DialogFrame\\UI-DialogBox-Border',edgeSize=24,insets={left=5,right=5,top=5,bottom=5}})
 local title=options:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); title:SetPoint('TOP',0,-18); title:SetText('ScavSpells')
 local pages,tabs={},{}
 local popup
 local function selectPage(i)
  if popup then popup:Hide() end
  for j,p in ipairs(pages) do p:SetShown(i==j); tabs[j]:SetEnabled(i~=j) end
 end
 for i,name in ipairs({'Preparation','Alerts','Appearance'}) do
  local idx=i; local p=CreateFrame('Frame',nil,options); p:SetPoint('TOPLEFT',0,-78); p:SetPoint('BOTTOMRIGHT',0,55); pages[i]=p
  local b=CreateFrame('Button',nil,options,'UIPanelButtonTemplate'); b:SetSize(155,25); b:SetPoint('TOPLEFT',20+(i-1)*165,-43); b:SetText(name); b:SetScript('OnClick',function() selectPage(idx) end); tabs[i]=b
 end
 local parent=pages[1]
 local function field(label,key,y)
  local t=parent:CreateFontString(nil,'OVERLAY','GameFontNormal'); t:SetPoint('TOPLEFT',20,y); t:SetText(label)
  local e=CreateFrame('EditBox',nil,parent,'InputBoxTemplate'); e:SetSize(65,24); e:SetPoint('TOPRIGHT',-25,y+5); e:SetAutoFocus(false); e:SetNumeric(true); e:SetNumber(db[key]); e:SetScript('OnEnterPressed',function(self) self:ClearFocus() end)
  return e
 end
 local w=field('Minimum water','water',-20); local f=field('Minimum food','food',-55)
 local controls={}
 local function button(text,x,y,fn)
  local b=CreateFrame('Button',nil,parent,'UIPanelButtonTemplate'); b:SetSize(130,24); b:SetPoint('TOPLEFT',x,y); b:SetText(text); b:SetScript('OnClick',function() if not locked() then fn() end end); return b
 end
 local function refreshControls(resetNumeric)
  local a=ScavSpellsAlertSettings; if not a then return end
  for i,c in ipairs(controls) do c.enable:SetChecked(a.db.enabled[i]~=false); c.sound:SetChecked(a.soundSupported(i) and a.db.sounds[i]==true); c.sound:SetEnabled(a.soundSupported(i)); c.choice:SetText(a.soundChoice(i).." v"); c.choice:SetEnabled(a.soundSupported(i)) end
  if resetNumeric then options.sizeField:SetNumber(a.db.size); options.spacingField:SetNumber(a.db.spacing) end; options.layoutButton:SetText(a.db.layout)
 end
 parent=pages[2]
 local heading=parent:CreateFontString(nil,'OVERLAY','GameFontNormal'); heading:SetPoint('TOPLEFT',20,-8); heading:SetText('Alert                         Enabled   Sound       Sound selection')
 for i,name in ipairs({'Fingers of Frost','Clearcasting','Missile Barrage','Missing Ice Barrier','Heating Up','Arcane Blast','Missing Armor','Missing Intellect'}) do
  local idx=i; local y=-35-(i-1)*27
  local t=parent:CreateFontString(nil,'OVERLAY','GameFontHighlight'); t:SetPoint('TOPLEFT',20,y); t:SetText(name)
  local c={}; controls[i]=c
  for _,key in ipairs({'enable','sound'}) do
   local kind=key; local b=CreateFrame('CheckButton',nil,parent,'UICheckButtonTemplate'); b:SetSize(24,24); b:SetPoint('TOPLEFT',kind=='enable' and 190 or 255,y+5); c[kind]=b
   if kind=='sound' then b:SetScript('OnEnter',function(self) local a=ScavSpellsAlertSettings; if a and a.native[idx] then GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); GameTooltip:SetText(a.soundSupported(idx) and 'Native gain sound (may also play outside combat)' or 'Native sound API unavailable'); GameTooltip:Show() end end); b:SetScript('OnLeave',function() GameTooltip:Hide() end) end
   b:SetScript('OnClick',function(self) local a=ScavSpellsAlertSettings; if not a or locked() then refreshControls(); return end; if kind=='enable' then a.db.enabled[idx]=self:GetChecked() and true or false else a.db.sounds[idx]=self:GetChecked() and true or false end; a.apply() end)
  end
  local choice=CreateFrame('Button',nil,parent,'UIPanelButtonTemplate'); choice:SetSize(155,24); choice:SetPoint('TOPLEFT',310,y+5); c.choice=choice
  choice:SetScript('OnClick',function(self)
   if locked() then return end
   if popup then popup:Hide() end
   if self.menu then popup=self.menu; popup:Show(); return end
   popup=CreateFrame('Frame',nil,options,'BackdropTemplate'); popup:SetFrameStrata('FULLSCREEN_DIALOG'); popup:SetSize(155,130); popup:SetPoint('TOPLEFT',self,'BOTTOMLEFT'); self.menu=popup; popup:SetClampedToScreen(true); popup:SetBackdrop({bgFile='Interface\\DialogFrame\\UI-DialogBox-Background',edgeFile='Interface\\DialogFrame\\UI-DialogBox-Border',edgeSize=12})
   for j,name in ipairs({'Default','Chime','Bell','Ping','Double tone'}) do
    local value=name; local item=CreateFrame('Button',nil,popup,'UIPanelButtonTemplate'); item:SetSize(145,23); item:SetPoint('TOP',0,-5-(j-1)*24); item:SetText(value); item:SetScript('OnClick',function() popup:Hide(); local a=ScavSpellsAlertSettings; if locked() or not a then return end; a.db.soundChoices[idx]=value; a.apply(); refreshControls(); a.previewSound(idx) end)
   end
  end)
 end
 parent=pages[3]
 db.alerts=db.alerts or {}; db.alerts.size=db.alerts.size or 48; db.alerts.spacing=db.alerts.spacing or 4
 local function number(label,y,initial)
  local t=parent:CreateFontString(nil,'OVERLAY','GameFontNormal'); t:SetPoint('TOPLEFT',20,y); t:SetText(label)
  local e=CreateFrame('EditBox',nil,parent,'InputBoxTemplate'); e:SetSize(65,24); e:SetPoint('TOPLEFT',245,y+5); e:SetAutoFocus(false); e:SetNumeric(true); e:SetNumber(initial); return e
 end
 options.sizeField=number('Alert size (24–80)',-20,db.alerts.size); options.spacingField=number('Spacing (0–20)',-55,db.alerts.spacing)
 options.layoutButton=button('horizontal',20,-95,function() local a=ScavSpellsAlertSettings; if not a then return end; a.db.layout=({horizontal='vertical',vertical='cards',cards='horizontal'})[a.db.layout] or 'horizontal'; a.apply(); refreshControls() end)
 button('Move alerts',160,-95,function() options:Hide(); SlashCmdList.SCAVSPELLSALERTS('') end)
 button('Reset alerts',300,-95,function() SlashCmdList.SCAVSPELLSALERTS('reset') end)
 button('Restore defaults',20,-130,function() local a=ScavSpellsAlertSettings; if not a then return end; db.water=40; db.food=20; w:SetNumber(40); f:SetNumber(20); a.db.enabled={}; a.db.sounds={}; a.db.soundChoices={}; a.db.size=48; a.db.spacing=4; a.db.layout='horizontal'; a.db.outside=false; a.apply(); refreshControls(true); updateStock() end)
 button('Move utility',160,-130,function() options:Hide(); SlashCmdList.SCAVSPELLS('move') end)
 button('Reset utility',300,-130,function() SlashCmdList.SCAVSPELLS('reset') end)
 local apply=CreateFrame('Button',nil,options,'UIPanelButtonTemplate'); apply:SetSize(110,25); apply:SetPoint('BOTTOMLEFT',20,20); apply:SetText('Apply'); apply:SetScript('OnClick',function() if locked() then return end; local a=ScavSpellsAlertSettings; if a then a.db.size=math.max(24,math.min(80,options.sizeField:GetNumber())); a.db.spacing=math.max(0,math.min(20,options.spacingField:GetNumber())); a.apply() end; db.water=math.max(0,math.floor(w:GetNumber())); db.food=math.max(0,math.floor(f:GetNumber())); updateStock(); options:Hide() end)
 local cancel=CreateFrame('Button',nil,options,'UIPanelButtonTemplate'); cancel:SetSize(110,25); cancel:SetPoint('BOTTOMRIGHT',-20,20); cancel:SetText('Close'); cancel:SetScript('OnClick',function() options:Hide() end)
 options:HookScript('OnHide',function() if popup then popup:Hide() end end); selectPage(1)
 options:SetScript('OnShow',function() w:SetNumber(db.water); f:SetNumber(db.food); refreshControls(true) end); options:Hide()
end
local function init()
 if select(2,UnitClass('player'))~='MAGE' then return end
 ScavSpellsDB=ScavSpellsDB or {}; db=ScavSpellsDB; db.unlocked=false; db.water=db.water or 40; db.food=db.food or 20
 bar=CreateFrame('Frame',nil,UIParent); bar:SetSize(4*size+3*gap,size+54+size*1.5+gap)
 bar:SetPoint(db.point or 'CENTER',UIParent,db.relativePoint or 'CENTER',db.x or 0,db.y or -150)
 bar:SetMovable(true); bar:SetClampedToScreen(true)
 for i,g in ipairs(groups) do
  local b=make(bar,g.name); b.fly={}; b:SetPoint('TOPLEFT',(i-1)*(size+gap),-22); buttons[i]=b
 end
 gemButton=CreateFrame('Button',nil,bar,'SecureActionButtonTemplate')
 gemButton:SetSize(size*1.5,size*1.5); gemButton:SetPoint('TOP',bar,'TOP',0,-22-size-gap)
 gemButton:RegisterForClicks('AnyUp','AnyDown')
 gemButton.icon=gemButton:CreateTexture(nil,'ARTWORK'); gemButton.icon:SetAllPoints(); gemButton.icon:SetTexture(134128)
 gemButton:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square','ADD')
 gemButton.counter=gemButton:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); gemButton.counter:SetAllPoints(gemButton); gemButton.counter:SetJustifyH('CENTER'); gemButton.counter:SetJustifyV('MIDDLE'); gemButton.counter:SetText('0'); gemButton.counter:SetFont(STANDARD_TEXT_FONT,30,'THICKOUTLINE'); gemButton.counter:SetTextColor(1,1,1); gemButton.counter:SetShadowColor(0,0,0,1); gemButton.counter:SetShadowOffset(1,-1)
 gemButton:SetScript('OnEnter',function(self) GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); GameTooltip:SetText('Mana Gems'); GameTooltip:AddLine('Use strongest available gem first.'); if self.fallback then GameTooltip:AddLine('Macro unavailable: combat selection is fixed until combat ends.',1,0.5,0) end; GameTooltip:Show() end)
 gemButton:SetScript('OnLeave',function() GameTooltip:Hide() end)
 replenish=CreateFrame('Button',nil,bar,'SecureActionButtonTemplate,UIPanelButtonTemplate'); replenish:SetPoint('TOPLEFT',bar,'TOPLEFT',0,-size-25-size*1.5-gap); replenish:SetPoint('TOPRIGHT',bar,'TOPRIGHT',0,-size-25-size*1.5-gap); replenish:SetHeight(29); replenish:RegisterForClicks('AnyUp','AnyDown')
 replenish:SetScript('OnEnter',function(self) GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); if self.spell then GameTooltip:SetSpellByID(self.spell.id); GameTooltip:AddLine(self.detail) else GameTooltip:SetText(self.detail or '') end; GameTooltip:Show() end)
 replenish:SetScript('OnLeave',function() GameTooltip:Hide() end)
 RegisterStateDriver(replenish,'visibility','hide'); replenish.visibilityRule='hide'; replenish:Hide()
 createOptions()
 local handle=CreateFrame('Button',nil,bar); handle:SetPoint('TOPLEFT',bar,'TOPLEFT'); handle:SetPoint('TOPRIGHT',bar,'TOPRIGHT'); handle:SetHeight(19); handle:EnableMouse(true); handle:RegisterForDrag('LeftButton')
 local label=handle:CreateFontString(nil,'OVERLAY','GameFontNormalSmall'); label:SetAllPoints(); label:SetText('ScavSpells')
 local moveDeadline, moving
 local function lockMove()
  if locked() then return end
  if moving then bar:StopMovingOrSizing(); moving=false; save(); refresh() end
  db.unlocked=false; moveDeadline=nil; label:SetText('ScavSpells')
 end
 handle:SetScript('OnDragStart',function() if db.unlocked and not locked() then close(); bar:StartMoving(); moving=true end end)
 handle:SetScript('OnDragStop',function() if moving and not locked() then bar:StopMovingOrSizing(); moving=false; save(); refresh() end end)
 local elapsed=0
 bar:SetScript('OnUpdate',function(_,dt)
  if db.unlocked and moveDeadline and not locked() then local left=math.ceil(moveDeadline-GetTime()); if left<=0 then lockMove() else label:SetText('Drag to move ('..left..'s)') end end
  if not active or locked() then elapsed=0; return end
  local over=active:IsMouseOver()
  for _,f in ipairs(active.fly) do if f:IsShown() and f:IsMouseOver() then over=true end end
  if over then elapsed=0 else elapsed=elapsed+dt; if elapsed>0.25 then close(); elapsed=0 end end
 end)
 SLASH_SCAVSPELLS1='/ss'; SlashCmdList.SCAVSPELLS=function(arg)
  if locked() then msg('Settings unavailable in combat.'); return end
  if arg=='reset' then lockMove(); bar:ClearAllPoints(); bar:SetPoint('CENTER',UIParent,'CENTER',0,-150); save(); refresh(); return end
  if arg=='refresh' then refresh(); msg('Spell assignments refreshed.'); return end
  if arg=='debug' then local s=discover(); msg('Spell discovery results:'); for j,g in ipairs(groups) do msg(g.name..':'); for k=1,(g.ranked and #s[j] or 3) do local v=s[j][k]; if v then msg(v.name..' '..v.sub..' ID '..v.id) end end end; for _,v in ipairs(s[5]) do msg(v.name..' ID '..v.id..' item '..tostring(gemItems[v.id])) end; return end
  if arg~='move' then if options:IsShown() then options:Hide() else options:Show() end; return end
  if db.unlocked then lockMove(); msg('Locked.') else db.unlocked=true; moveDeadline=GetTime()+30; close(); label:SetText('Drag to move (30s)'); msg('Unlocked for 30 seconds.') end
 end
 refresh()
end
events:RegisterEvent('BAG_UPDATE_DELAYED'); events:RegisterEvent('PLAYER_LOGIN'); events:RegisterEvent('SPELLS_CHANGED'); events:RegisterEvent('PLAYER_REGEN_ENABLED')
events:RegisterEvent('UNIT_SPELLCAST_START')
events:SetScript('OnEvent',function(_,event,...)
 if event=='UNIT_SPELLCAST_START' then local unit,_,spellID=...; announcePortal(unit,spellID); return end
 if event=='PLAYER_LOGIN' then init() elseif bar then if event=='BAG_UPDATE_DELAYED' then updateStock() else refresh() end end
end)
