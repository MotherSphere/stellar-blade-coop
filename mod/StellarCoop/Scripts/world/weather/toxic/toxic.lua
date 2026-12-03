-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The toxic storm's damage asks (tests/lua/world/weather/toxic_test.lua). The native part hurts EVE
-- (native/src/world/weather/weather_game.inc) while the want says she is exposed and that want is under 1.5 s old, so
-- world/weather/weather.lua sends it every second pass while a toxic storm can hurt her. A part of the weather's pass: one
-- notice and one log line each time such a storm starts where she is. o: log, tell(build).
local Notice=require('world.weather.ui.notice')
local Toxic={}

-- The states with a native tick: held (photo mode, a pause) holds it; still, off, down and none have none.
local HURTS={on=true,held=true}

-- A toxic storm that can hurt her runs where she is: the state, the wx= line (Rule.native) or nil.
function Toxic.running(state,n)
    return HURTS[state]==true and n~=nil and n.k=='toxic' and (tonumber(n.a) or 0)>0
end

-- The want's exposure: a storm runs and no roof covers her.
function Toxic.exposed(running,covered) return running and not covered end

function Toxic.new(o)
    local self={}
    local was=false
    -- s: the weather's pass table (hurts, region).
    function self.pass(s)
        if s.hurts and not was then
            o.log('toxic: a toxic storm in '..tostring(s.region)..', notice shown')
            o.tell(Notice.toxic)
        end
        was=s.hurts==true
    end
    function self.off() was=false end
    return self
end

return Toxic
