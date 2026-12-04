-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/staff/staff.lua and commands.lua on fakes: the gm= and gmr= lines read; coop gm's words as the native part's
-- gm lines (the reason as hex), refused without the stf claim and in a build without the sign-in; an action on a
-- player only when asked twice within 10 s, its first ask naming the player of that slot; each new answer said once in
-- the player's words, none from the line a new Lua load finds; the Online page's staff block; coop staff's status.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Staff=require('online.staff.staff')
local T=require('ui.text')
local W=T.en.staff

local r=Staff.read('realm=on joined=1 watch=1 signin=1\ngm=admin note=3:done msg=6f6b busy=0\ngmr=3:4c797261,4:-\n')
assert(r.role=='admin' and r.note==3 and r.word=='done' and r.msg=='ok' and not r.busy and r.watch and r.signin)
assert(r.roster[3]=='Lyra' and r.roster[4]=='')
r=Staff.read('realm=off watch=0 signin=0\ngm=- note=0:- msg=- busy=1\n')
assert(r.role==nil and r.msg==nil and r.busy and not r.watch and not r.signin and next(r.roster)==nil)
assert(Staff.read('realm=off\n')==nil)
local function says(word,msg) return Staff.text(W,{word=word,msg=msg}) end
assert(says('me','moderator')=='Staff role: Moderator.' and says('done','kicked')=='Done: kicked' and
    says('refused','no')=='Refused: no' and says('world','x')=='The world server did not answer: x')
assert(says('profile','Ana Lia\tchat #7 no end')=='Profile of Ana Lia. Sanctions in force: chat #7 no end.')
assert(says('profile','Ana Lia\t')=='Profile of Ana Lia. Sanctions in force: none.')
assert(says('slot','5')=='No player in slot 5 of your channel.' and says('unknown')==W.unknown and
    says('not_staff')==W.not_staff and says('busy')==W.busy and says('x')==nil)
-- The native part's own refusals: nothing reached the server, so neither says it did not accept.
assert(says('usage')==W.usage and says('reason')==W.reason and W.usage~=W.bad_request and W.reason~=W.bad_request)
assert(says('bad_request')==W.bad_request)

