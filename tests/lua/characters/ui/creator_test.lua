-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The character creator's model (characters/ui/creator.lua) over fakes: 13 entries with EVE first in the mock's order,
-- the count n / 13, the outfit row k / 7 for Lily only with its labels, left and right, up and down, a click on the
-- list, the list scroll, Retour on each tab, Keep this choice?, the order Valider runs at Confirm, the Identity tab's
-- name rules (no check and no name call for the current name, too_soon lets the player go on and Confirm then sends
-- no name call, each answer in the sboname words), the build without the sign-in and the guards. Confirm marks the
-- pick unsent. An open whose show raises gives the stage EVE back and stays closed: the next open works.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Creator=require('characters.ui.creator')

local calls,named,signed,guard_why
local function new(extra)
    calls,named,signed,guard_why={},nil,true,nil
    local function rec(s) calls[#calls+1]=s end
    local o={
        guards={function() return true end,function() if guard_why then return false,guard_why end return true end},
        signed=function() return signed end,
        name_state=function() return named end,
        name_check=function(t) rec('check '..t); return true end,
        set_name=function(t) rec('name '..t); return true end,
        put_character=function(id) rec('server '..id) end,
        store={save=function(id) rec('file '..id); return true end},
        unsent={save=function(id) rec('unsent '..id) end},
        put=function(id) rec('put '..id) end,
        off=function() rec('off') end,
        show=function(id) rec('show '..id) end,
        restore=function() rec('restore') end,
        leave=function() rec('leave') end}
    for k,v in pairs(extra or {}) do o[k]=v end
    return Creator.new(o)
end
local function joined() return table.concat(calls,', ') end
local function clear() calls={} end
-- The name= line after one more answer.
local function answer(word,more)
    local n={state='set',name='MotherSphere',note=(named and named.note or 0)+1,word=word,why='-',['until']=0,
        busy=false}
    for k,v in pairs(more or {}) do n[k]=v end
    named=n
end

-- The entries: EVE first, then the mock's order; Lily's seven rows are one entry.
local E=Creator.entries()
assert(#E==13,#E)
local names={}
for i,e in ipairs(E) do names[i]=e.name end
assert(table.concat(names,',')=='EVE,Tachy,Raven,Kaya,Scarlet,Enya,Mother Sphere,Rael,Roxanne,Lily,Iberis,Kara,Hazel',
    table.concat(names,','))
assert(#E[1].rows==1 and E[1].rows[1]=='eve')
assert(#E[10].rows==7 and E[10].rows[1]=='lily' and E[10].rows[7]=='lily_yorha')
for i,e in ipairs(E) do if i~=10 then assert(#e.rows==1,e.name) end end

-- Open on the Character tab with nothing stored: EVE shown, 1 / 13, no outfit row.
local c=new()
assert(c.open(2))
assert(c.is_open() and c.state().tab==2 and c.id()=='eve',c.id())
assert(joined()=='show eve',joined())
local n,N=c.count()
assert(n==1 and N==13)
assert(c.outfit({base='Base'})==nil)
-- Left wraps to Hazel, right comes back; each change shows the entry.
clear(); c.press('left'); assert(c.id()=='hazel' and c.count()==13)
c.press('right'); assert(c.id()=='eve')
assert(joined()=='show hazel, show eve',joined())
-- Down on an entry with one row stays on the character row.
c.press('down'); assert(c.state().focus=='character')
-- Lily: the outfit row k / 7, down moves to it, left and right walk her outfits.
for _=1,9 do c.press('right') end
assert(c.id()=='lily' and c.count()==10)
local k,K,label=c.outfit({base='Base'})
assert(k==1 and K==7 and label=='Base',tostring(label))
c.press('down'); assert(c.state().focus=='outfit')
clear(); c.press('right')
assert(c.id()=='lily_stargazer' and joined()=='show lily_stargazer',joined())
k,K,label=c.outfit({base='Base'})
assert(k==2 and K==7 and label=='Stargazer Coat',label)
c.press('left'); c.press('left')
assert(c.id()=='lily_yorha' and select(3,c.outfit({base='Base'}))=='YoRHa No.9 Type S')
assert(c.count()==10,'the outfit row leaves the entry alone')
-- Up goes back to the character row; the next entry starts on its only row.
c.press('up'); assert(c.state().focus=='character')
c.press('right'); assert(c.id()=='iberis' and c.outfit({})==nil)
-- Back to Lily, down, then right on the character row from the outfit row is not possible: up first.
c.press('left'); assert(c.id()=='lily' and c.outfit({base='Base'})==1)

-- The list keeps the shown entry in view, 12 rows at a time.
c=new(); c.open(2)
local l=c.list(); assert(l.top==0 and l.more==true,'13 entries: one row below')
for _=1,11 do c.press('right') end
l=c.list(); assert(c.count()==12 and l.top==0 and l.more)
c.press('right'); l=c.list(); assert(c.count()==13 and l.top==1 and not l.more,l.top)
c.press('left'); l=c.list(); assert(c.count()==12 and l.top==1,'moving inside the view keeps it')
c.press('right'); c.press('right'); l=c.list(); assert(c.count()==1 and l.top==0 and l.more,'wrap to the top')
-- A click on a list row picks that entry.
clear(); c.pick(4); assert(c.id()=='kaya' and joined()=='show kaya',joined())
c.pick(99); assert(c.id()=='kaya','a row past the list does nothing')

-- Open on a stored Lily outfit: the Lily entry on that outfit.
c=new(); c.open(2,'lily_rainy')
assert(c.id()=='lily_rainy' and c.count()==10 and c.outfit({})==3)
-- An unknown id opens on EVE.
c=new(); c.open(2,'nobody'); assert(c.id()=='eve')

-- Retour per tab: Confirm to Character, Character to Identity, Identity closes with nothing saved.
c=new(); c.open(1)
c.press('select') -- the current name (none yet, empty text): length answer, stays.
assert(c.state().tab==1 and c.state().answer.word=='length')
c.type('MotherSphere'); named={state='set',name='MotherSphere',note=0,word='-',busy=false}
c.press('select'); assert(c.state().tab==2)
c.press('select'); assert(c.state().tab==3)
c.press('back'); assert(c.state().tab==2)
c.press('back'); assert(c.state().tab==1)
clear(); c.press('back')
assert(not c.is_open() and joined()=='restore, leave',joined())
-- Q goes one tab back and never closes; E is Valider on the first two tabs only.
c=new(); c.open(2); c.press('prev'); assert(c.state().tab==1 and c.is_open())
c.press('prev'); assert(c.state().tab==1 and c.is_open())
c=new(); c.open(2); c.press('next'); assert(c.state().tab==3)
clear(); c.press('next'); assert(c.state().tab==3 and c.is_open() and joined()=='','E never confirms')

-- Keep this choice?: Retour on Identity after a change asks. Back stays, No closes with nothing saved, Yes keeps.
c=new(); c.open(2); c.press('right'); c.press('back')
clear(); c.press('back')
assert(c.is_open() and c.state().asking,'a change asks')
c.press('back'); assert(c.is_open() and not c.state().asking,'Back stays')
c.press('back'); c.press('no')
assert(not c.is_open() and joined()=='restore, leave',joined())
c=new(); c.open(2); c.press('right'); c.press('back'); c.press('back')
clear(); c.press('select')
assert(not c.is_open() and joined()=='file tachy, unsent tachy, server tachy, put tachy, restore, leave',joined())
-- Back to the entry it opened on: nothing changed, no question.
c=new(); c.open(2,'kaya'); c.press('right'); c.press('left'); c.press('back')
clear(); c.press('back'); assert(not c.is_open() and joined()=='restore, leave')

-- Valider's order at Confirm with a new free name: name, file, server, wear, restore, leave, close.
c=new(); c.open(1)
named={state='set',name='MotherSphere',note=4,word='-',busy=false}
c.type('Iris'); clear(); c.press('select')
assert(joined()=='check Iris' and c.state().tab==1 and c.state().checking,joined())
c.press('select'); assert(joined()=='check Iris','one check at a time')
c.tick(); assert(c.state().tab==1,'no answer yet')
answer('free'); c.tick()
assert(c.state().tab==2 and not c.state().checking)
c.press('right'); c.press('right'); c.press('right') -- Kaya
c.press('select'); assert(c.state().tab==3)
clear(); c.press('select')
assert(joined()=='name Iris, file kaya, unsent kaya, server kaya, put kaya, restore, leave',joined())
assert(not c.is_open())
-- EVE at Confirm goes through off.
c=new(); c.open(3); clear(); c.press('select')
assert(joined()=='file eve, unsent eve, server eve, off, restore, leave',joined())

-- The current name: no check, no name call.
c=new(); named={state='set',name='MotherSphere',note=2,word='-',busy=false}
c.open(1); c.type('MotherSphere'); clear(); c.press('select')
assert(c.state().tab==2 and joined()=='',joined())
c.press('select'); c.press('select')
assert(joined()=='file eve, unsent eve, server eve, off, restore, leave',joined())
-- The current name read when the creator opens fills the box.
c=new(); named={state='set',name='MotherSphere',note=2,word='-',busy=false}
c.open(1); assert(c.state().text=='MotherSphere'); clear(); c.press('select')
assert(c.state().tab==2 and joined()=='')

-- too_soon: the until date shows, the player goes on, Confirm sends no name call.
c=new(); named={state='set',name='MotherSphere',note=7,word='-',busy=false}
c.open(1); c.type('Iris'); c.press('select'); answer('too_soon',{['until']=86400*3}); c.tick()
assert(c.state().tab==1 and c.state().answer.word=='too_soon')
assert(c.answer_text({too_soon='Again on %s.'})=='Again on 1970-01-04.',c.answer_text({too_soon='Again on %s.'}))
clear(); c.press('select')
assert(c.state().tab==2 and joined()=='','too_soon moves on without a new check')
c.press('select'); c.press('select')
assert(joined()=='file eve, unsent eve, server eve, off, restore, leave',joined())

-- A free name, then back to Identity where a second check answers too_soon: Confirm sends no name call.
c=new(); named={state='set',name='MotherSphere',note=1,word='-',busy=false}
c.open(1); c.type('Iris'); c.press('select'); answer('free'); c.tick(); assert(c.state().tab==2)
c.press('back'); c.press('select'); answer('too_soon',{['until']=86400}); c.tick()
c.press('select'); c.press('select'); clear(); c.press('select')
assert(joined()=='file eve, unsent eve, server eve, off, restore, leave',joined())

-- Refusals stay on Identity with their word; a new text clears the answer.
local W={chars='Chars.',digits='Digits.',taken='Taken.',reserved='Reserved.',blocked='Blocked.',sanction='Sanction.',
    rate_limited='Wait.',refused='Refused.',unreachable='Unreachable.',length='Length.',too_soon='%s'}
for word,text in pairs({name_taken='Taken.',name_reserved='Reserved.',name_blocked='Blocked.',
        name_sanction='Sanction.',rate_limited='Wait.',refused='Refused.',unreachable='Unreachable.'}) do
    c=new(); c.open(1); c.type('Iris'); c.press('select'); answer(word); c.tick()
    assert(c.state().tab==1 and c.answer_text(W)==text,word)
end
c=new(); c.open(1); c.type('Ir1s9'); c.press('select'); answer('name_invalid',{why='digits'}); c.tick()
assert(c.answer_text(W)=='Digits.')
c.type('Iris'); assert(c.state().answer==nil and c.answer_text(W)==nil)
c=new(); c.open(1); c.type(string.rep('a',49)); clear(); c.press('select')
assert(joined()=='' and c.answer_text(W)=='Length.','too long: no check')
-- A free answer for a text typed over is not taken.
c=new(); c.open(1); c.type('Iris'); c.press('select'); c.type('Irene'); answer('free'); c.tick()
assert(c.state().tab==1,'the answer was for Iris')
-- A check the native part refuses shows unreachable.
c=new({name_check=function() return false,'no link' end}); c.open(1); c.type('Iris'); c.press('select')
assert(c.state().tab==1 and c.answer_text(W)=='Unreachable.')

-- Without the sign-in: Valider moves on, no check, no name call, no server call.
c=new(); signed=false; c.open(1); c.type('Iris'); c.press('select')
assert(c.state().tab==2 and joined()=='show eve',joined())
c.press('right'); c.press('select'); clear(); c.press('select')
assert(joined()=='file tachy, unsent tachy, put tachy, restore, leave',joined())

-- Guards: a failed guard refuses the open; one failing while open closes with nothing saved.
c=new(); guard_why='combat'
local ok,why=c.open(2); assert(not ok and why=='combat' and not c.is_open() and joined()=='')
guard_why=nil; assert(c.open(2)); assert(not c.open(2),'open once')
c.press('right'); clear(); c.tick(); assert(c.is_open() and joined()=='')
guard_why='map'; assert(c.tick()=='map')
assert(not c.is_open() and joined()=='restore, leave',joined())
-- close() from the wiring (coop off): the same. Nothing happens when closed.
c=new(); c.open(2); clear(); c.close('stop'); c.close('stop')
assert(joined()=='restore, leave',joined())
-- Keys on a closed creator do nothing.
clear(); c.press('right'); c.press('select'); c.tick(); assert(joined()=='')
-- The stage's show raises at the open: refused, the stage EVE given back, closed; the next open works.
local raise=true
c=new({show=function(id)
    if raise then error('FindAllOf failed') end
    calls[#calls+1]='show '..id
end})
ok,why=c.open(2)
assert(not ok and why:find('the menu stage could not show eve: ',1,true) and not c.is_open(),tostring(why))
assert(joined()=='restore',joined())
raise=false
clear()
assert(c.open(2) and c.is_open() and joined()=='show eve',joined())
-- An open that shows passes o.warm the roster ids from the shown entry outwards, EVE left out, each once.
local warmed
c=new({warm=function(ids) warmed=ids end})
local entries=Creator.entries()
c.open(2,entries[3].rows[1])
local ids={}
for _,j in ipairs({3,4,2,5,1}) do for _,r in ipairs(entries[j].rows) do if r~='eve' then ids[#ids+1]=r end end end
assert(warmed and warmed[1]==ids[1] and warmed[#entries[3].rows+1]==ids[#entries[3].rows+1],'Neighbours first')
local seen,count={},0
for _,r in ipairs(warmed) do assert(not seen[r] and r~='eve',r); seen[r]=true; count=count+1 end
local all=0
for _,e in ipairs(entries) do for _,r in ipairs(e.rows) do if r~='eve' then all=all+1 end end end
assert(count==all,'Every row once: '..count..' of '..all)
print('characters_ui_creator_test ok')
