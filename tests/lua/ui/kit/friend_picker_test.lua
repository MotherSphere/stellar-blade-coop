-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/friend_picker.lua over a fake link: friends asked at the open and again every AGAIN s, the reading note, the
-- overlay row after WAIT s or with no link, the empty note, the rows sorted by name ignoring case with their state
-- words, the wrap, the window, an invite with its note, friends stop at the close (once).
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local T=require('ui.text')
local Picker=require('ui.kit.friend_picker')
local W=T.en

local sent,pals={},nil
local link={request=function(l) sent[#sent+1]=l end,pals=function() return pals end}
local p=Picker.new{link=function() return link end,words=function() return W end}
p.open(0)
assert(sent[1]=='friends' and #sent==1)
assert(p.items(1)[1].id=='note' and p.items(1)[1].text==W.picker.reading,'Reading until a pals= line')
assert(p.items(4)[1].id=='overlay' and p.items(4)[1].text==W.picker.overlay,'No answer after WAIT s: the overlay')
assert(#sent==1,'Not asked again before AGAIN s')
p.items(5); assert(sent[2]=='friends' and #sent==2,'Asked again: the list is a snapshot')
p.items(9); assert(#sent==2); p.items(10); assert(#sent==3,'Every AGAIN s')
pals={}
assert(p.items(11)[1].id=='note' and p.items(11)[1].text==W.picker.empty,'No friend online')
assert(not p.press(p.items()[1]),'A note row presses nothing')
pals={{id='9003',state=3,name='Bea'},{id='9001',state=1,name='ann'}}
local items=p.items()
assert(#items==2 and items[1].text=='ann' and items[2].text=='Bea' and items[1].value=='Online'
    and items[2].value=='Away' and items[1].id=='pal' and items[2].pal.id=='9003','Sorted ignoring case')
assert(Picker.word(W,2)==W.picker.busy and Picker.word(W,4)==W.picker.away and Picker.word(W,6)==W.picker.online)
pals[3]={id='9002',state=1,name=''}
assert(p.items()[1].text=='9002','A friend with no name: her SteamID')
pals[3]=nil
p.items()
assert(p.focus()==1); p.move(1); assert(p.focus()==2); p.move(1); assert(p.focus()==1,'Wraps')
p.move(-1); assert(p.focus()==2,'Wraps up')
local n=#sent
local ok,note,how=p.press(p.items()[2])
assert(ok and sent[n+1]=='invite 9003' and note=='Invite sent to Bea.' and how==nil,tostring(note))
p.close(); assert(sent[#sent]=='friends stop')
n=#sent; p.close(); assert(#sent==n,'Closed once')
n=#sent; p.items(100); assert(#sent==n,'Closed: not asked again')

-- No link: the overlay row at once; its press answers 'overlay'.
local q=Picker.new{link=function() end,words=function() return W end}
q.open(0)
local o=q.items(0)
assert(#o==1 and o[1].id=='overlay','No link: the overlay at once')
ok,note,how=q.press(o[1]); assert(ok and note==nil and how=='overlay')

-- The window keeps the focus in view.
pals={}
for i=1,15 do pals[i]={id=tostring(9100+i),state=1,name=('F%02d'):format(i)} end
local r=Picker.new{link=function() return link end,words=function() return W end}
r.open(0)
assert(#r.items(0)==15 and r.window(Picker.SHOWN)==0)
r.move(-1); assert(r.focus()==15 and r.window(10)==5,'The last of 15: from 6')
r.move(1); assert(r.focus()==1 and r.window(10)==0)
r.focus(12); assert(r.window(10)==2)
r.focus(4); assert(r.window(10)==2,'In view: the window stays')

-- The focus follows its friend when the list reorders (a friend who came online sorts above her): a press after the
-- refresh invites the friend shown, by the keys and by a click (focus given a row).
pals={{id='9001',state=1,name='Ann'},{id='9002',state=1,name='Cy'}}
local f=Picker.new{link=function() return link end,words=function() return W end}
f.open(0)
f.items(0); f.move(1); assert(f.items(0)[f.focus()].text=='Cy')
table.insert(pals,1,{id='9003',state=1,name='Bea'})
local now_items=f.items(0)
assert(now_items[f.focus()].text=='Cy' and f.focus()==3,'The focus kept on Cy')
n=#sent; f.press(now_items[f.focus()]); assert(sent[n+1]=='invite 9002',tostring(sent[n+1]))
local drawn=f.items(0)
table.remove(pals,2) -- Bea went offline; the 5 s refresh read the list before the click.
f.items(0)
assert(f.focus(drawn[3])==2 and f.items(0)[f.focus()].text=='Cy',"A row given: its friend's place now")
print('ok')
