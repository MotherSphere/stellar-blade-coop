-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- Thicker fog on engine maps (tests/lua/world/weather/engine_fog_test.lua): SBO's halls and Matrix XIII have no SB env
-- settings for the day/night writer, so rain scales their ExponentialHeightFogComponent's density by (1 + 1.5 a), as
-- the writer does in SB's env elements (DESIGN-A 4.1). SetFogDensity writes component +0x260 and marks the render state
-- dirty when the value changes (exec 0x1446EB640, weather/ghidra/npc.md #19). world/weather/weather.lua calls pass(s)
-- each pass with s={amount, stopped, engine (core/regions.lua's flag), world (a key that changes with the world)} and
-- off() at coop off. The component is looked up once a world; its original comes back at a = 0 and at off().
-- o: find() (the map's fog component or nil), valid(c), get(c) (its density), set(c, density).
local Fog={MIN=0.02} -- An amount change under this writes nothing.
function Fog.new(o)
    local self={}
    local world,c,orig,wrote=nil,nil,nil,nil -- The world looked in, its component, its density, the amount written.

    local function put_back()
        if c and orig and wrote and o.valid(c) then o.set(c,orig) end
        wrote=nil
    end

    function self.pass(s)
        if s.world~=world then -- Another world or EVE respawned: the original back first where the component lives on.
            put_back()
            world,c,orig=s.world,nil,nil
        end
        if not s.engine then return end
        if orig==nil then
            c=o.find()
            orig=c and o.get(c) or false
        end
        if not (orig and o.valid(c)) then return end
        local a=s.stopped and 0 or s.amount or 0
        if a<=0 then return put_back() end
        a=math.min(a,1)
        if wrote==nil or math.abs(a-wrote)>=Fog.MIN then o.set(c,orig*(1+1.5*a)); wrote=a end
    end

    function self.off()
        put_back()
        world,c,orig=nil,nil,nil
    end
    return self
end
return Fog
