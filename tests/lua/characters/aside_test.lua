-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- characters/aside.lua with a fake closet export (worn, choices, off, wear) and a fake store: the closet's choices
-- as one line and back (a fit id with any byte, slots as words); take() with no closet look, with one it names, with
-- one it does not name yet, with a store that cannot write and with an off that raises; give() with nothing kept,
-- with a kept look the closet wears (the file goes), refuses now or cannot reach (the file stays for the next try),
-- under a newer closet look (dropped, never worn over it) and with a broken file (dropped).
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Aside=require('characters.aside')
local choices={{fit='p.suit',slots={'Upper','Lower'}},{fit='odd id/é:1'},{fit='h.hair',slots={'Hair'}}}
local line=Aside.encode(choices)
assert(line=='p.suit:Upper,Lower odd%20id%2F%C3%A9%3A1 h.hair:Hair',line)
local back=Aside.decode(line)
assert(#back==3 and back[1].fit=='p.suit' and back[1].slots[2]=='Lower' and back[2].fit=='odd id/é:1'
    and back[2].slots==nil and back[3].slots[1]=='Hair','The line reads back as the same choices')
assert(Aside.encode({{fit='x',slots={'two words'}}})==nil,'A slot that is not one word is not written')
assert(Aside.decode('bad:@')==nil and Aside.decode('')==nil,'A line of another shape is not read')

local function world()
    local w={file=nil,log={},offs=0,worn=true,wears={}}
    w.closet={worn=function() return w.worn end,choices=function() return w.choices end,
        off=function() w.offs=w.offs+1; if w.off_raises then error('boom') end; w.worn=false; return true,'closet: off' end,
        wear=function(c) w.wears[#w.wears+1]=c; if w.refuse then return false,'closet: refused' end; return true,'worn' end}
    w.store={save=function(l) if w.no_write then return false,'disk' end; w.file=l; return true end,
        load=function() return w.file end,clear=function() w.file=nil end}
    w.a=Aside.new({log=function(m) w.log[#w.log+1]=m end,store=w.store,closet=function() return w.closet end})
    return w
end

local w=world()
w.worn=false
assert(w.a.take()==nil and w.offs==0 and w.file==nil,'No closet look: nothing to set aside')
assert(Aside.new({store=w.store,closet=function() return nil end}).take()==nil,'An off closet module: nothing either')

w=world()
w.choices=choices
assert(w.a.take()==true and w.offs==1 and w.file==line and w.a.kept(),'A named look is kept, then taken off')
local ok,said=w.a.give()
assert(ok==true and said=='worn' and w.file==nil and not w.a.kept() and #w.wears==1 and w.wears[1][1].fit=='p.suit',
    'give wears the kept look again and clears the file')
assert(w.a.give()==nil,'Nothing kept: give does nothing')

w=world()
w.choices=nil
local took,why=w.a.take()
assert(took==false and why:find('not one it names') and w.offs==0,'A look the closet does not name stays on')

w=world()
w.choices,w.no_write=choices,true
took,why=w.a.take()
assert(took==false and why:find('not written') and w.offs==0,'Not kept on disk: the look stays on')

w=world()
w.choices,w.off_raises=choices,true
took,why=w.a.take()
assert(took==false and why:find('boom') and w.file==nil,'An off that raises: nothing kept')

w=world()
w.choices,w.refuse=choices,true
w.a.take()
ok=w.a.give()
assert(ok==false and w.file==line and w.a.kept(),'A look the closet refuses now stays kept for the next try')
w.refuse=nil
ok=w.a.give()
assert(ok==true and w.file==nil and #w.wears==2,'The next try wears it')

w=world()
w.choices=choices
w.a.take()
w.worn=true -- The player wore a newer closet look while the character was on.
ok=w.a.give()
assert(ok==nil and w.file==nil and #w.wears==0,'A newer closet look is never covered: the kept one is dropped')

w=world()
w.choices=choices
w.a.take()
w.closet=nil
ok=w.a.give()
assert(ok==false and w.file==line,'No closet module now: the look stays kept')

w=world()
w.file='bad:@'
ok=w.a.give()
assert(ok==false and w.file==nil and #w.wears==0,'A broken file: dropped, logged')
assert(w.log[#w.log]:find('dropped'),w.log[#w.log])
print('characters_aside_test ok')
