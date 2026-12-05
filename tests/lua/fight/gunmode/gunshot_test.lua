-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Gun mode's gunshot export (online.mmo replays her shots and reloads on her realm body), over a fake UE4SS (fake.lua):
-- a round of the game's own aim, a shot of gun mode's own fire and a reload each raise the count by 1 and name their
-- clip; the count never goes back at a new rifle out; the manifest lists the export.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Fake=dofile('tests/lua/fight/gunmode/fake.lua')
-- The laser sight needs Niagara's objects, which the fake lacks: here a laser that draws nothing.
package.loaded['fight.gunmode.laser']=function() return function() end,function() end end
local GunMode=require('fight.gunmode.mode')
local clock=100
os.clock=function() return clock end
local function frames(gun,n) for _=1,n do clock=clock+1/60; gun.tick() end end
local function toggle(gun,on)
    clock=clock+1
    gun.toggle_now()
    for _=1,60 do if gun.state.on==on then break end; frames(gun,1) end
    assert(gun.state.on==on,on and 'the rifle is out' or 'the rifle is away')
end
-- Frames until the count moves (at most n): the new count and clip name.
local function next_count(gun,n)
    local was=gun.shots()
    for _=1,n do
        frames(gun,1)
        local c,clip=gun.shots()
        if c~=was then return c,clip end
    end
    return was,nil
end

-- The manifest lists it: online.mmo reads it late through main/loader.lua.
local listed=false
for _,e in ipairs(require('fight.gunmode.wiring').exports) do listed=listed or e=='gunshot' end
assert(listed,'fight.gunmode exports gunshot')

-- 1. The game's own aim (gun_fire=native): each frame a round goes out is one count with the NIKKE shot's clip. A
-- reload (the magazine fired empty) is one count with the reload clip. Nothing counts before the first round.
do
    local w=Fake.new(); w.install()
    local gun=GunMode.new({log=function() end})
    assert(gun.shots()==0 and select(2,gun.shots())==nil,'no shot yet')
    toggle(gun,true); frames(gun,60)
    assert(gun.shots()==0,'the rifle out is no shot')
    w.pawn.bTPSMode,w.down.RightMouseButton,w.down.LeftMouseButton=true,true,true -- firing mode, fire held
    local c,clip=next_count(gun,60)
    assert(c==1 and clip=='P_Eve_GunNikke_Shoot','a round: '..tostring(c)..' '..tostring(clip))
    local reload
    for _=1,6000 do
        local was=gun.shots()
        frames(gun,1)
        local now,name=gun.shots()
        assert(now-was<=1,'one count a frame')
        if name=='P_Eve_GunNikke_Reload' then reload=now; break end
    end
    assert(reload,'a reload counts with its clip')
    -- A new rifle out resets the shots of the status line, not the export's count.
    w.down.LeftMouseButton,w.down.RightMouseButton,w.pawn.bTPSMode=false,false,false
    frames(gun,10)
    local before=gun.shots()
    toggle(gun,false); toggle(gun,true)
    assert(gun.state.shots==0 and gun.shots()==before,'the count stays across rifle outs')
end

-- 2. Gun mode's own fire (gun_fire=own): its shot is one count with the NIKKE shot's clip.
do
    local w=Fake.new(); w.install()
    local gun=GunMode.new({log=function() end,folder='Test',read_all=function() return 'gun_fire=own\n' end})
    toggle(gun,true); frames(gun,60)
    w.down.RightMouseButton,w.down.LeftMouseButton=true,true
    local c,clip=next_count(gun,120)
    assert(c==1 and clip=='P_Eve_GunNikke_Shoot','an own shot: '..tostring(c)..' '..tostring(clip))
    assert(gun.state.shots==1,'the own shot counted once')
end

print('fight/gunmode gunshot_test ok')
