-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/mmo/mmo.lua and rule.lua on fakes: the realm= line read; the map hash sent once per map, 0 on the title screen;
-- EVE's place sent only while realm is on; each new notice said once in the player's words, none from the line a new
-- Lua load finds; state() with the weather region of a realm region; coop realm's words.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Rule=require('online.mmo.rule')
local Mmo=require('online.mmo.mmo')
local T=require('ui.text')

local r=Rule.read('auth=off 0 0 0\nrealm=on joined=1 map=77c240fe r=77c240fe ch=3 n=20 rtt=4 mid=16 far=4 err=- '
    ..'note=2:joined until=0\nlast=x\n')
assert(r.phase=='on' and r.joined and r.map==2009219326 and r.channel==3 and r.roster==20 and r.rtt==4 and r.mid==16 and
    r.far==4 and r.err=='-' and r.note==2 and r.word=='joined' and r['until']==0 and r.signin)
assert(not Rule.read('realm=off note=0:- until=0 signin=0').signin and Rule.read('realm=off signin=1').signin)
assert(Rule.read('mod=x\n')==nil and Rule.read(nil)==nil)
assert(Rule.map(nil)==0 and Rule.map('/game/lobby/lobby')==0 and Rule.map('/game/sbo_world/xion_p')==2009219326)
assert(Rule.wx(2009219326)==4 and Rule.wx(3786820721)==4 and Rule.wx(1)==nil) -- Both Xions: weather region xion.
assert(Rule.yaw(-90)==270 and Rule.yaw(359.6)==0 and Rule.yaw(0.4)==0)

local asks,told,status,map,eve={},{},'',nil,{}
local function line(phase,note,word,until_)
    status='realm='..phase..' joined='..(phase=='on' and '1' or '0')..' map=77c240fe r=77c240fe ch=2 n=0 rtt=0 mid=0 '
        ..'far=0 err=- note='..note..':'..word..' until='..(until_ or 0)
