-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/hub_settings.lua over fakes: the kept rows and categories, the two focus levels (sections left, rows right),
-- a press through the co-op menu's model, the key capture that takes every word, the mouse (hover and click), leave.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local T=require('ui.text')
local G=require('ui.text.guide')
local Model=require('ui.kit.model')
local S=require('ui.kit.hub_settings')

local function ids(c) local t={} for _,x in ipairs(c) do t[#t+1]=x.id end return table.concat(t,' ') end
assert(ids(S.categories({mode='none',values=Model.read('')}))=='session world combat modes controls display others photo saves')
assert(ids(S.categories({mode='host',values=Model.read(''),members={{id='7',name='A',linked=true}}}))
  =='session players world combat modes controls display others photo saves')

local got,lgot,dropped,ldropped,hover,lhover={},{},0,0,nil,nil
local function fake(into,drops,hv)
  return {draw=function(s,f,d,st) into.s,into.f,into.d,into.st=s,f,d,st end,
    drop=function() drops() end,hovered=function() return hv() end}
end
local actions={}
actions.act=function(a,k,t) actions.acted=a..' '..tostring(k)..' '..tostring(t); return true,'noted' end
actions.bind=function(k,n) actions.bound=k..' '..n; return true,true,'bound' end
local mode,members='none',{}
local ctx=function() return {mode=mode,values=Model.read(''),members=members} end
local tab=S.new{rows=fake(got,function() dropped=dropped+1 end,function() return hover end),
  list=fake(lgot,function() ldropped=ldropped+1 end,function() return lhover end),
  words=function() return T.en end,guide_words=function() return G.en end,ctx=ctx,actions=actions,log=function() end}
assert(tab.id=='settings' and tab.title(T.en)=='Settings')
tab.enter(); tab.draw()
assert(lgot.s[1].kind=='tab' and lgot.s[1].label==T.en.online_page.cat.session and lgot.f==1,'the section list has the focus')
assert(#got.s>0 and got.f==nil,"the focused section's rows show on the right, unfocused")
for _=1,4 do tab.nav('down') end; tab.nav('select'); tab.draw()
assert(lgot.f==nil and got.s[got.f].row.key=='menu_key','Controls opens on its first key row')
tab.nav('select'); assert(tab.capturing()==true)
-- Review 5: the wait takes LB, RB and the D-pad: nothing moves, nothing closes
for _,w in ipairs({'tab_left','tab_right','up','down','left','right'}) do
  assert(tab.nav(w)==nil and tab.capturing()==true,w..': taken by the wait') end
tab.draw(); assert(got.s[got.f].value==T.en.press,'the row shows it waits')
assert(tab.capture('F11')==true and actions.bound=='menu_key F11' and tab.capturing()==false)
assert(tab.capture('F11')==false,'no wait: the key is not the tab\'s')
tab.nav('select'); assert(tab.capturing()==true)
assert(tab.nav('select')==nil and actions.bound=='menu_key Enter' and tab.capturing()==false,'select puts back the default')
tab.nav('select'); assert(tab.nav('back')==nil and tab.capturing()==false,'back stops the wait, the tab stays')
tab.draw(); assert(got.f~=nil and lgot.f==nil,'still in the rows')
repeat tab.nav('down'); tab.draw() until got.s[got.f].row.key=='bike'
tab.nav('right'); assert(actions.acted:match('^set bike '),actions.acted)
tab.draw(); assert(got.d=='noted','the row\'s note shows in the detail')
assert(tab.nav('back')==nil); tab.draw(); assert(got.f==nil and lgot.f==5,'back: the section list again')
assert(tab.nav('back')=='close')

-- The mouse: a click on a section picks it; a click on a row presses it; a hover moves the focus.
tab.enter(); tab.draw()
lhover=3; tab.nav('click'); tab.draw(); assert(lgot.f==3 and got.f==nil,'a click on a section picks it')
lhover=nil; hover=1; tab.nav('click'); tab.draw(); assert(got.f==nil,'a click on a header does nothing')
hover=2; tab.nav('click'); tab.draw(); assert(got.f==2 and lgot.f==nil and actions.acted,'a click on a row focuses and presses it')
actions.acted=nil
hover=4; tab.tick(S.HOVER); tab.draw(); assert(got.f==2,'the first look only records the slot')
hover=3; tab.tick(S.HOVER); tab.draw(); assert(got.f==3,'the mouse moved onto slot 3')
tab.nav('up'); tab.tick(S.HOVER); tab.draw(); assert(got.f~=3 and actions.acted==nil,'a resting mouse does not take the focus back')
hover=nil; lhover=2; tab.tick(S.HOVER); tab.draw(); assert(lgot.f==2 and got.f==nil,'the mouse moved onto a section')
hover=1; lhover=nil; tab.tick(S.HOVER); tab.draw(); assert(got.f==nil,'a header never takes the focus')

-- A mute row of a player, the session rows; leave and drop.
mode,members='host',{{id='7',name='Amy',linked=true}}
tab.enter(); tab.draw()
assert(lgot.s[2].label==T.en.online_page.cat.players)
tab.nav('down'); tab.nav('select'); tab.draw(); assert(got.s[got.f].row.member=='7','the mute row')
tab.nav('select'); assert(actions.acted:match('^mute 7'),actions.acted)
assert(tab.hints()==nil)
mode,members='none',{}
-- leave stops a wait and calls done
tab.enter(); for _=1,4 do tab.nav('down') end; tab.nav('select'); tab.nav('select')
assert(tab.capturing()==true)
local h=tab.hints()
assert(h and #h==3 and h[2][1]==T.en.hint.default and h[2][2]=='Positive' and h[1][2]=='UI_DPad_Up'
  and h[3][2]=='Negative','waiting for a key: Enter (select) puts back the default')
tab.draw(); local waiting=got.f
hover=2; tab.tick(S.HOVER); hover=3; tab.tick(S.HOVER); tab.draw()
assert(tab.capturing()==true and got.f==waiting,'waiting for a key: the mouse moves nothing')
local left; tab.leave(function(ok) left=ok end); assert(left==true and tab.capturing()==false)
local n,m=dropped,ldropped; tab.drop(); assert(dropped==n+1 and ldropped==m+1)
tab.tick(S.HOVER); tab.tick(S.HOVER) -- a dropped tab does not look at the mouse
print('ok')
