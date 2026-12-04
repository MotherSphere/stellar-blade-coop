-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/hub_help.lua over fakes: the guide, the bug report, the titled pages and their rows (select and step), back,
-- the mouse (a click, a hover that takes the focus only when the mouse moved), leave and drop; the Modes tab (plain).
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local T=require('ui.text')
local G=require('ui.text.guide')
local H=require('ui.kit.hub_help')

local got,hover,dropped,calls={},nil,0,{}
local rows={draw=function(s,f,d,st) got.s,got.f,got.d,got.st=s,f,d,st end,drop=function() dropped=dropped+1 end,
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

-- A page's headings (head=true, as cutmenus/ui/devmenu.lua's): drawn as headers, never focused. The focus opens on the
-- first row past them, up and down skip them and wrap, a click or a hover on one does nothing.
local headed={title=function() return 'Heads' end,rows=function()
  return {{id='h1',head=true,label='EVE'},{id='b',label='B',value='',select=function() return true,'did B' end},
    {id='h2',head=true,label='MORE'},{id='c',label='C',value=''}} end}
local help2=H.new{rows=rows,words=function() return T.en end,guide_words=function() return G.en end,actions=actions,
  pages=function() return {headed} end,close=function() end,log=function() end}
help2.enter(); help2.nav('down'); help2.nav('down'); help2.nav('select'); help2.draw()
assert(got.s[1].kind=='header' and got.s[1].label=='EVE' and got.s[3].kind=='header' and got.f==2,
  'headings drawn as headers, the focus on the first row past them')
help2.nav('down'); help2.draw(); assert(got.f==4,'down skips a heading')
help2.nav('down'); help2.draw(); assert(got.f==2,'down wraps over the first heading')
help2.nav('up'); help2.draw(); assert(got.f==4,'up wraps over the first heading')
hover=3; help2.nav('click'); help2.draw(); assert(got.f==4 and got.d=='','a click on a heading presses nothing')
hover=1; help2.tick(H.HOVER); hover=3; help2.tick(H.HOVER); help2.draw(); assert(got.f==4,'a heading never takes it')

-- A page longer than the SLOTS rows scrolls: the focused row and the ones around it stay in view; the slots hold the
-- rows from the first one shown, a click or a hover on a slot means the row drawn there.
assert(H.SLOTS==11)
local many={}
for i=1,15 do many[i]={id='r'..i,label='R'..i,value=''} end
local long={title=function() return 'Long' end,rows=function() return many end}
local help3=H.new{rows=rows,words=function() return T.en end,guide_words=function() return G.en end,actions=actions,
  pages=function() return {long} end,close=function() end,log=function() end}
help3.enter(); help3.nav('down'); help3.nav('down'); help3.nav('select'); help3.draw()
assert(#got.s==11 and got.s[1].label=='R1' and got.f==1)
help3.nav('up'); help3.draw(); assert(got.s[1].label=='R5' and got.s[11].label=='R15' and got.f==11,'up wraps: the end')
for _=1,5 do help3.nav('up') end
help3.draw(); assert(got.s[1].label=='R5' and got.f==6,'R10 in view: no scroll yet')
for _=1,5 do help3.nav('up') end
help3.draw(); assert(got.s[1].label=='R4' and got.f==2,'R5: the row above it shown')
hover=3; help3.nav('click'); help3.draw(); assert(got.f==3 and got.s[3].label=='R6','a click: the row drawn there')
assert(got.st=='','no version given: an empty status line')

-- The mod's version (o.version, main.lua's VERSION) on the status line, as the old F5 panel showed it.
local help4=H.new{rows=rows,words=function() return T.en end,guide_words=function() return G.en end,actions=actions,
  pages=function() return {} end,close=function() end,version='1.2.3',log=function() end}
help4.enter(); help4.draw(); assert(got.st=='1.2.3','the version on the status line')

-- The Modes tab (o.id='modes', o.plain): no Guide and bug report rows; its word only while a page has a title; the open
-- page's title on the status line; enter(p, pick) opens p as Select on its row does, the focus on its first row pick is
-- true for (never a heading), Back on p's row; a page not listed opens the list.
local page2={title=function() return 'SP' end,rows=function() return {{id='h',head=true,label='H'},
  {id='b',label='B',value=''},{id='c',label='C',value=''}} end}
local list={page,page2}
local modes=H.new{id='modes',plain=true,rows=rows,words=function() return T.en end,pages=function() return list end,
  close=function() end,log=function() end}
assert(modes.id=='modes' and modes.title(T.en)=='Modes')
modes.enter(); modes.draw(); assert(labels(got.s)=='Dev|SP' and got.f==1 and got.st=='','no Guide, no bug report')
modes.enter(page2,function(r) return r.id=='c' end); modes.draw()
assert(labels(got.s)=='H|B|C' and got.f==3 and got.st=='SP','opened on page2, its row C')
assert(modes.nav('back')==nil); modes.draw(); assert(labels(got.s)=='Dev|SP' and got.f==2,'Back: on its row')
modes.enter(page2,function() return true end); modes.draw(); assert(got.f==2,'pick never lands on a heading')
modes.enter(page2); modes.draw(); assert(labels(got.s)=='H|B|C' and got.f==2,'no pick: the first row past headings')
modes.enter(hid,function() return true end); modes.draw(); assert(labels(got.s)=='Dev|SP','not listed: the list')
list={hid}; assert(modes.title(T.en)==nil,'no titled page: no tab')
print('ok')
