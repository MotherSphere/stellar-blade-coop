-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/hub_shop.lua over fakes: the rows, the lock, close then open once the input is back, a refusal said, wrap,
-- click, sounds, leave, back.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local T=require('ui.text')
local HubShop=require('ui.kit.hub_shop')
local W=T.en

local R={drops=0}
local rows={draw=function(s,f,d) R.rows,R.focus,R.detail=s,f,d end,drop=function() R.drops=R.drops+1 end,
  hovered=function() return R.hover end}
local function shop(id) local s={id=id,calls=0,answer={true,'opening'}}
  s.open=function() s.calls=s.calls+1; return s.answer[1],s.answer[2] end return s end
local team,night=shop('team'),shop('night')
local list,slot_ok={team,night},true
local sounds,held,said={},false,{}
local tab=HubShop.new{rows=rows,words=function() return W end,shops=function() return list end,
  coop_slot=function() return slot_ok,'x' end,sound=function(n) sounds[#sounds+1]=n end,
  held=function() return held end,say=function(t) said[#said+1]=t end}
-- Select closes the menu; the open waits until the menu gave the game's input back (held false), then runs once.
local function picked() held=true; local r=tab.nav('select'); tab.tick(0); local before=team.calls+night.calls
  held=false; tab.tick(0); tab.tick(0); return r,before end

list={}; assert(tab.title(W)==nil)
list={team,night}; assert(tab.title(W)==W.hub.tabs.shop)
assert(tab.hints()==nil); tab.tick(1)

assert(tab.enter()==nil); tab.draw()
assert(R.rows[1].kind=='option' and R.rows[1].label=='Team shop' and R.rows[2].label=='Night Operation shop')
assert(R.rows[1].value=='' and R.rows[1].id=='team' and R.focus==1)

slot_ok=false; tab.draw()
assert(R.rows[1].value=='Co-op save only' and R.rows[2].value=='Co-op save only')
assert(tab.nav('select')==nil and team.calls==0); tab.draw(); assert(R.detail=='Co-op save only')

slot_ok=true; tab.enter()
team.answer={false,'the game is paused or shows one of its screens: open the shop once it plays'}
local r,before=picked()
assert(r=='close' and before==0 and team.calls==1,'open only after the input is back')
assert(#said==1 and said[1]==team.answer[2],'a refusal is said on screen')
tab.enter(); tab.draw(); assert(R.detail==nil and R.focus==1)

night.answer={true,'opening'}; tab.nav('down'); said={}
r,before=picked(); assert(r=='close' and before==1 and night.calls==1 and #said==0)
-- A reopen before the input came back drops the waiting open.
held=true; tab.nav('select'); tab.enter(); held=false; tab.tick(0); assert(night.calls==1)

tab.enter(); tab.nav('up'); tab.draw(); assert(R.focus==2)
tab.nav('down'); tab.draw(); assert(R.focus==1)

R.hover=2; local n=night.calls; tab.nav('click'); tab.tick(0); assert(night.calls==n+1)
R.hover=nil; n=night.calls; assert(tab.nav('click')==nil); tab.tick(0); assert(night.calls==n)

tab.enter(); tab.nav('down'); list={team}; tab.draw(); assert(R.focus==1 and #R.rows==1)
list={team,night}

sounds={}; tab.enter(); tab.nav('down'); tab.nav('select'); tab.nav('back')
assert(table.concat(sounds,' ')=='move select back')

local done; tab.leave(function(ok) done=ok end); assert(done==true)
R.drops=0; tab.drop(); assert(R.drops==1)
assert(tab.nav('back')=='close')
print('ok')
