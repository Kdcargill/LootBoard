"""Runs the real addon code in Lua 5.1 against a pretend game. Run: python -I tests/test_lootboard.py"""
import pathlib
from lupa.lua51 import LuaRuntime

SRC = pathlib.Path(__file__).parent.parent

GAME = r"""
clock, chat, timers, frames, history, loaded = 100, {}, {}, {}, {}, {}
function print(t) chat[#chat+1] = t end
function GetTime() return clock end
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
C_Timer = { After=function(d,f) timers[#timers+1]={at=clock+d,f=f} end }
-- pretend frames: remember what matters, and fail on any method not listed here
local M = {}
local function noop() end
for _, n in ipairs{"SetFrameStrata","SetMovable","SetClampedToScreen","SetDontSavePosition","StopMovingOrSizing",
  "EnableMouse","EnableMouseWheel","RegisterForDrag","SetAllPoints","SetJustifyH","SetShadowColor",
  "SetShadowOffset","SetWordWrap","SetStatusBarTexture","SetMinMaxValues","SetFrameLevel","RegisterForClicks",
  "SetHighlightTexture","SetVertexColor","SetOrientation","SetValueStep","SetObeyStepOnDrag","SetClipsChildren"} do M[n]=noop end
function M:StartMoving() self.moving=true end
function M:SetScript(e,f) self.scripts[e]=f end
function M:GetScript(e) return self.scripts[e] end
function M:RegisterEvent(e) self.events[e]=true end
function M:Show() self.shown=true end
function M:Hide() local was=self.shown self.shown=false if was and self.scripts.OnHide then self.scripts.OnHide(self) end end
function M:SetShown(v) assert(type(v)=="boolean","SetShown needs a boolean") self.shown=v end
function M:IsShown() return self.shown end
function M:IsMouseOver() return self.over or false end
function M:GetParent() return self.parent end
function M:SetPoint(...) self.points[#self.points+1]={...} end
function M:ClearAllPoints() self.points={} end
function M:SetSize(w,h) self.w,self.h=w,h end
function M:SetWidth(w) self.w=w end
function M:SetHeight(h) self.h=h end
function M:SetStatusBarColor(r,g,b) self.fill={r,g,b} end
function M:GetHeight() return self.h end
function M:SetScale(s) self.scale=s end
function M:SetAlpha(a) self.alpha=a end
function M:GetLeft() return 500 end
function M:GetTop() return 600 end
function M:GetBottom() return 300 end
function M:GetStringHeight() return 11 end
function M:GetStringWidth() return #(self.text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")*6 end
function M:GetText() return self.text end
function M:SetFont(p) self.font=p end
function M:GetFont() return self.font end
function M:SetText(t) self.text=t end
function M:SetTextColor(r,g,b) self.color={r,g,b} end
function M:SetColorTexture(r,g,b,a) self.bgcolor={r,g,b,a} end
function M:SetValue(v) local old=self.value self.value=v if old~=v and self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end end
function M:SetScrollChild(c) self.child=c end
function M:SetVerticalScroll(v) self.scroll=v end
function M:GetWidth() return self.w end
function M:GetFrameLevel() return 1 end
function M:GetEffectiveScale() return 1 end
function M:GetCenter() return 100,100 end
function M:SetThumbTexture() self.thumb=self:CreateTexture(nil,"OVERLAY") self.thumb.isThumb=true end
function M:GetThumbTexture() return self.thumb end
function M:SetTexture(t) self.tex=t end
function M:SetAtlas(t) self.tex=t end
function M:SetTexCoord() end
function M:SetBlendMode(m) self.blend=m end
local function New(parent) return setmetatable({scripts={},events={},points={},shown=true,parent=parent},{__index=M}) end
function M:CreateTexture() return New(self) end
function M:CreateFontString() return New(self) end
function CreateFrame(kind,name,parent) local f=New(parent) frames[#frames+1]=f if name then _G[name]=f end return f end
UIParent = New() UIParent.h=1400
Minimap = New() Minimap.w=140
function GetCursorPosition() return 100,200 end
place={false,"none"} function IsInInstance() return place[1],place[2] end
sounds={} function PlaySound(id) assert(id) sounds[#sounds+1]=id end
SOUNDKIT={UI_EPICLOOT_TOAST=31578,UI_BONUS_LOOT_ROLL_END=31581}
STANDARD_TEXT_FONT="font"
GameTooltip = { SetText=function(s,t) s.title=t end, AddLine=function(s,l) s.lines[#s.lines+1]=l end, SetOwner=function(s,o) s.owner=o s.lines={} s.title=nil s.link=nil end, SetHyperlink=function(s,l) s.link=l end, Show=noop,
  Hide=function(s) s.owner=nil end, IsOwned=function(s,o) return s.owner==o end }
function IsModifiedClick() return false end
function Ambiguate(n) return (n:gsub("%-.*","")) end
SlashCmdList={} UISpecialFrames={}
RAID_CLASS_COLORS={WARRIOR={r=.78,g=.61,b=.43},PRIEST={r=1,g=1,b=1},MAGE={r=.25,g=.78,b=.92},ROGUE={r=1,g=.96,b=.41},DRUID={r=1,g=.49,b=.04}}
ITEM_QUALITY_COLORS={} for i=0,7 do ITEM_QUALITY_COLORS[i]={r=1,g=1,b=1} end
C_Texture={GetAtlasInfo=function() return {} end}
function UnitName() return "Rowan" end
function UnitClass() return "Rogue","ROGUE" end
items={[1]={"Junk",1},[2]={"Green",2},[3]={"Blue",3},[4]={"Epic",4},[2140]={"Knife",2},[12940]={"Charge",3},[12640]={"Helm",4},[864]={"T864",2},[1893]={"T1893",2},[1566]={"T1566",2},[7961]={"T7961",3},[6975]={"T6975",3},[7960]={"T7960",3},[8345]={"T8345",3},[14152]={"T14152",4},[14146]={"T14146",4},[19019]={"T19019",5},[17182]={"T17182",5}}
late={}
C_Item={GetItemInfo=function(l) local id=tonumber(l:match("item:(%d+)")) local it=items[id]
  if it and not late[id] then return it[1],l,it[2],60,60,"","",1,"",999 end end}
Item={CreateFromItemLink=function(_,l) return {IsItemEmpty=function() return false end,
  ContinueOnItemLoad=function(_,f) loaded[#loaded+1]=f end} end}
SECRET={}
-- the game's own roll popups and roll ids
popups, active, route, rolled = {}, {}, true, {}
confirmRoute, confirmed, OKAY, CANCEL, LOOT_NO_DROP = true, {}, "Okay", "Cancel", "Looting %s will bind it to you."
GameEvent={UnregisterInternalEvent=function(e) assert(e=="START_LOOT_ROLL" or e=="CONFIRM_LOOT_ROLL") if e=="START_LOOT_ROLL" then route=false else confirmRoute=false end end}
function ConfirmLootRoll(id,kind) confirmed[#confirmed+1]=id..":"..kind stop(id) end
gameAsked={} function ConfirmLootRollDialog_Show(id,kind) gameAsked[#gameAsked+1]=id..":"..kind end
function GroupLootContainer_AddRoll(id) popups[#popups+1]=id end
function geterrorhandler() return function(e) lastError=e end end
LOOT_ROLL_INELIGIBLE_REASON1="Your class may not roll need on this item."
function GetLootRollItemInfo(id) local a=active[id] if not a then return end
  return 99,items[a.item][1],1,items[a.item][2],a.bop,not a.noNeed,true,false,a.noNeed and 1 or 0,0,0,0,false end
function GetLootRollItemLink(id) return link(active[id].item) end
function GetLootRollTimeLeft(id) return (active[id].ends-clock)*1000 end
function GetActiveLootRollIDs() local t={} for id in pairs(active) do t[#t+1]=id end return t end
function RollOnLoot(id,kind) rolled[#rolled+1]=id..":"..kind if active[id].bop and kind>0 then fire("CONFIRM_LOOT_ROLL",id,kind,"") return end stop(id) end
function stop(id) active[id]=nil fire("CANCEL_LOOT_ROLL",id) end
function start(id,item,o) o=o or {} o.item=item o.ends=clock+(o.length or 60) active[id]=o
  if route then GroupLootContainer_AddRoll(id) end fire("START_LOOT_ROLL",id,(o.length or 60)*1000) end
function press(c,kind) for _,b in ipairs(c.buttons) do if b.kind==kind then b.scripts.OnClick(b) return true end end end
function issecretvalue(v) return v==SECRET end
C_LootHistory={ GetLootHistoryTime=function() return clock*unit end,
  GetAllEncounterInfos=function() local t={} for id in pairs(history) do t[#t+1]={encounterID=id} end return t end,
  GetSortedDropsForEncounter=function(id) return history[id] end }
unit=1
function advance(s) local stop=clock+s
  while clock<stop-1e-6 do clock=clock+0.1
    local now=timers timers={}
    for _,t in ipairs(now) do if t.at<=clock+1e-6 then t.f() else timers[#timers+1]=t end end
    if LootBoardFrame and LootBoardFrame.shown then LootBoardFrame.scripts.OnUpdate(LootBoardFrame,0.1) end
    if LootBoardHistory and LootBoardHistory.shown then LootBoardHistory.scripts.OnUpdate(LootBoardHistory,0.1) end
  end end
function link(id) return "|cff|Hitem:"..id..":0|h["..items[id][1].."]|h|r" end
function R(name,class,state,roll,win) return {playerName=name,playerGUID="P-"..name,playerClass=class,state=state,roll=roll,isWinner=win or false,isSelf=false} end
function D(id,key,rolls,o) o=o or {} local d={itemHyperlink=link(id),lootListKey=key,rollInfos=rolls,startTime=(o.start or clock)*unit,
  duration=(o.duration or 60)*unit,allPassed=o.allPassed or false}
  for _,r in ipairs(rolls) do if r.isWinner then d.winner=r end end return d end
function fire(e,...) for _,f in ipairs(frames) do if f.events[e] then f.scripts.OnEvent(f,e,...) end end end
function update(enc,key) fire("LOOT_HISTORY_UPDATE_DROP",enc,key) advance(0.2) end
function cards() local t={} for _,f in ipairs(frames) do if f.rows and f.shown and not f.leaving and LootBoardFrame.shown then t[#t+1]=f end end table.sort(t,function(a,b) return a.y<b.y end) return t end
function lines() local t={} for _,f in ipairs(frames) do if f.line and f.rolls and f.shown and LootBoardHistory.shown then t[#t+1]=f end end table.sort(t,function(a,b) return a.at<b.at end) for i,f in ipairs(t) do t[i]=f.line end return t end
function rows(c) local t={} for _,r in ipairs(c.rows) do if r.shown then t[#t+1]=r.name.text..":"..r.roll.tex:match("(%a+)$")..":"..r.number.text end end return table.concat(t," ") end
"""

