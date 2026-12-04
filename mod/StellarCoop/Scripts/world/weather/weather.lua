-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- The weather's engine side (tests/lua/world/weather/weather_test.lua). main/pass.lua's 250 ms loop calls slow(off): it
-- reads the map when EVE's address changes, decides the state with world/weather/rule.lua and asks the native part
-- "weather want <state> <region> <exposed>" when it changes. While a toxic storm can hurt EVE it asks every second
-- pass: the native part refuses an exposure older than 1.5 s (world/weather/toxic/toxic.lua). One log line per
-- change. coop off asks none once, then nothing. When solo ends it asks weather clear once. weather=off and
-- daynight=off count in solo only: when an
-- online session, a match or the realm starts with one of them off, one log line and one notice say both stay on. o: log, ask(line) -> ok and why, status() -> the native status text, settings (weather), her() -> EVE or
-- nil, address(eve), map_of(eve), solo() (no online session, match or realm), why() (day/night's reason or nil),
-- tell(build) (a notice in the menu's language), parts (the drawn parts, world/weather/rain/, storm/ and air/:
-- pass(s) each pass with s={amount (rain's, a storm's off a dry map), snow, sand, toxic (each its amount), wind,
-- clouds (the amount of rain, a storm, snow or sand), covered, photo, held, bolt (the wx= line's), hurts (a toxic
-- storm can hurt her), aurora (the wx= line's au, or coop weather aurora's test),
-- stopped, engine (the map's core/regions.lua flag), world (EVE's address), region (the region's name), map (EVE's
-- map or nil), forecast (Rule.forecast's list with its now, or nil)}, off() at coop off), members() (the region names
-- of the session's members, optional), sb_sand() (SB's story sandstorm is on: it stands a sandstorm down; optional),
-- now() (seconds, os.time by default). coop weather bench, solo only: each kind of BENCH set
-- for 2 game hours, BENCH_S of ramp, then weather bench starts the measured window (the native frame times start
-- again) and BENCH_S later one log line gives its wxt= numbers; the next kind follows. It stops with solo or coop off.
local Rule=require('world.weather.rule')
local Regions=require('core.regions')
local Toxic=require('world.weather.toxic.toxic')
local Forecast=require('world.weather.ui.forecast')
local Weather={}
local USE='Use: coop weather [status | forecast | set <kind> [game hours] | clear | aurora | bench]'
local BENCH,BENCH_S={'clear','rain','storm','snow','sand','toxic'},60
local DRAWN={on=true,held=true,still=true}
local CLOUDY={rain=true,storm=true,snow=true,sand=true} -- The kinds that thicken a SkyCreator's clouds.
-- Copy of native/src/game/worldclock.h's kRegionTable aurora column: the regions where the calendar gives an aurora.
local AURORA={wasteland=true,desert=true,eidos7=true,eidos9=true,xion=true,matrix11=true,spire4=true}
local REFUSED='refused outside solo: the weather stays on in an online session, a match and the realm'

function Weather.new(o)
    local self={}
    local asked,told=nil,nil -- The last want the native part took; the last log line.
    -- The passes since the last want: while a toxic storm can hurt her the want goes again every second pass. The link
    -- writes one queued request a pass, so a want every pass would keep every other module's request waiting.
    local since=0
    local eve_at,region,map=false,nil,nil -- EVE's address (false before the first pass), her map and its region.
    local state,stopped=nil,false
    local was_solo,locked=nil,false -- Solo at the last pass; the lock on a setting that is off, outside solo.
    local bench=nil -- The running bench: i (its kind), at (when its step began), measuring.
    local aurora_test=false -- coop weather aurora: Lua only, solo only, never saved.
    local now=o.now or os.time
    -- The test aurora counts only on an aurora region: it follows EVE to another aurora region, never elsewhere.
    local function tested() return aurora_test and region~=nil and AURORA[region.name]==true end

    local function bench_pass()
        if not bench or now()-bench.at<BENCH_S then return end
        bench.at=now()
        if not bench.measuring then
            bench.measuring=true
            o.ask('weather bench')
            return
        end
        local t=Rule.bench(o.status())
        o.log(t and string.format('weather bench: %s frame p50 %d us p95 %d us p99 %d us, %d frames',BENCH[bench.i],
            t.p50,t.p95,t.p99,t.n) or 'weather bench: '..BENCH[bench.i]..': the native part gives no wxt line')
        bench.i,bench.measuring=bench.i+1,false
        if bench.i>#BENCH then
            bench=nil
            o.ask('weather clear')
            o.log('weather bench: done')
            return
        end
        o.ask('weather set '..BENCH[bench.i]..' 2')
    end

    local function send(want,text,again)
        since=since+1
        if want~=asked or (again and since>=2) then
            since=0
            local ok,said=o.ask(want)
            if ok then asked=want else text=text..': not asked: '..tostring(said) end
        end
        if text~=told then told=text; o.log(text) end
    end

    function self.slow(off)
        if off then
            if not stopped then
                stopped,state,region,bench=true,nil,nil,nil
                asked=nil -- Asked once more whatever came before.
                send('weather want none 127 0','weather: none (coop off)')
                for _,p in ipairs(o.parts or {}) do p.off() end
            end
            return
        end
        local her=o.her()
        local at=her and o.address(her)
        if at~=eve_at then
            eve_at=at
            map=her and o.map_of(her) or nil
            region=Regions.of(map)
        end
        local solo=o.solo()
        if was_solo and not solo then -- A test spell never outlives solo.
            o.ask('weather clear')
            aurora_test=false
        end
        was_solo=solo
        local off=o.settings~=nil and (o.settings.weather==false or o.settings.daynight==false)
        if (off and not solo)~=locked then
            locked=not locked
            if locked then
                o.log('weather: weather=off or daynight=off stays on outside solo (online session, match or realm)')
                o.tell(function(w) return w.weather.lock end)
            else
                o.log('weather: the settings count again')
            end
        end
        local why
        local n=Rule.native(o.status())
        state,why=Rule.state({region=region,setting_on=o.settings==nil or o.settings.weather~=false,solo=solo,
            why=o.why(),kind=n and n.k,sb_sand=o.sb_sand~=nil and o.sb_sand()})
        local _,index=Rule.sky_bits(state,region)
        local covered=false -- The roof rule comes with stage 3's Task 3.3.
        local hurts=Toxic.running(state,n)
        send('weather want '..state..' '..index..' '..(Toxic.exposed(hurts,covered) and 1 or 0),
            'weather: '..state..(region and ' in '..region.name or '')..' ('..why..')',hurts)
        if o.parts then
            -- A storm is heavy rain, none on a dry map.
            local wet=n and (n.k=='rain' or (n.k=='storm' and not (region and region.dry)))
            local s={amount=wet and tonumber(n.a) or 0,snow=n and n.k=='snow' and tonumber(n.a) or 0,
                sand=n and n.k=='sand' and tonumber(n.a) or 0,toxic=n and n.k=='toxic' and tonumber(n.a) or 0,
                region=region and region.name,
                wind=n and tonumber(n.w) or 0,clouds=n and CLOUDY[n.k] and tonumber(n.a) or 0,covered=covered,photo=o.why()=='photo mode',
                held=state=='held',bolt=n and n.bolt,stopped=not DRAWN[state],hurts=hurts,
                aurora=(n~=nil and n.au==true) or tested(),
                engine=region~=nil and region.engine,world=eve_at,map=map,forecast=Rule.forecast(o.status())}
            for _,p in ipairs(o.parts) do p.pass(s) end
        end
        if bench and not solo then
            bench=nil
            o.log('weather bench: stopped (solo ended)')
        end
        bench_pass()
    end

    -- The native part's wx= line as a table, or nil.
    function self.now() return Rule.native(o.status()) end
    -- What day/night's ask carries: wx and the region's index.
    function self.sky_bits() return Rule.sky_bits(state,region) end

    -- coop weather status: the state, the region, the native line.
    function self.status()
        local n=self.now()
        if not n then return 'weather: '..tostring(state or 'no pass yet')..'; the native part gives no wx line' end
        return string.format('weather: %s in %s, %s %.2f, wind %.2f, mist %.2f, aurora %s, clock %s',
            tostring(n.state),tostring(n.r),tostring(n.k),n.a or 0,n.w or 0,n.m or 0,
            n.au and 'yes' or tested() and 'yes (test)' or 'no',tostring(n.src))
    end

    -- The forecast's regions: hers first, then the members'; a name may come twice (Forecast.rows keeps it once).
    function self.regions()
        local list={region and region.name}
        for _,r in ipairs(o.members and o.members() or {}) do list[#list+1]=r end
        return list
    end

    -- coop weather forecast: the Online page's rows (world/weather/ui/forecast.lua), English words, local time; running
    -- or not by the line's shared clock.
    function self.forecast()
        local list=Rule.forecast(o.status())
        if not list then return 'weather: the native part gives no forecast line' end
        local rows=Forecast.rows(list,self.regions())
        if #rows==0 then return 'weather: no weather region here or with the members' end
        local parts={}
        for i,row in ipairs(rows) do
            local spells={}
            for j,c in ipairs(row.spells) do
                spells[j]=c.from<=list.now and string.format('%s until %s',c.k,os.date('%H:%M',c.to))
                    or string.format('%s %s to %s',c.k,os.date('%H:%M',c.from),os.date('%H:%M',c.to))
            end
            parts[i]=row.r..' '..(#spells>0 and table.concat(spells,', ') or 'clear')
        end
        return 'weather: '..table.concat(parts,'; ')
    end

    -- coop weather set <kind> [hours], clear and aurora: test tools, solo only, never saved. ok and the line to show.
    -- aurora turns the aurora on here until the same word, clear or the end of solo: Lua only, the calendar is left
    -- as it is. It shows only in a dark sky (day/night's star fade): coop daynight hour 23 gives one.
    function self.command(word,kind,hours)
        if word=='set' then
            local h=hours==nil and 4 or (type(hours)=='string' and hours:match('^%d+$') and tonumber(hours))
            if not Rule.KINDS[kind] or not h or h<1 or h>24 then return false,USE end
            if not o.solo() then return false,'coop weather set: '..REFUSED end
            local ok,why=o.ask('weather set '..kind..' '..h)
            if not ok then return false,'coop weather set: not asked: '..tostring(why) end
            return true,string.format('weather: %s for %d game hours, a test until coop weather clear',kind,h)
        elseif word=='bench' then
            if not o.solo() then return false,'coop weather bench: '..REFUSED end
            if not region then return false,'coop weather bench: no weather region on this map' end
            local ok,why=o.ask('weather set '..BENCH[1]..' 2')
            if not ok then return false,'coop weather bench: not asked: '..tostring(why) end
            bench={i=1,at=now(),measuring=false}
            return true,'weather: bench of '..#BENCH..' kinds, '..(#BENCH*2)..
                ' minutes; stand still, one log line a kind'
        elseif word=='clear' then
            if not o.solo() then return false,'coop weather clear: '..REFUSED end
            local ok,why=o.ask('weather clear')
            if not ok then return false,'coop weather clear: not asked: '..tostring(why) end
            aurora_test=false
            return true,'weather: back to the calendar'
        elseif word=='aurora' then
            if not o.solo() then return false,'coop weather aurora: '..REFUSED end
            if not (region and not region.engine and AURORA[region.name]) then
                return false,'coop weather aurora: no aurora on this map'
            end
            aurora_test=not aurora_test
            return true,aurora_test and 'weather: aurora on, a test until coop weather aurora or clear; it shows in '
                ..'a dark sky' or 'weather: aurora test off, back to the calendar'
        end
        return false,USE
    end
    return self
end
Weather.USE=USE
return Weather
