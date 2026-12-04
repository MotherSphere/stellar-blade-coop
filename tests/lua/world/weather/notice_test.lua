-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/ui/notice.lua's Xion part: one notice at each arrival on a Xion map (vanilla or SBO Xion) with the
-- next spell of the xion region in local time, or calm; one notice 10 real minutes before a spell starts while she is
-- there, once per spell; none while the weather draws nothing, before the wxf= line, after off(); every language
-- within the feed's 200 bytes.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Notice=require('world.weather.ui.notice')
local Rule=require('world.weather.rule')
local T=require('ui.text')
local function hm(t) return os.date('%H:%M',t) end
local told,logs={},{}
local N=Notice.new({log=function(l) logs[#logs+1]=l end,tell=function(build) told[#told+1]=build(T.en) end})
local XION,SBO,DESERT='/game/art/bg/worldmap/level_p/e04','/game/sbo_world/xion_p',
    '/game/art/bg/worldmap/e05_greatdesert_p/e05_greatdesert_p'
local F=Rule.forecast('wxf=now=0;desert:sand:1000:2000;xion:rain:5000:6000;xion:storm:9000:9500\n')
local function pass(map,now,more)
    -- now: the line's shared clock; the PC's own clock never reaches the notices.
    local s={map=map,region=map==DESERT and 'desert' or map and 'xion' or nil,forecast=F,stopped=false}
    for k,v in pairs(more or {}) do s[k]=v end
    if s.forecast then s.forecast.now=now end
    N.pass(s)
end

-- 1. The arrival: once, the next spell; a loading screen (no map) and the same map again are no new arrival.
pass(DESERT,100); assert(#told==0,'Not Xion')
pass(XION,100)
assert(#told==1 and told[1]=='Weather in Xion: Rain '..hm(5000)..' to '..hm(6000)..'.',told[1])
assert(logs[#logs]=='weather: xion notice at arrival: rain at '..hm(5000),logs[#logs])
pass(XION,110); pass(nil,120); pass(XION,130); assert(#told==1,'One a visit')
-- 2. The 10-minute notice: once per spell, while she is in Xion.
pass(XION,5000-601); assert(#told==1)
pass(XION,5000-600); pass(XION,5000-300)
assert(#told==2 and told[2]=='Rain in Xion at '..hm(5000)..'.',told[2])
-- 3. Another Xion map is a new arrival: the running spell says until when; a spell named at an arrival inside its
-- 10 minutes gets no second notice.
pass(SBO,5100); assert(#told==3 and told[3]=='Weather in Xion: Rain until '..hm(6000)..'.',told[3])
pass(DESERT,8500); pass(XION,8600)
assert(#told==4 and told[4]=='Weather in Xion: Storm '..hm(9000)..' to '..hm(9500)..'.')
pass(XION,8700); assert(#told==4,'Named at the arrival')
-- 4. Calm: no spell of the xion region in the forecast.
F=Rule.forecast('wxf=now=0;desert:sand:1000:2000\n')
pass(DESERT,10000); pass(XION,10000)
assert(#told==5 and told[5]=='Weather in Xion: '..T.en.weather.calm..'.',told[5])
-- 5. Weather off (stopped) or no wxf= line yet: the arrival waits; it comes once the line is there, on that map only.
pass(DESERT,10000); pass(XION,10000,{stopped=true}); assert(#told==5)
pass(XION,10010,{forecast=false}); assert(#told==5)
pass(XION,10020); assert(#told==6,'The arrival told once the weather draws')
pass(DESERT,10030,{stopped=true}); pass(XION,10040,{stopped=true}); pass(DESERT,10050); pass(DESERT,10060)
assert(#told==6,'Left before it could be told')
-- 6. off(): nothing pending, the next pass on Xion is a new arrival.
N.off(); pass(XION,10100); assert(#told==7)
-- 7. A spell that starts while another runs gets its own 10-minute notice, once: rain named at the arrival, the storm
-- told 600 s before its start while the rain still runs.
F=Rule.forecast('wxf=now=0;xion:rain:1000:2000;xion:storm:1900:3000\n')
N.off(); local before=#told
for t=900,1290,10 do pass(XION,t) end
assert(#told==before+1 and told[#told]=='Weather in Xion: Rain '..hm(1000)..' to '..hm(2000)..'.',told[#told])
pass(XION,1300); assert(#told==before+2 and told[#told]=='Storm in Xion at '..hm(1900)..'.',told[#told])
for t=1310,3000,10 do pass(XION,t) end
assert(#told==before+2,'Once per spell')
-- 8. Every language: both notices within the feed's 200 bytes with the longest kind and region words.
for _,lang in ipairs({'ar','da','de','en','es','es-MX','fi','fr','it','ja','ko','nl','no','pl','pt','pt-BR','ru','sv',
    'th','tr','zh-Hans','zh-Hant'}) do
    local w=T.pick(lang)
    local x=w.weather
    for k in pairs(T.en.weather.kinds) do
        local line=x.arrive:format(x.spell:format(x.kinds[k],'23:59','23:59'))
        assert(#line<=200 and #x.soon:format(x.kinds[k],'23:59')<=200,lang..': '..k)
    end
    assert(#x.arrive:format(x.calm)<=200 and #x.arrive:format(x.now:format(x.kinds.toxic,'23:59'))<=200,lang)
end
print('world.weather notice_test ok')
