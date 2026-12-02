-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Lightning bolts and thunder (tests/lua/world/weather/storm_test.lua). world/weather/weather.lua calls pass(s) each
-- 250 ms pass with s={bolt (the wx= line's {n, age, m}), held (photo mode or another player's pause), stopped (the
-- state draws no weather)} and off() at coop off. The native part's bolt counter n grows by one window or more a bolt
-- and is the same on every PC (game/worldclock.h). A counter seen for the first time spawns one strike, unless the sky
-- is held or the bolt is older than STRIKE_MS (a Lua load mid storm), at its distance in a direction hashed from the
-- counter around the camera: two players far apart see it in different places (DESIGN-A 3.4). Thunder plays once when
-- the age passes thunder_ms; a counter first seen past its delay plays nothing. A strike is destroyed after LIFE
-- passes. o: log, asset(path) (the kept object or nil), camera() (the camera's location {X, Y, Z} or nil), spawn(asset,
-- at) (a Niagara system at a world point), play(cue) (a 2D sound), valid(component), destroy(component).
local Storm={STRIKE_MS=1000,LIFE=8}
local FX='/Game/Art/FX/Enviroment/Nest/LastBossArea/'
local SOUND='/Game/Sound/World/Ambient/Thunder/' -- weather/notes/storm-assets.md: not Sound/World/Ambient/.
Storm.STRIKES={FX..'NS_A_LightingStrike_1.NS_A_LightingStrike_1',FX..'NS_A_LightingStrike_2.NS_A_LightingStrike_2'}
Storm.CLOSE=SOUND..'AMB_Thunder_Close_Cue.AMB_Thunder_Close_Cue'
Storm.MID=SOUND..'AMB_Thunder_Mid_Cue.AMB_Thunder_Mid_Cue'
Storm.FAR=SOUND..'AMB_Thunder_Far_Cue.AMB_Thunder_Far_Cue'
Storm.PATHS={Storm.STRIKES[1],Storm.STRIKES[2],Storm.CLOSE,Storm.MID,Storm.FAR}

-- game/worldclock.h's thunder_ms: the sound's travel time at 343 m/s, held between 1 s and 5 s.
function Storm.thunder_ms(metres)
    local ms=metres*1000//343
    return ms<1000 and 1000 or ms>5000 and 5000 or ms
end
-- The strike's heading from the camera, whole degrees, from its counter (Knuth's multiplicative hash).
function Storm.heading(n) return (n*2654435761)%360 end

function Storm.new(o)
    local self={}
    local seen,pending=nil,nil -- The last counter seen; the thunder still to play {at, cue}.
    local strikes={} -- {c, passes}
    local told={}

    local function kept(path)
        local a=o.asset(path)
        if not a and not told[path] then
            told[path]=true
            o.log('weather: '..path..' not kept: no lightning or thunder from it')
        end
        return a
    end

    local function strike(b)
        local cam=o.camera()
        local fx=cam and kept(Storm.STRIKES[b.n%2+1])
        if not fx then return end
        local r,d=math.rad(Storm.heading(b.n)),b.m*100 -- Metres to UE units.
        local c=o.spawn(fx,{X=cam.X+d*math.cos(r),Y=cam.Y+d*math.sin(r),Z=cam.Z})
        if c then strikes[#strikes+1]={c=c,passes=0} end
    end

    function self.pass(s)
        for i=#strikes,1,-1 do
            local x=strikes[i]
            x.passes=x.passes+1
            if x.passes>=Storm.LIFE or not o.valid(x.c) then
                if o.valid(x.c) then o.destroy(x.c) end
                table.remove(strikes,i)
            end
        end
        local b=s.bolt
        if s.stopped then pending=nil end -- A thunder never plays late after a stop.
        if s.stopped or not b or not b.n or b.n==0 then return end
        if b.n~=seen then
            seen=b.n
            if not s.held and b.age<Storm.STRIKE_MS then strike(b) end
            local delay=Storm.thunder_ms(b.m)
            pending=b.age<delay and {at=delay,cue=b.m<800 and Storm.CLOSE or b.m<1800 and Storm.MID or Storm.FAR} or nil
        end
        if pending and b.age>=pending.at then
            local cue=kept(pending.cue)
            pending=nil
            if cue then o.play(cue) end
        end
    end

    function self.off()
        for _,x in ipairs(strikes) do if o.valid(x.c) then o.destroy(x.c) end end
        strikes,pending={},nil
    end
    return self
end
return Storm
