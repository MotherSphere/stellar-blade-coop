-- Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
-- SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
-- SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
-- world/weather/weather.lua over a fake engine: the want asked on change only, the map read once per EVE, the state
-- from the setting, solo and day/night's reason, the sky bits, coop off.
package.path='mod/StellarCoop/Scripts/?.lua;'..package.path
local Weather=require('world.weather.weather')
local asked,logs,told={},{},{}
local settings={weather=true}
local solo,why=true,'clock'
local eve=nil
local reads=0
local o={log=function(l) logs[#logs+1]=l end,ask=function(line) asked[#asked+1]=line; return true end,
    status=function() return 'wx=on r=xion k=rain a=0.500 w=0.000 m=0.000 au=0 bolt=0,0,0 src=pc cal=1\n' end,
    settings=settings,her=function() return eve end,address=function(e) return e.at end,
    map_of=function(e) reads=reads+1; return e.map end,solo=function() return solo end,why=function() return why end,
    tell=function(build) told[#told+1]=build({weather={lock='LOCK'}}) end}
local W=Weather.new(o)
-- No EVE: none, region 127.
W.slow(false); assert(#asked==1 and asked[1]=='weather want none 127 0')
assert(W.sky_bits()==false and select(2,W.sky_bits())==127)
W.slow(false); assert(#asked==1,'Asked on change only')
eve={at=0x100,map='/game/sbo_world/xion_p'}
W.slow(false); W.slow(false)
assert(#asked==2 and asked[2]=='weather want on 4 0' and reads==1,'The map read once per EVE')
assert(W.sky_bits()==true and select(2,W.sky_bits())==4)
why='photo mode'; W.slow(false); assert(asked[#asked]=='weather want held 4 0' and W.sky_bits()==true)
why='pinned'; W.slow(false); assert(asked[#asked]=='weather want still 4 0' and W.sky_bits()==false)
why='clock'; settings.weather=false; W.slow(false); assert(asked[#asked]=='weather want off 4 0')
solo=false; W.slow(false); assert(asked[#asked]=='weather want on 4 0','The setting counts in solo only')
why='training room'; W.slow(false); assert(asked[#asked]=='weather want down 4 0')
why='clock'; solo=true; settings.weather=true
eve={at=0x200,map='/game/art/bg/worldmap/level_p/c05'}; W.slow(false)
assert(asked[#asked]=='weather want none 127 0' and reads==2,'A fixed map has no region')
assert(W.now().k=='rain' and W.now().state=='on','now() reads the wx= line')
-- Solo ends: weather clear once, so a test spell never outlives solo; the lock with the setting off: one log line and
-- one notice when it starts, one log line when it ends.
local function count(t,x) local n=0; for _,v in ipairs(t) do if v==x then n=n+1 end end; return n end
local function locks()
    local n=0
    for _,l in ipairs(logs) do if l:find('stays on outside solo',1,true) then n=n+1 end end
    return n
end
assert(count(asked,'weather clear')==1 and #told==1 and locks()==1,'The earlier online pass with weather=off')
eve={at=0x210,map='/game/art/bg/worldmap/level_p/e04'}; W.slow(false)
asked,told={},{}
solo=false; W.slow(false); W.slow(false)
assert(count(asked,'weather clear')==1 and #told==0,'Solo ends: one clear, no notice with the setting on')
settings.weather=false; W.slow(false); W.slow(false)
assert(#told==1 and told[1]=='LOCK' and count(asked,'weather want off 4 0')==0,'Still on outside solo')
assert(locks()==2,'One log line when the lock starts')
solo=true; W.slow(false); assert(asked[#asked]=='weather want off 4 0' and #told==1)
solo=false; W.slow(false); assert(#told==2 and count(asked,'weather clear')==2,'Each start of the lock')
settings.weather=true; solo=true; W.slow(false)
-- coop off: none asked once, then nothing.
eve={at=0x300,map='/game/art/bg/worldmap/level_p/e04'}; W.slow(false); assert(asked[#asked]=='weather want on 4 0')
local before=#asked
W.slow(true); W.slow(true)
assert(#asked==before+1 and asked[#asked]=='weather want none 127 0' and W.sky_bits()==false)
-- The drawn parts: a pass each slow(false) with the wx= line's rain amount, stopped while the state draws nothing,
-- photo from day/night's reason; off() once at coop off.
local passes,offs={},0
local part={pass=function(s) passes[#passes+1]=s end,off=function() offs=offs+1 end}
local P=Weather.new(setmetatable({parts={part}},{__index=o}))
why='clock'; solo=true; settings.weather=true; eve={at=0x400,map='/game/sbo_world/xion_p'}
P.slow(false); assert(#passes==1 and passes[1].amount==0.5 and not passes[1].stopped and not passes[1].photo)
assert(passes[1].engine==false and passes[1].world==0x400,'Xion is no engine map; the world key is the address of EVE')
why='photo mode'; P.slow(false); assert(passes[2].photo and not passes[2].stopped,'Held still draws')
why='training room'; P.slow(false); assert(passes[3].stopped)
P.slow(true); P.slow(true); assert(offs==1 and #passes==3)
print('weather weather_test ok')
