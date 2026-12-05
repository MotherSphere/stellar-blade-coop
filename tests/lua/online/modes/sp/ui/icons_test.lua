-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- online/modes/sp/ui/icons.lua over a fake import and a fake clock: imports stop for the frame once they took BUDGET
-- and go on after pass(); a cached texture imports nothing, a freed one imports again; a missing file and a failed
-- import are said once and never tried again; no player controller is tried again later; drop empties the holder's
-- brush and the next import reuses that holder.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Icons=require('online.modes.sp.ui.icons')

local n=0
local function tex(name)
    n=n+1
    local full='Texture2D /Engine/Transient.'..name..'_'..n
    local t={valid=true}
    t.type=function() return 'UObject' end
    t.IsValid=function() return t.valid end
    t.GetFullName=function() return full end
    return t
end
local function make(o)
    o=o or {}
    local f={imports={},logs={},now=0,files=o.files or {}}
    f.icons=Icons.new({
        log=function(m) f.logs[#f.logs+1]=m end,
        clock=function() return f.now end,
        exists=function(file) return f.files[file]~=nil end,
        import=function(file)
            f.imports[#f.imports+1]=file
            f.now=f.now+(o.cost or 0.003)
            local v=f.files[file]
            if v=='raise' then error('bad png',0) end
            if v=='later' then return nil,'later' end
            if v=='none' then return nil end
            return tex(file)
        end})
    return f
end

-- Budget: the first import of a frame runs; once the frame's imports took BUDGET the next answers later with no import.
local f=make({files={a='a',b='b',c='c'},cost=0.003})
local ta=f.icons.get('a')
assert(ta and #f.imports==1)
local tb=f.icons.get('b') -- 3 ms spent < 4 ms: still imports.
assert(tb and #f.imports==2)
local t,why=f.icons.get('c')
assert(t==nil and why=='later' and #f.imports==2,'6 ms spent: c waits for the next frame')
f.icons.pass()
assert(f.icons.get('c') and #f.imports==3,'next frame: c imports')

-- Cache hit: a held texture imports nothing, also past the budget.
f.icons.get('a'); f.icons.get('b')
assert(#f.imports==3,'cached: no import')
assert(f.icons.get('a')==ta)
-- A freed texture imports again (at the next frame once this one is spent).
ta.valid=false
f.icons.pass()
local again=f.icons.get('a')
assert(again and again~=ta and #f.imports==4,'freed: imported again')
-- drop: the next get imports it again.
f.icons.drop('b'); f.icons.pass()
assert(f.icons.get('b')~=tb and #f.imports==5)

-- Missing file: said once, no import, never tried again.
f=make({files={}})
t,why=f.icons.get('gone.png')
assert(t==nil and why=='missing' and #f.imports==0)
f.icons.pass()
t,why=f.icons.get('gone.png')
assert(t==nil and why=='missing' and #f.logs==1 and f.logs[1]:find('gone.png is missing',1,true),f.logs[1])

-- Failed import (raise or no texture): said once, not tried again.
f=make({files={bad='raise',empty='none'}})
assert(f.icons.get('bad')==nil); f.icons.pass(); assert(f.icons.get('bad')==nil)
assert(#f.imports==1 and #f.logs==1 and f.logs[1]:find('bad png',1,true),f.logs[1])
f.icons.pass()
t,why=f.icons.get('empty')
assert(t==nil and why=='failed' and #f.logs==2)

-- No player controller (a map loads): no log, tried again at a later frame.
f=make({files={x='later'}})
t,why=f.icons.get('x')
assert(t==nil and why=='later' and #f.logs==0)
f.files.x='x'; f.icons.pass()
assert(f.icons.get('x') and #f.imports==2)

-- exists is cached per file.
local checks=0
local i=Icons.new({exists=function() checks=checks+1; return true end,import=function() return tex('q') end})
assert(i.exists('q') and i.exists('q') and checks==1)

-- A slow frame is said at pass().
f=make({files={big='big'},cost=0.06})
f.icons.get('big'); f.icons.pass()
assert(f.logs[1] and f.logs[1]:find('a frame took 60 ms',1,true),f.logs[1])

-- drop: the holder's brush emptied (the texture may be collected), the holder given to the next import.
local function holder()
    local h={brush='set'}
    h.type=function() return 'UObject' end
    h.IsValid=function() return true end
    h.SetBrushFromTexture=function(_,t) h.brush=t end
    return h
end
local spares_seen={}
local hs={}
local d=Icons.new({exists=function() return true end,
    import=function(file,spare)
        spares_seen[#spares_seen+1]=spare or false
        local h=spare or holder()
        hs[file]=h
        return tex(file),h
    end})
d.get('p'); d.pass()
local hp=hs.p
d.drop('p')
assert(hp.brush==nil,'drop empties the holder brush')
d.get('r')
assert(spares_seen[1]==false and spares_seen[2]==hp,'the next import reuses the emptied holder')
d.pass(); d.get('s')
assert(spares_seen[3]==false,'a holder is reused once')
-- A holder that cannot be emptied is said once and not reused.
local logs2={}
local stuck=holder()
stuck.SetBrushFromTexture=function() error('no nil',0) end
local e=Icons.new({log=function(m) logs2[#logs2+1]=m end,exists=function() return true end,
    import=function(_,spare) assert(spare==nil,'a stuck holder is never reused'); return tex('e'),stuck end})
e.get('e1'); e.pass(); e.drop('e1'); e.get('e2'); e.pass(); e.drop('e2')
assert(#logs2==1 and logs2[1]:find('kept for the Lua load',1,true),logs2[1])

print('sp_icons_test ok')