def game(before="", animate=False):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(GAME + before)
    lua.execute("ns={}")
    for name in [l for l in (SRC / "LootBoard.toc").read_text().split("\n") if l.endswith(".lua")]:
        load = lua.eval("function(src,name) local f=assert(loadstring(src,name)) f('LootBoard',ns) end")
        load((SRC / name).read_text(encoding="utf-8"), "@" + name)
    if not animate: lua.execute('LootBoardDB=LootBoardDB or {} LootBoardDB.animate=false')
    lua.execute('fire("PLAYER_LOGIN")')
    return lua

TESTS = {}
def test(fn): TESTS[fn.__name__] = fn

@test
def one_drop_from_start_to_close():
    g = game()
    g.execute("""
      history[7]={D(3,1,{R("Ann","MAGE",4),R("Bob-Realm","WARRIOR",4)})} update(7,1)
      c=cards() assert(#c==1) c=c[1]
      assert(c.item.name.text=="Blue" and LootBoardFrame.logo.tex:find("GroupLoot%-Dice")) assert(rows(c)=="") c.item.scripts.OnEnter(c.item) assert(GameTooltip.title=="Still choosing" and not GameTooltip.link and #GameTooltip.lines==2 and GameTooltip.lines[1]:find("Ann"))
      assert(c.bar.shown and c.bar.value>0.95 and c.time.text=="1:00", c.time.text)
      history[7][1].rollInfos={R("Ann","MAGE",3),R("Bob-Realm","WARRIOR",4)} advance(30) update(7,1)
      assert(rows(c)=="Ann:greed:", rows(c)) assert(c.item.status.text=="") assert(c.rows[1].class.tex=="classicon-mage" and c.rows[1].class.blend=="ADD")
      assert(math.abs(c.bar.value-0.5)<0.02) assert(c.rows[1].name.color[1]==.25)
      history[7][1]=D(3,1,{R("Ann","MAGE",3,99),R("Bob-Realm","WARRIOR",0,5,true)},{start=history[7][1].startTime}) update(7,1)
      assert(rows(c)=="Bob:need:5 Ann:greed:99", rows(c)) assert(c.rows[1].edge.shown and not c.rows[2].edge.shown)
      assert(c.item.status.text=="" and not c.item.check.shown and c.time.text=="") assert(c.rows[1].check.shown and not c.rows[2].check.shown and c.rows[1].check.points[1][2]==28+18+4) assert(not c.bar.shown)
      advance(9) assert(#cards()==1) advance(2) assert(#cards()==0)
      update(7,1) assert(#cards()==0,"a closed window came back")
    """)

@test
def tooltip_and_hover_hold():
    game().execute("""
      history[7]={D(4,1,{R("Ann","MAGE",0,5,true)})} update(7,1) c=cards()[1]
      c.item.hover.scripts.OnEnter(c.item.hover) assert(GameTooltip.link:find("item:4:"))
      LootBoardFrame.over=true advance(60) assert(#cards()==1) LootBoardFrame.over=false advance(11) assert(#cards()==0)
      assert(GameTooltip.owner==nil)
    """)

@test
def milliseconds_clock():
    game("unit=1000").execute("""
      history[7]={D(3,1,{R("Ann","MAGE",4)})} update(7,1) c=cards()[1]
      assert(c.time.text=="1:00", c.time.text) advance(45) assert(c.time.text=="0:15", c.time.text)
    """)

@test
def quality_filter_and_late_item_data():
    game().execute("""
      history[7]={D(1,1,{R("Ann","MAGE",4)})} update(7,1) assert(LootBoardFrame==nil)
      late[2]=true history[7][2]=D(2,2,{R("Ann","MAGE",4)}) update(7,2) assert(LootBoardFrame==nil)
      late[2]=nil for _,f in ipairs(loaded) do f() end assert(#cards()==1 and cards()[1].item.name.text=="Green")
    """)

@test
def two_drops_under_one_key_and_two_copies():
    game().execute("""
      history[0]={D(3,1,{R("Ann","MAGE",4)}),D(2,1,{R("Ann","MAGE",4)}),D(2,1,{R("Ann","MAGE",4)})} update(0,1)
      assert(#cards()==3)
      history[0][2]=D(2,1,{R("Ann","MAGE",3,7,true)},{start=history[0][2].startTime}) update(0,1) assert(#cards()==3)
    """)

@test
def more_drops_than_fit():
    game().execute("""
      history[7]={} for i=1,6 do history[7][i]=D(3,i,{R("Ann","MAGE",4)}) end update(7,1) assert(#cards()==6)
      for i=1,2 do history[7][i]=D(3,i,{},{allPassed=true,start=history[7][i].startTime}) end update(7,1)
      assert(cards()[1].item.status.text=="All passed") advance(11) assert(#cards()==4)
    """)