local asks,told,status,now={},{},'',1000
local s=Staff.new({ask=function(l) asks[#asks+1]=l return true end,status=function() return status end,
    tell=function(build) told[#told+1]=build(T.en) end,now=function() return now end})
local Cmd=require('online.staff.commands').new({staff=s,status=function() return status end})
-- No stf claim: coop gm asks who she is; every other word is refused with no request.
status='realm=off watch=0 signin=1\ngm=- note=5:not_staff msg=- busy=0\n'
s.tick() -- A new Lua load: the last answer is not said again.
assert(#told==0)
assert(select(2,Cmd.gm(''))=='gm me' and asks[1]=='gm me')
local ok,why=Cmd.gm('kick 3 spam')
assert(not ok and why=='coop gm: not staff' and told[1]==W.not_staff and #asks==1)
assert(s.block(T.en)==nil)
-- Staff: each word as its gm line.
status='realm=on watch=0 signin=1\ngm=moderator note=5:not_staff msg=- busy=0\ngmr=3:4c797261,7:416e61\n'
s.tick()
asks,told={},{}
assert(select(2,Cmd.gm('who 3'))=='gm who 3' and select(2,Cmd.gm('watch on'))=='realm watch on')
assert(Cmd.gm('kick 3 speed hack') and #asks==2 and told[1]=='kick slot 3 (Lyra): type the same command again '
    ..'within 10 s to confirm.')
now=now+10
assert(select(2,Cmd.gm('kick 3 speed hack'))=='gm kick 3 7370656564206861636b' and #asks==3)
assert(Cmd.gm('kick 3 speed hack') and #asks==3) -- A third time is a new first ask.
now=now+11
assert(Cmd.gm('kick 3 speed hack') and #asks==3) -- Too late: asked again.
-- Slot 3 changed hands between the two asks: the new player is named first, nothing is sent.
status='realm=on watch=0 signin=1\ngm=moderator note=5:not_staff msg=- busy=0\ngmr=3:416e61,7:416e61\n'
s.tick()
told={}
assert(Cmd.gm('kick 3 speed hack') and #asks==3 and told[1]=='kick slot 3 (Ana): type the same command again '
    ..'within 10 s to confirm.')
assert(select(2,Cmd.gm('kick 3 speed hack'))=='gm kick 3 7370656564206861636b' and #asks==4)
status='realm=on watch=0 signin=1\ngm=moderator note=5:not_staff msg=- busy=0\ngmr=3:4c797261,7:416e61\n'
s.tick()
asks={}
local function twice(text)
    Cmd.gm(text)
    local _,line=Cmd.gm(text)
    return line
end
assert(twice('name reset 7 rude name')=='gm name_reset 7 72756465206e616d65')
assert(twice('warn 3 4.2 spam')=='gm warn 3 4.2 7370616d' and twice('note 3 1 x')=='gm note 3 1 78')
assert(twice('mute 3 24h 4.1 insults')=='gm mute 3 24h 4.1 696e73756c7473')
assert(twice('ban 7 permanent 2 cheat')=='gm ban 7 permanent 2 6368656174')
assert(twice('unban 12 appeal ok')=='gm unban 12 61707065616c206f6b')
assert(twice('weather end 4 done')=='gm weather_end 4 646f6e65')
assert(twice('weather xion storm 10 80 event test')=='gm weather xion storm 10 80 6576656e742074657374')
assert(twice('weather xion storm 10 event')=='gm weather xion storm 10 0 6576656e74')
-- A first word over 100 is no peak: it stays in the reason.
assert(twice('weather xion storm 10 150 lux')=='gm weather xion storm 10 0 313530206c7578')
for _,bad in ipairs({'kick 3','kick x why','who','who x','watch','teleport 3 x','mute 3 24h'}) do
    local okb,whyb=Cmd.gm(bad)
    assert(not okb and whyb==Staff.USE,bad)
end
-- Each new answer said once.
status='realm=on watch=1 signin=1\ngm=moderator note=6:profile msg=4c797261096368617420233720'
    ..'6e6f20656e64 busy=0\ngmr=3:4c797261\n'
told={}
s.tick()
s.tick()
assert(#told==1 and told[1]=='Profile of Lyra. Sanctions in force: chat #7 no end.')
-- The staff block: role, watch, one row a player; presses ask.
asks={}
local b=s.block(T.en)
assert(b.id=='staff' and b.label=='Staff' and #b.rows==3 and b.rows[1].shown=='Moderator' and
    b.rows[2].shown=='On' and b.rows[2].kind=='rolling' and b.rows[3].text=='Slot 3' and b.rows[3].shown=='Lyra')
assert(b.rows[2].press()==true and asks[1]=='realm watch off' and b.rows[3].press()==true and asks[2]=='gm who 3')
-- While a staff request runs, a player's row refuses with no request.
local kept=status
status='realm=on watch=1 signin=1\ngm=moderator note=6:profile msg=- busy=1\ngmr=3:4c797261\n'
local busy_ok,busy_note=s.block(T.en).rows[3].press()
assert(busy_ok==false and busy_note==W.busy and #asks==2)
status=kept
-- coop staff: the gm= line. A build without the sign-in refuses coop gm.
assert(select(2,Cmd.staff())=='gm=moderator note=6:profile msg=4c797261096368617420233720'..'6e6f20656e64 busy=0')
assert(not Cmd.staff('nope'))
status='realm=off watch=0 signin=0\ngm=- note=0:- msg=- busy=0\n'
assert(select(2,Cmd.gm(''))==Staff.REFUSED)
-- G7's teleport. The answers' texts: elsewhere names the region of core/regions.lua (else the hash), the others theirs.
assert(Staff.region(0x77c240fe)=='xion' and Staff.region(0x398d75b1)=='matrix13' and Staff.region(5)=='00000005')
assert(says('elsewhere','77c240fe 2')=='That player is on another map (xion, channel 2). Go there first, then try again.')
assert(says('absent')==W.tp_absent and says('no_seat')==W.tp_no_seat and says('no_place')==W.tp_no_place)
for _,why in ipairs({'group','not_host','no_channel','cooldown','busy','full'}) do
    assert(says('move',why)==W['tp_move_'..why] and W['tp_move_'..why],why)
end
assert(says('tp','77c240fe 1 2 3 4 0 1')==nil) -- A place is acted on, never said.
-- coop gm tp <slot|steamid>: confirmed as an action, named with the hidden watch; then its answer acted on once.
local clock,places,logs,map=5000,{},{},0x77c240fe
local placed,refused,kind=true,'a cutscene plays','busy'
local p=Staff.new({ask=function(l) asks[#asks+1]=l return true end,status=function() return status end,
    tell=function(build) told[#told+1]=build(T.en) end,now=function() return clock end,
    log=function(m) logs[#logs+1]=m end,map=function() return map end,
    place=function(x,y,z,yaw)
        places[#places+1]={x,y,z,yaw}
        if placed then return true,'spot' end
        return false,refused,kind
    end})
local P=require('online.staff.commands').new({staff=p,status=function() return status end})
local function staff_line(note,word,msg)
    return 'realm=on watch=0 signin=1\ngm=moderator note='..note..':'..word..' msg='..(msg and msg:gsub('.',function(c) return ('%02x'):format(c:byte()) end) or '-')
        ..' busy=0\ngmr=3:4c797261\n'
end
status=staff_line(9,'tp','77c240fe 10 20 30 40 0 1')
p.tick() -- A new Lua load: the place the native part holds is not acted on.
assert(#places==0)
asks,told={},{}
-- A tp not confirmed sends nothing: a place that comes then is not acted on.
assert(P.gm('tp 3') and #asks==0)
status=staff_line(100,'tp','77c240fe 10 20 30 40 0 1')
p.tick()
assert(#places==0 and logs[#logs]:find('no ask'))
clock=clock+11
told={}
assert(P.gm('tp 3') and #asks==0 and told[1]=='teleport to slot 3 (Lyra), watch off: type the same command again '
    ..'within 10 s to confirm.',told[1])
assert(select(2,P.gm('tp 3'))=='gm tp 3' and asks[1]=='gm tp 3')
clock=clock+3
status=staff_line(101,'tp','77c240fe -1200 20 -30 359 1 3')
p.tick()
p.tick()
assert(#places==1 and places[1][1]==-1200 and places[1][2]==20 and places[1][3]==-30 and places[1][4]==359)
assert(told[#told]=='Teleport to slot 3 (Lyra) asked.',told[#told])
-- The same answer again (a new note with no ask since) moves nothing.
status=staff_line(11,'tp','77c240fe 1 2 3 4 0 1')
p.tick()
assert(#places==1 and logs[#logs]:find('no ask'))
-- A SteamID of 17 digits, the hidden watch on; travel.place refuses: tp_busy.
status='realm=on watch=1 signin=1\ngm=admin note=11:tp msg=- busy=0\ngmr=3:4c797261\n'
p.tick()
told={}
P.gm('tp 76561198000000001')
assert(told[1]=='teleport to 76561198000000001, watch on: type the same command again within 10 s to confirm.')
assert(select(2,P.gm('tp 76561198000000001'))=='gm tp 76561198000000001')
placed=false
status=staff_line(12,'tp','77c240fe 1 2 3 4 0 1')
p.tick()
assert(#places==2 and told[#told]==W.tp_busy)
-- A refusal that is not the moment's (the engine, a fault): tp_failed, not the busy text.
refused,kind='the engine refused the place (FindTeleportSpot)',nil
P.gm('tp 3'); P.gm('tp 3')
status=staff_line(20,'tp','77c240fe 1 2 3 4 0 1')
p.tick()
assert(#places==3 and told[#told]==W.tp_failed and logs[#logs]:find('engine refused'),told[#told])
refused,kind='a cutscene plays','busy'
-- Later than 15 s after the ask: nothing moves.
placed=true
P.gm('tp 3'); P.gm('tp 3')
clock=clock+16
status=staff_line(13,'tp','77c240fe 1 2 3 4 0 1')
p.tick()
assert(#places==3 and logs[#logs]:find('nothing moved'))
-- Her realm map changed since the ask: elsewhere with the answer's map and the player's channel, nothing moves.
P.gm('tp 3'); P.gm('tp 3')
map=0x398d75b1
status=staff_line(14,'tp','77c240fe 1 2 3 4 1 6')
told={}
p.tick()
assert(#places==3 and told[1]=='That player is on another map (xion, channel 6). Go there first, then try again.')
-- The server's refusals said as text; no place.
status=staff_line(15,'elsewhere','398d75b1 7')
p.tick()
assert(told[2]=='That player is on another map (matrix13, channel 7). Go there first, then try again.' and #places==3)
status=staff_line(16,'move','cooldown')
p.tick()
assert(told[3]==W.tp_move_cooldown)
-- tp with a bad word: usage.
for _,bad in ipairs({'tp','tp x','tp 3 4'}) do assert(select(2,P.gm(bad))==Staff.USE,bad) end
-- The block's player row names both commands.
assert(s.block(T.en).rows[3].desc=="Type coop gm who 3 for this player's profile. Type coop gm tp 3 to teleport to them.")
print('staff_test ok')
