-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/hub_help.lua over fakes: the guide, the bug report, the titled pages and their rows (select and step), back,
-- the mouse (a click, a hover that takes the focus only when the mouse moved), leave and drop.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local T=require('ui.text')
local G=require('ui.text.guide')
local H=require('ui.kit.hub_help')

local got,hover,dropped,calls={},nil,0,{}
local rows={draw=function(s,f,d) got.s,got.f,got.d=s,f,d end,drop=function() dropped=dropped+1 end,
  hovered=function() return hover end}
local function labels(s) local t={} for _,x in ipairs(s) do t[#t+1]=x.label end return table.concat(t,'|') end
local actions={}
actions.away=function(a) actions.away_got=a end
actions.act=function(a) actions.acted=a; return true,T.en.report end
local stepped
local page={title=function() return 'Dev' end,rows=function() return {{id='a',label='A',value='',
  select=function() return true,'did A' end,step=function(d) stepped=d; return true,'step '..d end}} end}
local hid={title=function() return nil end,rows=function() return {} end}
local help=H.new{rows=rows,words=function() return T.en end,guide_words=function() return G.en end,actions=actions,
  pages=function() return {page,hid} end,close=function() calls[#calls+1]='close' end,log=function() end}
assert(help.id=='help' and help.title(T.en)=='Help')
help.enter(); help.draw(); assert(labels(got.s)=='Guide|Write a bug report|Dev' and got.f==1)
help.nav('select'); assert(calls[1]=='close' and actions.away_got=='guide')
help.nav('down'); help.nav('select'); help.draw(); assert(actions.acted=='report' and got.d==T.en.report)
help.nav('down'); help.nav('select'); help.draw(); assert(labels(got.s)=='A')
help.nav('select'); help.draw(); assert(got.d=='did A')
help.nav('right'); help.draw(); assert(stepped==1 and got.d=='step 1')
help.nav('left'); assert(stepped==-1)
assert(help.nav('back')==nil); help.draw()
assert(labels(got.s)=='Guide|Write a bug report|Dev' and got.f==3,'back returns to the page row')
help.nav('right'); help.draw(); assert(labels(got.s)=='Guide|Write a bug report|Dev','right on the list does nothing')
assert(help.nav('back')=='close')

-- The mouse: a click presses the hovered row; a slot the mouse moved onto takes the focus after HOVER s.
help.enter(); help.draw()
hover=2; actions.acted=nil; help.nav('click'); assert(actions.acted=='report')
hover=nil; actions.acted=nil; help.nav('click'); assert(actions.acted==nil,'no slot under the mouse: no press')
help.enter(); help.draw()
hover=3; help.tick(H.HOVER); help.draw(); assert(got.f==1,'the first look only records the slot')
hover=2; help.tick(H.HOVER/2); help.draw(); assert(got.f==1,'not due yet')
help.tick(H.HOVER); help.draw(); assert(got.f==2,'the mouse moved onto slot 2')
help.nav('up'); help.tick(H.HOVER); help.draw(); assert(got.f==1,'a resting mouse does not take the focus back')
hover=9; help.tick(H.HOVER); help.draw(); assert(got.f==1,'an empty slot never takes it')
local left; help.leave(function(ok) left=ok end); assert(left==true and help.hints()==nil)
local n=dropped; help.drop(); assert(dropped==n+1)
help.tick(H.HOVER); help.tick(H.HOVER) -- a dropped tab does not look at the mouse
print('ok')