@test
def fixed_size_and_scrolling():
    game().execute("""
      history[7]={D(3,1,{R("Ann","MAGE",4)})} update(7,1) local w=LootBoardFrame
      assert(w.w==250 and w.h==370 and not w.bar.shown and w.count.text=="1 item")
      for i=2,8 do history[7][i]=D(3,i,{R("Ann","MAGE",3),R("Bob","WARRIOR",4)}) end update(7,1)
      assert(w.h==370 and #cards()==8 and w.bar.shown and w.count.text=="8 items")
      local all=8 for _,c in ipairs(cards()) do assert(c.parent==w.items and c.points[1][3]==-all) all=all+c.h end
      all=all+4 assert(w.items.h==all)
      w.scripts.OnMouseWheel(w,-1) assert(w.view.scroll==40) update(7,1) assert(w.view.scroll==40,"an update moved the list")
      for i=1,99 do w.scripts.OnMouseWheel(w,-1) end assert(w.view.scroll==all-w.view.h and w.bar.value==w.view.scroll)
      w.bar:SetValue(10) assert(w.view.scroll==10) w.bar:SetValue(all-w.view.h)
      for i=3,8 do history[7][i]=D(3,i,{},{allPassed=true,start=history[7][i].startTime}) end update(7,1) advance(11)
      assert(#cards()==2 and w.view.scroll==0 and w.h==370)
      ns.db.height=200 ns.Apply() assert(w.h==200)
      w.close.scripts.OnClick() assert(not w.shown) update(7,1) assert(not w.shown)
    """)

@test
def expand_and_make_small():
    g = game(); g.execute(OPTIONS)
    g.execute("""
      for i=1,2 do history[7]=history[7] or {} history[7][i]=D(3,i,{R("Ann","MAGE",3),R("Bob","WARRIOR",4)}) end update(7,1)
      local c=cards()[1] local tall=c.h assert(c.item.sign.text=="-" and rows(c)~="")
      c.item.scripts.OnClick(c.item,"LeftButton") assert(c.item.sign.text=="+" and rows(c)=="" and c.h<tall)
      assert(c.bar.shown and c.time.text~="" and cards()[2].item.sign.text=="-" and cards()[2].points[1][3]==-8-c.h)
      history[7][1].rollInfos={R("Ann","MAGE",3,40),R("Bob","WARRIOR",3,90,true)} history[7][1].winner=history[7][1].rollInfos[2] update(7,1)
      assert(rows(c)=="" and c.item.status.text~="" and c.item.check.shown and not c.bar.shown,"an update expanded it")
      c.item.scripts.OnClick(c.item,"LeftButton") assert(rows(c)=="Bob:greed:90 Ann:greed:40",rows(c)) ns.CloseAll()
      SlashCmdList.LOOTBOARD("options") click("New items start") history[8]={D(4,1,{R("Ann","MAGE",3)})} update(8,1)
      c=cards()[1] assert(c.item.sign.text=="+" and rows(c)=="") c.item.scripts.OnClick(c.item,"LeftButton") assert(rows(c)=="Ann:greed:")
      SlashCmdList.LOOTBOARD("") assert(lines()[1].sign.text=="+","the list has its own")
    """)

@test
def expand_all_and_collapse_all():
    game().execute("""
      history[7]={} for i=1,3 do history[7][i]=D(3,i,{R("Ann","MAGE",3),R("Bob","WARRIOR",4)}) end update(7,1) local w=LootBoardFrame
      local function signs(t) local s="" for _,l in ipairs(t) do s=s..(l.item or l).sign.text end return s end
      assert(w.expand.shown and w.collapse.shown and signs(cards())=="---")
      w.collapse.scripts.OnClick(w.collapse) assert(signs(cards())=="+++" and rows(cards()[2])=="")
      update(7,1) assert(signs(cards())=="+++","an update expanded them")
      local c=cards()[2].item c.scripts.OnClick(c,"LeftButton") assert(signs(cards())=="+-+")
      w.expand.scripts.OnClick(w.expand) assert(signs(cards())=="---" and rows(cards()[2])=="Ann:greed:")
      w.collapse.scripts.OnClick(w.collapse) history[7][4]=D(3,4,{R("Ann","MAGE",3)}) update(7,1) assert(signs(cards())=="+++-","a new item follows the options")
      w.expand.scripts.OnEnter(w.expand) assert(GameTooltip.owner==w.expand) w.expand.scripts.OnLeave(w.expand) assert(GameTooltip.owner==nil)
      SlashCmdList.LOOTBOARD("") local h=LootBoardHistory assert(signs(lines())=="++++")
      h.expand.scripts.OnClick(h.expand) assert(signs(lines())=="----" and signs(cards())=="+++-","each window has its own")
      h.collapse.scripts.OnClick(h.collapse) assert(signs(lines())=="++++")
      ns.db.width=200 ns.Apply() assert(not w.count.shown) ns.db.width=250 ns.Apply() assert(w.count.shown)
      ns.CloseAll() SlashCmdList.LOOTBOARD("test") SlashCmdList.LOOTBOARD("test") assert(not w.shown)
    """)

@test
def who_is_left_in_the_tooltip():
    game().execute("""
      history[7]={D(3,1,{R("Ann","MAGE",4),R("Bob","WARRIOR",4)})} update(7,1) local l=cards()[1].item
      l.scripts.OnEnter(l) assert(#GameTooltip.lines==2)
      history[7][1].rollInfos[1].state=3 update(7,1) assert(GameTooltip.owner==l and #GameTooltip.lines==1 and GameTooltip.lines[1]:find("Bob"),"it follows the rolls")
      history[7][1].rollInfos[2].state=5 update(7,1) assert(GameTooltip.owner==nil,"nobody left")
      SlashCmdList.LOOTBOARD("") local h=lines()[1] h.hover.scripts.OnEnter(h.hover) assert(GameTooltip.link:find("item:3:")) h.hover.scripts.OnLeave(h.hover)
      h.scripts.OnEnter(h) assert(GameTooltip.owner==nil)
      local r={} for i=1,40 do r[i]=R("P"..i,"DRUID",4) end history[8]={D(4,1,r)} update(8,1) l=cards()[2].item l.scripts.OnEnter(l) assert(#GameTooltip.lines==1)
    """)

@test
def big_raid_shows_everyone():
    game().execute("""
      local r={} for i=1,40 do r[i]=R(("P%02d"):format(i),"DRUID",i>30 and 5 or 3,i<=30 and i or nil,i==30) end
      history[7]={D(4,1,r)} update(7,1) local text=rows(cards()[1])
      assert(text:find("^P30:greed:30 P29") and text:find("P40:pass:$") and LootBoardFrame.bar.shown)
    """)

@test
def reload_keeps_old_rolls_quiet():
    g = game("""history[7]={D(3,1,{R("Ann","MAGE",0,5,true)}),D(4,2,{R("Ann","MAGE",4)}),D(2,3,{R("Ann","MAGE",4)},{start=1})}""")
    g.execute("""assert(#cards()==1 and cards()[1].item.name.text=="Epic")
      cards()[1].item.scripts.OnClick(cards()[1].item,"RightButton") assert(#cards()==0)
      SlashCmdList.LOOTBOARD("") assert(#lines()==3 and lines()[1].name.text=="Epic", #lines())
      SlashCmdList.LOOTBOARD("") assert(not LootBoardHistory.shown)""")

@test
def same_boss_again():
    game().execute("""
      history[7]={D(3,1,{R("Ann","MAGE",0,5,true)})} update(7,1) advance(20) assert(#cards()==0)
      history[7]={D(3,1,{R("Ann","MAGE",4)})} update(7,1) assert(#cards()==1)
    """)

@test
def roll_that_never_ends():
    game().execute("""
      history[7]={D(3,1,{R("Ann","MAGE",4)})} update(7,1) advance(80) assert(#cards()==1) advance(25) assert(#cards()==0)
      history[8]={D(3,1,{R("Ann","MAGE",4)})} update(8,1) fire("LOOT_HISTORY_CLEAR_HISTORY") advance(12) assert(#cards()==0)
    """)

@test
def secret_and_missing_values():
    game().execute("""
      local a=R("Ann","MAGE",3) a.roll=SECRET local b=R("x","MAGE",3) b.playerName=SECRET local c=R("Cy",nil,3)
      history[7]={D(3,1,{a,b,c}),{itemHyperlink=SECRET,lootListKey=2}} update(7,1)
      assert(rows(cards()[1])=="Ann:greed: Cy:greed:", rows(cards()[1])) update(SECRET,1)
    """)

