-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The toxic storm's sound and screen grain (tests/lua/world/weather/toxic_look_test.lua). world/weather/weather.lua
-- calls pass(s) each 250 ms pass with s={toxic (0 to 1), covered, stopped, world (EVE's address)} and off() at coop off.
-- Its green light is the day/night writer's (world/daynight/weather_light.h).
-- In a toxic storm the Altess lab's gas loop plays as a 2D sound, spawned again when its component is gone. When EVE
-- walks out from cover into it, SB's poison zone step plays once. While she is out in it, MPC_ScreenNoiseParam gets
-- NoiseMult = a and VignetteBlend = 0.5a, written on a change of 0.05 or more, one write each a pass (4 a second at
-- most). SB's code holds no name of this collection or its parameters (weather/ghidra/env.md, build read of stage 6),
-- so no native code writes them. Covered, stopped or off(), the asset defaults go back (NoiseMult 1, VignetteBlend 0).
-- A new world's collection starts at those defaults, so the grain is written again there.
-- o: log, asset(path) (the kept object or nil), set(collection, name, value), play(cue) (a 2D sound's component),
-- valid(component), destroy(component).
local Look={MIN=0.05-1e-9} -- MIN: a step of 0.05 counts, whatever the float rounding.
Look.GAS='/Game/Sound/World/Ambient/AltesLab/AMB_Lab_WavveBattle_Gas_Cue.AMB_Lab_WavveBattle_Gas_Cue'
Look.STEP='/Game/Sound/Character/FootSteps/EVE_SE_Stepin_PoisonZone.EVE_SE_Stepin_PoisonZone'
Look.NOISE='/Game/Art/FX/MPC/MPC_ScreenNoiseParam.MPC_ScreenNoiseParam'
Look.PATHS={Look.GAS,Look.STEP,Look.NOISE}

function Look.new(o)
    local self={}
    local world,wrote,gas,out=nil,nil,nil,nil -- The world; the grain written last; the loop; EVE out at the last pass.
    local told={}

    local function kept(path)
        local a=o.asset(path)
        if not a and not told[path] then
            told[path]=true
            o.log('weather: '..path..' not kept: no toxic storm look from it')
        end
        return a
    end
    local function grain(g)
        local c=kept(Look.NOISE)
        if c then
            o.set(c,'NoiseMult',g>0 and g or 1)
            o.set(c,'VignetteBlend',0.5*g)
        end
        wrote=g
    end
    local function quiet()
        if gas and o.valid(gas) then o.destroy(gas) end
        gas=nil
    end

    function self.pass(s)
        if s.world~=world then quiet(); world,wrote=s.world,nil end
        local x=s.stopped and 0 or s.toxic or 0
        local g=s.covered and 0 or x
        if wrote==nil and g>0 or wrote~=nil and (math.abs(g-wrote)>=Look.MIN or g==0 and wrote~=0) then grain(g) end
        if x>0 then
            if not (gas and o.valid(gas)) then
                local cue=kept(Look.GAS)
                gas=cue and o.play(cue) or nil
            end
            if out==false and not s.covered then
                local cue=kept(Look.STEP)
                if cue then o.play(cue) end
            end
        else
            quiet()
        end
        out=not s.covered
    end

    function self.off()
        quiet()
        if wrote~=nil and wrote~=0 then grain(0) end
        world,wrote,out=nil,nil,nil
    end
    return self
end
return Look
