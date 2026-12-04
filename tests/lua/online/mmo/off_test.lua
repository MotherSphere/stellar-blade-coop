-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
dofile('tests/lua/main/isolation.lua')('online.mmo')
-- coop realm spike with online.mmo off spawns nothing: its body (online/mmo/bodies/spike.lua) never runs. The same
-- word with the module on reaches it, so the spy is the one the module loads.
local runs=0
local real_spike=require('online.mmo.bodies.spike')
package.loaded['online.mmo.bodies.spike']={CLASS=real_spike.CLASS,new=function()
    return {run=function() runs=runs+1 return true,'spawned' end}
end}
local real_wiring=require('online.mmo.wiring')
package.loaded['online.mmo.wiring']=nil
package.preload['online.mmo.wiring']=function() error('injected: online/mmo/wiring.lua does not load') end
load_main(true)
pcall(handler,nil,{'realm','spike'})
assert(runs==0,'online.mmo off: coop realm spike ran its body')
package.preload['online.mmo.wiring'],package.loaded['online.mmo.wiring']=nil,real_wiring
load_main(true)
coop('realm','spike')
assert(runs==1,'online.mmo on: coop realm spike did not reach online/mmo/bodies/spike.lua')
package.loaded['online.mmo.bodies.spike']=real_spike
-- The realm sender's asks (online/mmo/acts/): with online.mmo on, a realm_outfit line gives realm outfit and coop realm
-- probe on its ask (mmo_test checks realm at's extra words: the fixture has no pawn); with it off, no realm probe, no
-- realm outfit and no realm at with extra words.
local function run(off)
    local wiring='online.mmo.wiring'
    local real=package.loaded[wiring]
    if off then
        package.loaded[wiring]=nil
        package.preload[wiring]=function() error('injected: online/mmo/wiring.lua does not load') end
    end
    status_text='mod=v proto=3 steam=ready\nlink=none lobby=0\nlast=#1 ready\nrealm=on joined=1 map=77c240fe '
        ..'r=77c240fe ch=2 n=0 rtt=0 mid=0 far=0 err=- note=0:- until=0 signin=1\nrealm_outfit gen=1 suit=A hair=B '
        ..'ear=- face=- colours=0,3,255,300 pony=1 player=1\n'
    bt.me={at={X=0,Y=0,Z=0},map='/game/e04'}
    load_main(true)
    for k in pairs(asked) do asked[k]=nil end
    for _=1,4 do quarter() end
    coop('realm','probe','on')
    local outfit,extra,probe=0,0,0
    for _,line in ipairs(asked) do
        if line:find('^realm outfit ') then outfit=outfit+1 end
        if line:find('^realm probe ') then probe=probe+1 end
        if line:find('^realm at ') and select(2,line:gsub(' ',''))>5 then extra=extra+1 end
    end
    package.preload[wiring],package.loaded[wiring]=nil,real
    return outfit,extra,probe
end
local outfit,extra,probe=run(false)
assert(outfit==1 and probe==1,'online.mmo on: '..outfit..' '..extra..' '..probe)
outfit,extra,probe=run(true)
assert(outfit==0 and extra==0 and probe==0,'online.mmo off: '..outfit..' '..extra..' '..probe)
print('online.mmo_off_test ok')
