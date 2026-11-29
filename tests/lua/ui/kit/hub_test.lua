-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/hub.lua on a fake kit, a fake ui/kit/hub_view.lua and fake tabs: the refusals in their order, the open (shown,
-- the input taken, the first tab entered and drawn), the tab switch with its wrap, a tab that refuses, a tab's own hints
-- and body, the close and the input back 150 ms after, the last tab kept, a leave that waits and one cancelled, the
-- forced closes (combat, a map change, a kit rebuild), a tab that leaves the list, the booth, toggle, the click on a
-- strip tab, a key capture that takes every word, the forwarded actions, the booth hint, coop off and no tab at all.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local clock=0
os.clock=function() return clock end
local drawn,hovered,view_alive=nil,nil,true
package.loaded['ui.kit.hub_view']={GROUP='sbo_menu',BODY='sbo_menu_body',new=function()
    return {draw=function(s) drawn=s end,drop_all=function() end,tab_hovered=function() return hovered end,
        alive=function() return view_alive end}
end}
local Hub=require('ui.kit.hub')
local T=require('ui.text')

assert(Hub.BACK==0.15 and Hub.COMBAT==1 and Hub.HINT_W==700 and Hub.HINT_Y==1830)

-- A fake kit: its calls in order ('show NAME on', 'input on who', 'sound name').
local calls,views={},{}
local kit_ready,kit_off,kit_paused,holder=true,false,false,nil
local function widget() local w={}; w.set=function(s) w.s=s end; return w end
local b={panel=function() end,text=function() return widget() end}
local kit={add=function(name,_,build) views[name]=build(b) end,
    view=function(name) return kit_ready and views[name] or nil end,
    show=function(name,on) calls[#calls+1]='show '..name..' '..tostring(on) end,
    input=function(on,who) calls[#calls+1]='input '..tostring(on)..' '..tostring(who) end,
    sound=function(s) calls[#calls+1]='sound '..s end,
    ready=function() return kit_ready end,off=function() return kit_off end,paused=function() return kit_paused end,
    holding=function(who) if who then return holder==who end return holder~=nil end}
-- SB's widget parts (ui/kit/parts.lua's sync): made while parts_ok, each recording its group and SetResourceAction name.
FText=function(s) return s end
FName=function(s) return s end
local parts_ok,made=false,{}
function kit.part(group,_,_,_,_,_,fill)
    if not parts_ok then return nil,'part hint: the UI is not up' end
    local rec={group=group,live=true}
    fill({SetText=function() end,SetResourceAction=function(_,n) rec.icon=n end,SetResourceAction2=function() end,
        SetButtonClickable=function() end})
    made[#made+1]=rec
    return rec
end
function kit.alive(rec) return rec and rec.live and rec or nil end
function kit.drop(rec) if rec then rec.live=false end end
local function hint_icon(group)
    for i=#made,1,-1 do if made[i].live and made[i].group==group then return made[i].icon end end
end
local dev=nil -- SB's input device byte (link.uidev): nil, 0, 1 or 2 the keyboard, 3 to 6 a pad.
local function said(s) for _,c in ipairs(calls) do if c==s then return true end end return false end
local function last_of(p) for i=#calls,1,-1 do if calls[i]:sub(1,#p)==p then return calls[i] end end end
local logs={}
local function log(s) logs[#logs+1]=s end
local function logged(s) for _,l in ipairs(logs) do if l==s then return true end end return false end
local actions={}
function actions.set(k,v) actions.last='set '..k..' '..v end

-- A fake tab: what the frame asked of it.
local function tab(id,label)
    local t={id=id,entered=0,left=0,dropped=0,drawn=0,words={}}
    function t.title() if t.gone then return nil end return label end
    function t.enter() t.entered=t.entered+1; return t.refuse end
    function t.leave(done,forced)
        t.forced=forced
        t.left=t.left+1
        if t.hold then t.done=done else done(true) end
    end
    function t.nav(w) t.words[#t.words+1]=w; if w=='back' then return t.answer end end
    function t.hints() return t.hint_list end
    function t.tick(dt) t.dt=dt end
    function t.draw() t.drawn=t.drawn+1 end
    function t.drop() t.dropped=t.dropped+1 end
    return t
end
local online,closet_hidden,settings,help=tab('online','Online'),tab('closet',nil),tab('settings','Settings'),
    tab('help','Help')
local flag={fight=false,scene=false,photo=false}
local booth=nil

local keys={menu_key={name='F5'},closet_key={name='F1'}}
local menu=Hub.new{kit=kit,words=function() return T.en end,settings=keys,actions=actions,
  tabs=function() return {online,closet_hidden,settings,help} end,combat=function() return flag.fight end,
  cutscene=function() return flag.scene end,photo=function() return flag.photo end,loading=function() return flag.loading end,
  booth=function() return booth end,uidev=function() return dev end,log=log}
assert(select(3,menu.open())==T.en.refused.world,'before slow(true)')
menu.slow(true); kit_paused=true; assert(select(3,menu.open())==T.en.refused.paused); kit_paused=false
flag.loading=true; assert(select(3,menu.open())==T.en.refused.world,'a map loads'); flag.loading=false
kit_off=true; assert(select(3,menu.open())==T.en.refused.off and select(4,menu.open())==T.en.refused.off); kit_off=false
for _,c in ipairs({{'fight',T.en.hub.refused.combat},{'scene',T.en.hub.refused.cutscene},{'photo',T.en.hub.refused.photo}}) do
  flag[c[1]]=true; assert(menu.open()==false and select(3,menu.open())==c[2]); flag[c[1]]=false end
holder='chat'; assert(select(3,menu.open())==T.en.hub.refused.busy); holder=nil
assert(not menu.is_open() and menu.tab()==nil)
assert(select('#',menu.open())==1 and menu.tab()=='online' and said('show sbo_menu true') and said('show sbo_menu_body true')
  and said('input true sbo_menu'),'success is true alone')
assert(online.entered==1 and drawn.active==1 and table.concat(drawn.labels,'|')=='Online|Settings|Help' and #drawn.hints==3)
assert(drawn.hints[1][1]==T.en.hint.move and drawn.hints[2][2]=='Positive' and drawn.title==T.en.title)
menu.nav('tab_right'); assert(online.left==1 and online.dropped==1 and menu.tab()=='settings' and settings.entered==1)
-- M2: a tab that refuses shows why itself: its draw still runs
settings.refuse='why'; menu.nav('tab_left'); menu.nav('tab_right')
assert(menu.tab()=='settings' and settings.drawn>=settings.entered,'draw after every enter'); settings.refuse=nil
menu.nav('tab_left'); menu.nav('tab_left'); assert(menu.tab()=='help','wraps')
-- M5: {} hints: the tab draws its own hints and body
help.hint_list={}; menu.nav('up'); assert(#drawn.hints==0 and last_of('show sbo_menu_body')=='show sbo_menu_body false')
help.hint_list=nil; menu.nav('up'); assert(last_of('show sbo_menu_body')=='show sbo_menu_body true')
assert(help.words[#help.words]=='up','other words go to the tab')
help.answer='held'; menu.nav('back'); assert(menu.is_open())
help.answer='close'; menu.nav('back'); assert(not menu.is_open() and help.left==1 and said('show sbo_menu false') and said('show sbo_menu_body false'))
assert(last_of('input')=='input true sbo_menu','input not back yet')
clock=clock+0.15; menu.tick(clock); assert(last_of('input')=='input false sbo_menu')
assert(menu.open() and menu.tab()=='help','last tab kept')
-- M3: leave blocks until done(true); done(false) cancels and the frame accepts words and switches again
help.hold=true; menu.nav('tab_right'); assert(menu.tab()=='help'); menu.close(); assert(menu.is_open(),'leave blocks')
menu.nav('select'); assert(help.words[#help.words]=='select','words reach the asking tab')
help.done(false); assert(menu.tab()=='help' and menu.is_open(),'cancelled: the frame stays on the tab')
menu.nav('down'); assert(help.words[#help.words]=='down','words reach it after the cancel')
menu.nav('tab_right'); help.done(true); assert(menu.tab()=='online','a new switch after the cancel runs'); help.hold=false
flag.fight=true; clock=clock+1; menu.slow(true); assert(not menu.is_open() and online.forced==true,'combat closes, forced'); flag.fight=false
-- Review 1: a map change or a kit rebuild closes from any tab, forced. The input comes back
for _,c in ipairs({{settings,function() menu.slow(false) end},{help,function() kit_ready=false; menu.slow(true) end},
    {online,function() kit_off=true; menu.slow(true) end},{help,function() view_alive=false; menu.slow(true) end}}) do
  kit_ready,kit_off,view_alive=true,false,true; clock=clock+0.15; menu.tick(clock); menu.slow(true)
  c[1].forced=nil; assert(menu.open(c[1].id) and menu.tab()==c[1].id)
  c[2](); assert(not menu.is_open() and c[1].forced==true and last_of('show sbo_menu ')=='show sbo_menu false',c[1].id)
  clock=clock+0.15; menu.tick(clock); assert(last_of('input')=='input false sbo_menu',c[1].id..': input back')
end
kit_ready,kit_off,view_alive=true,false,true; menu.slow(true)
-- Review 2: the active tab leaves the list (its module stopped): the frame moves to the first tab, input kept
assert(menu.open('settings'))
settings.gone=true; menu.slow(true)
assert(menu.is_open() and menu.tab()=='online' and settings.dropped>0 and last_of('input')=='input true sbo_menu'); settings.gone=nil
menu.close(); clock=clock+0.15; menu.tick(clock)
-- M7: an explicit id beats the booth; open(nil) near a booth goes to Online and logs the line
booth={id='B',class='C',d=2.5}
menu.open('help'); assert(menu.tab()=='help','an explicit id beats the booth'); menu.close(); clock=clock+0.15; menu.tick(clock)
menu.open(); assert(menu.tab()=='online' and logged('line: booth B (C) at 2.5 m'),'no id near a booth: Online')
menu.close(); clock=clock+0.15; menu.tick(clock)
menu.open('nope'); assert(menu.tab()=='online','an id no tab has counts as none'); menu.close(); clock=clock+0.15; menu.tick(clock)
booth=nil
-- M6: toggle answers as open
flag.fight=true; assert(select(3,menu.toggle())==T.en.hub.refused.combat,'toggle refuses as open'); flag.fight=false
assert(menu.toggle()==true and menu.is_open()); assert(menu.toggle()==true and not menu.is_open())
clock=clock+0.15; menu.tick(clock)
menu.toggle('settings'); assert(menu.tab()=='settings')
menu.open('online'); assert(menu.tab()=='online','open while open switches tab')
hovered=3; menu.nav('click'); assert(menu.tab()=='help')
-- Every listed tab ticks with the time since the last tick.
clock=clock+0.5; menu.tick(clock); assert(math.abs(help.dt-0.5)<1e-9 and online.dt==help.dt and closet_hidden.dt==nil)
-- Review 5: a key capture on the active tab takes B, LB, RB and the D-pad
settings.capturing=function() return true end; settings.capture=function(n) settings.got=n; return true end
assert(menu.capturing()==false,'not the active tab')
menu.nav('tab_left'); assert(menu.tab()=='settings' and menu.capturing()==true)
local n=#settings.words
for _,w in ipairs({'back','tab_left','tab_right','up','down','left','right'}) do menu.nav(w) end
assert(menu.tab()=='settings' and menu.is_open() and table.concat(settings.words,' ',n+1)=='back tab_left tab_right up down left right',
  'the capture takes them: no tab change, no close')
assert(menu.capture('F11')==true and settings.got=='F11'); settings.capturing=nil
menu.set('bike','off'); assert(actions.last=='set bike off')
menu.stop(); assert(not menu.is_open() and settings.forced==true,'coop off: the tab reverts at once')
-- The booth hint (U3), while closed near a booth: on a keyboard closet_key's key and the line's word (menu_key's with
-- closet_key none); on a pad SB's hint part with the D-pad Left glyph, the kit text empty.
dev=1; booth={id='B'}; menu.slow(true,booth)
assert(last_of('show line_hint')=='show line_hint true' and views.line_hint.text.s=='F1  '..T.en.line.prompt)
keys.closet_key={name='none'}; menu.slow(true,booth); assert(views.line_hint.text.s=='F5  '..T.en.line.prompt,'none')
keys.closet_key={name='F1'}
dev=4; menu.slow(true,booth); assert(views.line_hint.text.s=='F1  '..T.en.line.prompt,'a pad, no part: the kit text')
parts_ok=true; menu.slow(true,booth)
assert(hint_icon('line_hint')=='UI_DPad_Left' and views.line_hint.text.s=='','the pad shows the D-pad Left glyph')
dev=2; menu.slow(true,booth)
assert(hint_icon('line_hint')==nil and views.line_hint.text.s=='F1  '..T.en.line.prompt,'back on the keyboard')
dev=4; menu.slow(true,{word='sit'})
assert(hint_icon('line_hint')==nil and views.line_hint.text.s=='F5  '..T.en.sit,'a hall seat: menu_key sits, no glyph')
parts_ok,booth=false,nil
menu.slow(true); assert(last_of('show line_hint')=='show line_hint false')

-- No tab listed: open refuses, nothing raises.
local empty=Hub.new{kit=kit,words=function() return T.en end,settings={menu_key={name='F5'}},actions=actions,
  tabs=function() return {closet_hidden} end,combat=function() return false end,cutscene=function() return false end,
  photo=function() return false end,loading=function() return false end,booth=function() return nil end,log=log}
empty.slow(true)
local ok,why,shown,en=empty.open()
assert(ok==false and type(why)=='string' and shown==T.en.hub.refused.empty and en==T.en.hub.refused.empty)
assert(select(3,empty.toggle('online'))==T.en.hub.refused.empty and not empty.is_open())
empty.nav('tab_right'); empty.close(); empty.tick(clock); empty.slow(true); assert(empty.capture('F1')==false)

-- The kit off between two slow passes (as ui/kit/menu.lua's open and nav did): the kit turning off as it takes the
-- input refuses the open; off while open, the next word closes it forced and reaches no tab.
local off_tab=tab('online','Online')
local offm=Hub.new{kit=kit,words=function() return T.en end,settings={menu_key={name='F5'}},actions=actions,
  tabs=function() return {off_tab} end,combat=function() return false end,cutscene=function() return false end,
  photo=function() return false end,loading=function() return false end,booth=function() return nil end,log=log}
offm.slow(true)
local input=kit.input
kit.input=function(on,who) input(on,who); if on then kit_off=true end end
ok,why,shown,en=offm.open()
kit.input,kit_off=input,false
assert(ok==false and shown==T.en.refused.off and en==T.en.refused.off and not offm.is_open()
  and last_of('show sbo_menu ')=='show sbo_menu false','the kit off as it took the input: refused, closed')
assert(offm.open()==true and offm.is_open())
kit_off=true
local words=#off_tab.words
offm.nav('select')
kit_off=false
assert(not offm.is_open() and #off_tab.words==words and off_tab.forced==true,'off: closed forced, no word to the tab')
print('hub_test: ok')