@test
def only_what_can_be_rolled_on():
    game().execute("""
      history[7]={D(4,1,{})} update(7,1) assert(LootBoardFrame==nil)
      SlashCmdList.LOOTBOARD("") assert(#lines()==0)
      history[7][1].rollInfos={R("Ann","MAGE",4)} update(7,1) assert(#cards()==1 and #lines()==1)
    """)

OPTIONS = """
  function option(text) for _,f in ipairs(frames) do if f.option and f.option.text==text then return f end end error("no option "..text) end
  function click(text) local c=option(text).control c.scripts.OnClick(c) end
  function drop(enc,quality,rolls,o) history[enc]={D(quality,1,rolls or {R("Ann","MAGE",4)},o)} update(enc,1) return #cards() end
"""

@test
def minimap_dice_and_options_window():
    g = game(); g.execute(OPTIONS)
    g.execute("""
      local m=LootBoardMinimapButton assert(m.shown and m.icon.tex:find("GroupLoot%-Dice"))
      m.scripts.OnClick(m,"LeftButton") assert(LootBoardOptions.shown) m.scripts.OnClick(m,"RightButton") assert(LootBoardHistory.shown)
      m.scripts.OnEnter(m) m.scripts.OnDragStart(m) m.scripts.OnUpdate(m) m.scripts.OnDragStop(m) assert(math.abs(ns.db.angle-90)<0.01)
      -- every control works and lands in the settings
      local n=0
      for _,f in ipairs(frames) do if f.option then n=n+1 local o,c=f.option,f.control
        if f.scripts.OnEnter then f.scripts.OnEnter(f) end
        if o.kind=="toggle" then local v=ns.db[o.key] assert(type(v)=="boolean",o.key) c.scripts.OnClick(c) assert(ns.db[o.key]==not v) c.scripts.OnClick(c)
        elseif o.kind=="slider" then c:SetValue(o.min) assert((o.get and o.get() or ns.db[o.key])==o.min,o.text) c:SetValue(o.max) c.scripts.OnMouseWheel(c,1)
        elseif o.kind=="choice" then local v=ns.db[o.key] c.scripts.OnClick(c) assert(ns.db[o.key]~=v) c.scripts.OnClick(c) assert(ns.db[o.key]==v) end
      end end assert(n>23,n)
      click("All options") assert(ns.db.width==250 and ns.db.height==370 and ns.db.scale==1)
      click("Dice at the minimap") assert(not m.shown)
    """)

@test
def what_opens_a_window():
    g = game(); g.execute(OPTIONS)
    g.execute("""SlashCmdList.LOOTBOARD("options")
      click("Green items") assert(drop(1,2)==0) assert(drop(2,3)==1) ns.CloseAll()
      click("In dungeons") place={true,"party"} assert(drop(3,3)==0) place={true,"raid"} assert(drop(4,3)==1) ns.CloseAll()
      click("Show an item") assert(drop(5,3)==0) assert(drop(5,3,{R("Ann","MAGE",3,8,true)},{start=history[5][1].startTime})==1) ns.CloseAll() click("Show an item")
      click("Remove it when I pass") local me=R("Rowan","ROGUE",4) me.isSelf=true assert(drop(6,3,{me})==1) me.state=5 update(6,1) assert(#cards()==0)
      click("Open the roll window") assert(drop(8,4)==0) SlashCmdList.LOOTBOARD("") assert(#lines()==6,#lines())
    """)

@test
def how_windows_look_and_close():
    g = game(); g.execute(OPTIONS)
    g.execute("""SlashCmdList.LOOTBOARD("options") click("People who passed") click("Class icons") click("Who is still choosing") click("Time bar") click("Stay until I close it")
      drop(1,3,{R("Ann","MAGE",3,8,true),R("Bob","WARRIOR",5)}) local c=cards()[1] assert(rows(c)=="Ann:greed:8") assert(not c.rows[1].class.shown)
      advance(200) assert(#cards()==1) click("Stay until I close it") advance(11) assert(#cards()==0)
      drop(2,3) c=cards()[1] c.item.scripts.OnEnter(c.item) assert(not c.bar.shown and GameTooltip.owner~=c.item)
    """)

@test
def sounds_and_chat():
    g = game(); g.execute(OPTIONS)
    g.execute("""SlashCmdList.LOOTBOARD("options") click("When something drops") click("When I win an item") click("Write the winner in chat")
      local me=R("Rowan","ROGUE",0,98,true) me.isSelf=true drop(1,3,{R("Ann","MAGE",4)}) assert(#sounds==1)
      local n=#chat drop(1,3,{me},{start=history[1][1].startTime}) assert(#sounds==2 and #chat==n+1 and chat[#chat]:find("Rowan|r won .*Need 98"),chat[#chat]) update(1,1) assert(#chat==n+1)
      drop(2,3,{},{allPassed=true}) assert(chat[#chat]:find("everyone passed"))
    """)

@test
def broken_settings_are_repaired():
    game("LootBoardDB={scale='big',height=true,grow='up',x=5,y=5}").execute("assert(ns.db.scale==1 and ns.db.height==370 and ns.db.x==nil and ns.db.grow==nil)")

@test
def history_list():
    game().execute("""
      SlashCmdList.LOOTBOARD("") assert(LootBoardHistory.shown and #lines()==0)
      history[7]={D(3,1,{R("Ann","MAGE",0,5,true),R("Bob","WARRIOR",3)})} update(7,1) local l=lines()[1]
      assert(l and l.name.text=="Blue" and l.status.text=="Ann" and l.check.shown and l.sign.text=="+")
      local function rollRows() local n=0 for _,f in ipairs(frames) do if f.edge and f.parent.rolls and f.shown then n=n+1 end end return n end
      l.scripts.OnClick(l) assert(rollRows()==2 and l.sign.text=="-" and l.status.text=="" and not l.check.shown) l.scripts.OnClick(l) assert(rollRows()==0)
      for i=2,30 do history[7][i]=D(2,i,{R("Ann","MAGE",4)}) end update(7,1) assert(#lines()==16 and LootBoardHistory.thumb.shown, #lines())
      assert(lines()[1].name.text=="Green") for i=1,99 do LootBoardHistory.scripts.OnMouseWheel(LootBoardHistory,-1) end
      assert(#lines()==16 and lines()[16].name.text=="Blue")
    """)

@test
def rolling_in_the_window():
    game().execute("""
      assert(route==false,"the game's popups are off") start(5,3,{noNeed=true}) local w=LootBoardFrame local c=cards()[1]
      assert(#popups==0 and c.choose.shown and w.count.text=="1 to choose" and c.time.text=="1:00" and c.item.name.text=="Blue")
      press(c,"greed") assert(#rolled==0,"a button that just appeared took a click") advance(0.5)
      press(c,"need") assert(#rolled==0,"need is not allowed") c.buttons[1].scripts.OnEnter() assert(GameTooltip.lines[1]:find("class may not"))
      -- the history comes later, for the same roll
      history[7]={D(3,1,{R("Rowan","ROGUE",4),R("Ann","MAGE",3)})} update(7,1) assert(#cards()==1 and c.choose.shown and rows(c)=="Ann:greed:")
      c.item.scripts.OnClick(c.item,"RightButton") w.close.scripts.OnClick() assert(#cards()==1 and w.shown,"closed before choosing")
      c.item.scripts.OnClick(c.item,"LeftButton") assert(rows(c)=="" and c.choose.shown,"small items can be rolled on") c.item.scripts.OnClick(c.item,"LeftButton") advance(0.5)
      press(c,"greed") assert(rolled[1]=="5:2" and not c.choose.shown and #cards()==1 and w.count.text=="1 item")
      history[7][1].rollInfos={R("Rowan","ROGUE",3,80,true),R("Ann","MAGE",3,20)} history[7][1].winner=history[7][1].rollInfos[1] update(7,1)
      assert(c.rows[1].number.text=="80" and c.rows[1].check.shown) advance(11) assert(#cards()==0)
      -- an item that binds: the game asks first, so the buttons stay until that is answered
      start(6,4,{bop=true}) advance(0.5) c=cards()[1] press(c,"need") assert(rolled[2]=="6:1" and c.choose.shown) stop(6) assert(not c.choose.shown)
      advance(3.2) assert(c.entry.rec.lost) advance(11) assert(#cards()==0)
      -- history first, then the roll; and running out of time
      history[8]={D(3,1,{R("Rowan","ROGUE",4)},{duration=20})} update(8,1) start(7,3,{length=20}) assert(#cards()==1 and cards()[1].choose.shown) advance(20.5) assert(not cards()[1].choose.shown)
    """)

