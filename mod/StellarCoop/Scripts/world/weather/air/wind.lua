-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Wind on foliage and grass (tests/lua/world/weather/wind_test.lua). world/weather/weather.lua calls pass(s) each
-- 250 ms pass with s={wind (0 to 1), stopped, world (EVE's address: new in a new world or after a respawn)} and off()
-- at coop off.
-- It writes MPC_WindParam's WindStrength = w and MPC_MW_Wind's WindIntensity = 1 + w on a change of 0.05 or more, one
-- write each a pass (4 a second at most). SB's code holds no name of these collections or their parameters
-- (weather/ghidra/env.md, build read of stage 5), so no native code writes them. A new world's collections start at
-- the asset defaults, so the wind is written again there. Above 0.6 SB's howling wind plays as a 2D sound, spawned
-- again when its component is gone. A new EVE address stops the howl that still plays (a respawn in the same world).
-- Stopped or off(), the asset defaults go back (WindStrength 0, WindIntensity 1).
-- o: log, asset(path) (the kept object or nil), set(collection, name, value), play(cue) (a 2D sound's component),
-- valid(component), destroy(component).
local Wind={MIN=0.05-1e-9,HOWL_AT=0.6} -- MIN: a step of 0.05 counts, whatever the float rounding.
Wind.PARAM='/Game/Art/BG/MasterMaterial/Master_MPC/MPC_WindParam.MPC_WindParam'
Wind.MW='/Game/Art/BG/MasterMaterial/Master_MPC/MPC_MW_Wind.MPC_MW_Wind'
Wind.HOWL='/Game/Sound/World/Ambient/AMB_Howling_Wind_Cue.AMB_Howling_Wind_Cue'
Wind.PATHS={Wind.PARAM,Wind.MW,Wind.HOWL}

function Wind.new(o)
    local self={}
    local wrote,world,howl=nil,nil,nil -- The wind written last in this world; the world; the howl's component.
    local told={}

    local function kept(path)
        local a=o.asset(path)
        if not a and not told[path] then
            told[path]=true
            o.log('weather: '..path..' not kept: no wind from it')
        end
        return a
    end
    local function write(w)
        local p,m=kept(Wind.PARAM),kept(Wind.MW)
        if p then o.set(p,'WindStrength',w) end
        if m then o.set(m,'WindIntensity',1+w) end
        wrote=w
    end
    local function quiet()
        if howl and o.valid(howl) then o.destroy(howl) end
        howl=nil
    end

    function self.pass(s)
        local w=s.stopped and 0 or s.wind or 0
        -- A new world took its sound with it; a respawn in the same world (EVE's new address) did not.
        if s.world~=world then quiet(); world,wrote=s.world,nil end
        if wrote==nil and w>0 or wrote~=nil and (math.abs(w-wrote)>=Wind.MIN or w==0 and wrote~=0) then write(w) end
        if w>Wind.HOWL_AT then
            if not (howl and o.valid(howl)) then
                local cue=kept(Wind.HOWL)
                howl=cue and o.play(cue) or nil
            end
        else
            quiet()
        end
    end

    function self.off()
        quiet()
        if wrote~=nil and wrote~=0 then write(0) end
        wrote,world=nil,nil
    end
    return self
end
return Wind
