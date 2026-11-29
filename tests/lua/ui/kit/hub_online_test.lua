-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/hub_online.lua over fakes: the row list by state, the focus (first selectable row, header skip, wrap, clamp),
-- the select paths (away, in place with a confirm, quick and lobby menu), the status and detail lines, the mouse
-- (a click, and a hover that takes the focus only when the mouse moved), the leave, back and hints.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local T=require('ui.text')
local O=require('ui.kit.hub_online')

local function ids(rows) local t={} for _,r in ipairs(rows) do t[#t+1]=r.head and 'head:'..r.head or r.id end return table.concat(t,' ') end
assert(ids(O.list({mode='none',chat=false},{quick=true}))=='head:session host find join_code')
assert(ids(O.list({mode='none'},{lobby=true}))=='head:session host find join_code lobby_menu')
assert(ids(O.list({mode='host',chat=true,code='0CS',stranger={id='9',name='S'}},{quick=true}))
  =='head:session leave invite copy remove head:chat chat quick')
assert(ids(O.list({mode='guest',chat=true},{}))=='head:session leave head:chat chat')
assert(ids(O.list({mode='guest',chat=true},{quick=true}))=='head:session leave head:chat chat quick')

local mode,booth,lobby,hover,got,dropped='none',nil,false,nil,nil,0
local calls={}
local rows={draw=function(s,f,d,st) got={s=s,f=f,d=d,st=st} end,drop=function() dropped=dropped+1 end,
  hovered=function() return hover end}
local actions={}
actions.away=function(a) actions.away_got=a end
actions.act=function(a) actions.acted=a; if a=='confirm_leave' then return true,'Select again within 3 s to leave.' end return true end
local link={mode=function() return mode end,friend=function() return nil end,others=function() return 0 end,
  members=function() return {} end,stranger=function() return nil end,summary=function() return 'Co-op: not in a session.' end}
local chat={notice=function() return nil end}
local ctx=function() return {mode=mode,chat=false,values={}} end
local tab=O.new{rows=rows,link=link,words=function() return T.en end,ctx=ctx,actions=actions,chat=chat,
  booth=function() return booth end,quick=function() calls[#calls+1]='quick' end,
  lobby_menu={shown=function() return lobby end,open=function() calls[#calls+1]='lobby' end},
  close=function() calls[#calls+1]='close' end,log=function() end}
assert(tab.id=='online' and tab.title(T.en)=='Online' and tab.enter()==nil)
tab.draw(); assert(got.s[1].label=='SESSION' and got.s[1].kind=='header' and got.s[2].label=='Host a session' and got.f==2,
  'focus starts on the first selectable row')
assert(got.st=='' and got.d=='Co-op: not in a session.','away from a booth: no status, the summary in the detail')
tab.nav('up'); tab.draw(); assert(got.s[got.f].label=='Join with a code','up skips the header and wraps')
tab.nav('select'); assert(calls[1]=='close' and actions.away_got=='join_code')
mode='host'; tab.nav('down') -- the list shrank under the focus: it clamps, then wraps onto Leave
tab.draw(); assert(got.s[got.f].label==T.en.row.leave,'clamped, then down wraps over the header')
tab.nav('select'); assert(actions.acted=='confirm_leave'); tab.draw(); assert(got.d=='Select again within 3 s to leave.')
tab.nav('select'); assert(actions.acted=='leave')
mode='none'; booth={id='B'}; tab.draw(); assert(got.st==T.en.line.free and got.d=='Co-op: not in a session.','near a booth: the line in the status')
lobby=true; tab.draw(); hover=#got.s; tab.nav('click'); assert(calls[#calls-1]=='close' and calls[#calls]=='lobby')
hover=1; tab.nav('click'); assert(calls[#calls]=='lobby' and #calls==3,'a click on a header does nothing')

-- The mouse: a slot it moved onto takes the focus after HOVER s; one it rests on never does.
tab.enter(); tab.draw(); assert(got.f==2)
hover=4; tab.tick(O.HOVER); tab.draw(); assert(got.f==2,'the first look only records the slot')
hover=3; tab.tick(O.HOVER/2); tab.draw(); assert(got.f==2,'not due yet')
tab.tick(O.HOVER); tab.draw(); assert(got.f==3,'the mouse moved onto slot 3')
tab.nav('up'); tab.tick(O.HOVER); tab.draw(); assert(got.f==2,'a resting mouse does not take the focus back')
hover=1; tab.tick(O.HOVER); tab.draw(); assert(got.f==2,'a header never takes the focus')

-- Chat and quick replies; the note a row gave wins over the chat's notice.
mode='guest'
local chatting=true
ctx=function() return {mode=mode,chat=chatting,values={}} end
tab=O.new{rows=rows,link=link,words=function() return T.en end,ctx=ctx,actions=actions,chat={notice=function() return 'new line' end},
  booth=function() return nil end,quick=function() calls[#calls+1]='quick' end,close=function() calls[#calls+1]='close' end,log=function() end}
tab.enter(); tab.draw(); assert(got.d=='new line' and got.s[3].label=='CHAT' and got.s[5].label==T.en.hub.quick)
tab.nav('up'); tab.nav('select'); assert(calls[#calls]=='quick' and calls[#calls-1]=='close')
tab.nav('up'); tab.nav('select'); assert(actions.away_got=='chat')
local left; tab.leave(function(ok) left=ok end); assert(left==true)
assert(tab.nav('back')=='close' and tab.hints()==nil)
local n=dropped; tab.drop(); assert(dropped==n+1)
tab.tick(O.HOVER); tab.tick(O.HOVER) -- a dropped tab does not look at the mouse
print('ok')