@test
def binding_items_ask_above_the_window():
    game().execute("""
      assert(confirmRoute==false,"the game would ask too") local ask=function() return LootBoardConfirm and LootBoardConfirm.shown end
      start(1,4,{bop=true}) start(2,3) start(3,3,{bop=true,length=20}) advance(0.5) local w=LootBoardFrame
      press(cards()[2],"greed") assert(not ask(),"asked about an item that doesn't bind") advance(0.5)
      press(cards()[1],"need") local a=LootBoardConfirm assert(ask() and a.text.text:find("Looting .*Epic.* will bind") and #confirmed==0 and cards()[1].choose.shown)
      assert(a.w==w.w and a.points[1][1]=="BOTTOMLEFT" and a.points[1][2]==w and a.points[1][3]=="TOPLEFT","not above the window")
      -- cancel: nothing happens and you can still choose
      a.cancel.scripts.OnClick() assert(not ask() and #confirmed==0 and cards()[1].choose.shown)
      press(cards()[1],"greed") assert(ask()) a.okay.scripts.OnClick() assert(not ask() and #confirmed==1 and confirmed[1]=="1:2" and not cards()[2].choose.shown)
      -- Pass doesn't ask, and takes an open question away; so does running out of time
      advance(0.5) press(cards()[1],"need") assert(ask()) press(cards()[1],"pass") assert(not ask() and rolled[#rolled]=="3:0")
      start(4,4,{bop=true,length=5}) advance(0.5) press(cards()[1],"need") assert(ask()) advance(5) assert(not ask() and #confirmed==1)
      -- a second question takes the place of the first
      start(5,4,{bop=true}) start(6,3,{bop=true}) advance(0.5) press(cards()[1],"need") press(cards()[2],"need") assert(a.text.text:find("Blue")) a.okay.scripts.OnClick() assert(confirmed[2]=="6:1")
      -- no room above: under the window
      UIParent.h=620 press(cards()[1],"need") assert(a.points[1][1]=="TOPLEFT" and a.points[1][3]=="BOTTOMLEFT") a.cancel.scripts.OnClick()
      assert(#gameAsked==0) ns.Ask=function() error("broken") end press(cards()[1],"need") assert(gameAsked[1]=="5:1" and lastError,"nobody asked")
    """)
    # switched off: the game asks
    g = game("LootBoardDB={rollHere=false}"); g.execute('assert(route and confirmRoute) fire("CONFIRM_LOOT_ROLL",1,1,"") assert(not LootBoardConfirm and #gameAsked==0)')
    # EllesmereUI asks or answers itself
    g = game("EllesmereUI={_LootRolls={AutoConfirmActive=function() return true end}}"); g.execute('start(1,4,{bop=true}) advance(0.5) press(cards()[1],"need") assert(not LootBoardConfirm and #gameAsked==0)')
    # test mode shows it for an epic
    game().execute("""
      SlashCmdList.LOOTBOARD("test") advance(1) local c for _,x in ipairs(cards()) do if x.entry.rec.quality==4 then c=x end end
      press(c,"greed") assert(LootBoardConfirm.shown and c.choose.shown) LootBoardConfirm.okay.scripts.OnClick() assert(not c.choose.shown and #confirmed==0 and not LootBoardConfirm.shown)
    """)

@test
def chosen_items_go_to_the_bottom():
    game().execute("""
      local function order() local s="" for _,c in ipairs(cards()) do s=s..c.entry.rec.roll.id..(c.choosing and "? " or " ") end return s end
      for i=1,4 do start(i,3) end assert(order()=="1? 2? 3? 4? ") advance(0.5)
      press(cards()[1],"greed") assert(order()=="2? 3? 4? 1 " and rolled[1]=="1:2",order())
      -- the next item came under the mouse: a double click doesn't roll on it
      press(cards()[1],"greed") assert(#rolled==1) advance(0.5)
      press(cards()[2],"pass") assert(order()=="2? 4? 1 3 ",order()) advance(0.5)
      start(5,4) assert(order()=="2? 4? 5? 1 3 ","a new item goes above the chosen ones") advance(0.5)
      press(cards()[3],"need") assert(order()=="2? 4? 1 3 5 ",order())
      advance(0.5) press(cards()[2],"need") advance(0.5) press(cards()[1],"need") assert(order()=="1 3 5 4 2 ",order())
      -- an item that was only listed goes up when its roll begins
      history[7]={D(2,1,{R("Rowan","ROGUE",4)})} update(7,1) assert(#cards()==6) start(9,2) assert(#cards()==6 and order():find("^9%? 1 "),order())
      local y=8 for _,c in ipairs(cards()) do assert(c.points[1][3]==-y,"gap or overlap") y=y+c.h end
    """)

@test
def oldest_item_at_the_top():
    for smooth in (True, False):
        g = game("LootBoardDB={oldestFirst=true,linger=100}", animate=smooth); g.execute(SMOOTH)
        g.execute("""
          local function order() local s="" for _,c in ipairs(cards()) do if not c.leaving then s=s..c.entry.rec.roll.id..(c.choosing and "? " or " ") end end return s end
          local function settle() step(60) advance(0.5) end
          for i=1,3 do start(i,3) end settle() assert(order()=="1? 2? 3? ") local a,b,c=unpack(cards())
          -- a choice leaves every item in its place, and nothing above it moves
          local y=top(b) press(b,"greed") assert(order()=="1? 2 3? " and cards()[2]==b and not b.leaving and top(b)==y,order()) settle() assert(top(a)==8 and top(b)==y and cards()[3]==c)
          press(a,"need") settle() assert(order()=="1 2 3? " and top(a)==8,order())
          -- a new drop comes in below, also below what still waits
          y=top(c) start(4,4) settle() assert(order()=="1 2 3? 4? " and top(c)==y,order()) press(cards()[4],"pass") settle() assert(order()=="1 2 3? 4 ",order())
          assert(neat()==4 and LootBoardFrame.count.text=="1 to choose")
          -- switched off and on while items are in the window
          ns.db.oldestFirst=false ns.Apply() settle() assert(order():find("^3%? ") and neat()==4,order()) start(5,2) settle() assert(order():find("^3%? 5%? "),order())
          ns.db.oldestFirst=true ns.Apply() settle() assert(order()=="1 2 3? 4 5? " and neat()==5,order())
        """)

@test
def chosen_items_move_smoothly():
    g = game(animate=True); g.execute(SMOOTH)
    g.execute("""
      for i=1,3 do start(i,3) end step(60) advance(0.5) local a,b=cards()[1],cards()[2] local y=top(b)
      press(a,"greed") assert(a.leaving and top(b)==y and #cards()==3 and neat()==4,"it jumped")
      local new=cards()[3] assert(new~=a and new.entry==a.entry and new.tall==0)
      local last=y while top(b)>8 do step() assert(top(b)<=last and last-top(b)<y*0.35,"it jumped") last=top(b) neat() end
      step(60) assert(neat()==3 and new.tall==new.full and new.alpha==1 and not a.shown and cards()[1]==b)
      -- the last one stays where it is
      local c=cards()[2] press(b,"pass") step(60) advance(0.5) assert(cards()[1]==c)
    """)

