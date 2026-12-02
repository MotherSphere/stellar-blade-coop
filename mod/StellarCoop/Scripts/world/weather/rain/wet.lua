-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- EVE wet in the rain (tests/lua/world/weather/wet_test.lua). world/weather/weather.lua calls pass(s) each 250 ms
-- pass with s={amount (rain's, a storm's off a dry map), covered, stopped} and off() at coop off. Exposed to rain of ON
-- or more, SB's own BP_RainAreaVol is spawned on EVE: its overlap sets her Blueprint's IsInsideRainVol, which goes
-- with her body splash and rain haptic (no native code reads the flag: weather/ghidra/rain-eve.md #49). Her rain loop
-- plays with it. Under cover or under OFF both go. If the flag reads false for WAIT passes after the volume came,
-- the volume goes and SB's body splash system is spawned on her mesh in its place, for the rest of the run, with one
-- log line. No wet-skin value exists in SB's code or EVE's Blueprint (rain-eve.md section 4). The rain rings on water
-- (GlobalMaterialParameterCollection's WaterSurfaceRainOffset, default 0; no native writer of that name: rain-eve.md,
-- build read of stage 4) follow the amount and fall back to 0 over 5 real minutes after rain; written on a change of
-- 0.01 or more (4 writes a second at most), the collection's value read before the first write of a world and put
-- back at off(). o: log, asset(path) (the kept object or nil), eve() (EVE or nil), address(eve), volume(class, eve)
-- (the actor attached to her), flag(eve) (IsInsideRainVol or nil), loop(cue) (her rain loop's audio component),
-- splash(system, eve) (attached to her mesh), valid(x), destroy(x), rings(value), rings_was() (the value or nil).
local Wet={ON=0.2,OFF=0.1,WAIT=8,DECAY=1/1200,MIN=0.01}
Wet.VOLUME='/Game/Art/FX/Enviroment/WaterFloodedCity/BP/BP_RainAreaVol.BP_RainAreaVol_C'
Wet.SPLASH='/Game/Art/FX/Enviroment/WaterFloodedCity/NS_A_BodyRainSplash_1.NS_A_BodyRainSplash_1'
Wet.LOOP='/Game/Sound/Character/SE/EVE_SE_Rain01_Loop_Cue.EVE_SE_Rain01_Loop_Cue'
Wet.MPC='/Game/Art/FX/MPC/GlobalMaterialParameterCollection.GlobalMaterialParameterCollection'
Wet.PATHS={Wet.VOLUME,Wet.SPLASH,Wet.LOOP,Wet.MPC} -- The collection is read by wiring.lua's rings().

function Wet.new(o)
    local self={}
    local her=nil -- EVE's address: a new one is a new world.
    local volume,splash,loop=nil,nil,nil
    local waited,proven,fallback=0,false,false -- Passes with the flag false; the flag seen true; the splash in use.
    local ring,wrote,was=0,nil,nil -- The rings value; the one written last in this world; the collection's own.
    local told={}

    local function kept(path)
        local a=o.asset(path)
        if not a and not told[path] then
            told[path]=true
            o.log('weather: '..path..' not kept: EVE gets no rain from it')
        end
        return a
    end
    local function gone(x) if x and o.valid(x) then o.destroy(x) end end
    local function drop()
        gone(volume); gone(splash); gone(loop)
        volume,splash,loop,waited=nil,nil,nil,0
    end
    local function live(x) return x and o.valid(x) and x or nil end

    local function wet(e)
        if fallback then
            gone(volume); volume=nil
            splash=live(splash)
            if not splash then
                local fx=kept(Wet.SPLASH)
                splash=fx and o.splash(fx,e) or nil
            end
        else
            volume=live(volume)
            if not volume then
                local cls=kept(Wet.VOLUME)
                volume=cls and o.volume(cls,e) or nil
                waited=0
            elseif not proven then
                if o.flag(e)==true then
                    proven=true
                else
                    waited=waited+1
                    if waited>=Wet.WAIT then
                        fallback=true
                        o.log('weather: EVE\'s rain flag stayed false for 2 s under SB\'s rain volume: the body splash '
                            ..'is spawned on her instead')
                        return wet(e)
                    end
                end
            end
        end
        loop=live(loop)
        if not loop then
            local cue=kept(Wet.LOOP)
            loop=cue and o.loop(cue) or nil
        end
    end

    function self.pass(s)
        local a=s.stopped and 0 or s.amount or 0
        local e=o.eve()
        local at=e and o.address(e)
        if at~=her then drop(); her,wrote,was=at,nil,nil end
        local on=volume or splash or loop
        if e and not s.covered and (a>=Wet.ON or (on and a>=Wet.OFF)) then wet(e) else drop() end
        ring=math.max(a,ring-Wet.DECAY)
        if ring<Wet.DECAY/2 then ring=0 end
        if e and (wrote==nil and ring>0 or wrote~=nil and (math.abs(ring-wrote)>=Wet.MIN or ring==0 and wrote~=0)) then
            if wrote==nil then was=o.rings_was() end
            o.rings(ring)
            wrote=ring
        end
    end

    function self.off()
        drop()
        if wrote~=nil then o.rings(was or 0) end
        her,wrote,was,ring=nil,nil,nil,0
    end
    return self
end
return Wet