end
local m=Mmo.new({ask=function(l) asks[#asks+1]=l return true end,status=function() return status end,
    her=function() return map and eve or nil end,map_of=function() return map end,
    place=function() return 100.4,-200.6,3000,-90 end,
    tell=function(build) told[#told+1]=build(T.en) end,log=print})
status='realm=off joined=0 map=00000000 r=00000000 ch=0 n=0 rtt=0 mid=0 far=0 err=- note=3:lost until=0'
m.tick() -- A new Lua load: the native part's last notice is not said again; its map 0 is EVE's (none).
assert(#asks==0 and #told==0)
map='/game/sbo_world/xion_p'
m.tick()
m.tick()
assert(#asks==1 and asks[1]=='realm map 2009219326') -- Once per map; no place while realm is off.
line('signing',3,'lost')
m.tick()
assert(asks[2]=='realm at 100 -201 3000 270' and #told==0)
line('on',4,'joined')
m.tick()
assert(told[1]=='Joined the shared world, channel 2.' and m.state().joined and m.state().wx==4 and
    m.state().region==2009219326 and m.state().channel==2)
m.tick()
assert(#told==1)
line('closed',5,'banned',1798675200)
m.tick()
assert(told[2]=='SBO has banned this account from the shared world. End of the ban: 2026-12-31.')
line('closed',6,'banned',0)
m.tick()
assert(told[3]=='SBO has banned this account from the shared world. End of the ban: none.')
line('closed',7,'no_region')
m.tick()
assert(told[4]=='No shared world on this map.' and not m.state().joined)
map=nil
m.tick()
assert(asks[#asks]=='realm map 0')

asks={}
-- A build without the SBO sign-in (signin=0) refuses realm on here, as its native part does.
local kept=status
status=kept..' signin=0'
local refused,why=m.command('on')
assert(not refused and why==Mmo.REFUSED and #asks==0)
status=kept..' signin=1'
assert(select(2,m.command('on'))=='realm on' and asks[1]=='realm on')
status=kept
asks={}
assert(select(2,m.command('on'))=='realm on' and asks[1]=='realm on')
assert(m.command('off') and asks[2]=='realm off')
local ok,text=m.command('status')
assert(ok and text:match('^realm=closed joined=0 map=77c240fe'))
assert(not m.command('maybe'))
-- realm with: a 17-digit SteamID or off, nothing else (the one-PC test of a member bot).
asks={}
assert(select(2,m.command('with','76561198100000001'))=='realm with 76561198100000001' and
    asks[1]=='realm with 76561198100000001')
assert(m.command('with','off') and asks[2]=='realm with off')
assert(not m.command('with') and not m.command('with','123') and not m.command('on','x') and #asks==2)
-- Her SBO name: the name= line read; coop name asks it, coop name <pseudo> sends its bytes as hex (spaces and any
-- script kept), refuses over 48 bytes with the length words, refuses in a build without the sign-in; each new answer
-- said once in the player's words, none from the line a new Lua load finds; the Online page's block.
local nl=Rule.read_name('realm=off signin=1\nname=set shown=416e61204c6961 next=1796000000 note=4:set why=- '
    ..'until=0 busy=0\n')
assert(nl.state=='set' and nl.name=='Ana Lia' and nl.next==1796000000 and nl.note==4 and nl.word=='set' and
    nl.why=='-' and nl['until']==0 and not nl.busy)
assert(Rule.read_name('name=- shown=- next=0 note=0:- why=- until=0 busy=1').name==nil and Rule.read_name('x')==nil)
assert(Rule.unhex('4') ==nil and Rule.unhex('4G')==nil and Rule.hex('é ')=='c3a920' and Rule.unhex('c3a920')=='é ')
local W=T.en.sboname
local function said(word,extra)
    local info={word=word,state='set',name='Lyra',why='-',['until']=0}
    for k,v in pairs(extra or {}) do info[k]=v end
    return Rule.name_text(W,info)
end
assert(said('shown')=='Your SBO name: Lyra.' and said('shown',{state='none',name=nil})==W.empty and
    said('shown',{state='reset',name=nil})==W.reset and said('shown',{state='sanctioned'})==W.sanction)
assert(said('set')=='Your SBO name is now Lyra.' and said('name_invalid',{why='digits'})==W.digits and
    said('name_invalid')==W.chars and said('name_taken')==W.taken and said('name_reserved')==W.reserved and
    said('name_blocked')==W.blocked and said('name_sanction')==W.sanction and said('rate_limited')==W.rate_limited
    and said('refused')==W.refused and said('unreachable')==W.unreachable and said('busy')==nil)
assert(said('too_soon',{['until']=1798675200})=='You can change your name again on 2026-12-31.')
asks,told={},{}
status='realm=off signin=1\nname=- shown=- next=0 note=7:name_taken why=- until=0 busy=0'
m.tick() -- A new Lua load: the native part's last name answer is not said again.
assert(#told==0)
assert(select(2,m.name(''))=='name asked' and asks[1]=='realm name')
assert(select(2,m.name('Ana Lia'))=='name check asked' and asks[2]=='realm name 416e61204c6961')
local long,why_long=m.name(('a'):rep(49))
assert(not long and why_long:find('48 bytes') and told[1]==W.length and #asks==2)
status='realm=off signin=1\nname=set shown=416e61204c6961 next=0 note=8:set why=- until=0 busy=0'
m.tick()
m.tick()
assert(#told==2 and told[2]=='Your SBO name is now Ana Lia.')
local block=m.name_block(T.en)
assert(block.id=='sboname' and block.label=='SBO name' and block.rows[1].text=='Name' and
    block.rows[1].shown=='Ana Lia' and block.rows[1].desc==W.about)
assert(block.rows[1].press()==true and asks[#asks]=='realm name')
-- A change not allowed yet: the row says the day of her next one.
status='realm=off signin=1\nname=set shown=416e61204c6961 next=4102444800 note=8:set why=- until=0 busy=0'
m.tick()
assert(m.name_block(T.en).rows[1].desc==W.about..' '..W.too_soon:format('2100-01-01'))
status='realm=off signin=1\nname=- shown=- next=0 note=8:set why=- until=0 busy=1'
m.tick()
block=m.name_block(T.en)
assert(block.rows[1].shown==W.unknown and select(2,block.rows[1].press())==W.busy)
status='realm=off signin=0\nname=- shown=- next=0 note=8:set why=- until=0 busy=0'
assert(m.name_block(T.en)==nil and select(2,m.name('Lyra'))==Mmo.NAME_REFUSED)

-- A name checked alone (the creator's Identity tab): its bytes as hex; its answer read from the name= line.
asks={}
status='realm=off signin=1\nname=set shown=4c797261 next=0 note=9:free why=- until=0 busy=0'
assert(m.name_check('Ana Lia')==true and asks[1]=='realm name check 416e61204c6961')
local nc,why_nc=m.name_check(('a'):rep(49))
assert(not nc and why_nc:find('48 bytes') and #asks==1)
assert(not m.name_check('') and not m.name_check(nil) and #asks==1)
local ns=m.name_state()
assert(ns.word=='free' and ns.note==9 and ns.name=='Lyra' and not ns.busy)
status='realm=off signin=0\nname=- shown=- next=0 note=9:free why=- until=0 busy=0'
assert(select(2,m.name_check('Lyra'))==Mmo.NAME_REFUSED and #asks==1)
status='auth=off 0 0 0'
assert(m.name_state()==nil)

-- Her stored character (online/mmo/character.h): the chr= line read; asked with no id, set with one.
local cl=Rule.read_character('realm=off signin=1\nname=- shown=- next=0 note=0:- why=- until=0 busy=0\n'..
    'chr=set id=lily_rainy note=3:set busy=1\ngm=-')
assert(cl.state=='set' and cl.id=='lily_rainy' and cl.note==3 and cl.word=='set' and cl.busy)
cl=Rule.read_character('chr=- id=- note=0:- busy=0')
assert(cl.state=='-' and cl.id==nil and cl.note==0 and cl.word=='-' and not cl.busy)
assert(Rule.read_character('realm=off signin=1')==nil and Rule.read_character(nil)==nil)
asks={}
status='realm=off signin=1\nchr=none id=- note=2:character_unknown busy=0'
assert(m.character()==true and asks[1]=='realm character')
assert(m.character('lily_stargazer')==true and asks[2]=='realm character lily_stargazer')
for _,bad in ipairs({'Kaya','lily-yorha','',('a'):rep(33),'kaya eve'}) do
    local ok,why_bad=m.character(bad)
    assert(not ok and why_bad==Mmo.CHARACTER_BAD)
end
assert(#asks==2)
local cs=m.character_state()
assert(cs.state=='none' and cs.id==nil and cs.note==2 and cs.word=='character_unknown')
status='realm=off signin=0\nchr=- id=- note=0:- busy=0'
assert(select(2,m.character('kaya'))==Mmo.CHARACTER_REFUSED and select(2,m.character())==Mmo.CHARACTER_REFUSED)
assert(#asks==2)
status=''
assert(m.character_state()==nil)

-- The worn character's look on the realm wire: a whole number from 0 (EVE) to 2^32-1, no sign-in needed.
asks={}
assert(m.look(0)==true and asks[1]=='realm look 0')
assert(m.look(13)==true and asks[2]=='realm look 13' and m.look(4294967295)==true)
for _,bad in ipairs({-1,4294967296,1.5,'3',nil}) do
    local ok,why_look=m.look(bad)
    assert(not ok and why_look==Mmo.LOOK_BAD)
end
assert(#asks==3)
-- coop realm spike is gone with the realm bodies (S6): the word is refused with the use line. Each tick ends with
-- the realm bodies' pass (o.bodies).
local passes=0
local ms=Mmo.new({ask=function(l) asks[#asks+1]=l return true end,status=function() return '' end,
    her=function() return nil end,map_of=function() end,bodies=function() passes=passes+1 end})
asks={}
local ok_spike,why_spike=ms.command('spike')
assert(not ok_spike and why_spike==Mmo.USE and not ms.command('spike','300') and #asks==0)
ms.tick()
ms.tick()
assert(passes==2,'the bodies pass runs at each tick: '..passes)

-- The realm sender: coop realm probe on|off; each new realm_outfit gen sends one realm outfit <hex> (acts/items.lua's
-- record, the ItemTable read through o.item_rows), the same gen none; realm at's three extra words: the state bits and
-- the stance from o.at_state, the newest gun shot from o.shot as <clip id>,<ms since> once, then -.
asks={}
assert(select(2,m.command('probe','on'))=='realm probe on' and asks[1]=='realm probe on')
assert(m.command('probe','off') and asks[2]=='realm probe off')
assert(not m.command('probe') and not m.command('probe','maybe') and #asks==2)
-- coop realm mirror <0-18>|off: the mirror slot's look (online/mmo/bodies/feed.h) asked of the native part.
asks={}
assert(select(2,m.command('mirror','3'))=='realm mirror 3' and asks[1]=='realm mirror 3')
assert(m.command('mirror','0') and m.command('mirror','18') and m.command('mirror','off'))
assert(asks[2]=='realm mirror 0' and asks[3]=='realm mirror 18' and asks[4]=='realm mirror off')
for _,bad in ipairs({'19','-1','x','on','1.5',''}) do
    local ok,why_mirror=m.command('mirror',bad)
    assert(not ok and why_mirror==Mmo.USE,bad)
end
assert(not m.command('mirror') and #asks==4)
-- coop realm bench and benchset (DESIGN 13): through commands.lua's third word (main/input.lua passes coop and 7
-- words) to the native part; post, hair, springs and cold to the bodies' pass (o.bench), sounds the native part's
-- alone; bench off sets every switch back on.
do
    local benched={}
    local mb=Mmo.new({ask=function(l) asks[#asks+1]=l return true end,status=function() return '' end,
        her=function() return nil end,map_of=function() end,bench=function(s) benched[#benched+1]=s end})
    local c=require('online.mmo.commands').new({realm=mb})
    asks={}
    assert(select(2,c.realm('bench','32','mix'))=='realm bench 32 mix' and asks[1]=='realm bench 32 mix')
    assert(select(2,c.realm('benchset','ring','40'))=='realm benchset ring 40' and asks[2]=='realm benchset ring 40')
    assert(#benched==0,'ring is the native part\'s')
    assert(c.realm('bench','0') and asks[3]=='realm bench 0' and c.realm('bench','64','simple'))
    assert(c.realm('benchset','look','mix') and c.realm('benchset','acts','8') and c.realm('benchset','sounds','off'))
    assert(#benched==0 and asks[7]=='realm benchset sounds off')
    assert(c.realm('benchset','post','off') and benched[1].post==false and benched[1].hair==nil)
    assert(c.realm('benchset','springs','off') and benched[2].post==false and benched[2].springs==false)
    assert(c.realm('benchset','cold','on') and benched[3].cold==true)
    assert(c.realm('bench','off') and asks[#asks]=='realm bench off' and next(benched[4])==nil)
    local n=#asks
    for _,bad in ipairs({{'bench'},{'bench','65'},{'bench','-1'},{'bench','3','far'},{'bench','off','mix'},
        {'benchset'},{'benchset','ring'},{'benchset','ring','0'},{'benchset','ring','301'},{'benchset','acts','9'},
        {'benchset','look','19'},{'benchset','post','1'},{'benchset','speed','3'},{'mirror','3','4'}}) do
        assert(not c.realm(bad[1],bad[2],bad[3]),table.concat(bad,' '))
    end
    assert(#asks==n and #benched==4)
end
local fl=Rule.read_outfit('realm=off signin=1\nrealm_outfit gen=3 suit=A hair=B ear=- face=- colours=0,3,-1,300 '
    ..'pony=1 player=1\n')
assert(fl.gen==3 and fl.suit=='A' and fl.hair=='B' and fl.ear=='-' and fl.colours[3]==-1 and fl.colours[4]==300 and
    fl.pony==1 and fl.player)
assert(Rule.read_outfit('realm=off')==nil and Rule.read_outfit('realm_outfit gen=x colours=1,2,3,4')==nil)
local rows=0
local f=Mmo.new({ask=function(l) asks[#asks+1]=l return true end,status=function() return status end,
    her=function() return map and eve or nil end,map_of=function() return map end,
    place=function() return 100.4,-200.6,3000,-90 end,tell=function() end,log=function() end,
    item_rows=function() rows=rows+1 return {A=101,B=202} end,at_state=function() return 36,1 end,
    shot=function() return 512,1.0 end,clock=function() return 1.7 end})
asks={}
map=nil
status='realm=off signin=1\nrealm_outfit gen=1 suit=A hair=B ear=- face=- colours=0,3,255,300 pony=1 player=1'
f.tick()
assert(#asks==1 and asks[1]=='realm outfit 010100000003ffff65000000ca0000000000000000000000' and rows==1)
f.tick()
assert(#asks==1) -- The same gen: nothing.
status=status:gsub('gen=1 suit=A','gen=2 suit=B')
f.tick()
assert(#asks==2 and asks[2]=='realm outfit 010100000003ffffca000000ca0000000000000000000000' and rows==1)
map='/game/sbo_world/xion_p'
status='realm=on joined=1 map=77c240fe r=77c240fe ch=2 n=0 rtt=0 mid=0 far=0 err=- note=0:- until=0'
asks={}
f.tick()
assert(#asks==1 and asks[1]=='realm at 100 -201 3000 270 36 1 512,700') -- The native part holds this map.
-- A shot of clip id 400 seen 120 ms before the realm at: sent once with its wait, then -; a wait past 65535 ms
-- saturates (the native part keeps no start for it).
local shot,clock_now={400,5.0},5.12
local g=Mmo.new({ask=function(l) asks[#asks+1]=l return true end,status=function() return status end,
    her=function() return eve end,map_of=function() return map end,
    place=function() return 100.4,-200.6,3000,-90 end,tell=function() end,log=function() end,
    item_rows=function() return {} end,at_state=function() return 0,1 end,
    shot=function() local s=shot; shot=nil; if s then return s[1],s[2] end end,clock=function() return clock_now end})
asks={}
g.tick()
assert(asks[#asks]=='realm at 100 -201 3000 270 0 1 400,120','the shot: '..tostring(asks[#asks]))
g.tick()
assert(asks[#asks]=='realm at 100 -201 3000 270 0 1 -','the shot is sent once: '..tostring(asks[#asks]))
shot,clock_now={1823,1.0},80.0
g.tick()
assert(asks[#asks]=='realm at 100 -201 3000 270 0 1 1823,65535')
print('online.mmo mmo_test ok')
