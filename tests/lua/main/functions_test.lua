-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- main/functions.lua: the function wheel's page from the modules' entries (an off or absent one blank), the open,
-- its refusals and the run at the release.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local F,T,STUB=require('main.functions'),require('ui.text'),require('main.loader').STUB
local runs,said,logs={},{},{}
local M={gunmode_wheel={title=function(w) return w.row.gun_mode end,run=function() runs[#runs+1]='gun'; return true,'on' end},
    bike_wheel=STUB,sboxion_wheel={title=function() return 'X' end,run=function() return false,'no pak','Needs pak' end}}
local function entry(n) return M[n] end
assert(F.NAMES[5]=='chat_wheel','the chat keyboard has its slot')
local p=F.page(entry,T.en)
assert(#p.slots==6 and p.slots[1].id=='gunmode_wheel' and p.slots[1].label=='Gun mode')
assert(p.slots[2]==false,'An off module: blank')
assert(p.slots[3].id=='sboxion_wheel' and p.slots[4]==false and p.slots[5]==false and p.slots[6]==false)
M.bike_wheel={title=function() error('boom') end}
assert(F.page(entry,T.en).slots[2]==false,'A title that raises: blank')
local spec,why
local wheel={is_open=function() return false end,open=function(s) spec=s; return true end}
local f=F.new({wheel=function() return wheel end,words=function() return T.en end,entry=entry,
    guard=function() return why end,log=function(m) logs[#logs+1]=m end,say=function(t) said[#said+1]=t end})
f.press('pad')
assert(spec.device=='pad' and spec.dpad=='right' and spec.title==T.en.functions.title and spec.guard()==nil)
spec.closed('release','gunmode_wheel',1); assert(runs[1]=='gun' and #said==0)
spec.closed('release','sboxion_wheel',1); assert(said[#said]=='Needs pak')
M.camp_wheel={title=function() return 'C' end,run=function() return true,'last camp: going','Going.' end}
spec.closed('release','camp_wheel',1); assert(said[#said]=='Going.','A success with shown: said')
M.camp_wheel=nil
M.gunmode_wheel=STUB; spec.closed('release','gunmode_wheel',1)
assert(#runs==1 and #said==2 and logs[#logs]:find('off'),'Off since the open: nothing run, nothing said')
spec.closed('cancelled',nil,1); assert(#runs==1)
f.press('key',1); assert(spec.device=='key' and spec.key==1)
-- The entry hears the device that opened the wheel (the chat's: the pad keyboard only for a pad); shown false: a quiet
-- refusal, nothing said.
local heard
M.chat_wheel={title=function() return 'Chat' end,run=function(d) heard=d; return false,'chat: not opened',false end}
local n=#said
spec.closed('release','chat_wheel',1); assert(heard=='key' and #said==n,'key: heard, a quiet refusal not said')
f.press('pad'); spec.closed('release','chat_wheel',1); assert(heard=='pad' and #said==n)
M.chat_wheel=nil
why='a fight'; spec=nil; f.press('pad'); assert(spec==nil and said[#said]==T.en.functions.busy)
why=nil; wheel.open=function() return false,'world','our UI is not up' end
f.press('pad'); assert(said[#said]==T.en.functions.world)
-- The fight read (main/ui.lua's guard) while the wheel stays open: each frame asks, the read runs once a second.
local now,reads,fighting=0,0,false
local fight=F.every(F.FIGHT,function() reads=reads+1; return fighting end,function() return now end)
assert(F.FIGHT==1 and fight()==false and reads==1)
for _=1,150 do now=now+1/60; fight() end -- 2.5 s of frames.
assert(reads==3,'Once a second: '..reads)
fighting=true
now=now+0.4; assert(fight()==false and reads==3,'Its last answer until the second is up')
now=now+0.2; assert(fight()==true and reads==4)
print('functions_test ok')
