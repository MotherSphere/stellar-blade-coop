-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- coop weather: alone or status, the weather here; forecast, the coming spells; set <kind> [game hours] and clear, a
-- test spell for this region, solo only, never saved; aurora, a test aurora here, solo only, never saved; bench, the
-- frame time of each kind, solo only.
-- world/weather/wiring.lua builds it with new(o) at each Lua load and main/loader.lua merges it into the command table.
-- o: weather (world/weather/weather.lua's).
local Weather=require('world.weather.weather')
local Commands={}
function Commands.new(o)
    local self={}
    function self.weather(sub,a,b,extra)
        if extra~=nil then return false,Weather.USE end
        if (sub==nil or sub=='status') and a==nil then return true,o.weather.status() end
        if sub=='forecast' and a==nil then return true,o.weather.forecast() end
        if sub=='set' and a~=nil then return o.weather.command('set',a,b) end
        if sub=='clear' and a==nil then return o.weather.command('clear') end
        if sub=='bench' and a==nil then return o.weather.command('bench') end
        if sub=='aurora' and a==nil then return o.weather.command('aurora') end
        return false,Weather.USE
    end
    return self
end
return Commands