@test
def rolls_show_whatever_the_options_say():
    game().execute("""
      ns.db.quality2=false ns.db.inWorld=false ns.db.when="end" start(5,2) start(6,1) assert(#cards()==2,"an item to roll on was hidden") advance(0.5)
      history[7]={D(2,1,{R("Rowan","ROGUE",4)}),D(1,2,{R("Rowan","ROGUE",4)})} update(7,1) assert(#cards()==2)
      press(cards()[1],"pass") assert(rolled[1]=="5:0" and #cards()==1) advance(0.5) press(cards()[1],"pass") assert(#cards()==0)
      -- two copies of one item are two rolls
      ns.db.quality3=true ns.db.inWorld=true ns.db.when="drop" start(8,3) start(9,3) history[8]={D(3,1,{R("Ann","MAGE",4)}),D(3,2,{R("Bob","MAGE",4)})} update(8,1) assert(#cards()==2) advance(0.5)
      press(cards()[2],"need") assert(rolled[3]=="9:1" and cards()[1].choose.shown and not cards()[2].choose.shown)
      -- test mode stays out of the way of a real roll
      SlashCmdList.LOOTBOARD("test") assert(not ns.testing) fire("CANCEL_ALL_LOOT_ROLLS") assert(not cards()[1].choose.shown)
      -- if our part breaks, the game's popup opens
      GetLootRollItemLink=function() error("broken") end start(10,3) assert(popups[1]==10 and lastError)
      GetLootRollItemLink=function() end start(11,3) assert(popups[2]==11)
    """)
    g = game("LootBoardDB={rollHere=false}")
    g.execute('assert(route) start(5,3) assert(#popups==1 and not (LootBoardFrame and LootBoardFrame.shown)) ns.db.rollHere=true ns.Apply() assert(not route) start(6,3) assert(#popups==1 and #cards()==1)')
    g = game('active={[5]={item=3,ends=130}} history[7]={D(3,1,{R("Rowan","ROGUE",4)},{start=70})}')
    g.execute('assert(#cards()==1 and cards()[1].choose.shown and cards()[1].time.text=="0:30",cards()[1].time.text)')

SMOOTH = """
      function step(n) for _=1,n or 1 do clock=clock+0.016 for _,w in ipairs{LootBoardFrame,LootBoardHistory} do if w and w.shown then w.scripts.OnUpdate(w,0.016) end end end end
      function top(p) return -p.points[1][3] end
      -- in order, right under each other, and never larger than they should be
      function neat() local t={} for _,f in ipairs(frames) do if f.rows and f.shown then t[#t+1]=f end end
        table.sort(t,function(a,b) return top(a)<top(b) end) local y=8
        for _,p in ipairs(t) do assert(math.abs(top(p)-y)<0.01,"a gap or an overlap") y=y+p.tall assert(p.alpha>=0 and p.alpha<=1) end return #t end
"""

@test
def smooth_items():
    g = game(animate=True); g.execute(SMOOTH)
    g.execute("""
      start(1,3) local w=LootBoardFrame local a=cards()[1] assert(w.alpha==0 and a.h==a.full,"a new window only fades in")
      step(2) assert(w.alpha>0 and w.alpha<1) step(40) assert(w.alpha==1)
      -- a second item opens up under the first, a little at a time
      start(2,4) local b=cards()[2] local last=b.tall assert(last==0 and b.alpha==0)
      local steps=0 while b.tall<b.full do step() assert(b.tall>last and b.tall-last<b.full*0.35,"it jumped") last=b.tall steps=steps+1 neat() end
      assert(steps>8 and steps<40,steps) step(5) assert(b.alpha==1)
      -- the first one gets small: it closes over its names, and the second slides up after it
      history[1]={D(3,1,{R("Ann","MAGE",3),R("Bob","MAGE",4)})} history[2]={D(4,1,{R("Ann","MAGE",4)})} update(1,1) update(2,1) step(60)
      local y=top(b) assert(rows(a)=="Ann:greed:") a.item.scripts.OnClick(a.item,"LeftButton") assert(top(b)==y and rows(a)=="Ann:greed:")
      step(3) assert(top(b)<y and top(b)>y-20) neat() step(60) assert(math.abs(top(b)-(y-24))<0.01 and rows(a)=="")
      a.item.scripts.OnClick(a.item,"LeftButton") assert(rows(a)=="Ann:greed:") step(60) assert(math.abs(top(b)-y)<0.01)
      -- buttons that just moved take no click, and once settled they do
      a.item.scripts.OnClick(a.item,"LeftButton") step(4) press(b,"pass") assert(#rolled==0) a.item.scripts.OnClick(a.item,"LeftButton") advance(0.4) press(b,"pass") assert(rolled[1]=="2:0")
      -- a taken-off item closes; the other one takes its place, and its frame is used again
      press(a,"pass") step(60) assert(cards()[1]==b and #cards()==2) a=cards()[2] b.item.scripts.OnClick(b.item,"RightButton") a,b=b,a assert(#cards()==1,#cards()) assert(neat()==2,"gone at once") step(3) assert(neat()==2 and a.alpha<1,"no fade") step(60) assert(neat()==1,neat()) assert(top(b)==8,top(b))
      local n=#frames start(3,3) step(60) assert(#cards()==2 and cards()[1]==a and a.alpha==1 and a.h==a.full)
      for _,f in ipairs(frames) do if f.who then assert(f.parent~=a,"names of the old item") end end
    """)

@test
def rolls_only_under_the_mouse():
    for smooth in (True, False):
        g = game(animate=smooth); g.execute(SMOOTH)
        g.execute('''
      assert(ns.db.hoverRolls==false)
      history[7]={} for i=1,4 do history[7][i]=D(3,i,{R("Ann","MAGE",3),R("Bob","WARRIOR",3),R("Cid","PRIEST",4)}) end update(7,1) step(60)
      local w=LootBoardFrame local a,b,c,d=unpack(cards()) assert(rows(a)=="Ann:greed: Bob:greed:")
      -- a pretend mouse, at a height in the list, that really is on what is drawn there
      local mouse
      w.view.IsMouseOver=function() return mouse~=nil end w.IsMouseOver=w.view.IsMouseOver
      local function over(p) if not mouse then return false end local m=mouse+w.view.scroll return m>=top(p) and m<top(p)+p.tall end
      for _,p in ipairs{a,b,c,d} do p.IsMouseOver=over p.GetTop=function() return 600+w.view.scroll-top(p) end end
      GetCursorPosition=function() return 0,600-(mouse or 0) end
      local function opened() local s="" for i,p in ipairs{a,b,c,d} do if p.entry and p.full>40 then s=s..i end end return s end
      local function apart() local y=8+w.gap for _,p in ipairs(cards()) do assert(math.abs(top(p)-y)<0.01,"a gap or an overlap") y=y+p.tall end end
      a.item.scripts.OnClick(a.item,"LeftButton") a.item.scripts.OnClick(a.item,"LeftButton")
      ns.db.hoverRolls=true ns.Apply() step(60) assert(opened()=="",opened())
      mouse=top(a)+5 step(60) assert(opened()=="1" and rows(a)=="Ann:greed: Bob:greed:" and rows(b)=="") apart()
      -- down to the next one: it opens, the first closes, and nothing runs away from the mouse
      mouse=top(b)+5 local y=top(b) for i=1,60 do step() assert(math.abs(top(b)-y)<1,"it moved under the mouse") apart() end assert(opened()=="2")
      mouse=top(c)+5 step(5) mouse=top(d)+29 step(4) y=top(d) for i=1,60 do step() assert(math.abs(top(d)-y)<1,"it moved under the mouse") apart() end assert(opened()=="4",opened())
      -- back up, over the names of an open item, and into the empty space above
      mouse=top(c)+5 step(60) assert(opened()=="3") mouse=top(c)+c.tall-3 step(30) assert(opened()=="3")
      assert(w.gap>20) y=top(a) mouse=9 step(60) assert(opened()=="" and math.abs(top(a)-y)<1)
      -- away: all closed, back at the top
      mouse=nil step(60) assert(opened()=="" and top(a)==8 and w.gap==0) apart()
      -- a click keeps it open, another one doesn't; + and - do it for all
      mouse=top(b)+5 step(60) b.item.scripts.OnClick(b.item,"LeftButton") mouse=nil step(60) assert(opened()=="2")
      mouse=top(b)+5 step(60) b.item.scripts.OnClick(b.item,"LeftButton") step(20) assert(opened()=="2") mouse=nil step(60) assert(opened()=="")
      for _,e in ipairs(cards()) do e.entry.rec.small=false end ns.Apply() step(60) assert(opened()=="1234") for _,e in ipairs(cards()) do e.entry.rec.small=true end ns.Apply() step(60) assert(opened()=="")
      mouse=top(a)+5 step(60) assert(opened()=="1","closed by the - button, it still opens under the mouse")
      -- one that doesn't fit comes into view, up to where the mouse is still on it: into the empty space, or by scrolling
      ns.db.height=190 ns.Apply() mouse=nil step(60)
      for _,p in ipairs{a,b,c,d} do
        mouse=math.min(top(p)-w.view.scroll+14,w.view.h-2) step(4) assert(over(p),"the next one is out of reach")
        for i=1,60 do step() assert(over(p),"it left the mouse") apart() end
        assert(rows(p)=="Ann:greed: Bob:greed:" and top(p)>=w.view.scroll and top(p)+p.full<=w.view.scroll+w.view.h+4,"out of sight") end
      ns.db.height=370 mouse=nil ns.Apply() step(60)
      -- switched off again: as the options say
      ns.db.hoverRolls=false ns.Apply() step(60) assert(opened()=="1234" and top(a)==8) apart()
    ''')

