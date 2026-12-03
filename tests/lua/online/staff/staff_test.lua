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
    says('not_staff')==W.not_staff and says('usage')==W.bad_request and says('busy')==W.busy and says('x')==nil)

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
print('staff_test ok')
