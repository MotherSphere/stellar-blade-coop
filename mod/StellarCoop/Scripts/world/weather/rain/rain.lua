-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Rain and snow around the camera (tests/lua/world/weather/rain_test.lua). world/weather/weather.lua calls pass(s) each
-- 250 ms pass with s={amount (rain, 0 to 1), snow (0 to 1), wind (0 to 1), covered, photo, stopped (the state draws
-- no weather)} and off() at coop off. It
-- spawns SkyCreator's SC_WeatherFX_System and the prologue's screen drops once, attached to the player camera
-- manager's root: SB's own camera-particle removal walks only the camera component's children (weather/ghidra/
-- rain-eve.md #29). The Niagara user values are set by their bare names, which the component's parameter store
-- turns into User.<name> (weather/ghidra/skycreator.md, build read of stage 3). Rates are written on a change of
-- 0.02 or more only. Covered, stopped or back on, the rain fades over 1 s (4 passes); a new world or a Lua load
-- starts at the current amount. A spell has one kind: when the kind changes, the old kind's rates fade out over 1 s
-- while the new kind's come. The screen drops show in rain only. The wind w sets Wind Speed 4 + 8w (4 is SB's own) on
-- a change of 0.05 or more. o: log, asset(path) (the kept object or nil), root() (the camera manager's root or
-- nil), address(object) (UE4SS hands a new wrapper at each read: the root is told by its address), spawn(asset,
-- root), valid(component), set(component, name, value), show(component, on), destroy(component).
local Rain={STEP=0.25,MIN=0.02}
-- The full rates: SkyCreator's own defaults, RainSpawnRateMax 4000, RainDistantSpawnRateMax 2000 and
-- RainSplashSpawnRateMax 2000 (constructor FUN_1414E9CF0 at 0x1414E9FFA, 0x1414EA004, 0x1414EA022; no placed actor
-- and no Blueprint changes them; weather/notes/precip.md).
Rain.RATE,Rain.DISTANT,Rain.SPLASH=4000,2000,2000
-- SnowSpawnRateMax 2000 and SnowDistantSpawnRateMax 1000 (FUN_1414E9CF0 at 0x1414EA02C into +0x7B0 and 0x1414EA036 into
-- +0x7B4, property records 0x145AB2678 and 0x145AB26A0; weather/ghidra/skycreator.md, build read of stage 5).
Rain.SNOW,Rain.SNOW_DISTANT=2000,1000
local RATES={rain={{'Rain Spawn Rate',Rain.RATE},{'Rain Distant Spawn Rate',Rain.DISTANT},
    {'Rain Splash Spawn Rate',Rain.SPLASH}},snow={{'Snow Spawn Rate',Rain.SNOW},
    {'Snow Distant Spawn Rate',Rain.SNOW_DISTANT}}}
Rain.SYSTEM='/SkyCreatorPlugin/Effects/SC_WeatherFX_System.SC_WeatherFX_System'
Rain.DROPS='/Game/Art/FX/Enviroment/Beach/Cinematic/MV_Prologue_DropPodOpen_QTE_01/NS_B_CameraEnv_Rain_01.'..
    'NS_B_CameraEnv_Rain_01'
-- The values SB set on the Eidos 7 component (F02_ENV, weather/notes/precip.md), written once at each spawn. The
-- rates follow at the first pass: the kind drawn at its amount, the other at 0.
Rain.VALUES={{'Spawn Radius',1000},{'Precipitation Spawn Radius',600},{'Precipitation Max View Distance',4000},
    {'Rain Gravity Min',-1000},{'Rain Gravity Max',-1200},{'Rain Lifetime Min',0.3},{'Rain Lifetime Max',0.6},
    {'Rain Size Min',0.2},{'Rain Size Max',0.4},{'Rain Length Min',10},{'Rain Length Max',20},{'Wind Direction',60},
    {'Wind Speed',4},{'Snow Gravity Min',-100},{'Snow Gravity Max',-200},{'Snow Turbulence',100},{'Snow Size Min',1},
    {'Snow Size Max',2}}

function Rain.new(o)
    local self={}
    local root,system,drops=nil,nil,nil -- The address of the root they hang on, the two components.
    local fade,wrote,seen=nil,{},nil -- 0 to 1; the amount written last by kind; the drops shown last.
    local kind,gone=nil,nil -- The kind drawn; the old kind fading out {kind, step}.
    local blew=nil -- The wind written last.
    local told=false

    local function rates(k,x)
        for _,r in ipairs(RATES[k]) do o.set(system,r[1],r[2]*x) end
        wrote[k]=x
    end

    local function drop()
        if system and o.valid(system) then o.destroy(system) end -- Each on its own: either may be missing.
        if drops and o.valid(drops) then o.destroy(drops) end
        system,drops,wrote,seen,gone,blew=nil,nil,{},nil,nil,nil
    end

    function self.pass(s)
        local rain,snow=s.amount or 0,s.snow or 0
        local k=snow>0 and 'snow' or rain>0 and 'rain' or kind or 'rain'
        if kind and k~=kind and (wrote[kind] or 0)>0 then gone={kind=kind,step=wrote[kind]*Rain.STEP} end
        kind=k
        local amount=s.stopped and 0 or k=='snow' and snow or rain
        local want=(s.stopped or s.covered) and 0 or 1
        fade=fade==nil and want or (fade<want and math.min(want,fade+Rain.STEP) or math.max(want,fade-Rain.STEP))
        local x=amount*fade
        local r=o.root()
        local at=r and o.address(r)
        if at~=root then drop(); root=at end -- Another root: the old ones go, unless they died with their world.
        if not r or (x<=0 and not system) then return end
        if not (system and o.valid(system)) then
            system=nil
            local fx=o.asset(Rain.SYSTEM)
            if fx then
                system=o.spawn(fx,r)
                if system then for _,v in ipairs(Rain.VALUES) do o.set(system,v[1],v[2]) end end
            elseif not told then
                told=true
                o.log('weather: '..Rain.SYSTEM..' not kept: no falling rain')
            end
            wrote,gone,blew={},nil,nil
        end
        if not (drops and o.valid(drops)) then
            local fx=o.asset(Rain.DROPS)
            drops=fx and o.spawn(fx,r) or nil
            seen=nil
        end
        local w=wrote[k]
        if system and (w==nil or math.abs(x-w)>=Rain.MIN or (x==0 and w~=0)) then rates(k,x) end
        local other=k=='rain' and 'snow' or 'rain'
        if system and wrote[other]==nil then rates(other,0) end
        if system and gone then
            local left=math.max(0,wrote[gone.kind]-gone.step)
            rates(gone.kind,left<1e-9 and 0 or left)
            if wrote[gone.kind]==0 then gone=nil end
        end
        local wind=s.wind or 0
        if system and (blew==nil or math.abs(wind-blew)>=0.05-1e-9 or wind==0 and blew~=0) then
            o.set(system,'Wind Speed',4+8*wind)
            blew=wind
        end
        local on=k=='rain' and x>0 and not s.photo and not s.covered
        if drops and on~=seen then seen=on; o.show(drops,on) end
    end

    function self.off()
        drop()
        fade,root=nil,nil
    end
    return self
end
return Rain