@test
def window_fits_the_items():
    for smooth in (True, False):
        g = game("LootBoardDB={fit=true,hoverRolls=true,x=300,y=900,height=500}", animate=smooth); g.execute(SMOOTH)
        g.execute('''
      local function roll(i) history[i]={D(3,1,{R("Ann","MAGE",3),R("Bob","WARRIOR",3),R("Cid","PRIEST",3)})} update(i,1) end
      for i=1,4 do roll(i) end step(60) local w=LootBoardFrame local a,b,c,d=unpack(cards())
      local function top_y() return w.points[1][5] end
      -- where something is on the screen, down from the place of the window
      local function screen(p) return 900-top_y()+28+top(p)-w.view.scroll end
      local function tight() local first,last=cards()[1],cards()[#cards()]
        assert(math.abs(screen(first)-(900-top_y())-28-8)<=1,"empty space at the top") local ends=screen(last)+last.tall+4 local low=900-top_y()+w.h
        assert(math.abs(low-ends-1)<=1,"empty space at the bottom") assert(w.view.h==w.h-29) end
      assert(w.h<370 and top_y()==900) tight()
      local mouse w.view.IsMouseOver=function() return mouse~=nil and mouse>=900-top_y()+28 and mouse<900-top_y()+w.h end
      w.IsMouseOver=function() return mouse~=nil and mouse>=900-top_y() and mouse<900-top_y()+w.h end
      GetCursorPosition=function() return 0,900-(mouse or 0) end
      for _,p in ipairs{a,b,c,d} do p.IsMouseOver=function(p) return mouse~=nil and mouse>=screen(p) and mouse<screen(p)+p.tall end p.GetTop=function(p) return 900-screen(p) end end
      -- down over the items: the top comes along, the item under the mouse stays, and there is never empty space
      for i,p in ipairs{a,b,c,d} do mouse=screen(p)+6 step(4) local y=screen(p)
        for i=1,60 do step() tight() assert(math.abs(screen(p)-y)<1,"it moved under the mouse") end assert(rows(p)~="") end
      assert(top_y()<900-50)
      -- dropped there, it stays there
      w.GetTop=function() return top_y() end w.GetLeft=function() return 300 end local y=top_y()
      w.scripts.OnDragStart() w.scripts.OnDragStop() assert(ns.db.y==y and top_y()==y and w.gap==0) ns.db.y=900 mouse=nil ns.Apply() step(60) assert(top_y()==900) tight()
      ns.db.height=370 ns.Apply()
      -- never taller than the height in the options, then it scrolls
      for i=5,20 do roll(i) end step(80) assert(w.h==370 and w.bar.shown,w.h) w.scripts.OnMouseWheel(w,-1) step(60) assert(w.view.scroll==40 and w.h==370 and top_y()==900)
      w.bar:SetValue(0) step(5) assert(w.view.scroll==0)
      mouse=300 step(60) assert(w.h<=370) mouse=nil step(60)
      -- the rolls end one after another and it gets smaller, and empty in test mode it has room for its text
      ns.db.hoverRolls=false ns.Apply() step(80) assert(w.h==370)
      ns.CloseAll() step(80) assert(not w.shown) roll(30) step(60) tight()
      SlashCmdList.LOOTBOARD("reset") step(60) assert(w.points[1][5]==160)
      ns.CloseAll() step(80) for q=2,5 do ns.db["quality"..q]=false end SlashCmdList.LOOTBOARD("test") step(60) assert(w.shown and w.empty.shown and w.h==61,w.h)
      ns.db.fit=false ns.Apply() step(5) assert(w.h==370)
    ''')

@test
def rolls_under_the_mouse_and_choosing():
    g = game("LootBoardDB={hoverRolls=true}", animate=True); g.execute(SMOOTH)
    g.execute('''
      for i=1,3 do start(i,3) history[i]={D(3,1,{R("Ann","MAGE",3),R("Bob","MAGE",3)})} end for i=1,3 do update(i,1) end step(60)
      local w,mouse=LootBoardFrame,nil w.view.IsMouseOver=function() return mouse~=nil end w.IsMouseOver=w.view.IsMouseOver
      getmetatable(w).__index.IsMouseOver=function(p) return p.rows~=nil and mouse~=nil and mouse>=top(p) and mouse<top(p)+p.tall end
      local a,b=cards()[1],cards()[2] assert(a.choose.shown and rows(a)=="")
      mouse=top(a)+40 step(60) assert(rows(a)=="Ann:greed: Bob:greed:")
      -- the buttons of the next item stay under the mouse, and take a click at once
      mouse=top(b)+40 local y=top(b) step(4) assert(math.abs(top(b)-y)<1 and b.choose.shown) press(b,"greed") assert(rolled[1]=="2:2",tostring(rolled[1]))
      step(80) local n=0 for _,p in ipairs(cards()) do if rows(p)~="" then n=n+1 end end assert(n<=1 and #cards()==3 and cards()[3].entry.rec.roll.id==2)
      -- all kinds of moves for a while: never more than one open, and it all closes in the end
      math.randomseed(7) SlashCmdList.LOOTBOARD("test")
      for i=1,600 do step(math.random(8)) if i%5==0 then advance(0.6) end mouse=math.random(5)>1 and math.random(0,300) or nil
        local c=cards() if #c>0 and i%9==0 then press(c[math.random(#c)],({"need","greed","pass"})[math.random(3)]) end end
      mouse=nil step(80) assert(w.gap==0) for _,p in ipairs(cards()) do assert(rows(p)=="" and p.tall==p.full) end
    ''')

