-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
dofile('tests/lua/main/isolation.lua')('online.mmo')
-- The realm sender's asks (online/mmo/acts/): with online.mmo on, a realm_outfit line gives realm outfit and coop realm
-- probe on and coop realm mirror 0 their asks (mmo_test checks realm at's extra words: the fixture has no pawn); with
-- it off, no realm probe, no realm outfit, no realm mirror and no realm at with extra words. coop-realm-bodies.txt is the
-- native worker's (online/mmo/bodies/feed.h): it writes none while no slot is drawn (feed_test's empty_never_writes),
-- and with no realm mirror ask and no realm session none is. The realm bodies' pass (online/mmo/bodies/bodies.lua):
-- on, its first pass sends realm view; off, no realm view, no realm display and no coop-realm-display.txt written,
-- even with a body in coop-realm-bodies.txt and a realm_bodies line that trusts it; off, no show asset (rb_fx) and
-- no spawn UFunction or default object (DESIGN 10.10) looked up either. coop realm bench 32 mix and coop realm benchset
-- ring 40 (the body bench, online/mmo/bodies/bench.h): on, both asked; off, neither. The frame export realm_frame
-- (the bodies' name tags): on, the bodies' frame work, a function; off, the loader's stub (main/frame.lua's call
-- does nothing).
local Loader=require('main.loader')
local M
local loader_run=Loader.run
Loader.run=function(state,list) M=state; return loader_run(state,list) end
local function run(off)
    local wiring='online.mmo.wiring'
    local real=package.loaded[wiring]
    if off then
        package.loaded[wiring]=nil
        package.preload[wiring]=function() error('injected: online/mmo/wiring.lua does not load') end
    end
    status_text='mod=v proto=3 steam=ready\nlink=none lobby=0\nlast=#1 ready\nrealm=on joined=1 map=77c240fe '
        ..'r=77c240fe ch=2 n=0 rtt=0 mid=0 far=0 err=- note=0:- until=0 signin=1\nrealm_outfit gen=1 suit=A hair=B '
        ..'ear=- face=- colours=0,3,255,300 pony=1 player=1\nrealm_bodies slots=1 rb_need=- rb_fx=1\n'
    link_files['coop-realm-bodies.txt']='gen 1\nb 191 f 1 0 01'..string.rep('00',23)..' - 0\n'
    link_files['coop-realm-display.txt']=nil
    bt.me={at={X=0,Y=0,Z=0},map='/game/e04'}
    local find,fx=StaticFindObject,0 -- The show assets and the spawns' UFunctions and default objects looked up.
    StaticFindObject=function(path)
        if path:find('^/Game/Sound/') or path:find('Spawn%a+Attached') or path:find('Trails$')
            or path:find('Default__GameplayStatics') or path:find('Default__NiagaraFunctionLibrary') then fx=fx+1 end
        return find(path)
    end
    load_main(true)
    for k in pairs(asked) do asked[k]=nil end
    for _=1,4 do quarter() end
    coop('realm','probe','on')
    coop('realm','mirror','0')
    coop('realm','bench','32','mix')
    coop('realm','benchset','ring','40')
    local outfit,extra,probe,mirror,view,display,bench=0,0,0,0,0,0,0
    for _,line in ipairs(asked) do
        if line:find('^realm view ') then view=view+1 end
        if line:find('^realm display ') then display=display+1 end
        if line:find('^realm outfit ') then outfit=outfit+1 end
        if line:find('^realm probe ') then probe=probe+1 end
        if line:find('^realm mirror ') then mirror=mirror+1 end
        if line:find('^realm bench') then bench=bench+1 end
        if line:find('^realm at ') and select(2,line:gsub(' ',''))>5 then extra=extra+1 end
    end
    StaticFindObject=find
    package.preload[wiring],package.loaded[wiring]=nil,real
    return outfit,extra,probe,mirror,view,display,link_files['coop-realm-display.txt'],fx,bench
end
local outfit,extra,probe,mirror,view,_,_,_,bench=run(false)
assert(outfit==1 and probe==1 and mirror==1 and view==1 and bench==2,
    'online.mmo on: '..outfit..' '..extra..' '..probe..' '..mirror..' '..view..' '..bench)
assert(type(M.realm_frame)=='function','online.mmo on: realm_frame exported')
M.realm_frame()
local display,file,fx
outfit,extra,probe,mirror,view,display,file,fx,bench=run(true)
assert(outfit==0 and extra==0 and probe==0 and mirror==0 and view==0 and display==0 and file==nil and fx==0 and
    bench==0,'online.mmo off: '..outfit..' '..extra..' '..probe..' '..mirror..' '..view..' '..display..' '
    ..tostring(file)..' '..fx..' '..bench)
assert(M.realm_frame==Loader.STUB,'online.mmo off: realm_frame is not exported')
print('online.mmo_off_test ok')
