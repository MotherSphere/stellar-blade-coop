-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- ui/kit/hub_online.lua over fakes: the row list by state, the focus (first selectable row, header skip, wrap, clamp),
-- the select paths (away, in place with a confirm and lobby menu), the friend picker of Invite (pad, keys, mouse,
-- friends stop on every way out, the overlay row), the status and detail lines, the mouse
-- (a click, and a hover that takes the focus only when the mouse moved), the leave, back and hints.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local T=require('ui.text')
local O=require('ui.kit.hub_online')

local function ids(rows) local t={} for _,r in ipairs(rows) do t[#t+1]=r.head and 'head:'..r.head or r.id end return table.concat(t,' ') end
assert(ids(O.list({mode='none',chat=false},{}))=='head:session host find join_code')
assert(ids(O.list({mode='none'},{lobby=true}))=='head:session host find join_code lobby_menu')
assert(ids(O.list({mode='host',chat=true,code='0CS',stranger={id='9',name='S'}},{}))
  =='head:session leave invite copy remove head:chat chat')
assert(ids(O.list({mode='guest',chat=true},{}))=='head:session leave head:chat chat')
assert(ids(O.list({mode='guest',chat=true},{quick=true}))=='head:session leave head:chat chat',
  "No Quick replies row: the keyboard's Replies key holds them")
-- The closet's row (has.closet): last, under its own header (head.closet).
assert(ids(O.list({mode='none',chat=false},{closet=true}))=='head:session host find join_code head:closet closet')
assert(ids(O.list({mode='guest',chat=true},{closet=true}))=='head:session leave head:chat chat head:closet closet')

-- The Closet row opens the pause menu on its Equipment page through o.closet: pad A and Enter or Space (both the
-- word select, main/input.lua and main/keys.lua) and a click on its slot each call it once. Its detail line is the
-- row's description. No closet (an off closet's stub): no row.
do
    local opened,shown,hov,last=0,true,nil,nil
    local t=O.new{rows={draw=function(s,f,d) last={s=s,f=f,d=d} end,drop=function() end,hovered=function() return hov end},
        link={mode=function() return 'none' end,friend=function() return nil end,others=function() return 0 end,
            members=function() return {} end,summary=function() return 'summary' end},
        words=function() return T.en end,ctx=function() return {mode='none',chat=false,values={}} end,
        actions={act=function() end,away=function() end},booth=function() return nil end,
        closet_shown=function() return shown end,closet=function() opened=opened+1 end,
        close=function() end,log=function() end}
    t.enter(); t.draw()
    assert(last.s[5].kind=='header' and last.s[5].label==T.en.head.closet and last.s[6].label==T.en.hub.tabs.closet,
        'the header, then the row with the Closet tab\'s word')
    t.nav('up'); t.draw(); assert(last.f==6 and last.d==T.en.hub.closet_desc,'up wraps onto it; its description shows')
    t.nav('select'); assert(opened==1,'pad A or Enter or Space: select opens it once')
    t.nav('select'); assert(opened==2,'again')
    hov=6; t.nav('click'); assert(opened==3,'a click on its slot opens it once')
    hov=5; t.nav('click'); assert(opened==3,'a click on its header does nothing')
    shown=nil; t.enter(); t.draw(); assert(#last.s==4,'no closet: no header, no row')
end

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
  booth=function() return booth end,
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

-- Invite a friend: the friend picker in the tab (ui/kit/friend_picker.lua), the menu kept open. Pad and keyboard:
-- A and Enter give select, the D-pad, the stick and the arrows give up and down (main/keys.lua and pad_event). The
-- mouse: a slot it moved onto takes the focus, a click invites. B and Esc give back: the session rows again.
local Picker=require('ui.kit.friend_picker')
local sent,pals={},{{id='9003',state=3,name='Cy'},{id='9001',state=2,name='Ann'},{id='9002',state=1,name='Abe'}}
link.request=function(l) sent[#sent+1]=l; calls[#calls+1]=l end
link.pals=function() return pals end
mode,lobby='host',false
local nc=#calls
tab.enter(); tab.draw(); assert(got.s[got.f].label==T.en.row.leave)
tab.nav('down'); tab.nav('select'); tab.draw()
assert(got.s[1].label=='INVITE A FRIEND' and got.s[1].kind=='header' and got.s[2].label=='Abe'
    and got.s[3].label=='Ann' and got.s[3].value=='Busy' and got.s[4].value=='Away' and got.f==2
    and sent[#sent]=='friends' and #calls==nc+1,'The picker, the menu open')
tab.nav('down'); tab.nav('select'); tab.draw()
assert(sent[#sent]=='invite 9001' and got.d=='Invite sent to Ann.' and got.f==3,tostring(sent[#sent]))
tab.nav('down'); tab.nav('down'); tab.draw(); assert(got.f==2,'Down wraps')
tab.nav('up'); tab.draw(); assert(got.f==4,'Up wraps')
hover=2; tab.tick(O.HOVER); hover=3; tab.tick(O.HOVER); tab.draw(); assert(got.f==3,'The mouse moved onto Ann')
hover=4; tab.nav('click'); assert(sent[#sent]=='invite 9003','A click invites')
hover=1; local ns=#sent; tab.nav('click'); assert(#sent==ns,'A click on the header does nothing')
hover=nil
assert(tab.nav('back')==nil); tab.draw()
assert(got.s[1].label=='SESSION' and got.s[got.f].label==T.en.row.invite and sent[#sent]=='friends stop'
    and not calls[#calls]:find('close'),'Back: the session rows, friends stop, the menu open')
-- friends stop on every other way out: the tab dropped (a tab change, the menu closed), the overlay row.
tab.nav('select'); assert(sent[#sent]=='friends'); tab.drop(); assert(sent[#sent]=='friends stop','Dropped')
tab.enter(); tab.nav('down'); tab.nav('select'); assert(sent[#sent]=='friends')
tab.enter(); assert(sent[#sent]=='friends stop','Entered again')
tab.nav('down'); tab.nav('select'); assert(sent[#sent]=='friends')
mode='none'; tab.draw(); assert(sent[#sent]=='friends stop' and got.s[1].label=='SESSION','The session ended')
mode='host'; tab.enter()
pals=nil
Picker.WAIT=0 -- No answer: the overlay row at once.
tab.nav('down'); tab.nav('select'); tab.draw()
assert(got.s[2].label==T.en.picker.overlay,tostring(got.s[2].label))
tab.nav('select')
assert(calls[#calls-1]=='friends stop' and calls[#calls]=='close' and actions.away_got=='invite',
    'The overlay row: friends stop, the menu closed, Steam overlay')
Picker.WAIT=3
mode,lobby='none',true

-- The mouse: a slot it moved onto takes the focus after HOVER s; one it rests on never does.
tab.enter(); tab.draw(); assert(got.f==2)
hover=4; tab.tick(O.HOVER); tab.draw(); assert(got.f==2,'the first look only records the slot')
hover=3; tab.tick(O.HOVER/2); tab.draw(); assert(got.f==2,'not due yet')
tab.tick(O.HOVER); tab.draw(); assert(got.f==3,'the mouse moved onto slot 3')
tab.nav('up'); tab.tick(O.HOVER); tab.draw(); assert(got.f==2,'a resting mouse does not take the focus back')
hover=1; tab.tick(O.HOVER); tab.draw(); assert(got.f==2,'a header never takes the focus')

-- Chat; the note a row gave wins over the chat's notice.
mode='guest'
local chatting=true
ctx=function() return {mode=mode,chat=chatting,values={}} end
tab=O.new{rows=rows,link=link,words=function() return T.en end,ctx=ctx,actions=actions,chat={notice=function() return 'new line' end},
  booth=function() return nil end,close=function() calls[#calls+1]='close' end,log=function() end}
tab.enter(); tab.draw(); assert(got.d=='new line' and got.s[3].label=='CHAT' and #got.s==4)
tab.nav('up'); tab.nav('select'); assert(actions.away_got=='chat')
local left; tab.leave(function(ok) left=ok end); assert(left==true)
assert(tab.nav('back')=='close' and tab.hints()==nil)
local n=dropped; tab.drop(); assert(dropped==n+1)
tab.tick(O.HOVER); tab.tick(O.HOVER) -- a dropped tab does not look at the mouse

-- Pad audit: every row of each state reached with up and down alone (no mouse), each select answering with a sound
-- or an answer; the picker's rows each selected, then back. The mouse: a click on each row's slot does the same.
do
    local heard={}
    local m,chat_on,lobby_on='none',false,false
    local pl={{id='9001',state=1,name='Ann'},{id='9002',state=1,name='Cy'}}
    local lk={mode=function() return m end,friend=function() return nil end,others=function() return 0 end,
        members=function() return {} end,summary=function() return '' end,request=function() end,
        pals=function() return pl end}
    local function cx() return {mode=m,chat=chat_on,code='0CS-CBMH',stranger={id='9',name='S'},values={}} end
    local acts={act=function() return true end,away=function() end}
    local t=O.new{rows=rows,link=lk,words=function() return T.en end,ctx=cx,actions=acts,chat=nil,
        booth=function() return nil end,lobby_menu={shown=function() return lobby_on end,open=function() end},
        close=function() end,sound=function(n) heard[#heard+1]=n end,log=function() end}
    local function labels(list)
        local out={}
        for _,r in ipairs(list) do if not r.head then out[#out+1]=r.id=='lobby_menu' and T.en.hub.lobby_menu
            or T.en.row[r.id]:gsub('%%s','S') end end
        return out
    end
    for _,state in ipairs({{'none',false,true},{'host',true,true},{'guest',true,false}}) do
        m,chat_on,lobby_on=state[1],state[2],state[3]
        local want=labels(O.list(cx(),{lobby=lobby_on}))
        for _,how in ipairs({'pad','mouse'}) do
            t.enter()
            for i,label in ipairs(want) do
                t.draw()
                local at=0
                for k,sp in ipairs(got.s) do if sp.label==label then at=k end end
                if how=='pad' then assert(got.s[got.f].label==label,m..' '..i..': '..tostring(got.s[got.f].label)) end
                local n=#heard
                if how=='pad' then t.nav('select') else hover=at; t.nav('click'); hover=nil end
                assert(#heard>n,m..' '..how..': '..label..' has no answer')
                t.draw()
                if got.s[1].label==T.en.picker.title then -- The picker: each friend selected, then back.
                    for f=2,#got.s do
                        n=#heard
                        if how=='pad' then t.nav('select'); t.nav('down') else hover=f; t.nav('click'); hover=nil end
                        assert(heard[n+1]=='select',how..' picker row '..f..': '..tostring(heard[n+1]))
                    end
                    t.nav('back'); t.draw(); assert(got.s[1].label=='SESSION',how..': back from the picker')
                end
                if how=='pad' then t.nav('down') end
            end
        end
    end

    -- Carried from review: the friend list reorders between the draw and the press (a friend who came online sorts
    -- above): select and a click invite the friend shown. A note row (reading, none online) gives the refusal sound,
    -- as the pause page does.
    local sent={}
    lk.request=function(l) sent[#sent+1]=l end
    m,chat_on,lobby_on='host',false,false
    t.enter(); t.nav('down'); t.nav('select') -- Invite a friend.
    t.nav('down'); t.draw(); assert(got.s[got.f].label=='Cy')
    table.insert(pl,1,{id='9000',state=1,name='Abe'})
    t.nav('select'); assert(sent[#sent]=='invite 9002','Select: Cy, the friend shown, not '..sent[#sent])
    t.draw(); assert(got.s[got.f].label=='Cy','The focus stayed on Cy')
    table.remove(pl,1) -- Abe went before the click on Ann's slot (drawn at slot 3).
    hover=3; t.nav('click'); hover=nil
    assert(sent[#sent]=='invite 9001','A click: Ann, the friend drawn under the mouse, not '..sent[#sent])
    t.nav('back')
    pl={}
    t.nav('select'); t.draw(); assert(got.s[2].label==T.en.picker.empty)
    local n=#sent
    t.nav('select'); assert(heard[#heard]=='refuse' and #sent==n,'A note row: refused, nothing sent')
    hover=2; t.nav('click'); hover=nil; assert(heard[#heard]=='refuse' and #sent==n,'A click on it too')
    t.nav('back')
end

-- The mouse wheel (main/boot.lua's mouse_wheel, read each tick) walks the picker's friends one a notch, no wrap, the
-- window following: the mouse reaches the 15th of 15 friends past the 10 shown, and a click on her slot invites her.
-- Turns made off the picker are dropped.
do
    local turns,sent,heard=0,{},{}
    local pl={}
    for i=1,15 do pl[i]={id=tostring(9100+i),state=1,name=('F%02d'):format(i)} end
    local lk={mode=function() return 'host' end,friend=function() return nil end,others=function() return 0 end,
        members=function() return {} end,summary=function() return '' end,
        request=function(l) sent[#sent+1]=l end,pals=function() return pl end}
    local t=O.new{rows=rows,link=lk,words=function() return T.en end,
        ctx=function() return {mode='host',chat=false,code='0CS-CBMH',stranger={id='9',name='S'},values={}} end,
        actions={act=function() return true end,away=function() end},booth=function() return nil end,
        close=function() end,sound=function(n) heard[#heard+1]=n end,log=function() end,
        mouse_wheel=function() local n=turns; turns=0; return n end}
    t.enter(); t.draw()
    turns=-3; t.tick(0.01); t.draw(); assert(got.s[got.f].label==T.en.row.leave and turns==0,'Off the picker: dropped')
    t.nav('down'); t.nav('select'); t.draw(); assert(got.s[got.f].label=='F01')
    turns=-20; t.tick(0.01); t.draw()
    assert(got.s[got.f].label=='F15' and got.s[#got.s].label=='F15' and heard[#heard]=='move','Wheel down: the last')
    turns=-2; local n=#heard; t.tick(0.01); assert(#heard==n,'No wrap')
    hover=got.f; t.nav('click'); hover=nil
    assert(sent[#sent]=='invite 9115','A click on her slot invites her: '..sent[#sent])
    turns=20; t.tick(0.01); t.draw(); assert(got.s[got.f].label=='F01','Wheel up: the first')
    t.nav('back')
end
print('ok')