@test
def smooth_rows_scroll_and_close():
    g = game(animate=True); g.execute(SMOOTH)
    g.execute("""
      history[7]={D(3,1,{R("Ann","MAGE",3),R("Bob","WARRIOR",3),R("Cid","PRIEST",4)})} update(7,1) step(60) local w,c=LootBoardFrame,cards()[1]
      local bob for _,r in ipairs(c.rows) do if r.name.text=="Bob" then bob=r end end local y=bob.at
      history[7][1].rollInfos={R("Ann","MAGE",3,5),R("Bob","WARRIOR",3,90,true),R("Cid","PRIEST",5)} history[7][1].winner=history[7][1].rollInfos[2] fire("LOOT_HISTORY_UPDATE_DROP",7,1) clock=clock+0.2
      for _,t in ipairs(timers) do t.f() end timers={}
      assert(c.rows[1]==bob and bob.at==y and rows(c)=="Bob:need:90 Ann:greed:5 Cid:pass:" or rows(c):find("^Bob"),rows(c)) step(2) assert(bob.at<y and bob.at>bob.to) step(60) assert(bob.at==bob.to)
      -- scrolling glides, the bar follows, and dragging the bar goes there at once
      for i=2,12 do history[7][i]=D(3,i,{R("Ann","MAGE",4)}) end update(7,1) step(80)
      w.scripts.OnMouseWheel(w,-1) assert(w.view.scroll==0) step(2) assert(w.view.scroll>5 and w.view.scroll<35 and w.scrolled==40,"the bar stopped it") step(60) assert(w.view.scroll==40 and w.bar.value==40)
      w.bar:SetValue(100) assert(w.view.scroll==100) step(5) assert(w.view.scroll==100)
      -- closing fades the window as it is, and new loot brings it back
      w.close.scripts.OnClick() step(2) assert(w.shown and w.alpha<1 and #cards()==0) start(9,4) step(80) assert(w.shown and w.alpha==1 and #cards()==1 and neat()==1 and w.view.scroll==0)
      advance(0.5) press(cards()[1],"pass") w.close.scripts.OnClick() step(80) assert(not w.shown and neat()==0)
    """)

@test
def smooth_list():
    g = game(animate=True); g.execute(SMOOTH)
    g.execute("""
      history[7]={} for i=1,20 do history[7][i]=D(3,i,{R("Ann","MAGE",3),R("Bob","MAGE",3)}) end update(7,1)
      SlashCmdList.LOOTBOARD("") local h=LootBoardHistory assert(h.shown and h.alpha==0) step(60) assert(h.alpha==1) local n=#lines()
      local a,b=lines()[1],lines()[2] local y=b.parent.at a.scripts.OnClick(a,"LeftButton") assert(b.parent.at==y) step(2) assert(b.parent.at>y and b.parent.at<y+44) step(60) assert(b.parent.at==y+44 and #a.parent.rolls==2)
      a.scripts.OnClick(a,"LeftButton") step(2) assert(a.parent.rolls[1].shown) step(60) assert(b.parent.at==y and not a.parent.rolls[1].shown)
      h.scripts.OnMouseWheel(h,-1) step(2) assert(a.parent.at<0 and a.parent.at>-50) step(80) assert(#lines()<=n+1)
      local made=#frames for i=1,40 do h.scripts.OnMouseWheel(h,i>20 and 1 or -1) step(3) end assert(#frames-made<80,#frames-made) step(90) assert(lines()[1].parent.at==0)
      -- new loot slides in at the top
      history[8]={D(4,1,{R("Ann","MAGE",3)})} update(8,1) step(60) assert(lines()[1].name.text=="Epic")
      SlashCmdList.LOOTBOARD("") assert(h.shown) step(60) assert(not h.shown) SlashCmdList.LOOTBOARD("") step(60) assert(h.shown and h.alpha==1)
      SlashCmdList.LOOTBOARD("") step(1) SlashCmdList.LOOTBOARD("") step(60) assert(h.shown and h.alpha==1)
      h:Hide() SlashCmdList.LOOTBOARD("") step(60) assert(h.shown and h.alpha==1,"after Escape")
    """)

@test
def smooth_test_mode_for_a_while():
    g = game(animate=True); g.execute(SMOOTH)
    g.execute("""
      SlashCmdList.LOOTBOARD("test") SlashCmdList.LOOTBOARD("") math.randomseed(4)
      for i=1,900 do advance(0.4) step(math.random(6)) neat()
        local c=cards() if #c>0 then local p=c[math.random(#c)] local r=math.random(12)
          if r==1 then p.item.scripts.OnClick(p.item,"LeftButton") elseif r==2 then p.item.scripts.OnClick(p.item,"RightButton") elseif r<6 then press(p,({"need","greed","pass"})[r-2]) end end
        local l=lines() if #l>0 and i%7==0 then local x=l[math.random(#l)] x.scripts.OnClick(x,"LeftButton") end end
      LootBoardFrame.over=true advance(1) step(60) for _,p in ipairs(cards()) do assert(p.tall==p.full and p.alpha==1) end
      assert(#frames<700,#frames) SlashCmdList.LOOTBOARD("test") step(80) assert(not LootBoardFrame.shown and neat()==0)
    """)

@test
def test_mode_ends_when_real_loot_comes():
    game().execute("""
      SlashCmdList.LOOTBOARD("test") SlashCmdList.LOOTBOARD("") assert(#lines()==3 and lines()[1].name.text:find("%(test%)") and lines()[1].status.text=="0 of 5")
      history[7]={D(3,1,{R("Ann","MAGE",4)})} update(7,1) assert(#lines()==1 and lines()[1].name.text=="Blue")
      assert(not ns.testing and #cards()==1 and cards()[1].item.name.text=="Blue" and LootBoardFrame.title.text=="LootBoard") advance(30) assert(#cards()==1)
      SlashCmdList.LOOTBOARD("test") assert(not ns.testing and #cards()==1 and chat[#chat]:find("real loot"),"test mode hid a real roll")
    """)

@test
def test_mode_keeps_going():
    g = game(); g.execute(OPTIONS)
    g.execute("""
      ns.db.enabled=false ns.db.locked=true ns.db.chat=true SlashCmdList.LOOTBOARD("options") LootBoardOptions.try.scripts.OnClick()
      local w=LootBoardFrame assert(ns.testing and w.title.text:find("Test mode") and LootBoardOptions.try.label.text=="Stop test mode")
      w.scripts.OnDragStart() assert(w.moving,"locked in test mode") w.scripts.OnDragStop() assert(ns.db.x==500)
      local seen={} for i=1,1200 do advance(1) assert(w.shown and #cards()<=5) for _,c in ipairs(cards()) do seen[c.item.name.text]=true
        local rec=c.entry.rec local info=rec.info if info.done then local win=0 for _,x in ipairs(info.rolls) do if x.winner then win=win+1 end end
          assert(#info.rolls==5 and win==(info.allPassed and 0 or 1) and info.rolls[1].winner==not info.allPassed) end end end
      local n=0 for _ in pairs(seen) do n=n+1 end assert(n==14,n) assert(#ns.recent<=10,#ns.recent)
      for q=2,5 do ns.db["quality"..q]=false end advance(60) assert(w.shown and #cards()==0 and w.empty.shown)
      for q=2,5 do ns.db["quality"..q]=true end w.over=true advance(120) assert(#cards()==5) w.over=false
      w.close.scripts.OnClick() assert(not ns.testing and not w.shown and #ns.recent==0) advance(60) assert(not w.shown and #ns.recent==0)
      w.moving=nil w.scripts.OnDragStart() assert(not w.moving)
      SlashCmdList.LOOTBOARD("test") SlashCmdList.LOOTBOARD("test") SlashCmdList.LOOTBOARD("test") advance(5) assert(#cards()==3,"old timers ran")
    """)

@test
def first_rolls_and_commands():
    game().execute("""
      SlashCmdList.LOOTBOARD("test") advance(1) assert(#cards()==3) press(cards()[1],"greed") local c=cards()[3] advance(14)
      assert(rows(c)=="Brannoc:greed:88 Oakheart:greed:63 Rowan:greed:47 Tarquin:greed:12 Sylwen:pass:", rows(c))
      SlashCmdList.LOOTBOARD("test") assert(not LootBoardFrame.shown) LootBoard_OnAddonCompartmentClick("LootBoard","RightButton") assert(LootBoardHistory.shown)
      SlashCmdList.LOOTBOARD("test") assert(#cards()==3)
      LootBoardFrame.scripts.OnDragStop() assert(ns.db.x==500)
      SlashCmdList.LOOTBOARD("size 200") assert(ns.db.scale==2 and ns.db.x==250) 
      SlashCmdList.LOOTBOARD("time 3") assert(ns.db.linger==3) SlashCmdList.LOOTBOARD("reset") assert(ns.db.x==nil and ns.db.scale==1)
      local n=#chat SlashCmdList.LOOTBOARD("what") assert(#chat>n+3)
    """)

for name, fn in TESTS.items():
    fn()
    print("ok  ", name)
print(f"All {len(TESTS)} tests passed.")
