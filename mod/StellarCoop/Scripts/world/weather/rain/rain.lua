-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Rain around the camera (tests/lua/world/weather/rain_test.lua). world/weather/weather.lua calls pass(s) each 250 ms
-- pass with s={amount (0 to 1), covered, photo, stopped (the state draws no weather)} and off() at coop off. It
-- spawns SkyCreator's SC_WeatherFX_System and the prologue's screen drops once, attached to the player camera
-- manager's root: SB's own camera-particle removal walks only the camera component's children (weather/ghidra/
-- rain-eve.md #29). The Niagara user values are set by their bare names, which the component's parameter store
-- turns into User.<name> (weather/ghidra/skycreator.md, build read of stage 3). Rates are written on a change of
-- 0.02 or more only. Covered, stopped or back on, the rain fades over 1 s (4 passes); a new world or a Lua load
-- starts at the current amount. o: log, asset(path) (the kept object or nil), root() (the camera manager's root or
-- nil), address(object) (UE4SS hands a new wrapper at each read: the root is told by its address), spawn(asset,
-- root), valid(component), set(component, name, value), show(component, on), destroy(component).
local Rain={STEP=0.25,MIN=0.02}
-- The full rates: SkyCreator's own defaults, RainSpawnRateMax 4000, RainDistantSpawnRateMax 2000 and
-- RainSplashSpawnRateMax 2000 (constructor FUN_1414E9CF0 at 0x1414E9FFA, 0x1414EA004, 0x1414EA022; no placed actor
-- and no Blueprint changes them; weather/notes/precip.md).
Rain.RATE,Rain.DISTANT,Rain.SPLASH=4000,2000,2000
Rain.SYSTEM='/SkyCreatorPlugin/Effects/SC_WeatherFX_System.SC_WeatherFX_System'
Rain.DROPS='/Game/Art/FX/Enviroment/Beach/Cinematic/MV_Prologue_DropPodOpen_QTE_01/NS_B_CameraEnv_Rain_01.'..
    'NS_B_CameraEnv_Rain_01'
-- The values SB set on the Eidos 7 component (F02_ENV, weather/notes/precip.md), written once at each spawn. Snow
-- stays at 0 until stage 5.
Rain.VALUES={{'Spawn Radius',1000},{'Precipitation Spawn Radius',600},{'Precipitation Max View Distance',4000},
    {'Rain Gravity Min',-1000},{'Rain Gravity Max',-1200},{'Rain Lifetime Min',0.3},{'Rain Lifetime Max',0.6},
    {'Rain Size Min',0.2},{'Rain Size Max',0.4},{'Rain Length Min',10},{'Rain Length Max',20},{'Wind Direction',60},
    {'Wind Speed',4},{'Snow Spawn Rate',0},{'Snow Distant Spawn Rate',0}}

function Rain.new(o)
    local self={}
    local root,system,drops=nil,nil,nil -- The address of the root they hang on, the two components.
    local fade,wrote,seen=nil,nil,nil -- 0 to 1; the amount written last; the drops shown last.
    local told=false

    local function rates(x)
        o.set(system,'Rain Spawn Rate',Rain.RATE*x)
        o.set(system,'Rain Distant Spawn Rate',Rain.DISTANT*x)
        o.set(system,'Rain Splash Spawn Rate',Rain.SPLASH*x)
        wrote=x
    end

    local function drop()
        if system and o.valid(system) then o.destroy(system) end -- Each on its own: either may be missing.
        if drops and o.valid(drops) then o.destroy(drops) end
        system,drops,wrote,seen=nil,nil,nil,nil
    end

    function self.pass(s)
        local amount=s.stopped and 0 or s.amount or 0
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
            wrote=nil
        end
        if not (drops and o.valid(drops)) then
            local fx=o.asset(Rain.DROPS)
            drops=fx and o.spawn(fx,r) or nil
            seen=nil
        end
        if system and (wrote==nil or math.abs(x-wrote)>=Rain.MIN or (x==0 and wrote~=0)) then rates(x) end
        local on=x>0 and not s.photo and not s.covered
        if drops and on~=seen then seen=on; o.show(drops,on) end
    end

    function self.off()
        drop()
        fade,root=nil,nil
    end
    return self
end
return Rain
