-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- SkyCreator clouds in bad weather (tests/lua/world/weather/clouds_test.lua). world/weather/weather.lua calls pass(s)
-- each 250 ms pass with s={clouds (the amount of rain, a storm, snow or sand, else 0), stopped, world (EVE's address:
-- a new one is a new world, or her respawn)} and off() at coop off. Once a world it lists the SkyCreators and saves
-- each new one's cloud block (WeatherSettings +0x838, its VolumetricCloudSettings at +0x70, so actor +0x8A8 to +0x934,
-- 26 fields; weather/ghidra/skycreator.md #22, #39, build read of stage 5). At amount a it calls
-- SetVolumetricCloudSettings (thunk 0x1414FBCF0 -> setter 0x1414EDFC0, which copies the block to +0x8A8 and returns
-- early when the cloud component +0x2E8 or its MID +0xB68 is null; skycreator.md #8, #57) with the saved block and
-- LowCloudCoverage = orig + (1 - orig) * 0.7a, on a change of 0.05 or more and once a second (4 passes) at most.
-- Clear, stopped or off(), the saved block goes back. It never calls UpdateSettings (skycreator.md #9, section 5:
-- it can put the placed preset back). Day/night's SetTime calls (thunk 0x1414F8560 -> FUN_1414F4F20) reach no cloud
-- setter (skycreator.md #50, #60).
-- shortcut: the creators are listed once a world, a SkyCreator streamed in later gets no clouds; list again on a
-- sublevel change if a map needs it.
-- shortcut: a Lua reload in bad weather saves the thickened block as the original; the next world reads it again.
-- o: log, list() (this world's SkyCreator actors), address(actor), read(actor) (the block as a table of FIELDS or
-- nil), call(actor, block), valid(actor).
local Clouds={MIN=0.05-1e-9,EVERY=4,THICK=0.7}
-- The block's 26 fields in order (prop array 0x145AB0250 of the struct at 0x146D6D510, size 0x8C): LowCloudCoverage
-- at +0x0, HighCloudCoverage at +0x20; Albedo, AlbedoBottom and NightEmissive are linear colours.
Clouds.FIELDS={'LowCloudCoverage','LowCloudDensity','LowCloudAltitude','LowCloudHeight','LowCloudHeightVariation',
    'LowCloudSecondaryCoverage','LowCloudSecondaryAltitude','LowCloudSecondaryHeight','HighCloudCoverage',
    'HighCloudDensity','HighCloudHeight','HighCloudAmountTypeA','HighCloudAmountTypeB','HighCloudAmountTypeC','Albedo',
    'AlbedoBottom','BottomDarkening','NightEmissive','PhaseG','PhaseG2','PhaseBlend','MultiScatteringContribution',
    'MultiScatteringOcclusion','MultiScatteringEccentricity','ShapeNoiseErosion','DetailNoiseErosion'}

function Clouds.new(o)
    local self={}
    local world,list=nil,{} -- This world's creators: {a, saved, low (the LowCloudCoverage set last)}.
    local since=Clouds.EVERY -- Passes since the last call.

    local function put(c,low)
        local b={}
        for k,v in pairs(c.saved) do b[k]=v end
        b.LowCloudCoverage=low
        o.call(c.a,b)
        c.low=low
    end

    function self.pass(s)
        if s.world~=world then -- A creator listed before and still valid keeps its saved block (EVE died, same world).
            local had={}
            for _,c in ipairs(list) do if o.valid(c.a) then had[o.address(c.a)]=c end end
            world,list=s.world,{}
            for _,a in ipairs(o.list() or {}) do
                local c=had[o.address(a)]
                if not c then
                    local saved=o.read(a)
                    c=saved and saved.LowCloudCoverage and {a=a,saved=saved,low=saved.LowCloudCoverage}
                end
                if c then list[#list+1]=c end
            end
        end
        since=since+1
        if since<Clouds.EVERY then return end
        local x=s.stopped and 0 or math.min(1,math.max(0,s.clouds or 0))
        for _,c in ipairs(list) do
            local orig=c.saved.LowCloudCoverage
            local want=orig+(1-orig)*Clouds.THICK*x
            if o.valid(c.a) and (math.abs(want-c.low)>=Clouds.MIN or x==0 and c.low~=orig) then
                put(c,x==0 and orig or want)
                since=0
            end
        end
    end

    function self.off()
        for _,c in ipairs(list) do
            if c.low~=c.saved.LowCloudCoverage and o.valid(c.a) then put(c,c.saved.LowCloudCoverage) end
        end
        world,list,since=nil,{},Clouds.EVERY
    end
    return self
end
return Clouds
