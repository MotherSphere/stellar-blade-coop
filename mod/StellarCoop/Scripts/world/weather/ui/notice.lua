-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's notices, each a builder for M.tell: the words table of a language (ui/text/) in, the line out. The
-- Xion part (tests/lua/world/weather/notice_test.lua), a part of the weather's pass: at each arrival on a map of the
-- xion region (vanilla Xion or SBO Xion) one notice names the region's next spell in local real time, or calm; while
-- she stays there one notice comes 10 real minutes before each spell starts. None while the weather draws nothing
-- (off in solo) or before the native part's wxf= line: the arrival waits for both while she stays on that map. One
-- log line per notice. o: log, tell(build).
local Forecast=require('world.weather.ui.forecast')
local Notice={}
local SOON=600 -- Real seconds before a spell starts.

-- A toxic storm starts where she is (world/weather/toxic/toxic.lua).
function Notice.toxic(w) return w.weather.toxic end

function Notice.new(o)
    local self={}
    local map,pending=nil,false -- Her last map (kept through a loading screen); an arrival not told yet.
    local told={} -- The spells told, by start time.
    -- s: the weather's pass table (map, region, forecast: Rule.forecast's list with its now or nil, stopped).
    function self.pass(s)
        if s.map and s.map~=map then
            map=s.map
            pending=s.region=='xion'
        end
        if s.region~='xion' or s.stopped or not s.forecast then return end
        local now=s.forecast.now -- The shared clock, as the spells.
        local next=nil
        for _,c in ipairs(s.forecast) do
            if c.r=='xion' and c.to>now then next=c; break end
        end
        local soon=next~=nil and next.from>now and next.from-now<=SOON
        if pending then
            pending=false
            if soon then told[next.from]=true end
            o.log('weather: xion notice at arrival: '..(next and next.k..' at '..os.date('%H:%M',next.from) or 'calm'))
            o.tell(function(w)
                return w.weather.arrive:format(next and Forecast.spell(w,next,now) or w.weather.calm)
            end)
        elseif soon and not told[next.from] then
            told[next.from]=true
            local at=os.date('%H:%M',next.from)
            o.log('weather: xion notice: '..next.k..' at '..at)
            o.tell(function(w) return w.weather.soon:format(w.weather.kinds[next.k] or next.k,at) end)
        end
    end
    function self.off() map,pending=nil,false end
    return self
end

return Notice
